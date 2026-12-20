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
 if is_instance_valid(app.world_map):app.world_map.clear_input()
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

func town(n,p,z,home):
 var factor=z*(.45 if home else .375)
 n.draw_set_transform(p,0,Vector2.ONE*factor)
 var size=TOWN.get_size()*310./TOWN.get_width()
 n.draw_texture_rect(TOWN,Rect2(-size*Vector2(.5,.62),Vector2(size.x if home else -size.x,size.y)),false)
 banner_glyph(n,Vector2(-85,-159),home)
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
 throttle-=dt
 if throttle>0:return
 var now=Time.get_unix_time_from_system()
 var map=app.world_map_open
 var active=orders.phase() in ["out","back","fight"]
 throttle=.033 if active and map else .25
 if active or orders.record().has("training"):orders.advance(now)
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
  "region":map.fly_to("")
  "leave_visit":map.settle_visit(false)
  "fold","fold_cancel":open_page("")
  "zoom_out","zoom_home_button":app.toggle_world_map()
  "train_button":
   if app.building_menu.visible:app.building_menu.close()
   training_count=1
   open_page("train")
  "more":training_count=mini(training_count+1,int(orders.rules.batch[mini(4,orders.level())-1]))
  "less":training_count=maxi(1,training_count-1)
  "free","paid":
   if not orders.recruit(now,10 if k=="free" else training_count,k=="paid"):app.toast("양성 조건과 곡식을 확인해 주세요.")
   else:open_page("form" if app.world_map_open and k=="free" else "")
  "form":open_page("form")
  "pick":open_page("pick")
  "send":
   if orders.send(now,target,map.location(0),map.location(target),ticket):open_page("")
   else:app.toast("출정에 필요한 병력과 보유 자원을 확인해 주세요.")
  "begin":
   if orders.begin(now):
    map.zoom=1.
    map.center=(map.location(int(orders.record().target))-Vector2.ONE*.5)*map.span()
    map.clamp_camera()
    map.queue_redraw()
    open_page("")
  "skip":orders.skip(now)
  "return":orders.recall(now)
  "retry":orders.acknowledge()
  "join":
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
 if map and app.world_map.zoom<.76 and state!="fight":
  var visit=app.world_map.visiting
  if visit!="":
   if app.world_map.visit_depth>.87:
    var data=RegionCatalog.REGIONS[visit]
    chrome_strip(378,foot,524)
    tx(data.name+"  ·  "+data.era+"   |   "+data.intro,640,foot+37,22,GOLD,1,1)
    button("leave_visit","전도로",1060,foot,190,59,false)
   return
  button("region","지역 지도",1060,foot,190,59,false)
  return
 if map and state in ["out","back","ready","won","fight"]:party(d,now)
 if page in ["train","confirm","form"]:
  draw_rect(rect,Color(0,.04,.08,.34))
  if page=="train":drill(d,now)
  elif page=="confirm":confirmation()
  else:
   sheet("한결 부대","첫 출정",150)
   img(HAN,985,336,104)
   img(SPEAR,1140,336,104)
   row(429,"대장  한결","보병 %d / 10"%mini(10,orders.standby()))
   if state!="idle":row(507,"출정 현황","부대 활동 중",GOLD)
   elif orders.standby()>=10:button("pick","목적지 선택",929,496,295)
   else:button("train_button","훈련소",929,496,295)
  return
 if selecting():
  info("출정할 붉은 깃발 마을을 선택하세요")
  button("fold","취소",1080,foot,159,56,false)
  return
 if map:
  if state=="fight":return
  button("zoom_home_button","본마을",1060,foot,190,59,false)
  if not enabled() or app.world_map.known():return
  match state:
   "idle":
    button("train_button","훈련소",127,foot,186,59)
    button("form","부대 편성",516,foot,248,59)
   "ready":button("begin","교전 시작",510,foot,260,59)
   "won":button("return","귀환  ·  %d명 생존"%d.left,490,foot,300,59)
   "failed":button("retry","패배  ·  귀환 확인",490,foot,300,59)
   "complete":button("join","이웃 합류 논의",490,foot,300,59)
 elif enabled():
  button("train_button","훈련소",156,480,182,54)
  if not app.building_menu.visible:button("zoom_out","월드맵",946,480,181,54,false)

func info(s):
 box(432,108,416,49,INK,LINE)
 tx(s,640,140,19,PAPER,1,1)

func drill(d,now):
 sheet("보병 양성","훈련소",133)
 img(HALL,1070,311,118)
 row(399,"대기 병력","%d명"%orders.standby(),JADE)
 if orders.level()<1:tx("마을에 훈련소를 먼저 건설하세요.",930,485,18,GOLD)
 elif d.has("training"):row(475,"%d명 양성 중"%d.training.n,"%d초"%ceili(d.training.end-now))
 elif not d.get("free_used",false):button("free","첫 보병 10명 무료 양성",927,480,298)
 elif orders.rules.approved:
  var stock=int(app.model.state.get("grain",0))-training_count*orders.rules.grain_per_unit
  tx("양성 후 곡식 %d   ·   출정 필요 %d"%[stock,orders.rules.cost.grain],1076,487,16,RED if stock<orders.rules.cost.grain else JADE,1,1)
  button("less","−",930,420,57,48,false)
  button("more","+",1165,420,57,48,false)
  tx("%d명  ·  %d초"%[training_count,training_count*orders.rules.train_seconds[mini(4,orders.level())-1]],1076,452,19,PAPER,1,1)
  button("paid","곡식 %d  ·  양성"%[training_count*orders.rules.grain_per_unit],930,500,292)
 else:row(480,"첫 양성","완료",GOLD)

func confirmation():
 var map=app.world_map
 var q=orders.quote(map.location(0),map.location(target))
 sheet(NAMES[target],"출정 확인",98,650)
 row(246,"대장  한결","보병 10명")
 row(284,"행군 · 귀환","%d초 · %d초"%[q.out,q.back],BLUE)
 line(930,309,1220,309)
 row(345,"출정 비용","출발 후 잔량",GOLD)
 var enough=true
 for i in 3:
  var k=March.RESOURCES[i]
  var after=int(app.model.state[k])-q.cost[k]
  var y=389+i*48
  img(ICON[i],947,y-8,35)
  tx(["곡식","목재","석재"][i]+"   −%d"%q.cost[k],976,y,20)
  tx(str(int(after)),1218,y,20,JADE if after>=0 else RED,1,2)
  if after<0:enough=false
 if enough and orders.rules.approved:button("send","출정",1060,554,164)
 else:tx("자원 부족" if not enough else "출정 준비 중",1076,591,19,RED)
 button("fold_cancel","취소",929,554,115,56,false)

func party(d,now):
 var map=app.world_map
 var state=d.phase
 var f=clampf((now-d.depart)/(d.arrive-d.depart),0.,1.)
 var start=to_local(map.size*.5+((Vector2(d.home[0],d.home[1])-Vector2.ONE*.5)*map.span()-map.center)*map.zoom)
 var goal=to_local(map.size*.5+((Vector2(d.goal[0],d.goal[1])-Vector2.ONE*.5)*map.span()-map.center)*map.zoom)
 var p=start.lerp(goal,1.-f if state=="back" else f)
 var direction=start.direction_to(goal)
 if state in ["out","back"]:
  draw_dashed_line(start,goal,Color("fadc8ebf"),3.,10.)
  var sign_dir=1 if state=="out" else -1
  for j in 6:
   var a=fposmod(now*1.7+j*.17,1.)
   draw_circle(p-direction*sign_dir*a*52.+Vector2(0,sin(j*4.)*8),4+a*7,Color(.94,.77,.5,.55*(1-a)))
  info("%s  ·  %d명  ·  %d초"%["행군 중" if state=="out" else "귀환 중",d.left,ceili(d.arrive-now)])
  img(HAN,p.x,p.y-27,62)
  return
 var battle=state=="fight"
 var outcome=March.fight(d,now) if battle else d
 var pulse=sin((now-d.start)/d.tick*PI) if battle else 0.
 info("%s   ·   아군 %d명   /   상대 %d명"%[{"fight":"교전 중","won":"승리","ready":"교전 대기"}[state],outcome.left,outcome.right])
 for team in [-1,1]:
  var count=outcome.left if team==-1 else outcome.right
  if count<=0:continue
  var loc=goal+Vector2(team*(78.-pulse*34.),-38)
  draw_circle(loc,35,Color("114d7b") if team==-1 else Color("913b20"))
  img(HAN if team==-1 else SPEAR,loc.x,loc.y,63)
  for j in mini(count,3):
   img(SPEAR,loc.x+team*(j+1)*22,loc.y+23+sin(j*5.)*13,37)

 if battle:
  var t=fposmod((now-d.start)/d.tick,1.)
  var hit=goal+Vector2(0,-39)
  for j in 8:
   var u=Vector2.from_angle(j*PI*.25+outcome.turn)
   draw_line(hit+u*32.*t,hit+u*(17.+26.*t),Color(1,.84,.45,1.-t),3.*(1.-t)+.2,true)
