extends "res://scripts/atlas212/theme.gd"
const March=preload("res://scripts/atlas212/expedition.gd")
const TOWN=preload("res://scripts/atlas212/settlement.png")
const ART=preload("res://scripts/atlas212/map.png")
const NAMES=["본마을","강 건너 마을","산들 마을"]
var app
var orders
var page:=""
var target:=0
var ticket:=0
var shown:=false
var pointers:={}
var dirty_key:=[]
var throttle:=0.
var anchor:Vector2
var progress:=0.
var outward:=false
var captured:=false
var training_count:=1

func _ready():
 orders=March.new(app.model)
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 orders.skip(Time.get_unix_time_from_system())
 z_index=55
 layout()

func layout():
 var space=Vector2(app.w,app.h)-2.*app.safe
 scale=Vector2.ONE*minf(space.x/1280.,space.y/720.)
 position=(Vector2(app.w,app.h)-Vector2(1280,720)*scale)*.5

func enabled():
 return orders.rules.approved and orders.unlocked()

func training_selected():
 return app.building_menu.visible and app.model.lookup_building(app.building_menu.selected_key).get("kind","")=="training"

func selecting():
 return page=="pick"

func blocking():
 return page!="" or orders.phase()=="fight" and app.world_map_open

func back():
 if app.map_transition_active:
  return_extra=1.;coast_zoom=1.
  settle(not outward)
  return true
 if app.world_map_open and app.world_map.visiting!="":
  app.world_map.settle_visit(false)
  return true
 if app.world_map_open and app.world_map.zoom<.76 and not blocking():
  app.world_map.regional_flight()
  return true
 if page!="":
  open_page("")
  return true
 if app.world_map_open and orders.phase()=="fight":
  orders.skip(Time.get_unix_time_from_system())
  return true
 return false

func open_page(next):
 page=next
 buttons.clear()
 if is_instance_valid(app.world_map):
  app.world_map.clear_input()
  app.world_map.queue_redraw()
 app.gestures.clear()
 queue_redraw()

# Progress is always in village -> region coordinates, including the return trip.
var held:Dictionary={}
var boundary:=1.
var goal:=0.
var map_zoom:=1.
var map_center:=Vector2.ZERO
var village_view:=Transform2D.IDENTITY
var fades:Dictionary={}
var motion:=false
var wheel_pause:=0.
var roads:Array=[]
var return_scale:=1.
var return_extra:=1.
var coast_zoom:=1.
var held_center:=Vector2.ZERO
var village_pivot:=Vector2.ZERO
var last_wheel_time:=-2000
var last_wheel_direction:=false
var breathed:=false
var hidden_local:Array=[]
var farm_clock_tints:={}
var enter_fx:Tween
var wheel_armed:=false
var chief_rect:=Rect2()
var chief_tex:Texture2D
const CROWN=preload("res://assets/environment/tree-v018.png")
const CEDAR=preload("res://assets/village-outer-d0035/tree-02-wind-pine.png")
const GARDEN=preload("res://assets/environment/rock-v018.png")

func reveal_chrome(value):
 modulate.a=value
 for node in fades:
  if is_instance_valid(node):node.modulate=fades[node]*Color(1,1,1,value)
 if value>=1.:fades.clear()

func local_visibility(to_map):
 if to_map:
  hidden_local.clear()
  for key in ["QuestRewardEntry","JournalButton"]:
   var button=app.stage.get_node_or_null(key)
   if button and button.visible:
    hidden_local.append(button)
    button.hide()
 else:
  for node in hidden_local:
   if is_instance_valid(node):node.show()
  hidden_local.clear()


func travel(direction,pair:Dictionary={},threshold:=1.,wheel:=false):
 if enter_fx and enter_fx.is_running():enter_fx.kill()
 reveal_chrome(1.)
 layout()
 outward=direction
 return_scale=app.world.player.zoom_factor
 return_extra=1.
 coast_zoom=1.
 breathed=false
 wheel_armed=wheel
 if outward:village_pivot=Vector2(app.w,app.h)*.5
 var map=app.world_map
 if outward:
  map.zoom=1.
  map.center=Vector2.ZERO
 map.size=Vector2(app.w,app.h)
 map_zoom=map.zoom
 map_center=map.center
 var camera=app.world.player.camera
 village_view=get_viewport().canvas_transform
 anchor=app.world.get_global_transform_with_canvas()*app.model.building_position("chief")
 if app.model.chief_level()==0:anchor=map.size*.5
 collect_village()
 for timer in app.world.find_children("FarmTimer","Node2D",true,false):
  farm_clock_tints[timer]=timer.modulate
 camera.enabled=false
 app.world.visible=true
 app.world.process_mode=Node.PROCESS_MODE_DISABLED
 map.activate(true)
 fades.clear()
 for node in app.stage.get_children():
  if node is CanvasItem and node!=map and node!=self and node.visible:
   fades[node]=node.modulate
 buttons.clear()
 held=pair.duplicate()
 boundary=maxf(threshold,1.)
 motion=true
 blend(0. if outward else 1.)
 if wheel:
  var now=Time.get_ticks_msec()
  var tick=.58 if now-last_wheel_time<980 and last_wheel_direction==outward else .29
  last_wheel_time=now
  last_wheel_direction=outward
  wheel_pause=.34
  goal=tick if outward else 1.-tick
 elif held.size()==2:
  sample_pinch()
 else:
  settle(outward,.72)

func sample_pinch():
 var points=held.values()
 var dist=maxf(1.,points[0].distance_to(points[1]))
 var travel_ratio=boundary/dist if outward else dist/boundary
 var amount=clampf(log(travel_ratio)/log(2.12),0.,1.)
 goal=amount if outward else 1.-amount
 # Preserve residual finger travel on both sides of the crossing.
 held_center=(points[0]+points[1])*.5
 var extra=dist/boundary if outward else dist/(boundary*2.12)
 return_extra=clampf(extra,1.,DemoPlayer.MAX_ZOOM/return_scale)
 if not outward:
  coast_zoom=clampf(dist/boundary,app.world_map.FAR/map_zoom,1.)
 if progress==goal and (goal==1. or goal==0.):blend(goal)

func bridge_input(event):
 if not motion:return
 if wheel_pause>0. and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  var down=event.button_index==MOUSE_BUTTON_WHEEL_DOWN
  last_wheel_time=Time.get_ticks_msec()
  last_wheel_direction=down
  goal=clampf(goal+(.29 if down else -.29),0.,1.)
  wheel_pause=.34
 elif event is InputEventScreenDrag and held.has(event.index):
  held[event.index]=event.position
  sample_pinch()
 elif event is InputEventScreenTouch and held.has(event.index) and not event.pressed:
  settle(goal>=.5)
 elif event.is_action_pressed("ui_cancel"):
  return_extra=1.;coast_zoom=1.
  settle(not outward)
 if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse or event.is_action_pressed("ui_cancel"):
  get_viewport().set_input_as_handled()

func settle(to_map:bool,duration:=0.):
 held.clear()
 wheel_pause=0.
 goal=1. if to_map else 0.
 if app.map_tween:app.map_tween.kill()
 app.map_tween=create_tween()
 var time=duration if duration>0. else .12+.32*absf(goal-progress)
 app.map_tween.set_trans(Tween.TRANS_SINE if duration>0. else Tween.TRANS_QUAD)
 app.map_tween.set_ease(Tween.EASE_IN_OUT if duration>0. else Tween.EASE_OUT)
 app.map_tween.tween_method(blend,progress,goal,time)
 app.map_tween.tween_callback(finish.bind(to_map))

func blend(v):
 progress=v
 var map=app.world_map
 var home=(map.location(0)-Vector2.ONE*.5)*map.span()
 var end=map.size*.5+(home-map_center)*map_zoom
 if coast_zoom<1.:end=held_center+(end-held_center)*coast_zoom
 if not breathed and (v if outward else 1.-v)>.16:
  breathed=true
  app.audio.cue("atlas_drift")
 var focus=anchor.lerp(end,smoothstep(0.,1.,v))
 var ratio=pow(minf(.85,.085*map_zoom/village_view.get_scale().x),v)
 var transform=Transform2D(0.,focus-anchor*ratio).scaled_local(Vector2.ONE*ratio)
 if return_extra>1.:
  var k=lerpf(return_extra,1.,smoothstep(0.,.15,v))
  transform=Transform2D(0.,village_pivot*(1.-k)).scaled_local(Vector2.ONE*k)*transform
 get_viewport().canvas_transform=transform*village_view
 map.zoom=map_zoom*pow(maxf(1.15,village_view.get_scale().x/(.085*map_zoom)),1.-v)
 map.zoom*=lerpf(1.,coast_zoom,smoothstep(.85,1.,v))
 map.center=home-(focus-map.size*.5)/map.zoom
 if coast_zoom<1. and v>.999:
  map.center=map.pinch_origin-(held_center-map.size*.5)/map.zoom
  map.clamp_camera()
 app.world.visible=v<.65
 for timer in farm_clock_tints:
  if is_instance_valid(timer):timer.modulate=farm_clock_tints[timer]*Color(1,1,1,1.-smoothstep(.01,.14,v))
 map.bridge=v
 map.queue_redraw()
 var alpha=1.-smoothstep(0.,.19,v) if outward else smoothstep(.81,1.,v)
 for node in fades:
  if is_instance_valid(node):node.modulate=fades[node]*Color(1,1,1,alpha)
 queue_redraw()

func finish(to_map):
 if not motion:return
 motion=false
 for timer in farm_clock_tints:
  if is_instance_valid(timer):timer.modulate=farm_clock_tints[timer]
 farm_clock_tints.clear()
 wheel_pause=0.
 held.clear()
 var map=app.world_map
 map.zoom=map_zoom
 map.center=map_center
 map.bridge=1.
 for node in fades:
  if is_instance_valid(node):node.modulate=fades[node]
 fades.clear()
 var camera=app.world.player.camera
 camera.enabled=true
 camera.force_update_scroll()
 if to_map and coast_zoom<1.:
  map.zoom=map_zoom*coast_zoom
  map.center=map.pinch_origin-(held_center-map.size*.5)/map.zoom
  map.clamp_camera()
 if not to_map and return_extra>1.:
  app.world.player.zoom_at(village_pivot,return_scale*return_extra,village_view.affine_inverse()*village_pivot)
 if app.world_map_open!=to_map:
  if wheel_armed:last_wheel_time=-2000
  app.switch_map_scene()
  local_visibility(to_map)
  if not to_map:
   joining=0.
   app.update_quest()
 else:
  map.activate(to_map)
  app.world.visible=not to_map
  app.world.process_mode=Node.PROCESS_MODE_DISABLED if to_map else Node.PROCESS_MODE_INHERIT
 app.map_transition_active=false
 if to_map==outward and not app.reduced_ui_motion():
  for child in app.stage.get_children():
   if child is CanvasItem and child!=map and child!=self and child.visible:
    fades[child]=child.modulate
  reveal_chrome(0.)
  enter_fx=create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  enter_fx.tween_method(reveal_chrome,0.,1.,.14)
 pointers.clear()
 captured=false
 pressed=""
 app.world.player.presentation_paused=app.modal or not app.application_active
 map.clear_input()
 app.gestures.clear()
 queue_redraw()

var plots:Array=[]
func collect_village():
 plots.clear()
 roads.clear()
 chief_tex=null
 var keys=["chief"]
 keys.append_array(OwnedBuildingUpgrades.keys(app.model))
 var origin=app.model.building_position("chief")
 for key in keys:
  if key=="chief" and not plots.is_empty():continue
  var sprite=app.world.building_sprite(key)
  if not is_instance_valid(sprite) or not sprite.texture:continue
  var pos=app.model.building_position(key)
  var kind=key.get_slice(":",0)
  var rect=sprite.global_transform*sprite.get_rect()
  if key=="chief":
   chief_tex=sprite.texture
   chief_rect=Rect2(rect.position-pos,rect.size)
   continue
  plots.append([sprite.texture,pos-origin,Rect2(rect.position-pos,rect.size),kind])
 # Keep the resource tree line and road network in registration with the village.
 for root_node in app.world.art_nodes.values():
  if not root_node.visible or root_node.position.distance_to(origin)>1600.:continue
  var tree=root_node.get_child(0)
  if not tree is Sprite2D or not tree.visible:continue
  var r=tree.global_transform*tree.get_rect()
  plots.append([tree.texture,root_node.position-origin,Rect2(r.position-root_node.position,r.size),"prop"])
 for node in app.world.get_children():
  if node is VillageLayout:
   for segment in node.road_segments(node.road_layer).values():
    if segment is Sprite2D and segment.visible:
     roads.append([segment.texture,segment.global_transform,segment.get_rect()])
   break
 plots.sort_custom(func(a,b):return a[1].y<b[1].y)

# Reuse existing vegetation. The settlement silhouette only forms at regional scale.
const BORDER=[
 [-43,0,40,0],[-31,-14,47,1],[30,-12,41,0],[44,1,32,1],
 [-53,6,27,0],[52,7,24,0],[-48,12,22,2],[39,12,23,2],
 [-33,15,24,0],[53,16,17,0],[28,16,14,2],[-18,18,16,2]]
func tree(n,idx,alpha):
 var b=BORDER[idx]
 var tex=[CROWN,CEDAR,GARDEN][b[3]]
 var w=float(b[2])
 var h=w*tex.get_height()/tex.get_width()
 var c=Vector2(b[0],b[1])
 var tint=Color("d0ddb7") if idx<4 else Color("f5efd1")
 tint.a=alpha
 n.draw_texture_rect(tex,Rect2(c-Vector2(w*.5,h*.96),Vector2(w,h)),false,tint)

func village(n,center,z,detail):
 var amount=n.bridge
 if detail<=.001:return
 if not chief_tex:
  if amount>.2:town(n,center,z*detail*smoothstep(.20,.64,amount),true)
  return
 var unit=.085*z
 var local=smoothstep(.145,.44,amount)*(1.-smoothstep(.50,.81,amount))*detail
 var garden=smoothstep(.53,.93,amount)
 var fade=smoothstep(.08,.32,amount)*detail
 if fade<=.001:return
 var k=sqrt(z)*detail
 if local>.001:
  var project=Transform2D(0.,center-app.model.building_position("chief")*unit).scaled_local(Vector2.ONE*unit)
  for road in roads:
   n.draw_set_transform_matrix(project*road[1])
   n.draw_texture_rect(road[0],road[2],false,Color(1,1,1,local))
  n.draw_set_transform(Vector2.ZERO)
  for data in plots:
   var p=center+data[1]*unit
   var rect:Rect2=data[2]
   var size=rect.size*unit
   var a=local*smoothstep(3.,11.,size.x)
   a*=lerpf(1.,smoothstep(23.,59.,data[1].length()*unit),smoothstep(.24,.52,amount))
   if a<.005:continue
   n.draw_texture_rect(data[0],Rect2(p+rect.position*unit,size),false,Color(1,1,1,a))
 if garden>.001:
  n.draw_set_transform(center,0.,Vector2(k,k*.34))
  for j in 6:n.draw_circle(Vector2(0,4),69-j*6,Color(.18,.115,.04,.072*garden),true,-1,true)
  n.draw_set_transform(center,0.,Vector2.ONE*k)
  for idx in 8:tree(n,idx,garden)
  n.draw_set_transform(center+Vector2(0,4)*k,0.,Vector2(k,k*.32))
  for j in 4:n.draw_circle(Vector2.ZERO,40.-4*j,Color(.13,.085,.025,.13*garden),true,-1,true)
  if garden>.1:
   n.draw_set_transform(center,0.,Vector2.ONE*k*.54*smoothstep(.54,.88,amount))
   banner_glyph(n,Vector2(-56,-137),true)
  n.draw_set_transform(Vector2.ZERO)
 var regional_size=lerpf(sqrt(map_zoom),k,smoothstep(.76,1.,amount)) if motion else k
 var goal_size=84.*regional_size/maxf(chief_rect.size.x,1.)
 var sc=lerpf(unit,maxf(unit,goal_size),smoothstep(.12,.43,amount))
 var offset=chief_rect.position*unit
 var dim=chief_rect.size*sc
 offset+=Vector2((unit-sc)*chief_rect.size.x*.5,(unit-sc)*chief_rect.size.y*.84)
 offset=offset.lerp(Vector2(-dim.x*.5,12.*k-dim.y),garden)
 if garden<.999 and amount>.20:
  n.draw_set_transform(center+offset+dim*Vector2(.50,.88),0.,Vector2(dim.x*.005,dim.y*.0015))
  for j in 4:n.draw_circle(Vector2.ZERO,93-j*11,Color(.14,.08,.01,.1*fade*(1.-garden)),true,-1,true)
  n.draw_set_transform(Vector2.ZERO)
 n.draw_texture_rect(chief_tex,Rect2(center+offset,dim),false,Color(1,1,1,fade))
 if garden>.001:
  n.draw_set_transform(center,0.,Vector2.ONE*k)
  for idx in range(8,12):tree(n,idx,garden)
  n.draw_set_transform(Vector2.ZERO)

func town(n,p,z,home,friendly=false):
 var factor=z*(.45 if home else .375)
 n.draw_set_transform(p,0,Vector2.ONE*factor)
 var size=TOWN.get_size()*310./TOWN.get_width()
 n.draw_texture_rect(TOWN,Rect2(-size*Vector2(.5,.62),Vector2(size.x if home else -size.x,size.y)),false)
 banner_glyph(n,Vector2(-85,-159),home or friendly)
 n.draw_set_transform(Vector2.ZERO)

func inspect(i):
 target=i
 ticket=int(orders.record().get("serial",0))
 open_page("confirm" if orders.phase()=="idle" and orders.standby()>=10 else "form")

func pick(at):
 for i in [1,2]:
  var p=app.world_map.pin(i)
  if p.distance_to(at)<=85*app.world_map.zoom or app.world_map.tag_rect(i).has_point(at):
   inspect(i)
   return

func _process(dt):
 if motion:
  if not app.application_active or app.modal:
   if app.map_tween:app.map_tween.kill()
   return_extra=1.;coast_zoom=1.
   finish(not outward)
  elif wheel_pause>0. or not held.is_empty():
   if wheel_pause>0.:
    wheel_pause=maxf(0.,wheel_pause-dt)
    if wheel_pause<=0.:settle(goal>=.5)
   if progress==goal:return
   var value=lerpf(progress,goal,1.-exp(-dt*41.))
   blend(goal if absf(value-goal)<.0004 else value)
  return
 if app.screen!="play" or not app.application_active:return
 if joining>0.:
  joining=maxf(0.,joining-dt)
  if app.world_map_open:app.world_map.queue_redraw()
  queue_redraw()
 step_gap=maxf(0.,step_gap-dt)
 throttle-=dt
 if throttle>0:return
 var now=Time.get_unix_time_from_system()
 var map=app.world_map_open
 var active=orders.phase() in ["out","back","fight"]
 throttle=.033 if map and (active or joining>0. or now-result_at<.68) else .25
 if active or orders.record().has("training"):orders.advance(now)
 field_events(now)
 var ok=(not app.building_menu.visible or training_selected()) and not is_instance_valid(app.craft_menu) and not app.modal and not app.village_entry_active() and not app.tutorial.active() and not app.choosing_plot and app.relocating_key=="" and app.task=="" and not app.build_side.visible
 if not ok and page!="":open_page("")
 var key=[ok,map,app.building_menu.visible,app.w,app.h,app.safe,orders.phase(),orders.standby(),app.model.state.get("river_neighbor",0),app.model.state.get("grain",0),app.model.state.get("wood",0),app.model.state.get("stone",0),enabled()]
 if key!=dirty_key:
  dirty_key=key
  shown=ok
  layout()
  queue_redraw()
 if ok and not app.map_transition_active:app.map_toggle.visible=not map and not enabled()
 if (active and map) or (page=="train" and orders.record().has("training")):queue_redraw()

func _input(e):
 if motion:
  bridge_input(e)
  return
 if app.screen!="play" or app.modal or not app.application_active:
  pointers.clear()
  pressed=""
  captured=false
  return
 var mouse=e is InputEventMouseButton
 var touch=e is InputEventScreenTouch
 if not (touch or mouse or e is InputEventScreenDrag or e is InputEventMouseMotion):return
 if app.map_transition_active:
  get_viewport().set_input_as_handled()
  return
 if app.world_map_open and app.world_map.overview and app.world_map.overview.visible:return
 if not shown or app.build_side.visible or is_instance_valid(app.craft_menu) or (app.building_menu.visible and not training_selected()):
  pointers.clear()
  pressed=""
  captured=false
  return
 if mouse and e.button_index!=MOUSE_BUTTON_LEFT:
  if blocking():get_viewport().set_input_as_handled()
  return
 var p=to_local(e.position)
 var consume=blocking() and not selecting()
 if touch or mouse:
  var id=e.index if touch else -1
  if e.pressed:
   pointers[id]=true
   if pointers.size()>1:
    pressed=""
    drag=true
    queue_redraw()
   else:
    drag=false
    for k in buttons:
     if buttons[k].has_point(p):
      pressed=k
      captured=true
      queue_redraw()
      break
  else:
   var fire=pressed if pointers.has(id) and not drag and buttons.get(pressed,Rect2()).has_point(p) else ""
   pointers.erase(id)
   consume=consume or captured
   if pointers.is_empty():
    pressed=""
    captured=false
    queue_redraw()
    if fire!="":act(fire)
 elif pressed!="" and not buttons.get(pressed,Rect2()).has_point(p):
  pressed=""
  drag=true
  queue_redraw()
 if captured or consume:get_viewport().set_input_as_handled()

func act(k):
 var map=app.world_map
 var now=Time.get_unix_time_from_system()
 match k:
  "atlas_far":
   open_page("")
   map.show_country()
  "fill":training_count=clampi(March.SIZE-orders.standby(),1,int(orders.rules.batch[mini(4,orders.level())-1]))
  "region":map.fly_to("")
  "leave_visit":map.settle_visit(false)
  "fold","fold_cancel":open_page("")
  "zoom_out","zoom_home_button":app.toggle_world_map()
  "home_build":
   open_page("")
   app.toggle_world_map()
  "train_button":
   if app.building_menu.visible:app.building_menu.close()
   training_count=1
   open_page("train")
  "more":training_count=mini(training_count+1,int(orders.rules.batch[mini(4,orders.level())-1]))
  "less":training_count=maxi(1,training_count-1)
  "free","paid":
   if not orders.recruit(now,10 if k=="free" else training_count,k=="paid"):app.toast("양성 조건과 곡식을 확인해 주세요.")
   else:
    app.audio.cue("field_draft")
    open_page("form" if app.world_map_open and k=="free" else ("train" if k=="paid" else ""))
  "form":open_page("form")
  "pick":open_page("pick")
  "send":
   if orders.send(now,target,map.location(0),map.location(target),ticket):open_page("")
   else:app.toast("출정에 필요한 병력과 보유 자원을 확인해 주세요.")
  "begin":
   if orders.begin(now):
    map.zoom=1.39
    map.center=(map.location(int(orders.record().target))-Vector2.ONE*.5)*map.span()+Vector2(0,48.*scale.x/map.zoom)
    map.clamp_camera()
    map.queue_redraw()
    open_page("")
  "skip":orders.skip(now)
  "return":
   if orders.recall(now):map.regional_flight()
  "retry":
   if orders.acknowledge():app.world_map.queue_redraw()
  "join":
   if orders.phase()!="complete" or app.world_map.known():return
   open_page("")
   app.story_prompt("neighbor","이웃 마을","이웃과 합류해 강나루까지 길을 열까요?",[
    {"text":"취소","action":app.close_modal},{"text":"합류","action":map.join_neighbor.bind(int(orders.record().target)),"primary":true}],false,true,false,Vector2(510,270))
 queue_redraw()

func _draw():
 buttons.clear()
 if app.map_transition_active:
  return
 if not shown or app.modal or app.screen!="play":return
 var foot=to_local(Vector2(app.w,app.h)-app.safe).y-92
 var map=app.world_map_open
 var now=Time.get_unix_time_from_system()
 var d=orders.record()
 var state=orders.phase()
 var rect=Rect2(to_local(Vector2.ZERO),Vector2(app.w,app.h)/scale)
 if map and state=="fight" and now<d.start:
  var dim=ART.get_size()
  dim*=maxf(rect.size.x/dim.x,rect.size.y/dim.y)*(1.+.04*smoothstep(0,1.7,d.start-now))
  draw_texture_rect(ART,Rect2(rect.get_center()-dim*.5,dim),false)
  button("skip","건너뛰기",1060,630,181,54,false)
  return
 if map and app.world_map.overview and app.world_map.overview.visible:return
 if map and app.world_map.between_maps():return
 if map and app.world_map.route_active() and state not in ["back","out"]:return
 if map and app.world_map.zoom<.76 and state!="fight":
  var visit=app.world_map.visiting
  if visit!="":
   if app.world_map.visit_depth>.87:
    explore_region(app.world_map)
   return
  if state in ["out","back"]:march_clock(d,now)
  button("region","지역 지도",1060,foot,190,59,false)
  return
 if map and state in ["out","back","ready","won","fight"]:party(d,now)
 if page in ["train","confirm","form","landmark"]:
  draw_rect(rect,Color(0,.04,.08,.34))
  if page=="landmark":landmark_sheet()
  elif page=="train":drill(d,now)
  elif page=="confirm":confirmation()
  else:
   sheet(ALLY.title+" 부대","첫 출정   /   부대 편성",150)
   var ready=mini(March.SIZE,orders.standby())
   medallion(996,324,ALLY.art,57,false)
   medallion(1156,324,SPEAR,57,false)
   tx("대장  "+ALLY.title,996,388,19,PAPER,1,1)
   tx("보병  %d / %d"%[ready,March.SIZE],1156,388,19,PAPER,1,1)
   for i in March.SIZE:
    box(932+i*29,410,25,7,JADE if i<ready else Color("35495a"),Color.TRANSPARENT,2)
   if state!="idle":row(493,"출정 현황","부대 활동 중",GOLD)
   elif ready>=March.SIZE:
    tx("출정 준비 완료" if orders.standby()==March.SIZE else "출정 후 대기 병력 %d명"%(orders.standby()-March.SIZE),1076,460,19,JADE,1,1)
    button("pick","목적지 선택",929,496,295)
   else:
    tx("보병 %d명이 더 필요합니다"%(March.SIZE-ready),1076,460,18,GOLD,1,1)
    button("train_button","훈련소",929,496,295)
  return
 if selecting():
  info("수비 병력을 보고 붉은 깃발을 고르세요")
  button("fold","취소",1080,foot,159,56,false)
  return
 if map:
  if state=="fight":return
  button("zoom_home_button","본마을",1060,foot,190,59,false)
  if app.world_map.known():
   button("atlas_far","한반도 전도",90,foot,208,59,false)
   if joining>0.:info("이웃 합류   ·   강나루 길 개방")
   return
  if not enabled():return
  match state:
   "idle":
    var free=not d.get("free_used",false)
    var enough=orders.standby()>=March.SIZE
    if free and app.world_map.zoom<=1.05:
     info("훈련소에서 첫 보병 10명을 받으세요" if orders.level()>0 else "본마을에 훈련소를 먼저 지으세요")
    button("train_button","훈련소",127,foot,186,59,not enough and orders.level()>0)
    button("form","부대 편성",516,foot,248,59,enough)
   "ready":button("begin","교전 시작",510,foot,260,59)
   "won":button("return","귀환  ·  %d명 생존"%d.left,490,foot,300,59)
   "failed":
    info("패배   ·   보병을 다시 양성하세요" if orders.standby()<March.SIZE else "패배   ·   대기 병력으로 다시 도전할 수 있습니다")
    button("retry","귀환 확인",490,foot,300,59)
   "complete":
    info("귀환 완료  ·  %d명 생존  ·  %d명 전사"%[d.left,d.size-d.left])
    button("join","이웃 합류 논의",490,foot,300,59)
 elif enabled():
  button("train_button","훈련소",156,480,182,54)
  if not app.building_menu.visible:button("zoom_out","월드맵",946,480,181,54,false)

func info(s):
 var y=to_local(app.safe).y+89
 var wide=maxf(350.,bold.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+62.)
 var x=(1280.-wide)*.5
 bevel(x,y,wide,46,10,Color("203646fa"),Color("0a1928fb"),Color("c2a06c"),1.2)
 for edge in [x+15,x+wide-15]:jewel(edge,y+23,3.,GOLD)
 tx(s,640,y+30,19,PAPER,1,1)

func drill(d,now):
 var level=orders.level()
 var need=maxi(0,March.SIZE-orders.standby())
 sheet("보병 양성","훈련소   Lv.%d"%level if level>0 else "훈련소",105,606)
 img(HALL,1076,279,120)
 row(363,"대기 병력","%d명"%orders.standby(),JADE)
 if level<1:
  tx("훈련소를 먼저 지으세요",1076,451,18,GOLD,1,1)
  if app.world_map_open:button("home_build","본마을로 돌아가기",929,505,295)
  return
 var seconds=int(orders.rules.train_seconds[mini(4,level)-1])
 if d.has("training"):
  var rest=maxf(0.,d.training.end-now)
  var ratio=clampf(1.-rest/(seconds*d.training.n),0.,1.)
  row(419,"보병 %d명 양성 중"%d.training.n,"%d초 남음"%ceili(rest),GOLD)
  box(932,447,288,10,Color("334b5a"))
  if ratio>.01:box(932,447,288*ratio,10,JADE,Color.TRANSPARENT,3)
  if app.world_map_open and orders.phase()=="idle":button("form","부대 편성 보기",929,505,295,56,need==0)
 elif not d.get("free_used",false):
  tx("첫 보병 10명은 바로 합류합니다",1076,432,18,PAPER,1,1)
  button("free","보병 10명 무료 양성",927,505,298)
 else:
  var cap=int(orders.rules.batch[mini(4,level)-1])
  var cost=training_count*orders.rules.grain_per_unit
  var stock=int(app.model.state.get("grain",0))-cost
  var shortfall=need>0 and orders.phase()=="idle"
  button("less","−",930,396,57,49,false)
  button("more","+",1165,396,57,49,false)
  tx("%d명  ·  %d초"%[training_count,training_count*seconds],1076,428,19,PAPER,1,1)
  tx("양성 후 곡식 %d   ·   출정 필요 %d"%[stock,orders.rules.cost.grain] if stock>=0 else "곡식 %d 부족"%(-stock),1076,485,17,RED if stock<orders.rules.cost.grain else JADE,1,1)
  if shortfall and need<=cap and training_count!=need:
   button("fill","부족분 %d명"%need,929,515,125,56,false,16)
  if stock>=0:
   var short_button=buttons.has("fill")
   button("paid","곡식 %d  ·  양성"%cost,1070 if short_button else 929,515,155 if short_button else 295,56,true,17 if short_button else 21)
  elif not buttons.has("fill"):tx("양성 인원을 줄이거나 곡식을 모으세요",1076,546,16,DIM,1,1)

func landmark_sheet():
 var ferry=landmark==3
 var allied=landmark==int(app.model.state.get("river_neighbor",0))
 sheet("강나루" if ferry else NAMES[landmark],"지역 기록",134,596)
 img(ATLAS if ferry else TOWN,1076,317,118)
 row(414,"상태","길 개방" if ferry else ("합류 완료" if allied else "이웃 마을"),JADE if allied or ferry else GOLD)
 tx(NAMES[int(app.model.state.river_neighbor)]+"에서 이어진 길" if ferry else ("강나루까지 길이 열렸습니다" if allied else "합류하지 않은 마을입니다"),1076,461,17,PAPER,1,1)
 button("atlas_far","한반도 전도",929,502,295,56,false)

func explore_region(map):
 var data=RegionCatalog.REGIONS[map.visiting]
 var coast=map.visiting=="dongsam"
 var food="조개" if coast else ("도토리" if map.visiting=="amsa" else "고기")
 var foot=to_local(Vector2(app.w,app.h)-app.safe).y-92
 var x=345.
 bevel(x,foot-39,590,101,14,Color("21394afc"),Color("091a28fa"),GOLD,1.4)
 jewel(x+27,foot+11,4.,GOLD)
 tx(data.name,x+52,foot+5,27,PAPER)
 tx(data.era+"   ·   둘러보기",x+52,foot+37,17,GOLD)
 line(x+258,foot-20,x+258,foot+43,LINE)
 tx(data.intro,x+286,foot+4,21,PAPER)
 tx("대표 먹거리   "+food,x+286,foot+36,18,JADE)
 button("leave_visit","전도로",1060,foot,190,59,false)


func confirmation():
 var map=app.world_map
 var q=orders.quote(map.location(0),map.location(target))
 sheet(NAMES[target],"출정 확인",98,650)
 row(246,"대장  "+ALLY.title,"보병 10명")
 row(281,enemy_leader(target).title+"  ·  수비병","%d명"%int(orders.rules.defenders[target-1]),RED)
 row(316,"행군 · 귀환","%s  /  %s"%[clock_label(q.out),clock_label(q.back)],BLUE)
 line(930,338,1220,338)
 row(372,"출정 비용","출발 후 잔량",GOLD)
 var enough=true
 for i in 3:
  var k=March.RESOURCES[i]
  var after=int(app.model.state[k])-q.cost[k]
  var y=410+i*46
  img(ICON[i],947,y-8,35)
  tx(["곡식","목재","석재"][i]+"   −%d"%q.cost[k],976,y,20)
  tx(str(int(after)) if after>=0 else "%d 부족"%(-after),1218,y,20,JADE if after>=0 else RED,1,2)
  if after<0:enough=false
 if enough and orders.rules.approved:button("send","출정",1060,554,164)
 else:tx("자원 부족" if not enough else "출정 준비 중",1142,591,19,RED,1,1)
 button("fold_cancel","취소",929,554,115,56,false)

const ARMY=preload("res://scripts/atlas212/formation.res")
const AZURE=Color("77dffd")
const SCARLET=Color("ff9374")
var last_beat:=""
var step_gap:=0.
var last_phase:=""
var result_at:=-20.
var joining:=0.
var last_region:=""
var landmark:=0

func field_events(now):
 var state=orders.phase()
 var d=orders.record()
 var visible_map=app.world_map_open and not app.modal and not app.map_transition_active and app.world_map.zoom>=.76
 var beat=""
 var sound=""
 if state=="fight" and now>=d.start:
  var turn=floori((now-d.start)/d.tick)
  beat=str("strike",d.serial,"/",turn)
  if turn==0:sound="call"
  elif fposmod(now-d.start,d.tick)<.25:sound="break" if turn%4==0 else "clash"
 elif state in ["out","back"]:
  var step=floori((now-d.depart)/1.1)
  beat=str(state,d.serial,"/",step)
  if (step<2 or step%6==0) and d.left>0:sound="boots"
 if state!=last_phase:
  if last_phase=="fight" and state in ["back","won"]:
   if visible_map:
    app.world_map.queue_redraw()
    if state=="back":app.world_map.regional_flight()
   result_at=now
   if visible_map:app.audio.cue("field_break")
   sound=""
  if state=="complete" and last_phase=="back":sound="draft"
  if state=="ready" and last_phase=="out":sound="draft"
  if visible_map:app.world_map.queue_redraw()
  last_phase=state
 if beat!=last_beat or state in ["complete","ready"]:
  if visible_map and sound!="" and (sound!="boots" or step_gap<=0.):
   if sound=="boots":step_gap=.94
   app.audio.cue("field_"+sound)
  last_beat=beat
 if app.world_map_open and app.world_map.visiting!=last_region:
  last_region=app.world_map.visiting
  if last_region!="" and not app.modal:app.audio.cue("field_draft")

 if visible_map and now-result_at<.68:queue_redraw()

func foot(pos,w,color):
 draw_set_transform(pos,0.,Vector2(1.,.39))
 draw_circle(Vector2.ZERO,w,Color("24180780"))
 draw_arc(Vector2.ZERO,w,-.45,PI+.45,14,color,2.5,true)
 draw_set_transform(Vector2.ZERO)

func guard(pos,frame,dir,k,own):
 foot(pos,19*k,AZURE if own else SCARLET)
 draw_set_transform(pos,0.,Vector2(-dir*k,k))
 var src=Rect2(frame%8*144,floori(frame/8.)*120,144,120)
 draw_texture_rect_region(ARMY,Rect2(-108,-105,144,120),src,Color("d3f5ff") if own else Color("ffccaa"))
 draw_set_transform(Vector2.ZERO)

# Art and labels only. Combat stats still come from the expedition snapshot.
const ALLY={"title":"한결","art":HAN}
const DEFENDER={"title":"창병","art":SPEAR}
var portraits={}
func enemy_leader(idx):
 var key=orders.rules.get("enemy_leaders",{}).get(str(int(idx)),"Spearman")
 if key not in ["Captain","Chief"]:return DEFENDER
 if not portraits.has(key):
  var path="res://assets/ui/chapters541/"+key+".png"
  if not ResourceLoader.exists(path):return DEFENDER
  portraits[key]={"title":March.Catalog.Expansion.NAMES[key],"art":load(path)}
 return portraits[key]

static func clock_label(seconds):
 var n=maxi(0,ceili(seconds))
 return "%02d:%02d"%[floori(n/60.),n%60]

func march_clock(d,now):
 var y=to_local(Vector2(app.w,app.h)-app.safe).y-100
 var away=d.phase=="out"
 var loss=not away and not d.victory
 var label=NAMES[int(d.target)]+" 행군" if away else ("대장 철수" if loss else "본마을 귀환")
 var tone=GOLD if away else JADE
 var q=clampf((now-d.depart)/(d.arrive-d.depart),0.,1.)
 bevel(428,y,424,67,13,Color("213d4cfa"),Color("091625fa"),Color("cea769"),1.3)
 jewel(448,y+26,4,tone)
 tx(label,464,y+33,20,PAPER)
 tx(ALLY.title if loss else "보병 %d명"%d.left,700,y+33,17,DIM,1,2)
 line(715,y+14,715,y+39,Color("96744f"))
 tx(clock_label(minf(d.arrive-d.depart,d.arrive-now)),829,y+35,27,tone,1,2)
 line(450,y+51,830,y+51,Color("020e15"),7)
 line(450,y+51,830,y+51,Color("44555a"),3)
 if q>0.:line(450,y+51,450+380*q,y+51,tone,3.5)
 jewel(450+380*q,y+51,4.3,PAPER)

# The map marker, vanguard and its scale stay the same at contact.
func company(p,leader,own,dir,n,cap,now,moving):
 var tint=AZURE if own else SCARLET
 var moving_fx=moving and not app.reduced_ui_motion()
 var amount=clampi(ceili(3.*n/cap),0,3)
 var c=p-Vector2(0,78)
 draw_set_transform(p,0.,Vector2(1.,.32))
 draw_circle(Vector2.ZERO,29,Color("17202a68"),true,-1,true)
 draw_arc(Vector2.ZERO,26,0,TAU,42,tint,3,true)
 draw_set_transform(Vector2.ZERO)
 for i in amount:
  var tail=p+Vector2(-dir*[24,40,29][i],[-4,2,9][i])
  var frame=floori(fposmod(now*9.+4*i,12.)) if moving_fx else 38
  guard(tail,frame,dir,.235,own)
 draw_colored_polygon([p+Vector2(-12,-39),p+Vector2(0,-3),p+Vector2(12,-39)],Color("472a16"))
 draw_colored_polygon([p+Vector2(-9,-38),p+Vector2(0,-10),p+Vector2(9,-38)],tint)
 draw_circle(c+Vector2(0,4),49,Color("1b130ea0"),true,-1,true)
 draw_circle(c,48,Color("251b15"),true,-1,true)
 draw_circle(c,46,GOLD,true,-1,true)
 draw_circle(c,44,Color("102331") if own else Color("391d1e"),true,-1,true)
 draw_arc(c,42.7,0,TAU,72,tint,2.1,true)
 draw_arc(c,46.,-2.58,-.56,32,Color("fff0bb"),1.7,true)
 draw_set_transform(c,0.,Vector2(dir if own else -dir,1.))
 img(leader.art,0,0,79)
 draw_set_transform(Vector2.ZERO)
 for j in [-1,1]:jewel(c.x+j*45,c.y,3,GOLD)

func strike(c,u,heavy):
 if u>=1. or u<0.:return
 if app.reduced_ui_motion():
  draw_circle(c,8.,Color(1.,.89,.57,.55*(1.-u)),true,-1,true)
  return
 for j in [-1,1]:
  var v=Vector2(.64*j,-.77)*(70 if heavy else 52)
  var a=c-v*(1.-u)
  var b=c+v*(.55+.45*u)
  var glow=AZURE if j==1 else SCARLET
  var side=v.orthogonal().normalized()*(1.-u)
  for width in [9.,4.,1.8]:
   var shade=PAPER if width<2. else glow
   shade.a=(1.-u)*(.21 if width>5 else .9)
   draw_colored_polygon([a,c+side*width,b,c-side*width],shade)
 impact(c,u,heavy)

func impact(pos,u,big):
 if u>=1. or u<0. or app.reduced_ui_motion():return
 var a=1.-u
 var radius=(58. if big else 38.)*sqrt(u)
 draw_circle(pos,15.*a,Color(1.,.91,.56,.72*a))
 draw_circle(pos,26.*a,Color(1.,.71,.21,.23*a))
 for j in 12:
  var dir=Vector2.from_angle(j*2.4)
  var to=pos+dir*radius*(1.+.27*sin(j*32.))+Vector2(0,25*u*u)
  draw_line(to-dir*13*a,to,Color(1.,.84,.44,a),2.3*a+.15,true)
 for side in [-1,1]:
  draw_circle(pos+Vector2(side*(19+u*46),36-u*14),6.+12*u,Color(.98,.77,.48,.42*a))

func battle_strip(d,side,state,dir):
 var x=397.
 var y=to_local(app.safe).y+89
 bevel(x,y,486,68,12,Color("1b3547fa"),Color("0b1726f9"),GOLD)
 var enemy=enemy_leader(d.target)
 var normal=dir>0
 medallion(x+19,y+34,ALLY.art if normal else enemy.art,53,false)
 medallion(x+467,y+34,enemy.art if normal else ALLY.art,53,false)
 var a=ALLY.title+"   %d"%side.left
 var b=enemy.title+"   %d"%side.right
 tx(a if normal else b,x+64,y+30,20,AZURE if normal else SCARLET)
 tx(b if normal else a,x+422,y+30,20,SCARLET if normal else AZURE,1,2)
 tx("승리" if state=="won" else ("교전 대기" if state=="ready" else "교전 중"),640,y+41,21,GOLD,1,1)
 for j in 2:
  var ally=(j==0)==normal
  var num=side.left if ally else side.right
  var cap=mini(20,int(d.size if ally else d.enemy))
  var w=108./cap
  for i in cap:
   box(x+64+i*w if j==0 else x+422-(i+1)*w,y+44,w-2.,7,(AZURE if ally else SCARLET) if i<num else Color("43505a"),Color.TRANSPARENT,1)

func party(d,now):
 var map=app.world_map
 var state=d.phase
 var f=clampf((now-d.depart)/(d.arrive-d.depart),0.,1.)
 var start=to_local(map.size*.5+((Vector2(d.home[0],d.home[1])-Vector2.ONE*.5)*map.span()-map.center)*map.zoom)
 var goal=to_local(map.size*.5+((Vector2(d.goal[0],d.goal[1])-Vector2.ONE*.5)*map.span()-map.center)*map.zoom)
 if state in ["out","back"]:
  var away=state=="out"
  var origin=start if away else goal
  var dest=goal if away else start
  var p=origin.lerp(dest,f)
  draw_dashed_line(origin,dest,Color("331b1280"),5.,10.)
  draw_dashed_line(origin,dest,Color("ffebb5df"),2.2,10.)
  if f>.01:draw_line(origin,p,Color("ffde80"),2.2,true)
  company(p+Vector2(0,9),ALLY,true,1 if dest.x>=origin.x else -1,d.left,d.size,now,true)
  march_clock(d,now)
  return
 var battle=state=="fight"
 var outcome=March.fight(d,now) if battle else d
 var t=maxf(0.,(now-d.start)/d.tick) if battle else 0.
 var center=goal+Vector2(0,163 if map.zoom<1.2 else 192)
 if goal.y<to_local(Vector2(app.w,app.h)-app.safe).y-65:center.y=minf(center.y,to_local(Vector2(app.w,app.h)-app.safe).y-127)
 var phase=fposmod(t,1.)
 var heavy=int(t)%4==0
 var dir=1 if goal.x>=start.x else -1
 var gap=82.
 if battle and not app.reduced_ui_motion():
  gap-=10.*(1.-smoothstep(0.,.16,phase) if t>=1. and phase<.16 else smoothstep(.78,1.,phase))
 company(center-Vector2(dir*gap,0),ALLY,true,dir,outcome.left,d.size,now,false)
 if outcome.right>0:company(center+Vector2(dir*gap,0),enemy_leader(d.target),false,-dir,outcome.right,d.enemy,now,false)
 if battle and t>=1:strike(center-Vector2(0,78),phase*2.65,heavy)
 if state=="won":strike(center-Vector2(0,78),(now-result_at)*2.3,true)
 battle_strip(d,outcome,state,dir)
