extends Node
const EraSkin=preload("res://scripts/dawn210/era_artwork.gd")
const Paths=preload("res://scripts/dawn210/paths9.gd")
var shrine_light:ShaderMaterial
var world
var m
var rails
var land
var barn
var textures={}
var seats=[]
var pads={}
var trail
var running
var task=-1
var queued=[]
var signature=[]
var actors={}
var opening
var waiting=false
var retry=0.
var focus:Vector2
var span=8
var board_at:Vector2
var road_count=0
var obstacles=[]
var base_color:Color

func _ready():
 world=get_parent()
 m=world.model
 base_color=world.terrain_art.self_modulate
 waiting=m.era_phase()=="wave" or m.state.get("dawn210_pending",false) or m.state.get("dawn210_title_due",false)
 land=Node2D.new()
 land.z_index=-15
 world.add_child(land)
 rails=preload("res://scripts/dawn210/rails.gd").new()
 rails.setup(EraSkin.get_tex("Rail"))
 world.add_child(rails)
 barn=Sprite2D.new()
 barn.visibility_layer=2
 world.add_child(barn)
 set_process(false)

func texture(tag):
 if not textures.has(tag):textures[tag]=EraSkin.get_tex(tag)
 return textures[tag]

func refresh():
 var chief=m.building_position("chief")
 var plots=[{"id":"chief","at":chief+Vector2(0,24),"span":8}]
 actors.clear()
 for key in OwnedBuildingUpgrades.keys(m):
  var e=m.lookup_building(key)
  var b=world.building_sprite(key)
  if not is_instance_valid(b):continue
  var kind=e.kind
  var tag=EraSkin.skin(5,kind,int(e.data.get("level",1)),int(e.data.get("style",hash(key))))
  BuildingVisuals.texture(kind,1,true)
  plots.append({"id":key,"at":e.position,"span":VillageLayout.lot_span(kind) if m.fixed_plots() else 4,"kind":kind,"east":e.position.x<chief.x})
  actors[key]=[b,e.position,tag]
  if kind in ["shrine","hearth"]:
   var life=b.get_parent().get_node_or_null("BuildingLifeEffects")
   if life:life.hide()
  if kind=="hearth" and not b.get_parent().has_node("DawnHearth"):
   var fire=preload("res://scripts/dawn210/fire.gd").new()
   fire.name="DawnHearth"
   fire.visibility_layer=2
   b.get_parent().add_child(fire)
 var blocks=[]
 for n in world.resource_layout_view():blocks.append([DemoConfig.point(n.position),62.])
 for job in m.construction_jobs():blocks.append([DemoConfig.point(job.position),117.])
 for prop in world.environment_props:
  if is_instance_valid(prop) and prop.visible and prop.has_node("Footprint") and prop!=world.get_node("ExistingHut") and not world.homes.has(prop):
   blocks.append([prop.position,52.])
 var stamp=[plots.duplicate(true),blocks]
 if stamp!=signature:
  signature=stamp
  obstacles=blocks
  rebuild(plots,chief)
 if waiting:
  rails.hide()
  barn.hide()
  land.hide()
 elif not is_instance_valid(opening):
  settle()
 else:
  opening.animate_buildings()

func preview(b,kind,level,_key):
 BuildingVisuals.apply(b,kind,level,340 if kind=="chief" else 230,true)

func room(at,extent):
 for v in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP*.5,Vector2.DOWN*.5]:
  var point=at+v*extent
  if not VillageLayout.ground_ok(point) or not world.playable_rect().has_point(point):return false
 for item in obstacles:
  if ((item[0]-at)*Vector2(1,2)).length()<extent+item[1]:return false
 return true

func rebuild(plots,chief):
 seats=plots
 for size in ([8] if m.fixed_plots() else [8,6,4]):
  span=size
  focus=chief+(VillageLayout.offset_for("chief") if m.fixed_plots() else Vector2(0,24)) if size==8 else chief
  seats[0].span=size
  seats[0].at=focus
  if room(focus,32*size) and not seats.slice(1).any(func(other):return EraSkin.overlap(seats[0],other)):break
 board_at=focus+Vector2(-102,56)*span/8.
 rails.position=focus
 # Only place a decorative store on a clear verge, away from the main steps.
 for side in [1,-1]:
  var at=chief+Vector2(344*side,-108)
  var test={"id":"granary","at":at,"span":4,"east":side<0}
  if span==8 and room(at,160) and not seats.any(func(b):return EraSkin.overlap(test,b)):
   texture("granary")
   seats.append(test)
   break
 for p in pads.values():p.hide();p.queue_free()
 pads.clear()
 for plot in seats:
  var pad=Sprite2D.new()
  var pad_kind=plot.get("kind",plot.id)
  VillageLayout.Yard.style(pad,pad_kind,4)
  var rect=AssetCatalog.entry(VillageLayout.Yard.pad(pad_kind,4)).alpha_bounds
  pad.scale=Vector2(64,32)*float(plot.span)/Vector2(rect[2],rect[3])
  pad.position=plot.at
  pad.modulate.a=.88
  pad.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  land.add_child(pad)
  pads[plot.id]=pad
 queued=seats.duplicate(true)
 if task<0:start_route()

func start_route():
 running=Paths.new()
 running.water=world.water.polygon.duplicate()
 if m.fixed_plots():running.reserved=VillageLayout.reservations(m)
 running.bounds=world.playable_rect().grow(-16)
 running.obstacles=obstacles.duplicate(true)
 task=WorkerThreadPool.add_task(running.bake.bind(queued))
 queued=[]
 road_count+=1
 set_process(true)

func _process(_dt):
 if task<0 or not WorkerThreadPool.is_task_completed(task):return
 WorkerThreadPool.wait_for_task_completion(task)
 task=-1
 if not queued.is_empty():
  running.free()
  start_route()
  return
 # The optional store must never cut off a playable plot.
 if not running.missed.is_empty() and seats.back().id=="granary":
  seats.pop_back()
  barn.hide()
  pads.granary.hide()
  pads.granary.queue_free()
  pads.erase("granary")
  queued=seats.duplicate(true)
  running.free()
  start_route()
  return
 var replacing=is_instance_valid(trail)
 if replacing:
  land.remove_child(trail)
  trail.queue_free()
 trail=running
 running=null
 trail.activate()
 land.add_child(trail)
 world.update_ground_look()
 if not replacing:
  trail.modulate.a=0.
  trail.create_tween().tween_property(trail,"modulate:a",1.,.42)
 set_process(false)

func try_open(app,dt):
 if not waiting or not app.application_active or app.modal or app.world_map_open or app.map_transition_active or app.choosing_plot or app.village_entry_active() or not is_instance_valid(world.player):return
 if retry>0:
  retry-=dt
  return
 if m.busy or (m.chief_level()!=5 and m.era_phase()!="wave"):return
 if m.era_phase()=="wave":
  var finished=m.state.duplicate(true)
  finished.era253="done"
  if not finished.get("river_intro_seen",false) and finished.get("hunt_ch1_completed",{}).get("ch4-10",false) and not finished.get("hunt_ch1_completed",{}).get("ch5-01",false) and int(finished.get("hunt_entered_chapter",1))<5:
   finished.hunt_last_stage=preload("res://scripts/hunt_chapter_one_catalog.gd").route_id(41)
  if not m.commit(finished):
   retry=1.
   return
  waiting=false
  if not app.era_wave_requested:
   settle()
   return
  app.era_wave_requested=false
  opening=preload("res://scripts/dawn210/opening.gd").new()
  opening.prepare(app,self)
  opening.wave_only=true
  add_child(opening)
  return
 var replay=not m.state.get("dawn210_pending",false)
 if replay and not m.state.get("dawn210_title_due",false):return
 var next=m.state.duplicate(true)
 # Only the title can be retried. Never repeat the upgrade or the building wave.
 if replay:
  next.erase("dawn210_title_due")
 else:
  next.erase("dawn210_pending")
  next.dawn210_title_due=true
 if not m.commit(next):
  retry=2.
  return
 waiting=false
 opening=preload("res://scripts/dawn210/opening.gd").new()
 opening.prepare(app,self,replay)
 add_child(opening)

func _exit_tree():
 if task>=0:
  WorkerThreadPool.wait_for_task_completion(task)
  running.free()
 if is_instance_valid(opening):opening.stop_voices()

func show_plot(i):
 var plot=seats[i]
 if i==0:
  var sprite=world.building_sprite("chief")
  BuildingVisuals.apply(sprite,"chief",m.chief_level(),340,true)
  sprite.global_position=focus
  sprite.global_scale=Vector2.ONE*span/8.
  sprite.self_modulate=Color.WHITE
  rails.visible=span==8
  return sprite
 if plot.id=="granary":
  EraSkin.apply(barn,plot.at,"granary",textures)
  barn.show()
  return barn
 var a=actors[plot.id]
 BuildingVisuals.apply(a[0],plot.kind,int(m.lookup_building(plot.id).data.get("level",1)),230,true)
 a[0].global_position=plot.at
 if a[2]=="shrine":
  if shrine_light==null:
   shrine_light=ShaderMaterial.new()
   shrine_light.shader=preload("res://scripts/dawn210/shrine_glow.gdshader")
  shrine_light.set_shader_parameter("bounce",1.)
  shrine_light.set_shader_parameter("veil",BuildingVisuals.profile98(55))
  a[0].material=shrine_light
 a[0].show()
 return a[0]

func settle():
 world.terrain_art.self_modulate=Color.WHITE if world.clay_enabled else Color(.56,.81,.95)
 land.show()
 land.modulate.a=1.
 barn.hide()
 rails.modulate.a=1.
 for i in seats.size():show_plot(i).modulate=Color.WHITE
 var grid=world.get_node("VillageLayout")
 for node in grid.get_children():
  if node is CanvasItem:node.hide()
 grid.modulate.a=1.
