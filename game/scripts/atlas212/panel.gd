extends "res://scripts/atlas212/theme.gd"
const March=preload("res://scripts/atlas212/expedition.gd")
const TOWN=preload("res://scripts/atlas212/settlement.png")
const ART=preload("res://scripts/atlas212/map.png")
const NAMES=["본마을","강 건너 마을","산들 마을","강나루"]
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
var follow_squad:=false
var forecast:Dictionary={}
var arrival_pending:=""
var previous_turn:=-1
var hit_at:=-20.
var losses:=[0,0]
var heavy_hit:=false

func _ready():
 orders=March.new(app.model)
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 orders.skip(Time.get_unix_time_from_system())
 z_index=55
 init_leaders()
 layout()

func layout():
 var space=Vector2(app.w,app.h)-2.*app.safe
 scale=Vector2.ONE*minf(space.x/1280.,space.y/720.)
 position=(Vector2(app.w,app.h)-Vector2(1280,720)*scale)*.5

var trial_badge:Label
var prior_receipts:Dictionary={}

func set_testing(active:bool):
 if active==orders.testing() or not March.review_build():return
 orders.set_testing(active)
 if orders.testing()!=active:return
 if active:
  prior_receipts=pact_receipts
  pact_receipts={}
  trial_badge=app.label(self,"출정 테스트",20)
  trial_badge.position=Vector2(560,98)
  trial_badge.add_theme_color_override("font_color",GOLD)
  trial_badge.add_theme_color_override("font_outline_color",Color.BLACK)
  trial_badge.add_theme_constant_override("outline_size",5)
  trial_badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
 else:
  pact_receipts=prior_receipts
  if is_instance_valid(trial_badge):trial_badge.queue_free()
 page=""
 target=0
 ticket=0
 joining=0.
 pending_six=false
 supply_amount=0
 supply_site=0
 arrival_pending=""
 follow_squad=false
 road_focus=false
 route_target=false
 squad_sheet=false
 chapter_trip=false
 forecast={}
 buttons.clear()
 pointers.clear()
 dirty_key=[]
 queue_redraw()
 if is_instance_valid(app.world_map):app.world_map.queue_redraw()

func enabled():
 return orders.rules.approved and orders.unlocked()

func training_selected():
 return app.building_menu.visible and app.model.lookup_building(app.building_menu.selected_key).get("kind","")=="training"

func selecting():
 return page=="pick"

var arena175
var returning176=false
func use_route176():
 return app.world_map_open and app.model.state.region in ["amsa","jeongok","dongsam"] and enabled() and (orders.phase()=="idle" or orders.integrated()) and (orders.testing() or app.model.era_phase()=="done")

func show176():
 var order=preload("res://scripts/atlas212/campaign176.gd").new(app.model)
 if not order.can_enter() or arena175:return
 open_page("")
 app.world_map.clear_input()
 arena175=preload("res://scripts/atlas212/map176.gd").new()
 arena175.orders=order
 arena175.z_index=5
 add_child(arena175)
 queue_redraw()

func start176(order):
 if order.phase()!="ready" or not arena175 or arena175.phase!="route":return
 var war=preload("res://scripts/atlas212/tactics175.gd").new(order)
 if war.s.is_empty() and not war.init():
  arena175.command("교전 정보를 저장하지 못했습니다")
  return
 var label=arena175.names[int(order.record().target)]
 end_tactics()
 returning176=true
 arena175=load("res://scripts/atlas212/arena175.gd").new()
 arena175.z_index=5
 add_child(arena175)
 arena175.reset(war,label)

func end_tactics():
 if not arena175:return
 arena175.hide()
 arena175.set_process(false)
 arena175.queue_free()
 arena175=null
 pointers.clear()
 pressed=""
 captured=false
 throttle=0.
 app.world_map.clear_input()
 if orders.phase()=="back":track_route()
 if returning176:
  returning176=false
  if app.world_map_open and app.screen=="play":show176()
 queue_redraw()

func blocking():
 if arena175:return true
 return (pending_six and joining>0.) or page!="" or home_pan>=0. or (orders.phase()=="fight" and app.world_map_open and not home_request)

func back():
 if arena175:
  if arena175.phase in ["result","route"]:end_tactics()
  return true
 if pending_six and joining>0.:
  joining=.001
  return true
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
 forecast=orders.forecast(target) if next=="confirm" else {}
 if not forecast.is_empty() and not forecast.victory:
  forecast.win_level=orders.next_win_level(target)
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
  coast_zoom=clampf(dist/boundary,1./map_zoom,1.)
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
  map.zoom=maxf(1.,map_zoom*coast_zoom)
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
   pending_six=false
   app.update_quest()
 else:
  map.activate(to_map)
  app.world.visible=not to_map
  app.world.process_mode=Node.PROCESS_MODE_DISABLED if to_map else Node.PROCESS_MODE_INHERIT
 app.map_transition_active=false
 if chapter_trip:
  chapter_trip=false
  if not to_map:enter_six.call_deferred()
 if to_map and (follow_squad or orders.phase()=="fight"):focus_squad()
 follow_squad=false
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

func town(n,p,z,home,friendly=false,site=-1):
 var factor=z*(.45 if home else .375)
 n.draw_set_transform(p,0,Vector2.ONE*factor)
 var size=TOWN.get_size()*310./TOWN.get_width()
 n.draw_texture_rect(TOWN,Rect2(-size*Vector2(.5,.62),Vector2(size.x if home else -size.x,size.y)),false)
 if home:banner_glyph(n,Vector2(-85,-159),true)
 else:standard(n,Vector2(-85,-159),friendly,site)
 n.draw_set_transform(Vector2.ZERO)

func inspect(i):
 if use_route176():
  show176()
  return
 target=i
 ticket=int(orders.record().get("serial",0))
 open_page("confirm" if orders.phase()=="idle" and orders.standby()>=10 else "form")

func pick(at):
 for i in [1,2]:
  var p=app.world_map.pin(i)
  if p.distance_to(at)<=85*app.world_map.zoom or app.world_map.tag_rect(i).has_point(at):
   inspect(i)
   return

# Do not let cached expedition controls hover over a new dialog for .25s.
var last_modal:=false
func _process(dt):
 if arena175:
  if not app.world_map_open or app.screen!="play":end_tactics()
  else:layout()
  return
 if app.modal!=last_modal:
  last_modal=app.modal
  throttle=0.
  queue_redraw()
 if home_camera(dt):
  if orders.phase()=="fight":orders.advance(Time.get_unix_time_from_system())
  queue_redraw()
  return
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
 fight_camera(dt)
 if app.screen!="play" or not app.application_active:return
 if joining>0.:
  var last_join=joining
  joining=maxf(0.,joining-dt)
  if pending_six:
   settle_claim()
   if last_join>PACT_END-1.04 and joining<=PACT_END-1.04 and app.world_map_open and not app.modal:
    app.audio.cue("field_rally_b")
  if joining<=0. and pending_six:
   pending_six=false
   if app.world_map_open and page=="" and not app.modal and not app.world_map.route_active() and app.world_map.zoom>=.76 and app.world_map.fingers.is_empty() and not app.world_map.mouse_down:
    app.world_map.offer_chapter_six()
  if app.world_map_open:app.world_map.queue_redraw()
  queue_redraw()
 if route_target:
  if not app.world_map_open or app.modal:route_target=false
  elif not app.world_map.route_active():
   route_target=false
   if app.world_map.zoom>=1.:locate_unit()
 if app.world_map_open and Time.get_unix_time_from_system()-seen_phase_at<2.:queue_redraw()
 sheet_t=move_toward(sheet_t,1. if squad_sheet else 0.,1. if app.reduced_ui_motion() else dt*6.)
 road_camera(Time.get_unix_time_from_system())
 step_gap=maxf(0.,step_gap-dt)
 if app.world_map_open and shown and not app.modal and orders.phase() in ["out","back","fight","ready"]:queue_redraw()
 throttle-=dt
 if throttle>0 and orders.phase()!="fight":return
 var now=Time.get_unix_time_from_system()
 var map=app.world_map_open
 if app.model.state.get("amsa_march176",{}).get("phase") in ["out","back"]:
  preload("res://scripts/atlas212/campaign176.gd").new(app.model).advance(now)
 var active=orders.phase() in ["out","back","fight"]
 throttle=.033 if map and (active or joining>0. or now-result_at<1. or orders.phase()=="ready") else .25
 if orders.phase()=="fight":sample_exchange(now,map)
 else:previous_turn=-1
 if active or orders.record().has("training"):orders.advance(now)
 field_events(now)
 var ok=(not app.building_menu.visible or training_selected()) and not is_instance_valid(app.craft_menu) and not app.modal and not app.village_entry_active() and not app.tutorial.active() and not app.choosing_plot and app.relocating_key=="" and app.task=="" and not app.build_side.visible
 if not ok and page!="":open_page("")
 var village_seconds=ceili(orders.record().arrive-now) if not map and orders.phase() in ["out","back"] else -1
 if arrival_pending!="" and not map and ok and not app.building_menu.visible and page=="" and app.can_switch_map():
  if arrival_pending==orders.phase():app.audio.cue("field_draft")
  arrival_pending=""
 var key=[orders.integrated(),village_seconds,ok,map,app.building_menu.visible,app.w,app.h,app.safe,orders.phase(),orders.standby(),app.model.state.get("river_neighbor",0),app.model.state.get("grain",0),app.model.state.get("wood",0),app.model.state.get("stone",0),enabled()]
 if key!=dirty_key:
  dirty_key=key
  shown=ok
  layout()
  queue_redraw()
 if ok and not app.map_transition_active:app.map_toggle.visible=not map and not enabled()
 if (map and (active or orders.phase()=="ready")) or (page=="train" and orders.record().has("training")):queue_redraw()

# World combat owns pinch and wheel. Only an intentional home transition
# delegates to the normal village bridge, with all other map guards intact.
var home_request=false
var pinch_home=false
const SMALL_MAP=1.10
const LARGE_MAP=2.00
const SQUAD_BASE=.75
const FIELD_DEFAULT=1.39
const FIELD_MAX=2.6
var fight_goal=0.
var contact_points={}
var pinch_span=0.
var pinch_start=0.
var pose_frame=Transform2D.IDENTITY
var squad_k=1.

func squad_scale(z):
 # C1 interpolation with flat tails: at normal framing 1.0 unit = 46's scale.
 if z<=SMALL_MAP:return SQUAD_BASE*.8
 if z>=LARGE_MAP:return SQUAD_BASE*1.3
 if z<=FIELD_DEFAULT:
  var t=(z-SMALL_MAP)/(FIELD_DEFAULT-SMALL_MAP)
  return SQUAD_BASE*(.8+t*t*(.6-.7*(FIELD_DEFAULT-SMALL_MAP)+t*(.7*(FIELD_DEFAULT-SMALL_MAP)-.4)))
 var u=(z-FIELD_DEFAULT)/(LARGE_MAP-FIELD_DEFAULT)
 return SQUAD_BASE*(1.+.3*u*u*(3.-2.*u)+.7*(LARGE_MAP-FIELD_DEFAULT)*u*(1.-u)*(1.-u))

var home_pan=-1.
var pan_from=Vector2.ZERO
var pan_to=Vector2.ZERO

func request_home():
 if not app.world_map_open or app.world_map.route_active() or app.map_transition_active or page!="" or home_pan>=0.:return false
 var map=app.world_map
 reset_field_zoom()
 road_focus=false
 if not app.reduced_ui_motion() and map.pin(0).distance_to(map.size*.5)>map.size.y*.28:
  # Bring the real village pin into view before starting the village bridge.
  home_pan=0.
  pan_from=map.center
  pan_to=(map.location(0)-Vector2.ONE*.5)*map.span()
  return true
 return land_home()

func land_home():
 home_pan=-1.
 home_request=true
 app.toggle_world_map()
 home_request=false
 return app.map_transition_active

func home_camera(dt):
 if home_pan<0.:return false
 if not app.world_map_open or app.modal or app.map_transition_active or not app.application_active or app.screen!="play":
  home_pan=-1.
  return false
 var map=app.world_map
 home_pan=minf(1.,home_pan+dt/.54)
 map.center=pan_from.lerp(pan_to,smoothstep(0.,1.,home_pan))
 map.clamp_camera()
 map.queue_redraw()
 if home_pan>=1.:land_home()
 return true

func reset_field_zoom():
 contact_points.clear()
 pinch_home=false
 pinch_span=0.
 fight_goal=0.

func fight_controls(e):
 var map=app.world_map
 if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  var base=fight_goal if fight_goal>0. else map.zoom
  var inward=e.button_index==MOUSE_BUTTON_WHEEL_UP
  var raw=base*pow(1.12,(1. if inward else -1.)*maxf(e.factor,.25))
  if inward and ((map.near_home(e.position) and raw>=1.74) or map.zoom>=FIELD_MAX-.01):
   request_home()
  else:fight_goal=clampf(raw,1.,FIELD_MAX)
 elif e is InputEventScreenTouch:
  if e.pressed and not e.canceled:contact_points[e.index]=e.position
  else:contact_points.erase(e.index)
  pinch_span=0.
  if contact_points.size()==2:
   var pair=contact_points.values()
   pinch_span=maxf(1.,pair[0].distance_to(pair[1]))
   pinch_home=map.near_home((pair[0]+pair[1])*.5)
   pinch_start=map.zoom
   fight_goal=pinch_start
 elif e is InputEventScreenDrag and contact_points.has(e.index):
  contact_points[e.index]=e.position
  if contact_points.size()==2 and pinch_span>0.:
   var pair=contact_points.values()
   var stretch=pair[0].distance_to(pair[1])/pinch_span
   var raw=pinch_start*stretch
   # Do not leave the fight when a single pinch merely hits the map limit.
   var continued=raw>=FIELD_MAX*1.20 or (pinch_start>=FIELD_MAX-.01 and stretch>=1.10)
   if stretch>1.02 and ((pinch_home and raw>=1.74) or (continued and map.zoom>=FIELD_MAX-.03)):
    request_home()
   else:fight_goal=clampf(raw,1.,FIELD_MAX)
 get_viewport().set_input_as_handled()

func fight_camera(dt):
 if not app.world_map_open or app.modal or orders.phase()!="fight" or app.map_transition_active or not app.application_active:
  if fight_goal>0. or not contact_points.is_empty():reset_field_zoom()
  return
 if fight_goal<=0.:return
 var map=app.world_map
 var z=lerpf(map.zoom,fight_goal,1.-exp(-dt*(25. if pinch_span>0. else 14.)))
 if absf(z-fight_goal)<.0003 or app.reduced_ui_motion():z=fight_goal
 if is_equal_approx(z,map.zoom):return
 var goal=Vector2(orders.record().goal[0],orders.record().goal[1])
 var ground=(goal-Vector2.ONE*.5)*map.span()
 var mark=ground+Vector2(52. if int(orders.record().target)==1 else 0.,219.)*scale.x/FIELD_DEFAULT
 var at=Vector2(52. if int(orders.record().target)==1 else 0.,85.)*scale.x
 map.zoom=z
 map.center=mark-at/z
 map.clamp_camera()
 map.queue_redraw()

func frame_at(p):
 pose_frame=Transform2D(0.,Vector2.ONE*squad_k,0.,p*(1.-squad_k))
 draw_set_transform_matrix(pose_frame)

func field_tx(p=Vector2.ZERO,r=0.,k=Vector2.ONE):
 draw_set_transform_matrix(pose_frame*Transform2D(r,k,0.,p))

func end_frame():
 pose_frame=Transform2D.IDENTITY
 draw_set_transform_matrix(pose_frame)

func _input(e):
 if arena175:
  if e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag:
   get_viewport().set_input_as_handled()
   if app.application_active and not app.modal:arena175.pointer(e)
  return
 if home_pan>=0.:
  if e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag:get_viewport().set_input_as_handled()
  return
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
 if app.world_map_open and app.world_map.overview and app.world_map.overview.visible:
  if not captured and not buttons.get("locate",Rect2()).has_point(to_local(e.position)):return
 if not shown or app.build_side.visible or is_instance_valid(app.craft_menu) or (app.building_menu.visible and not training_selected()):
  pointers.clear()
  pressed=""
  captured=false
  return
 if app.world_map_open and page=="" and orders.phase()=="fight" and not app.world_map.route_active() and Time.get_unix_time_from_system()>=orders.record().start:
  if not pointers.is_empty():
   pointers.clear()
   captured=false
   pressed=""
  fight_controls(e)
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
 if k in ["form","pick","river","send"] and use_route176():
  show176()
  return
 if k in ["send","pick","river"] and orders.missing()!="":
  app.toast(orders.missing())
  return
 match k:
  "amsa176":show176()
  "pact_end":joining=.001
  "detail","det":toggle_squad()
  "locate":locate_unit()
  "chapter_info":
   pending_six=false
   map.offer_chapter_six()
  "chapter_enter":
   if page!="chapter" or not map.accept_chapter_six() or not app.hunt_stage_is_unlocked(151):return
   open_page("")
   if app.can_switch_map():
    chapter_trip=true
    app.toggle_world_map()
  "choice1","choice2":
   inspect(1 if k=="choice1" else 2)
  "compare":open_page("pick")
  "squad":
   if not app.world_map_open and not app.building_menu.visible and app.can_switch_map():
    follow_squad=true
    app.toggle_world_map()
  "atlas_far":
   open_page("")
   map.show_country()
  "fill":training_count=clampi(March.SIZE-orders.standby(),1,int(orders.rules.batch[mini(4,orders.level())-1]))
  "region":map.regional_flight()
  "leave_visit":map.settle_visit(false)
  "fold","fold_cancel":open_page("")
  "zoom_out","zoom_home_button":app.toggle_world_map()
  "home_build":
   open_page("")
   app.toggle_world_map()
  "train_button":
   pending_six=false
   if app.building_menu.visible:app.building_menu.close()
   training_count=1
   open_page("train")
  "more":training_count=mini(training_count+1,int(orders.rules.batch[mini(4,orders.level())-1]))
  "less":training_count=maxi(1,training_count-1)
  "free","paid":
   if orders.level()<1:app.toast(orders.missing())
   elif not orders.recruit(now,10 if k=="free" else training_count,k=="paid"):app.toast("양성 조건과 곡식을 확인해 주세요.")
   else:
    app.audio.cue("field_draft")
    if k=="free" and use_route176():
     show176()
     return
    open_page("form" if app.world_map_open and k=="free" else ("train" if k=="paid" else ""))
  "form":open_page("form")
  "pick":
   if map.known():inspect(3)
   else:open_page("pick")
  "river":
   pending_six=false
   inspect(3)
  "send":
   if orders.send(now,target,map.location(orders.base_index()),map.location(target),ticket):
    open_page("")
    track_route()
    rank_step()
   else:app.toast("출정에 필요한 병력과 보유 자원을 확인해 주세요.")
  "begin":
   if orders.phase()!="ready" or arena175:return
   var war=preload("res://scripts/atlas212/tactics175.gd").new(orders)
   if war.s.is_empty() and not war.init():
    app.toast("출정 정보를 저장하지 못했습니다.")
    return
   reset_field_zoom()
   map.clear_input()
   open_page("")
   arena175=load("res://scripts/atlas212/arena175.gd").new()
   add_child(arena175)
   arena175.z_index=5
   arena175.reset(war,NAMES[int(orders.record().target)])
   queue_redraw()
  "skip":orders.skip(now)
  "return":
   if orders.recall(now):
    track_route()
    if orders.record().left>0:rank_step()
  "retry","restock":
   if orders.acknowledge():
    app.world_map.queue_redraw()
    if k=="restock":
     if orders.standby()>=March.SIZE:open_page("form")
     else:
      training_count=clampi(March.SIZE-orders.standby(),1,int(orders.rules.batch[mini(4,maxi(1,orders.level()))-1]))
      open_page("train")
  "join":
   if orders.phase()!="complete" or orders.integrated():return
   if map.known():
    if orders.record().target!=3:return
    open_page("")
    app.story_prompt("river_union","강나루를 통합할까요?","두 마을을 잇는 물길이 열립니다.  "+supply_text(3),[
     {"text":"취소","action":app.close_modal},{"text":"통합","action":map.integrate_river.bind(int(orders.record().serial)),"primary":true}],false,true,false,Vector2(510,270))
    return
   open_page("")
   app.story_prompt("neighbor","이웃 마을 합류",NAMES[int(orders.record().target)]+" 합류 시  "+supply_text(int(orders.record().target))+"  ·  강나루 길 개방",[
    {"text":"취소","action":app.close_modal},{"text":"합류","action":map.join_neighbor.bind(int(orders.record().target),int(orders.record().serial)),"primary":true}],false,true,false,Vector2(510,270))
 queue_redraw()

func _draw():
 unit_tap_area=Rect2()
 buttons.clear()
 for light in floor_lights:light.hide()
 if arena175:return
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
 if map and pending_six and joining>0.:
  supply_banner()
  if joining<PACT_END-.72:
   button("pact_end","계속  ›",1092,foot,150,54,false,19)
  return
 if map and app.world_map.overview and app.world_map.overview.visible:
  if app.world_map.country_ready() and state in ["out","back","ready","won"] and not app.world_map.route_active():
   finder(to_local(app.safe).x+36,foot-84,false)
  return
 if map and app.world_map.between_maps():return
 if map and app.world_map.route_active() and state not in ["back","out","fight"]:return
 if map and app.world_map.zoom<.76 and state!="fight":
  var visit=app.world_map.visiting
  if visit!="":
   if app.world_map.visit_depth>.87:
    explore_region(app.world_map)
   return
  if state in ["out","back"]:march_clock(d,now)
  button("region","지역 지도",1060,foot,190,59,false)
  return
 if map and page=="chapter":
  draw_rect(rect,Color("020911a8"))
  chapter_card()
  return
 if map and state in ["out","back","ready","won","fight"]:party(d,now)
 if page in ["train","confirm","form","landmark"]:
  draw_rect(rect,Color(0,.04,.08,.34))
  if page=="landmark":landmark_sheet()
  elif page=="train":drill(d,now)
  elif page=="confirm":confirmation()
  else:
   sheet(ALLY.title+" 부대","강나루   /   부대 편성" if app.world_map.known() else "첫 출정   /   부대 편성",150)
   var ready=mini(March.SIZE,orders.standby())
   medallion(996,324,ALLY.art,57,false)
   medallion(1156,324,SPEAR,57,false)
   tx("대장  "+ALLY.title,996,388,19,PAPER,1,1)
   tx("보병  %d / %d"%[ready,March.SIZE],1156,388,19,PAPER,1,1)
   for i in March.SIZE:
    box(932+i*29,410,25,7,JADE if i<ready else Color("35495a"),Color.TRANSPARENT,2)
   if state!="idle":row(493,"출정 현황","부대 활동 중",GOLD)
   elif orders.level()<1 or not orders.has_leader():
    tx(orders.missing(),1076,460,18,GOLD,1,1)
   elif ready>=March.SIZE:
    tx("출정 준비 완료" if orders.standby()==March.SIZE else "출정 후 대기 병력 %d명"%(orders.standby()-March.SIZE),1076,460,19,JADE,1,1)
    button("pick","강나루 출정" if app.world_map.known() else "목적지 선택",929,496,295)
   else:
    tx("보병 %d명이 더 필요합니다"%(March.SIZE-ready),1076,460,18,GOLD,1,1)
    button("train_button","훈련소",929,496,295)
  return
 if selecting():
  info("합류할 마을을 한 곳 선택하세요")
  comparison(foot)
  button("fold","취소",1094,foot,148,56,false)
  return
 if map:
  if state=="fight":return
  button("zoom_home_button","본마을",1060,foot,190,59,false)
  button("atlas_far","전도 보기",30,foot,190,59,false)
  if use_route176():
   button("train_button","훈련소",284,foot,186,59,orders.standby()<March.SIZE)
   button("amsa176",{"amsa":"암사동","jeongok":"전곡리","dongsam":"동삼동"}[app.model.state.region]+" 원정",516,foot,248,59,true)
   if joining<=0. and app.world_map.known():
    button("chapter_info","제6장  ·  단군왕검" if app.chapter_six_lock()=="" else "제6장 안내",799,foot,225,59,app.chapter_six_lock()=="",19)
   return
  if app.world_map.known():
   if joining<=0. and enabled() and (orders.integrated() or state=="idle"):
    button("chapter_info","제6장  ·  단군왕검" if app.chapter_six_lock()=="" else "제6장 안내",799,foot,225,59,app.chapter_six_lock()=="",19)
   if orders.integrated() or not enabled():return
   if state=="idle":
    button("train_button","훈련소",327,foot,178,59,orders.standby()<March.SIZE)
    button("river","강나루 출정",518,foot,248,59,orders.standby()>=March.SIZE)
    return
  if not enabled():return
  match state:
   "idle":
    var free=not d.get("free_used",false)
    var enough=orders.standby()>=March.SIZE
    if free and app.world_map.zoom<=1.05:
     info("훈련소에서 첫 보병 10명을 받으세요" if orders.level()>0 else "본마을에 훈련소를 먼저 지으세요")
    button("train_button","훈련소",284,foot,186,59,not enough and orders.level()>0)
    button("form","부대 편성",516,foot,248,59,enough)
   "ready":button("begin","교전 계속" if d.has("tactics175") else "교전 시작",510,foot,260,59)
   "won":
    button("return","귀환   "+clock_label(d.back),505,foot,270,59)
   "failed":
    var need=maxi(0,March.SIZE-orders.standby())
    doorstep(d,now)
    field_report(d,now,true)
    button("retry","귀환 확인",433,foot,178,59,false)
    button("restock","부대 편성" if need==0 else ("양성 현황" if d.has("training") else "보병 보충"),633,foot,214,59)
   "complete":
    doorstep(d,now)
    field_report(d,now,true)
    button("join","강나루 통합" if app.world_map.known() else "이웃 합류 논의",490,foot,300,59)
 elif enabled():
  button("train_button","훈련소",156,480,182,54)
  if not app.building_menu.visible:
   button("zoom_out","월드맵",946,480,181,54,false)
   if state!="idle" and not orders.integrated():
    village_status(d,now)

var road_focus=false
var initial_pan=Vector2.ZERO
var initial_zoom=1.
func track_route():
 recenter_at=-1.
 var map=app.world_map
 road_focus=app.world_map_open and not app.reduced_ui_motion() and map.zoom>=.76 and not map.route_active()
 if not road_focus:return
 initial_pan=map.center
 initial_zoom=map.zoom

func road_camera(now):
 if not road_focus:return
 var map=app.world_map
 var d=orders.record()
 if not app.world_map_open or app.map_transition_active or map.route_active() or not d.phase in ["out","back"]:
  road_focus=false
  return
 var t=now-d.depart
 var f=clampf(t/(d.arrive-d.depart),0.,1.)
 var q=smoothstep(.01,.98,f)
 var move=q if d.phase=="out" else 1.-q
 var home=Vector2(d.home[0],d.home[1])
 var goal=Vector2(d.goal[0],d.goal[1])
 var closeup=1.39
 var view=((home-Vector2(.5,.5))*map.span()+Vector2(0.,35.*scale.x/closeup)).lerp((goal-Vector2(.5,.5))*map.span()+Vector2(0.,134.*scale.x/closeup),move)
 var approach=smoothstep(0.,.93,now-recenter_at) if recenter_at>=0. else smoothstep(0.,5.4,t)
 var end=smoothstep(0.,5.4,d.arrive-now) if d.phase=="back" else 1.
 map.zoom=lerpf(initial_zoom,lerpf(1.,closeup,end),approach)
 map.center=initial_pan.lerp(view*end,approach)
 map.clamp_camera()
 map.queue_redraw()


func focus_squad():
 var map=app.world_map
 var d=orders.record()
 if orders.phase() not in ["out","back","ready","won","fight"]:return
 if d.phase in ["out","back"] and not app.reduced_ui_motion():
  track_route()
  recenter_at=Time.get_unix_time_from_system()
  return
 var goal_uv=Vector2(d.goal[0],d.goal[1])
 var home_uv=Vector2(d.home[0],d.home[1])
 var moving=d.phase in ["out","back"]
 var uv=goal_uv
 if moving:
  var t=clampf((Time.get_unix_time_from_system()-d.depart)/(d.arrive-d.depart),0.,1.)
  uv=home_uv.lerp(goal_uv,t if d.phase=="out" else 1.-t)
 var zoom=1.16 if moving else 1.39
 var center=(uv-Vector2.ONE*.5)*map.span()+Vector2(0,(-32. if moving else 134.)*scale.x/zoom)
 var view_from=map.center
 var size_from=map.zoom
 var focus=func(t):
  map.zoom=lerpf(size_from,zoom,t)
  map.center=view_from.lerp(center,t)
  map.clamp_camera()
  map.queue_redraw()
 if app.reduced_ui_motion():
  focus.call(1.)
  return
 map.route=map.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 map.route.tween_method(focus,0.,1.,.32)
 map.route.tween_callback(queue_redraw)

func village_status(d,now):
 var x=462.
 var y=to_local(app.safe).y+100.
 var moving=d.phase in ["out","back"]
 var title={"out":"행군 중","back":"귀환 중" if d.get("victory",false) else "철수 중","ready":"도착","fight":"교전 중","won":"승리","complete":"귀환 완료","failed":"패배"}[d.phase]
 var accent=RED if d.phase=="failed" else (JADE if d.phase in ["complete","back"] else GOLD)
 var label=NAMES[int(d.target)] if d.phase not in ["complete","back","failed"] else NAMES[orders.base_index() if d.target==3 else 0]
 buttons["squad"]=Rect2(x-20,y-6,380,78)
 if pressed=="squad":y+=2.
 box(x+2,y+4,354,63,Color("0b141a55"),Color.TRANSPARENT,11,true)
 bevel(x,y,356,64,10,Color("263e4dfb"),Color("0a1927f8"),accent,1.3)
 medallion(x+12,y+32,ALLY.art,55,pressed=="squad")
 tx(label,x+58,y+26,18,PAPER)
 tx(title,x+58,y+50,17,accent)
 if moving:
  var t=clampf((now-d.depart)/(d.arrive-d.depart),0.,1.)
  tx(clock_label(minf(d.arrive-now,d.arrive-d.depart)),x+308,y+33,23,accent,1,2)
  line(x+165,y+46,x+307,y+46,Color("48606a"),3)
  line(x+165,y+46,x+165+142*t,y+46,accent,3)
  jewel(x+165+142*t,y+46,3.5,PAPER)
 else:
  line(x+204,y+15,x+204,y+49,LINE)
  tx("부대 보기" if d.phase in ["ready","fight"] else "결과 보기",x+265,y+39,19,PAPER,1,1)
 line(x+329,y+25,x+336,y+32,accent,2.5)
 line(x+336,y+32,x+329,y+39,accent,2.5)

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
 img(app.world_map.HUTS[2] if ferry else TOWN,1076,317,135)
 row(414,"상태",("통합 완료" if orders.integrated() else "길 개방") if ferry else ("합류 완료" if allied else "이웃 마을"),JADE if allied or ferry else GOLD)
 var hint="합류하지 않은 마을입니다"
 if ferry:hint=NAMES[int(app.model.state.river_neighbor)]+"에서 이어진 길"
 elif allied:
  hint="강나루까지 길이 열렸습니다"
  if not orders.integrated() and app.chapter_six_lock()!="":
   hint="길게 눌러 제6장 조건 확인"
 if not land_note():tx(hint,1076,461,17,PAPER,1,1)
 if ferry and enabled() and not orders.integrated() and orders.phase()=="idle":
  button("river","강나루 출정",929,502,295,56,true)
 else:button("atlas_far","한반도 전도",929,502,295,56,false)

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
 tx("대표 먹거리",x+286,foot+36,18,JADE)
 var icon=FigmaArt.texture("mussels" if coast else ("acorn" if map.visiting=="amsa" else "meat.png"))
 draw_texture_rect(icon,Rect2(x+386,foot+11,33,33),false)
 tx(food,x+427,foot+36,21,GOLD)
 button("leave_visit","전도로",1060,foot,190,59,false)


func confirmation():
 var map=app.world_map
 var q=orders.quote(map.location(orders.base_index()),map.location(target))
 sheet(NAMES[target],"정찰 보고   ·   현재 장비 기준",78,652)
 row(220,"대장  "+ALLY.title,"보병 %d명"%March.SIZE,AZURE)
 row(251,enemy_leader(target).title+"  ·  수비병","%d명"%int(orders.rules.defenders[target-1]),RED)
 row(282,"행군 · 귀환","%s  /  %s"%[clock_label(q.out),clock_label(q.back)])
 if not forecast.is_empty():
  var win=forecast.victory
  var accent=JADE if win else RED
  bevel(923,301,306,76,8,Color("203949") if win else Color("462f30"),Color("112432"),Color("455e66"))
  jewel(939,324,3.5,accent)
  tx("기본 전력 우세" if win else "기본 전력 열세",952,331,19,accent)
  tx("예상 손실  %d명"%forecast.lost,1214,331,18,PAPER,1,2)
  var note="한결의 레벨과 장비를 확인하세요"
  if win:note=("첫 통합   " if target==3 else "첫 합류   ")+supply_text(target)
  elif forecast.get("win_level",0)>0:
   note="한결 Lv.%d → Lv.%d부터 승리 예상"%[HeroGrowth.read(app.model.state,"han").level,forecast.win_level]
  tx(note,1076,362,17,GOLD if win else PAPER,1,1)
 row(410,"출정 비용","출발 후 잔량",GOLD)
 var enough=true
 for i in 3:
  var k=March.RESOURCES[i]
  var after=int(app.model.state[k])-q.cost[k]
  var y=446+i*36
  img(ICON[i],947,y-8,31)
  tx(["곡식","목재","석재"][i]+"   −%d"%q.cost[k],976,y,19)
  tx(str(int(after)) if after>=0 else "%d 부족"%(-after),1218,y,19,JADE if after>=0 else RED,1,2)
  if after<0:enough=false
 line(930,540,1220,540)
 if orders.missing()!="":tx(orders.missing(),1100,600,17,RED,1,1)
 elif enough and orders.rules.approved:button("send","출정",1060,565,164)
 else:tx("자원 부족" if not enough else "출정 준비 중",1142,600,19,RED,1,1)
 if target==3:button("fold_cancel","취소",929,565,115,56,false)
 else:button("compare","비교",929,565,115,56,false)


const AZURE=Color("77dffd")
const SCARLET=Color("ff9374")
var last_beat:=""
var step_gap:=0.
var last_phase:=""
var result_at:=-20.
var joining:=0.
var last_region:=""
var landmark:=0

# Work only on the latest exchange. Restoring an old save never replays the whole fight.
func sample_exchange(now,map_visible):
 var d=orders.record()
 var n=March.fight(d,now).turn
 if n<=0:
  previous_turn=0
  return
 if n==previous_turn:return
 var prev=previous_turn
 previous_turn=n
 if not map_visible or app.modal or n!=prev+1 or now-d.start-n*d.tick>.27:return
 var before=March.fight(d,d.start+(n-.5)*d.tick)
 var after=March.fight(d,now)
 if after.turn!=n:return
 losses=[before.left-after.left,before.right-after.right]
 heavy_hit=n%4==0 or after.left==0 or after.right==0
 hit_at=d.start+n*d.tick

# Group fast damage ticks on real hit boundaries. Army HP still follows every tick.
func rhythm(d,seconds):
 var tick=float(d.tick)
 var nb=roundi(10./tick)
 if tick>=1.5 or absf(nb*tick-10.)>.001:return seconds/tick
 var groups=clampi(roundi(nb/2.),4,5)
 var actual=seconds/tick
 for g in groups:
  var a=roundi(float(g)*nb/groups)
  var b=roundi(float(g+1)*nb/groups)
  if actual<=b or g==groups-1:return g+(actual-a)/float(b-a)
 return 0.

func field_events(now):
 var state=orders.phase()
 var d=orders.record()
 var visible_map=app.world_map_open and not app.modal and not app.map_transition_active and app.world_map.zoom>=.76
 if app.world_map_open:arrival_pending=""
 var beat=""
 var sound=""
 if state=="fight" and now>=d.start:
  var beat_time=rhythm(d,now-d.start)
  var turn=floori(beat_time)
  beat=str("strike",d.serial,"/",turn)
  var phase=fposmod(beat_time,1.)
  if phase>=.565:
   beat=str("bind",d.serial,"/",turn)
   if phase<.63:sound="bind"
  elif turn==0 and now-d.start>=.56:
   beat=str("rally",d.serial)
   if now-d.start<.83:sound="rally_b" if int(d.target)%2==0 else "rally"
  elif turn>0 and phase<.1:sound="break" if turn%4==0 else ("clash_b" if turn%2==0 else "clash")
 if state!=last_phase:
  seen_phase_at=now
  squad_sheet=false
  sheet_t=0.
  if last_phase=="fight" and state in ["back","won"]:
   if visible_map:
    app.world_map.queue_redraw()
    if state=="back":track_route()
   result_at=now
   if visible_map and now-hit_at>=0. and now-hit_at<.3:app.audio.cue("field_break" if state=="won" else "field_clash")
   sound=""
  arrival_pending=""
  if (state in ["complete","failed"] and last_phase=="back") or (state=="ready" and last_phase=="out"):
   if visible_map:sound="draft"
   elif not app.world_map_open:arrival_pending=state
  if visible_map:app.world_map.queue_redraw()
  last_phase=state
 if beat!=last_beat or state in ["complete","ready","failed"]:
  if visible_map and sound!="":
   app.audio.cue("field_"+sound)
  last_beat=beat
 if app.world_map_open and app.world_map.visiting!=last_region:
  last_region=app.world_map.visiting
  if last_region!="" and not app.modal:app.audio.cue("field_draft")

 if visible_map and now-result_at<.95:queue_redraw()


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

var squad_sheet=false
var sheet_t=0.
var recenter_at=-1.
var seen_phase_at=-50.
var route_target=false

func site_home(d):
 return NAMES[orders.base_index()] if int(d.target)==3 else NAMES[0]

func toggle_squad():
 if orders.phase() not in ["out","back"]:return
 squad_sheet=not squad_sheet
 if squad_sheet and orders.record().left>0:rank_step()
 queue_redraw()

func locate_unit():
 if orders.phase() not in ["out","back","ready","won"] or not app.world_map_open:return
 var m=app.world_map
 if m.route_active() or app.map_transition_active:return
 m.clear_input()
 if m.zoom<1.:
  route_target=true
  m.regional_flight()
  return
 if orders.phase() in ["out","back"]:
  track_route()
  recenter_at=Time.get_unix_time_from_system()
  if app.reduced_ui_motion():focus_squad()
 else:focus_squad()
 queue_redraw()

func reticle(x,y,col):
 var p=Vector2(x,y)
 draw_arc(p,11.,0,TAU,36,col,1.7,true)
 draw_circle(p,3.9,col,true,-1,true)
 for v in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
  draw_line(p+v*8.,p+v*15.,col,2.,true)

func finder(x,y,active):
 buttons["locate"]=Rect2(x,y,136,62)
 var down=pressed=="locate"
 var c=JADE if active else GOLD
 bevel(x,y,136,62,10,Color("20554f") if active else Color("58462f"),Color("0d222c") if active else Color("241f20"),c,.9)
 reticle(x+27,y+31,c)
 tx(("추적 중" if active else "부대 찾기"),x+84,y+38+int(down),19,c,1,1)

func march_clock(d,now):
 var y=roundf(to_local(Vector2(app.w,app.h)-app.safe).y-108)
 var away=d.phase=="out"
 var loss=not away and not d.victory
 var base=site_home(d)
 var dest=NAMES[int(d.target)]
 var action="행군" if away else ("철수" if loss else "귀환")
 var tone=GOLD if away else (RED if loss else JADE)
 var q=clampf((now-d.depart)/(d.arrive-d.depart),0.,1.)
 var x=338.
 var h=82.
 if sheet_t>0.001:
  var top=y-68.*sheet_t
  bevel(x+22,top,572,y-top+14,minf(13.,(y-top+14.)*.36),Color("203744fa"),Color("0e1b2bf8"),LINE,1.1)
  if sheet_t>.68:
   tx("한결 부대",x+45,top+38,18,GOLD)
   line(x+137,top+18,x+137,top+43,LINE)
   tx((base if away else dest)+"   →   "+(dest if away else base),x+158,top+38,18,PAPER)
   tx("수비병 %d명"%d.enemy if away else "전사 %d명"%(d.size-d.left),x+568,top+38,18,DIM,1,2)
  buttons["det"]=Rect2(x+22,top,572,y-top)
 # Fixed size typography and generous tap zones, independent of map zoom.
 buttons["detail"]=Rect2(x-9,y,459,h)
 box(x,y+4,604,h,INK,Color.TRANSPARENT,14,true)
 bevel(x,y,604,h,14,Color("233c4afc"),Color("091825fd"),Color("c6a271"),1.3)
 line(x+18,y+3,x+583,y+3,Color("ffe0aa41"))
 medallion(x+32,y+40,ALLY.art,55,pressed=="detail")
 tx((dest if away else base)+" "+action,x+81,y+37,20,PAPER)
 tx("한결" if loss else "보병 %d명"%d.left,x+314,y+37,17,DIM,1,2)
 line(x+325,y+16,x+325,y+41,LINE)
 tx(clock_label(minf(d.arrive-d.depart,d.arrive-now)),x+412,y+39,25,tone,1,2)
 var off=4. if squad_sheet else -4.
 draw_polyline([Vector2(x+423,y+29),Vector2(x+430,y+29+off),Vector2(x+437,y+29)],GOLD,2.,true)
 line(x+82,y+58,x+432,y+58,Color("020e15"),8)
 line(x+82,y+58,x+432,y+58,Color("44555a"),4)
 if q>0.:line(x+82,y+58,x+82+350*q,y+58,tone,4)
 jewel(x+82+350*q,y+58,4.7,PAPER)
 finder(x+456,y+10,road_focus)

func field_seal(x,y,win,home,accent):
 var p=Vector2(x,y)
 draw_circle(p,31.,Color("101826"),true,-1,true)
 draw_arc(p,31.,0.,TAU,56,accent,1.4,true)
 draw_arc(p,27.,0.,TAU,56,Color("d9b57573"),1.,true)
 for s in [-1.,1.]:

  for i in 4:
   var a=Vector2((11.+i*4.-i*i*.54)*s,19.-i*5.)
   draw_colored_polygon([p+a,p+a+Vector2(s*4.,-7.),p+a+Vector2(-s*1.,-3.)],accent)
 if home:
  draw_polyline([p+Vector2(-14,0),p+Vector2(0,-14),p+Vector2(14,0)],accent,3.,true)
  draw_polyline([p+Vector2(-9,-1),p+Vector2(-9,11),p+Vector2(9,11),p+Vector2(9,-1)],accent,2.,true)
  jewel(x,y+4,3.5,accent)
 else:
  line(x-6,y-15,x-6,y+13,accent,2.)
  jewel(x-6,y-16,2.6,accent)
  var f=1. if win else .55
  draw_colored_polygon([p+Vector2(-4,-14),p+Vector2(14*f,-12),p+Vector2(9*f,-6),p+Vector2(14*f,0),p+Vector2(-4,-2)],accent)
  line(x-11,y+13,x+4,y+13,accent,1.8)

func tally(x,y,label,num,col):
 tx(label,x,y+28,16,DIM,1,1)
 tx(str(num)+"명",x,y+62,24,col,1,1)

func field_report(d,now,home):
 var win=bool(d.victory)
 var elapsed=now-seen_phase_at
 var accent=(JADE if win else GOLD) if home else (GOLD if win else RED)
 var place=site_home(d) if home else NAMES[int(d.target)]
 var title=("귀환 완료" if win else "철수 완료") if home else ("전투 승리" if win else "전투 패배")
 var x=316.
 var y=roundf(to_local(app.safe).y+99.)
 var age=elapsed-(.62 if not home else 0.)
 if not app.reduced_ui_motion():y-=roundf(12.*(1.-smoothstep(0.,.31,age)))
 box(x+1,y+4,648,84,INK,Color.TRANSPARENT,14,true)
 bevel(x,y,648,84,16,Color("243d48fc") if win else Color("402f34fc"),Color("0a1625fc"),accent,1.3)
 line(x+22,y+4,x+626,y+4,Color("ffe6af44"))
 field_seal(x+45,y+42,win,home,accent)
 tx(place,x+89,y+29,16,DIM)
 tx(title,x+89,y+62,25,accent,2)
 for k in [216,320,424]:
  line(x+k,y+16,x+k,y+68,Color("af97645e"))
  jewel(x+k,y+42,2.8,LINE)
 tally(x+268,y,"보병 복귀" if home else "보병 생존",d.left,JADE if d.left>0 else PAPER)
 tally(x+372,y,"전사",d.size-d.left,RED if d.size>d.left else PAPER)
 if home:
  tally(x+533,y,"현재 대기 병력",orders.standby(),PAPER)
 elif win:
  var spec=orders.supply(int(d.target))
  if spec.size()==2:
   tx("첫 통합 시 보급" if d.target==3 else "첫 합류 시 보급",x+534,y+29,16,DIM,1,1)
   img(ICON[March.RESOURCES.find(spec[0])],x+504,y+54,35)
   tx("+%d"%spec[1],x+530,y+62,23,GOLD)
 else:
  tally(x+533,y,"남은 적군",d.right,PAPER)
 if not app.reduced_ui_motion() and age>=0. and age<1.15:
  var a=sin(PI*age/1.15)
  for j in [-1,1]:
   var end=Vector2(x+324.+j*285.*smoothstep(.0,1.15,age),y+2.)
   draw_line(end-Vector2(j*52,0),end,Color(1.,.86,.47,.53*a),2.,true)
   if a>.1:jewel(end.x,end.y,4.*a,PAPER)
 if home:
  var need=maxi(0,March.SIZE-orders.standby())
  var msg="보병 %d명 보충 후 재도전"%need if need else "부대 재편성 가능"
  if win:msg="첫 통합 시 " if d.target==3 else "첫 합류 시 "
  if win:msg+=supply_text(int(d.target))
  var w=bold.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+52.
  bevel(640.-w*.5,y+84,w,36,8,Color("182c37f7"),Color("091a27f5"),LINE,1.)
  tx(msg,640.,y+108,17,GOLD if win else PAPER,1,1)

func doorstep(d,now):
 if app.reduced_ui_motion() or now-seen_phase_at>1.45 or now-seen_phase_at<0.:return
 var map=app.world_map
 var p=to_local(map.pin(orders.base_index()))+Vector2(0,32)*map.zoom
 var k=smoothstep(0.,1.45,now-seen_phase_at)
 var col=JADE if d.victory else GOLD
 col.a=(1.-k)*.67
 draw_set_transform(p,0.,Vector2(1.,.40))
 draw_arc(Vector2.ZERO,(58.+40.*k)*map.zoom,0,TAU,64,col,2.,true)
 draw_set_transform(Vector2.ZERO)
 if not d.victory:return
 for j in 9:
  var t=k-j*.036
  if t<.035 or t>.615:continue
  jewel(p.x+cos(j*2.4)*62.*map.zoom,p.y-68.*t+sin(j*2.4)*16.,3.*sin(t*PI/.65),GOLD)




# These strips are offline captures of the existing battlefield rigs.
# 42B troop height 95 × .37. At rest the commander is twice the new troop height.
const RANK_SCALE=.37*1.20
const COMMANDER_HEIGHT=95.*RANK_SCALE*2.

var unit_tap_area=Rect2()
func rank_step():
 if step_gap>0. or not app.world_map_open or app.modal or not app.application_active:return
 step_gap=3.0
 app.audio.cue("field_troops")
func touch_party(at):
 if page!="" or not shown or not orders.phase() in ["out","back"] or not unit_tap_area.has_point(to_local(at)):return false
 toggle_squad()
 return true

const LeaderRing=preload("res://scripts/han137/rings.gd")
const LeaderFrames=preload("res://scripts/atlas212/leader_frames.json")
var leader_pages=[]
var floor_lights=[]
func init_leaders():
 for ally in [true,false]:
  var light=LeaderRing.create(ally)
  light.z_index=-1
  add_child(light)
  light.hide()
  floor_lights.append(light)

func ground_mark(p,k,own,opacity):
 var glow=floor_lights[0 if own else 1]
 glow.position=pose_frame*p
 glow.scale=Vector2(300,147)*k*squad_k/glow.texture.get_size()
 glow.modulate.a=opacity
 glow.visible=opacity>.01
 field_tx(p,0.,Vector2(1.,.40))
 for i in range(6,0,-1):
  draw_circle(Vector2.ZERO,(13.+6.*i)*k,Color(.13,.07,.02,.07*opacity),true,-1,true)
 field_tx(Vector2.ZERO)

# All units sample the same local timeline. Persistent combat is advanced by March.
const HEAD=COMMANDER_HEIGHT/123.
const WING=HEAD*.5
var trace_pos=Vector2.ZERO
var trace_foe=Vector2.ZERO
var trace_wing=Vector2.ZERO
var trace_age=0.
func body(key,idx,p,k,mirror,alpha=1.,wash=Color.WHITE):
 if alpha<.004:return
 if leader_pages.is_empty():
  for j in 2:leader_pages.append(load("res://scripts/atlas212/leader_%d.res"%j))
 var clip=LeaderFrames.data[key]
 var v=clip[clampi(roundi(idx),0,clip.size()-1)]
 field_tx(p,0.,Vector2(mirror*k,k))
 wash.a=alpha
 draw_texture_rect_region(leader_pages[int(v[9])],Rect2(Vector2(v[4],v[5]),Vector2(v[2],v[3])),Rect2(v[0],v[1],v[2],v[3]),wash)
 field_tx(Vector2.ZERO)

func dust(p,age,amount,dir):
 if amount<.02 or app.reduced_ui_motion():return
 for j in 5:
  var u=fposmod(age*.96+j*.213,1.)
  var v=p+Vector2(-dir*(6.+u*(15.+3.*j)),4.*sin(j*5.)-u*9.)
  var col=Color(.98,.85,.54,.145*amount*sin(PI*u))
  draw_circle(v,2.2+u*6,col,true,-1,true)
  draw_circle(v+Vector2(-dir*2,-4),1.15,col.lightened(.5),true,-1,true)

func flank(p,dir,slot,own,clock,patrol,alpha,attack=-1.,tilt=0.):
 if alpha<.01:return
 var c=AZURE if own else SCARLET
 c.a=alpha*.84
 field_tx(p,0.,Vector2(1,.40))
 draw_circle(Vector2.ZERO,13,Color(.10,.06,.02,.28*alpha),true,-1,true)
 draw_arc(Vector2.ZERO,10,.05,PI-.05,15,c,1.6,true)
 field_tx(Vector2.ZERO)
 var key="Sentry"
 var tick=fposmod(clock*.67+slot*.28,1.)*83.
 if patrol:
  key="Patrol"
  tick=fposmod(clock*.72+.11*slot+.018*sin(clock*1.7+slot),1.)*60.
 if attack>=0:
  key="Guard"
  tick=attack
 var shade=Color("d3f6ff") if own else Color("ffcfba")
 body(key,tick,p+Vector2(-dir*tilt*5.,tilt*4.),WING,-dir,alpha,shade)

func field_anchor(goal):
 var left=to_local(app.safe).x
 var bottom=to_local(Vector2(app.w,app.h)-app.safe).y
 var p=goal+Vector2(52. if orders.record().get("target")==1 else 0.,219.)*(app.world_map.zoom/FIELD_DEFAULT)
 if home_pan>=0.:return p
 p.y=clampf(p.y,to_local(app.safe).y+323.,bottom-164.)
 p.x=clampf(p.x,left+188.,1280.-left-188.)
 return p

func curve(a,b,f):
 var bend=Vector2(0.,-minf(56.,a.distance_to(b)*.17))
 return a.lerp(b,f)+bend*(4.*f*(1.-f))

func road(a,b,t,age,alpha):
 if alpha<=.01:return
 var path=PackedVector2Array()
 var seen=PackedVector2Array()
 for j in range(33):
  path.append(curve(a,b,j/32.))
  seen.append(curve(a,b,t*j/32.))
 draw_polyline(path,Color(.16,.085,.04,.42*alpha),4.,true)
 for j in range(0,32,2):
  draw_line(path[j],path[j+1],Color(1.,.88,.55,.86*alpha),1.9,true)
 if t>.002:draw_polyline(seen,Color(.99,.75,.27,.9*alpha),2.2,true)
 if not app.reduced_ui_motion():
  for j in 3:
   var u=fposmod(age*.09+j/3.,1.)
   var pos=curve(a,b,u)
   draw_circle(pos,3.1,Color(1.,.93,.59,.23*alpha),true,-1,true)
   draw_circle(pos,1.7,Color(1.,1.,.86,.9*alpha),true,-1,true)

func wing_offset(j,dir,ready):
 var col=Vector2([-39.,-46.,-71.][j],[-21.,16.,-3.][j])
 var line=Vector2([-23.,-21.,-53.][j],[-36.,23.,-5.][j])
 return col.lerp(line,ready)*Vector2(dir,1.)

func troop_count(n,cap):
 if n<=0:return 0
 if n>=cap:return 3
 return 2 if n>.4*cap else 1

func opposing_arrival(d,center,dir,phase,now):
 var fade=smoothstep(0.,.26,phase)
 var walk=1.-smoothstep(0.,1.,phase)
 var p=center+Vector2(dir*(68.+27.*walk),-1-62.*walk)
 frame_at(center)
 trace_foe=pose_frame*p
 ground_mark(p,.43,false,fade)
 for j in [0,2,1]:
  flank(p+wing_offset(j,-dir,1.),-dir,j,false,now,walk>.045,fade)
 body("Patrol" if walk>.045 else "Sentry",fposmod(now*.65,1.)*60 if walk>.045 else 0.,p,HEAD,dir,fade)

func on_road(d,now,start,goal,dir):
 var outwards=d.phase=="out"
 var length=d.arrive-d.depart
 var age=clampf(now-d.depart,0.,length)
 var remain=length-age
 var reduced=app.reduced_ui_motion()
 var sign_x=dir if outwards else -dir
 var center=field_anchor(goal)
 var home=start+Vector2(dir*38.,79.)*(app.world_map.zoom/FIELD_DEFAULT)
 var target_pos=center+Vector2(-dir*68.,3.)*squad_k
 var f=clampf((age-1.05)/(length-1.68),0.,1.)
 # Smooth only the start and stop to retain a steady march in between.
 var ramp=.045
 if f<ramp:f=f*f/(2.*ramp*(1.-ramp))
 elif f>1.-ramp:f=1.-(1.-f)*(1.-f)/(2.*ramp*(1.-ramp))
 else:f=(f-.5*ramp)/(1.-ramp)
 var from=home if outwards else target_pos
 var dest=target_pos if outwards else home
 var p=curve(from,dest,f)
 var alpha=smoothstep(0.,.45,age) if outwards else smoothstep(.68,1.22,remain)
 var gate=start+Vector2(0.,26.)*app.world_map.zoom
 var entering=0. if outwards else 1.-smoothstep(.62,2.35,remain)
 if not outwards:p=p.lerp(gate,entering)
 var spread=smoothstep(.08,1.25,age) if outwards else smoothstep(.12,1.2,remain)
 var ready=1.-smoothstep(.35,2.75,remain if outwards else age)
 var pace=age if not reduced else 0.
 var sign_step=sign_x
 if not outwards and not d.victory and age<.68 and d.has("start"):
  var last=d.duplicate()
  last.phase="fight"
  draw_skirmish(last,now,goal,dir)
  return
 var spin=not outwards and (d.victory and age<.76 or not d.victory and age<1.44) and not reduced
 if spin and age<.38:sign_step=dir
 if outwards:p+=Vector2(-dir*35,-40)*(1.-spread)
 trace_pos=p
 var w=maxf(34.,34.*squad_k)
 unit_tap_area=Rect2(p-Vector2(w,COMMANDER_HEIGHT*squad_k+10),Vector2(w*2,COMMANDER_HEIGHT*squad_k+27))
 road(from,dest,f,pace,alpha*smoothstep(.15,1.45,age)*smoothstep(.1,3.,remain))
 frame_at(p)
 if not outwards and remain<2.35 and not reduced:
  var land=1.-remain/2.35
  var glow=sin(PI*land)
  draw_set_transform(gate,0.,Vector2(1.,.40))
  for j in 4:draw_circle(Vector2.ZERO,22.+j*8.,Color(1.,.81,.31,.085*glow),true,-1,true)
  draw_arc(Vector2.ZERO,46.+land*13.,0,TAU,48,Color(1.,.84,.41,.55*glow),1.4,true)
  field_tx()
 ground_mark(p,.43,true,alpha)
 if step_gap>2.49 and not reduced:
  var touch=clampf((3.-step_gap)/.51,0.,1.)
  field_tx(p,0.,Vector2(1.,.45))
  draw_arc(Vector2.ZERO,39.+22.*touch,0.,TAU,48,Color(.49,.93,1.,.63*(1.-touch)),1.6,true)
  field_tx(Vector2.ZERO)
 if outwards and remain<2.8:
  opposing_arrival(d,center,dir,1.-remain/2.8,pace)
  frame_at(p)
 var n=troop_count(d.left,d.size)
 var rotate=1. if outwards else smoothstep(.08,1.35,age)
 for j in [0,2,1]:
  if j>=n:continue
  var off=wing_offset(j,sign_x,ready)
  if rotate<1.:
   off.x*=2.*rotate-1.
   off.y+=(-21. if j!=1 else 21.)*sin(PI*rotate)
  var gather=smoothstep(.12*j,1.+.12*j,age if outwards else remain)
  var pos=p+off*(.22+.78*gather)
  var rank_alpha=alpha*gather
  if not outwards and remain<2.5:
   var delay=[.22,.39,.57][j]
   var lane=1.-smoothstep(.62,2.35,remain+delay)
   var behind=curve(from,dest,f).lerp(gate,lane)
   pos=behind+off*(1.-lane)
   rank_alpha=smoothstep(.68,1.18,remain+delay)
  if not reduced:pos+=Vector2(1.1*sin(pace*3+j),.65*sin(pace*2+j))*(1.-ready)
  if j==0:trace_wing=pose_frame*pos
  flank(pos,sign_step,j,true,pace,not reduced and (not outwards or remain>.30),rank_alpha)
 var stride=fposmod((pace-.76)*.63+39./64.,1.)*64.
 if reduced:stride=0.
 if spin:body("About",31.*maxf(0.,age-(0. if d.victory else .68))/.76,p,HEAD,dir,alpha)
 elif outwards and remain<.35:body("HanBasicA",0,p,HEAD,dir,alpha)
 else:body("HanCarry",stride,p,HEAD,sign_x,alpha)
 dust(p,pace,.78*spread*alpha*(1.-ready),sign_x)
 end_frame()
 if squad_sheet and not reduced and alpha>.02:
  var orbit=1.-fposmod(age*.76,1.)
  draw_set_transform(p,0.,Vector2(1.,.45))
  draw_arc(Vector2.ZERO,42.+(1.-orbit)*22.,0.,TAU,48,Color(.48,.85,1.,orbit*.61*alpha),1.55,true)
  draw_set_transform(Vector2.ZERO)
 if outwards and remain<.45:
  heads(center,dir,d.left,d.right,d,-1.)
 march_clock(d,now)
 if not outwards and not d.victory and age<4.:field_report(d,now,false)

func heads(center,dir,count,enemies,d,age):
 var y=center.y-44.-96.*squad_k
 unit_bar(Vector2(center.x-dir*maxf(66.,69.*squad_k),y),true,count,d.size,ALLY.title,age)
 if enemies>0 or (age>=0. and age<.46):unit_bar(Vector2(center.x+dir*maxf(66.,69.*squad_k),y),false,enemies,d.enemy,DEFENDER.title,age)


func unit_bar(p,own,num,cap,label,age):
 var tint=AZURE if own else SCARLET
 var ink=Color("0a1822ed")
 var x=roundi(p.x)-61
 var y=roundi(p.y)
 var power=clampf(float(num)/maxi(1,cap),0.,1.)
 bevel(x,y,122,36,6,ink,Color("0c1923f8"),Color("799dae") if own else Color("ae745c"),1.15)
 tx(label,x+9,y+19,16,tint)
 tx("%d / %d"%[num,cap],x+113,y+19,16,PAPER,1,2)
 var a=Color("238ec9") if own else Color("d84236")
 var b=Color("8ce9ff") if own else Color("ff9c77")
 draw_rect(Rect2(x+8,y+24,106,6),Color("394048"))
 if age>=0. and age<.54 and not app.reduced_ui_motion():
  var old=minf(1.,power+float(losses[0 if own else 1])/cap)
  draw_rect(Rect2(x+8,y+24,106*lerpf(old,power,smoothstep(.08,.49,age)),6),Color("ffe4a9"))
 if power>0.:
  draw_rect(Rect2(x+8,y+24,106*power,6),a)
  draw_rect(Rect2(x+8,y+24,106*power,2),b)
 for i in range(1,int(cap)):line(x+8+i*106./cap,y+24,x+8+i*106./cap,y+30,Color("12171885"),1.)

func blade_sweep(key,idx,p,k,dir):
 var last=roundi(idx)
 if not ((last>=15 and last<=26) or (last>=50 and last<=61)):return
 var first=maxi(13 if last<28 else 48,last-6)
 var frames=LeaderFrames.data[key]
 var poly=PackedVector2Array()
 for j in range(first,last+1):
  var row=frames[j]
  poly.append(p+Vector2(row[6]*dir,row[7])*k)
 var path=PackedVector2Array([poly[0]])
 for i in range(poly.size()-1):
  for h in range(1,5):
   path.append(poly[i].cubic_interpolate(poly[i+1],poly[maxi(0,i-1)],poly[mini(poly.size()-1,i+2)],h*.25))
 poly=path
 for j in range(1,poly.size()):
  var w=float(j)/poly.size()
  var a=poly[j-1]
  var b=poly[j]
  var fade=1.-smoothstep(19.,26.,idx) if last<28 else 1.-smoothstep(54.,61.,idx)
  draw_line(a,b,Color(.06,.65,1.,.22*w*fade),8.*w+1.,true)
  draw_line(a,b,Color(.23,.83,1.,.75*w*fade),3.5*w+.7,true)
  draw_line(a,b,Color(.88,1.,1.,.96*w*fade),1.5*w+.25,true)

func swing_sample(u):
 # The first pass is a bind, the second carries the simulated hit.
 var x=[0.,.17,.26,.38,.48,.57,.67,.79,.88,.943,1.,1.06,1.14,1.235,1.28]
 var y=[0.,0.,0.,5.,12.,18.,27.,36.,44.,49.,53.,58.,68.,78.,80.]
 for i in range(1,x.size()):
  if u<=x[i]:return lerpf(y[i-1],y[i],clampf((u-x[i-1])/(x[i]-x[i-1]),0,1))
 return 80.

func pulse(t,a,b,c):
 return smoothstep(a,b,t)*(1.-smoothstep(b,c,t))

func wings(center,dir,own,d,n,age,u,seconds,travel,beat_end,front):
 var count=troop_count(n,d.size if own else d.enemy)
 var old=troop_count(n+losses[0 if own else 1],d.size if own else d.enemy) if age>=0. else count
 var reduced=app.reduced_ui_motion()
 for j in ([1] if front else [0,2]):
  if j>=maxi(count,old):continue
  var gone=j>=count
  var fade=1.-smoothstep(.06,.48,age) if gone else 1.
  if fade<=0.:continue
  var offset=wing_offset(j,dir,1.)
  var pos=center+Vector2(-dir*68.,3 if own else -1)+offset
  var drive=0.
  var index=-1.
  var hit=0.
  if not reduced:
   var delay=[.0,.138,.21][j]+(.022 if not own else 0.)
   var w=u-delay
   var advance=pulse(w,.29,.55,.89)
   var flurry=pulse(w,.70,.93,1.19)
   if j!=2:
    drive=advance if j==0 else flurry
    var h=(w-.55 if j==0 else w-.93)
    if absf(h)<.19:index=lerpf(0.,38.,smoothstep(-.19,.0,h)) if h<0. else lerpf(38.,70.,smoothstep(0.,.19,h))
    pos.x+=dir*((absf(offset.x)+42.)*drive+travel*.74*(1.-drive))
    pos.y+=(-5 if j==0 else 4)*drive
   else:
    pos.x+=dir*(travel+9.*advance)
   if age>=0.:
    hit=pulse(age,.0,.10,.42)
    pos.x-=dir*hit*(9 if beat_end else 4)
   if gone:pos.x-=dir*13.*smoothstep(0.,.46,age)
  if j==0 and own:trace_wing=pose_frame*pos
  flank(pos,dir,j,own,seconds,drive>.03 and index<0,fade,index,hit)

func draw_skirmish(d,now,goal,dir):
 var center=field_anchor(goal)
 var battle=d.phase=="fight"
 var won=d.phase=="won"
 var side=March.fight(d,now) if battle else d
 var reduced=app.reduced_ui_motion()
 var age=now-hit_at
 var fresh=(won or battle) and age>=0. and age<.72
 var seconds=maxf(0.,now-d.start) if battle or won else 0.
 var t=rhythm(d,seconds) if battle or won else 0.
 if won and age>=2.:t=0.
 var cycle=maxi(0,floori(t-.28))
 var u=t-cycle
 if won and not fresh:u=0.
 var key="HanBasicB" if cycle%2 else "HanBasicA"
 var idx=swing_sample(u)
 var thrust=0.
 var jab=0.
 if u>=.28 and u<.79:jab=lerpf(0.,38.,smoothstep(.28,.57,u)) if u<.57 else lerpf(38.,70.,smoothstep(.57,.79,u))
 elif u>=.79:jab=lerpf(0.,38.,smoothstep(.79,.997,u)) if u<1. else lerpf(38.,70.,smoothstep(1.,1.18,u))
 var power=(cycle+1)%4==0
 if not reduced:thrust=29.*pulse(u,.34,.57,.79)+(32. if power else 30.)*pulse(u,.81,1.,1.24)
 var recoil=pulse(age,0.,.108,.43) if fresh and not reduced else 0.
 var volley=fresh and d.tick<1.5 and absf(rhythm(d,hit_at-d.start)-roundf(rhythm(d,hit_at-d.start)))>.01
 if volley:recoil*=.25
 var a=center+Vector2(-dir*(68.-thrust+recoil*5.),3)
 var b=center+Vector2(dir*(68.-thrust+recoil*(11. if heavy_hit else 6.)),-1)
 var opacity=1. if not won else (1.-smoothstep(.12,.64,age) if fresh else 0.)
 if won and fresh and not reduced:b.x+=dir*27.*smoothstep(0.,.56,age)
 frame_at(center)
 trace_pos=pose_frame*a
 trace_foe=pose_frame*b
 trace_age=seconds
 ground_mark(a,.43,true,1.)
 if opacity>.01:ground_mark(b,.43,false,opacity)
 var loss_age=age if fresh else -1.
 for own in [true,false]:
  wings(center,dir if own else -dir,own,d,side.left if own else side.right,loss_age,u,seconds,thrust,heavy_hit,false)
 if opacity>.01:
  if won and not reduced:body("Stagger",lerpf(10.,41.,smoothstep(.01,.66,age)),b,HEAD,dir,opacity)
  elif jab>0. and jab<70.:body("Guard",jab,b,HEAD,dir,opacity)
  else:body("Sentry",fposmod(seconds*60.,84.),b,HEAD,dir,opacity)
 body(key,idx,a,HEAD,dir)
 if not reduced and (battle or fresh):
  blade_sweep(key,idx,a,HEAD,dir)
  if jab>=30. and jab<48. and opacity>.2:
   var point=b+Vector2(-dir*55.,-30.)
   var strength=pulse(jab,30.,38.,48.)
   for z in 3:draw_line(point,point+Vector2(dir*32,-11),Color(1.,.69+.12*z,.23+.29*z,(.17+z*.26)*strength),[6.,3.,1.1][z],true)
  if u>.53 and u<.62:
   field_tx(center+Vector2(0,-59),0,Vector2.ONE*.23)
   impact(Vector2.ZERO,(u-.53)/.09,false)
   field_tx(Vector2.ZERO)
  if u>.535 and u<.65:
   field_tx(center+Vector2(0,-37),0,Vector2.ONE*.33)
   impact(Vector2.ZERO,(u-.535)/.115,false)
   field_tx(Vector2.ZERO)
  dust(a,seconds,thrust*.018,dir)
  dust(b,seconds+.5,thrust*.018*opacity,-dir)
 for own in [true,false]:
  wings(center,dir if own else -dir,own,d,side.left if own else side.right,loss_age,u,seconds,thrust,heavy_hit,true)
 if fresh:
  var contact=Vector2(dir*3,-34) if not volley else Vector2(dir*8,-54 if previous_turn%2==0 else 7)
  field_tx(center+contact,0.,Vector2.ONE*(.19 if volley else (.62 if heavy_hit else .42)))
  if heavy_hit and not volley:strike(Vector2.ZERO,age/.36,true)
  else:impact(Vector2.ZERO,age/.26,false)
  field_tx(Vector2.ZERO)
 end_frame()
 if fresh:
  for i in 2:
   if losses[i]<=0:continue
   var alpha=1.-smoothstep(.33,.64,age)
   var pos=center+Vector2(dir*(118 if i else -118),-64.-14.*smoothstep(.0,.41,age))*squad_k
   var color=PAPER if i else SCARLET
   color.a=alpha
   if alpha>.01:
    draw_circle(pos,15,Color(.06,.09,.11,.82*alpha),true,-1,true)
    tx("−%d"%losses[i],pos.x,pos.y+6,16,color,1,1)
 heads(center,dir,side.left,side.right,d,loss_age)
 if won and not fresh:field_report(d,now,false)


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

func party(d,now):
 var map=app.world_map
 squad_k=squad_scale(map.zoom)
 var state=d.phase
 var f=clampf((now-d.depart)/(d.arrive-d.depart),0.,1.)
 var start=to_local(map.size*.5+((Vector2(d.home[0],d.home[1])-Vector2.ONE*.5)*map.span()-map.center)*map.zoom)
 var goal=to_local(map.size*.5+((Vector2(d.goal[0],d.goal[1])-Vector2.ONE*.5)*map.span()-map.center)*map.zoom)
 if state in ["out","back"]:
  on_road(d,now,start,goal,1 if goal.x>=start.x else -1)
  return
 draw_skirmish(d,now,goal,1 if goal.x>=start.x else -1)

var pending_six:=false
var chapter_trip:=false
var supply_site:=0
var supply_amount:=0
const SUPPLY_NAMES=["곡식","목재","석재"]

func supply_text(site,amount=-1):
 var spec=orders.supply(site)
 if spec.is_empty():return ""
 return "%s  +%d"%[SUPPLY_NAMES[March.RESOURCES.find(spec[0])],spec[1] if amount<0 else amount]

func celebrate(site,previous):
 supply_site=site
 var spec=orders.supply(site)
 supply_amount=0 if spec.is_empty() else int(app.model.state[spec[0]])-int(previous[spec[0]])
 pact_camera=app.world_map.center
 pact_zoom=app.world_map.zoom
 pact_before=int(previous[spec[0]]) if not spec.is_empty() else 0
 pact_stock=pact_before+supply_amount
 if not spec.is_empty():pact_receipts[site]=[spec[0],supply_amount]
 joining=PACT_END
 pending_six=true
 app.world_map.clear_input()
 buttons.clear()
 settle_claim()

func comparison(foot):
 for i in [1,2]:
  var x=151+(i-1)*448
  var y=foot-29
  var k="choice"+str(i)
  var down=pressed==k and not drag
  var q=orders.quote(app.world_map.location(0),app.world_map.location(i))
  var spec=orders.supply(i)
  var accent=JADE if i==1 else GOLD
  buttons[k]=Rect2(x,y,428,107)
  box(x+2,y+5,426,103,Color("05101bbb"),Color.TRANSPARENT,13,true)
  bevel(x,y,428,107,13,Color("335562") if down else Color("1c3444fc"),Color("0b1a28fc"),GOLD if down else Color("caa66d"),1.5)
  line(x+15,y+4,x+413,y+4,Color("ffedb644"))
  medallion(x+53,y+53,ICON[March.RESOURCES.find(spec[0])],49,down)
  tx(NAMES[i],x+104,y+43,24,PAPER)
  tx(supply_text(i),x+391,y+42,21,accent,1,2)
  tx("수비 %d명    ·    행군 %s"%[orders.rules.defenders[i-1],clock_label(q.out)],x+104,y+80,18,DIM)
  tx("정찰  〉",x+400,y+80,17,GOLD,1,2)

# Presentation only. Never write or replay an award here.
const PACT_END=4.8
var pact_camera=Vector2.ZERO
var pact_zoom=1.
var pact_before=0
var pact_stock=0
var pact_receipts={}
func pact_time():
 if not pending_six or joining<=0. or app.reduced_ui_motion():return PACT_END
 return PACT_END-joining

func settle_claim():
 var m=app.world_map
 if not app.world_map_open:return
 var t=pact_time()
 var u=smoothstep(0.,.96,t)*(1.-smoothstep(1.26,2.95,t))
 var center=(m.location(supply_site)-Vector2(.5,.5))*m.span()
 var z=lerpf(pact_zoom,1.,smoothstep(.0,2.9,t))
 m.zoom=lerpf(z,1.53,u)
 m.center=pact_camera*(1.-smoothstep(0.,.96,t))+center*u
 m.clamp_camera()
 m.queue_redraw()

func standard(n,p,team,site):
 var t=pact_time() if team and supply_site==site else PACT_END
 var blue=team and t>=.55
 var shift=0.
 if t<1.16:shift=52.*smoothstep(.18,.54,t)*(1.-smoothstep(.55,1.11,t))
 var cloth=(1.-.73*shift/52.)
 var c=Color("126090") if blue else Color("ab3323")
 var shade=Color("0b3856") if blue else Color("732021")
 var rim=Color("ffdc88")
 n.draw_line(p+Vector2(0,91),p,Color("432618"),4.5,true)
 n.draw_line(p+Vector2(-1,90),p,Color("dfad61"),1.45,true)
 var a=p+Vector2(0,shift)
 var flap=sin(t*12.)*5.*(1.-smoothstep(.99,1.8,t))
 var pts=PackedVector2Array()
 var h=32.*cloth
 for q in [Vector2(0,0),Vector2(23,1),Vector2(47,-2+flap),Vector2(64,flap),Vector2(51,15+flap),Vector2(63,32+flap),Vector2(45,30+flap),Vector2(23,33),Vector2(0,32)]:
  pts.append(a+q*Vector2(.42+.58*cloth,cloth))
 n.draw_colored_polygon(pts,c)
 n.draw_colored_polygon([pts[1],pts[2],pts[6],pts[7]],shade.lerp(c,.38))
 pts.append(pts[0])
 n.draw_polyline(pts,rim,1.5,true)
 var sun=a+Vector2(17.*(.42+.58*cloth),h*.5)
 n.draw_circle(sun,4.9*cloth,rim,true,-1,true)
 if cloth>.6:
  for j in 8:
   var dir=Vector2.from_angle(j*PI*.25)
   n.draw_line(sun+dir*6.5*cloth,sun+dir*10.6*cloth,rim,2.,true)
 n.draw_circle(p,4.2,rim,true,-1,true)
 var glow=smoothstep(.55,.89,t)*(1.-smoothstep(.89,1.56,t))
 if glow>.005:
  for i in range(7,0,-1):n.draw_circle(p,i*5.,Color(1.,.76,.24,.067*glow),true,-1,true)
  for dir in [Vector2(0,1),Vector2(.76,0)]:
   n.draw_line(p-dir*26.*glow,p+dir*26.*glow,Color(1.,.94,.69,glow),3.,true)

func supply_banner():
 if supply_site==0:return
 var t=pact_time()
 var x=640.
 var y=to_local(Vector2(app.w,app.h)-app.safe).y-111.+23.*(1.-smoothstep(.51,.87,t))
 if t<.51:return
 var c=Color("88e3d5")
 var final=supply_site==3
 var spec=orders.supply(supply_site)
 if spec.is_empty():return
 var art=ICON[March.RESOURCES.find(spec[0])]
 var title=NAMES[supply_site]+(" 통합" if final else " 합류")
 var x0=x-323.
 box(x0+6,y+6,634,83,Color("0c1d285e"),Color.TRANSPARENT,15,true)
 bevel(x0,y,646,85,14,Color("1e3f4afc"),Color("091827fa"),Color("e8bb71"),1.5)
 line(x0+17,y+4,x0+629,y+4,Color("ffe6a14a"))
 for end in [x0+11,x0+635]:jewel(end,y+42,3,GOLD)
 var center=Vector2(x0+53,y+43)
 draw_circle(center,28,Color("102634"),true,-1,true)
 draw_arc(center,28,0,TAU,56,GOLD,1.2,true)
 for j in 12:
  var z=Vector2.from_angle(j*TAU/12.)
  draw_line(center+z*21,center+z*24,Color("e8c8878f"),1.5,true)
 draw_line(center+Vector2(-8,-14),center+Vector2(-8,14),GOLD,2.,true)
 draw_colored_polygon([center+Vector2(-7,-12),center+Vector2(14,-12),center+Vector2(9,-5),center+Vector2(14,2),center+Vector2(-7,2)],GOLD)
 tx(title,x0+98,y+38,25,PAPER)
 tx("물길이 하나로 이어졌습니다" if final else "강나루로 가는 길이 열렸습니다",x0+98,y+64,16,c)
 line(x0+329,y+16,x0+329,y+69,Color("a4916f80"))
 var delta=supply_amount
 var step=smoothstep(1.79,3.01,t)
 var qty=pact_stock
 var ix=x0+366
 img(art,ix,y+43,44)
 var label=SUPPLY_NAMES[March.RESOURCES.find(spec[0])]
 tx("첫 보급  ·  "+label,x0+399,y+34,16,DIM)
 tx("+"+str(delta) if delta>0 else "한도 도달",x0+616,y+36,22,GOLD,1,2)
 tx(str(pact_before),x0+399,y+65,22,PAPER)
 var ax=x0+492
 line(ax,y+56,ax+23,y+56,GOLD,1.8)
 line(ax+17,y+51,ax+23,y+56,GOLD,1.8)
 line(ax+17,y+61,ax+23,y+56,GOLD,1.8)
 tx(str(qty),x0+616,y+65,23,c,1,2)
 if step>0. and step<1.:
  line(ix-13,y+80,ix-13+264.*step,y+80,Color("99faddaa"),1.45)

func land_note():
 var data=pact_receipts.get(landmark,[])
 if data.is_empty():return false
 var row_y=459
 img(ICON[March.RESOURCES.find(data[0])],962,row_y-5,32)
 tx("첫 보급  ·  "+SUPPLY_NAMES[March.RESOURCES.find(data[0])],988,row_y+2,18,DIM)
 tx("+"+str(data[1]) if data[1]>0 else "보유 한도",1203,row_y+3,20,GOLD,1,2)
 return true



var chapter_art:Texture2D
func chapter_card():
 if not chapter_art:chapter_art=load("res://assets/ui/forest-selection-preview/Ch06.png")
 var done=orders.integrated()
 var missing=app.chapter_six_lock(true)
 var legacy=not done and missing.is_empty()
 var x=242
 var y=138
 box(x-4,y-4,804,452,Color("08131e"),Color("b08b57"),15,true)
 bevel(x,y,796,444,10,Color("193746"),Color("0a1927"),GOLD,1.3)
 if chapter_art:
  var w=chapter_art.get_width()
  var h=chapter_art.get_height()
  var source=Vector2(w,minf(h,w*184./778.))
  var art=Rect2(x+9,y+9,778,184)
  draw_texture_rect_region(chapter_art,art,Rect2(0,(h-source.y)*.43,source.x,source.y))
  var fade=PackedColorArray([Color("050f1a33"),Color("050f1a33"),Color("0a1a27ff"),Color("0a1a27ff")])
  draw_polygon([art.position,Vector2(art.end.x,art.position.y),art.end,Vector2(art.position.x,art.end.y)],fade)
 tx("제  6  장",640,y+87,21,GOLD,2,1)
 for sign in [-1,1]:
  line(640+sign*57,y+79,640+sign*143,y+79,GOLD,1.1)
  jewel(640+sign*57,y+79,3,GOLD)
 tx("단군왕검",640,y+153,52,PAPER,2,1)
 var conditions=[app.chapter_one_story_completions().get("ch5-10",false),app.model.chief_level()>=5,done or legacy]
 for i in 3:
  var cx=403+i*237
  var good=conditions[i]
  var color=JADE if good else GOLD
  var label=["5-10 승리","촌장집 Lv.5","마을 통합" if not legacy else "기존 해금"][i]
  var px=cx-bold.get_string_size(label,0,-1,21).x*.5-14
  draw_circle(Vector2(px,y+229),10,color,false,1.5,true)
  if good:draw_polyline([Vector2(px-5,y+229),Vector2(px-1,y+233),Vector2(px+6,y+225)],color,2.,true)
  tx(label,cx+10,y+237,21,color,1,1)
 line(x+59,y+264,x+737,y+264,Color("a7936555"))
 jewel(640,y+264,3,GOLD)
 if missing!="":
  tx(app.chapter_six_hint(),640,y+311,21,GOLD,1,1)
  button("fold","월드맵으로",506,y+347,268,63,false)
 else:
  var tale="두 마을의 곡식이 한 배에 실렸습니다." if done else "기존에 열린 제6장으로 이어집니다."
  if app.chapter_one_story_completions().get("ch6-01",false):tale="6-1 전장을 다시 살펴볼 수 있습니다."
  tx(tale,640,y+310,21,PAPER,1,1)
  button("fold","월드맵에 머물기",365,y+347,249,63,false)
  button("chapter_enter","6-1 전장 보기",644,y+347,272,63,true)

func enter_six():
 if not app.can_switch_map() or app.world_map_open or not app.hunt_stage_is_unlocked(151):return
 app.cancel_task()
 app.gestures.clear()
 app.world.player.direction=Vector2.ZERO
 app.hunt_stage=151
 app.hunt_prey_id=app._hunt_lead_species(151)
 app.show_screen("hunt_select")
