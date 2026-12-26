extends SceneTree
const March=preload("res://scripts/atlas212/expedition.gd")
const Catalog=March.Catalog
var count=0
var failures=0
func _init():call_deferred("run")
func ck(ok,label):
 count+=1
 if not ok:
  print("FAIL ",label)
  failures+=1
func setup_save(model,region):
 ck(model.start_new({},true),"new")
 var s=model.state.duplicate(true)
 s.region=region
 s[Catalog.CLEARS_KEY]={}
 for i in 40:s[Catalog.CLEARS_KEY][Catalog.ALL_KEYS[i]]=true
 s.hero_growth={"han":{"level":20,"xp":0}}
 s.facilities=[{"kind":"training","level":1,"site":1,"cost":{"wood":30,"stone":20},"uid":"train1"}]
 for key in March.RESOURCES:s[key]=100
 ck(model.commit(s),"FIXTURE "+region)
func load_again(model,policy):
 return March.new(GameState.new(model.store,true),policy)
func scenario(region):
 var model=GameState.new(SaveStore.new("user://"+region))
 setup_save(model,region)
 var policy=March.POLICY.data.duplicate(true)
 var o=March.new(model,policy)
 if not o.unlocked() or not o.level():
  print("FIXTURE bad ",model.store.message)
  return
 ck(o.recruit(1) and not o.recruit(1),"single free")
 o=load_again(model,policy)
 ck(o.standby()==10 and not o.recruit(2),"reload")
 var a=Vector2(.31,.50)
 var b=Vector2(.56,.36)
 for key in March.RESOURCES:
  o.model.state[key]=0
  ck(not o.send(100,1,a,b,0) and o.standby()==10,"short "+key)
  o.model.state[key]=100
 o.model.store.blocked=true
 ck(not o.send(100,1,a,b,0) and o.standby()==10 and o.model.state.grain==100,"failed disk write keeps roster and grain")
 o.model.store.blocked=false
 ck(o.send(100,1,a,b,0),"send")
 if o.phase()!="out":return
 o=load_again(o.model,policy)
 ck(o.phase()=="out" and not o.send(101,1,a,b,0),"reload active")
 for key in March.RESOURCES:ck(o.model.state[key]==100-policy.cost[key],"charge once")
 ck(o.advance(500) and not o.advance(510) and o.phase()=="ready","wait")
 ck(not o.model.state.has("river_neighbor") or not o.model.state.river_neighbor,"arrival separate")
 ck(o.begin(520) and not o.begin(520),"begin once")
 ck(o.skip(521.69) and not o.skip(521.7),"single skip")
 o=load_again(o.model,policy)
 print("RESULT ",o.record().command," ",o.record().foe," ",March.fight(o.record(),1000))
 var saved=o.record().duplicate(true)
 saved.tick=0
 ck(not March.valid(saved),"invalid snapshot")
 ck(o.advance(1000) and o.phase()=="won","actual win")
 if o.phase()!="won":return
 o=load_again(o.model,policy)
 ck(o.phase()=="won" and not o.advance(1001),"reload result")
 ck(o.recall(1001) and not o.recall(1001),"return")
 o=load_again(o.model,policy)
 ck(o.advance(1100) and not o.advance(1200) and o.standby()==o.record().left,"settle")
 o=load_again(o.model,policy)
 ck(o.phase()=="complete" and not o.advance(1201) and o.standby()==o.record().left,"reconnect")
 ck(o.recruit(1201,1,true) and not o.recruit(1201,1,true),"training")
 ck(o.advance(1400) and o.standby()==o.record().left+1,"trained")
 setup_save(model,region)
 o=March.new(model,policy)
 ck(o.recruit(1) and o.send(2,2,a,b,0) and o.record().enemy==9,"second target roster")
 setup_save(model,region)
 model.state.hero_growth.han.level=1
 policy.defenders=[30,30]
 o=March.new(model,policy)
 ck(o.recruit(1) and o.send(2,1,a,b,0) and o.advance(100) and o.begin(101),"defeat setup")
 print("DEFEAT ",March.fight(o.record(),1000))
 ck(o.advance(1000) and o.phase()=="failed" and o.standby()==0,"actual defeat")
 ck(o.acknowledge() and o.recruit(1001,10,true) and o.advance(1300),"retry")
 ck(not o.send(1301,1,a,b,0) and o.send(1301,1,a,b,1),"stale ticket")
 ck(o.advance(1500) and o.begin(1501) and not o.skip(1501),"no cut replay")
func snap(label):
 if DisplayServer.get_name()=="headless":return
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_jpg(OS.get_environment("ATLAS_QA_ROOT")+"/"+label+".jpg")
func touch(node,id,p,down):
 var e=InputEventScreenTouch.new()
 e.index=id
 e.position=p
 e.pressed=down
 if node==root:root.push_input(e,true)
 else:node._input(e)
func pinch(node,center,initial,final):
 touch(node,0,center-Vector2(initial,0),true)
 touch(node,1,center+Vector2(initial,0),true)
 var drag=InputEventScreenDrag.new()
 drag.index=1
 drag.position=center+Vector2(final,0)
 if node==root:root.push_input(drag,true)
 else:node._input(drag)
 drag.index=0
 drag.position=center-Vector2(final,0)
 if node==root:root.push_input(drag,true)
 else:node._input(drag)
 touch(node,0,center-Vector2(final,0),false)
 touch(node,1,center+Vector2(final,0),false)
func run():
 if OS.get_environment("ATLAS_QA_ROOT")=="" or not OS.get_user_data_dir().replace("\\","/").begins_with(OS.get_environment("ATLAS_QA_ROOT")+"/"):quit(91);return
 for region in ["amsa","jeongok"]:scenario(region)
 var app=load("res://scenes/game.tscn").instantiate()
 root.add_child(app)
 await process_frame
 setup_save(app.model,"amsa")
 await app.enter_game()
 for i in 55:await process_frame
 print("READY ",app.can_switch_map()," ",app.atlas.shown," ",app.w," ",app.h)
 await snap("village")
 app.toggle_world_map()
 for i in 70:await process_frame
 ck(app.world_map_open,"open")
 await snap("atlas")
 var hud=app.atlas
 hud.act("train_button")
 await snap("training")
 var btn=hud.to_global(hud.buttons.free.get_center())
 touch(hud,0,btn,true)
 touch(hud,1,btn,true)
 touch(hud,1,btn,false)
 touch(hud,0,btn,false)
 ck(hud.orders.standby()==0,"two fingers cancel")
 touch(hud,0,btn,true)
 touch(hud,0,btn+Vector2(0,160),false)
 ck(hud.orders.standby()==0,"drag off")
 touch(hud,0,btn,true)
 touch(hud,0,btn,false)
 ck(hud.orders.standby()==10,"button")
 hud.act("pick")
 hud.pick(app.world_map.pin(1))
 await snap("confirm")
 ck(hud.back() and hud.orders.standby()==10,"cancel")
 app.toggle_world_map()
 for i in 65:await process_frame
 ck(not app.world_map_open,"return")
 var map=app.world_map
 var middle=Vector2(app.w,app.h)*.5
 app.world.player.zoom_at(middle,DemoPlayer.MIN_ZOOM)
 for i in 6:await process_frame
 var before=app.world.player.camera.global_position
 touch(app.gestures,0,middle-Vector2(100,0),true)
 touch(app.gestures,1,middle+Vector2(100,0),true)
 var drift=InputEventScreenDrag.new()
 drift.index=1
 drift.position=middle+Vector2(38,0)
 app.gestures._input(drift)
 for tick in 22:await process_frame
 var still=hud.progress
 for tick in 15:await process_frame
 ck(app.map_transition_active and still>.25 and still<.75 and is_equal_approx(still,hud.progress),"held pinch stays between scales")
 drift.position=middle+Vector2(100,0)
 app.gestures._input(drift)
 for tick in 16:await process_frame
 ck(hud.progress<.01,"reverse before releasing")
 touch(app.gestures,0,middle-Vector2(100,0),false)
 touch(app.gestures,1,drift.position,false)
 for tick in 26:await process_frame
 ck(not app.world_map_open and not app.map_transition_active and app.world.player.camera.enabled,"reverse remains in village")
 for i in 10:
  if i%2==0:pinch(app.gestures,middle,100,55)
  else:hud.act("zoom_out")
  for frame in 54:await process_frame
  ck(app.world_map_open and not app.map_transition_active,"open "+str(i))
  if i==0:
   pinch(map,middle,220,15)
   ck(is_equal_approx(map.zoom,1.) and not map.country_ready(),"local minimum")
   hud.act("atlas_far")
   for tick in 36:await process_frame
   ck(is_equal_approx(map.zoom,map.FAR) and Rect2(Vector2.ZERO,map.size).has_point(map.pin(0)),"peninsula")
   await snap("peninsula")
   map.overview.ui_root.get_node("Records").pressed.emit()
   await process_frame
   ck(app.modal and is_instance_valid(app.era_view) and app.era_view.book_only,"records over map")
   app.era_view.back()
   await process_frame
   ck(map.overview.visible and not app.modal,"return from records")
   var original=app.model.state.region
   for site in ["jeongok","dongsam"]:
    var pt=map.site_box(site).get_center()
    ck(map.site_at(pt)==site and map.site_at(map.site_point(site))==site,"site "+site)
    touch(root,0,pt,true)
    touch(root,0,pt,false)
    ck(map.overview.selected==site and map.overview.details.title_label.text==RegionCatalog.REGIONS[site].name and map.visiting=="","select "+site)
    for tick in 26:await process_frame
    pt=map.site_box(site).get_center()
    if site=="jeongok":
     touch(root,0,pt,true)
     touch(root,0,pt,false)
    else:pinch(root,pt,45,125)
    for tick in 56:await process_frame
    ck(map.visiting==site and map.visit_depth==1. and app.model.state.region==original,"read only "+site)
    if site=="jeongok":pinch(map,middle,144,34)
    else:hud.back()
    for tick in 56:await process_frame
    ck(map.visiting=="" and app.world_map_open and is_equal_approx(map.zoom,map.FAR),"return "+site)
   map.regional_view()
   ck(is_equal_approx(map.zoom,1.) and map.center.is_zero_approx(),"region restored")
   pinch(map,map.pin(1),42,120)
   ck(not app.map_transition_active,"neighbor")
   map.zoom_at(map.pin(1),1.)
  if i==2 or i==4:
   hud.act("atlas_far")
   for tick in 36:await process_frame
   for wait_step in 120:
    if map.country_ready() and not map.overview.input_blocked():break
    await process_frame
   ck(map.country_ready() and not map.overview.input_blocked(),"atlas ready "+str(i))
   var dest=map.site_box(app.model.state.region).get_center()
   await snap("atlas_home"+str(i))
   if i==2:pinch(root,dest,40,97)
   else:
    for tap in 2:
     dest=map.site_box(app.model.state.region).get_center()
     touch(root,0,dest,true)
     touch(root,0,dest,false)
     for tick in 26:await process_frame
   for tick in 76:await process_frame
  elif i%2==0:hud.act("zoom_home_button")
  else:pinch(map,map.pin(0),42,145)
  for frame in 54:await process_frame
  ck(not app.world_map_open and not app.map_transition_active,"home "+str(i))
  ck(app.world.player.camera.global_position.distance_to(before)<.1,"camera")
  if app.world_map_open:break
  print("MEM ",i," ",OS.get_static_memory_usage())
 app.toggle_world_map()
 for frame in 54:await process_frame
 hud.inspect(1)
 hud.act("send")
 var d=hud.orders.record().duplicate(true)
 if d.has("arrive"):
  var now=Time.get_unix_time_from_system()
  d.arrive=now-1
  d.depart=now-30
  hud.orders.write(d,app.model.state.duplicate(true))
  hud.orders.advance(now)
  hud.act("begin")
  await snap("cut")
  hud.act("skip")
  await snap("battle")
  ck(hud.orders.phase()=="fight","map combat")
 else:ck(false,"no departure")
 print("DONE ",count," failures ",failures)
 app.queue_free()
 for i in 6:await process_frame
 quit(failures)
