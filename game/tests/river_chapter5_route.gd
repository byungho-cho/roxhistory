extends SceneTree
# Use an empty isolated APPDATA ending in /storytour/appdata and set ROX_STORY_TEST_PROFILE to that directory. Run with Godot rendering enabled.
const Catalog = preload("res://scripts/hunt_chapter_one_catalog.gd")
var count := 0
var failed := 0
func _initialize() -> void: call_deferred("run")
func ck(ok: bool, what: String) -> void:
 count += 1
 if not ok: failed += 1
 print(("PASS " if ok else "FAIL ") + what)
func run() -> void:
 var safe:=OS.get_environment("APPDATA").replace("\\","/").to_lower()
 var expected:=OS.get_environment("ROX_STORY_TEST_PROFILE").replace("\\","/").to_lower()
 if safe != expected or not safe.ends_with("/storytour/appdata") or DirAccess.dir_exists_absolute("user://progress-main-reset-v339") or FileAccess.file_exists("user://save.json"):quit(90);return
 if safe.is_empty() or not OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(safe+"/"):quit(91);return
 var main_scene:=load("res://scenes/game.tscn") as PackedScene
 if main_scene==null:quit(92);return
 var app=main_scene.instantiate()
 if app.get_script()==null:quit(93);return
 root.add_child(app);await process_frame
 ck(not app.forest_entry_unlocked(),"forest battle locked before 1-10")
 ck(app.model.start_new({},true),"actual profile starts in isolated save")
 ck(not app.hunt_stage_is_unlocked(141),"5-1 locked")
 var wins={}
 for i in 39:wins[Catalog.ALL_KEYS[i]]=true
 app.model.state[Catalog.CLEARS_KEY]=wins
 app.model.state.hunt_cleared=6
 app.hunt_stage=140
 app.record_hunt_win(3)
 ck(app.hunt_stage_is_unlocked(141),"4-10 unlock")
 app.model.state.hunt_entered_chapter=4
 app.model.state.hero_growth={}
 for id in ["han","saebom","uram"]:app.model.state.hero_growth[id]={"level":20,"xp":0}
 await app.enter_game()
 for i in 10:await process_frame
 var hero=app.world.player
 var mid=Vector2(app.w,app.h)*.5
 hero.zoom_at(mid,DemoPlayer.MIN_ZOOM)
 hero.pan_camera(Vector2(50,35),false)
 var before=hero.camera.global_position
 var act=app.gestures
 print("modal ",app.modal," tutorial ",app.tutorial.active()," screen ",app.screen)
 for i in 2:
  var touch=InputEventScreenTouch.new()
  touch.index=i;touch.pressed=true;touch.position=mid+Vector2(130*(2*i-1),0)
  act._input(touch)
 var drag=InputEventScreenDrag.new()
 drag.index=1;drag.position=mid+Vector2(48,0)
 act._input(drag)
 await create_timer(1.1).timeout
 ck(app.world_map_open,"pinch opens map")
 if not app.world_map_open:app.toggle_world_map();await create_timer(1.2).timeout
 await snap("map")
 var m=app.world_map
 var loc=m.pin(0)
 m.zoom_at(loc,1.9)
 ck(m.pin(0).distance_to(loc)<.05,"map zoom anchor")
 m.zoom_at(loc,1.)
 m.enter_village(m.pin(3))
 ck(not app.modal and not m.known(),"hidden node blocked")
 m.join_neighbor(2)
 ck(GameState.new(app.model.store,true).state.get("river_neighbor")==2,"join persisted")
 await snap("overview")
 app.go_back()
 await create_timer(1.2).timeout
 ck(not app.world_map_open and before.distance_to(hero.camera.global_position)<.1,"map back restores camera")
 app.map_toggle.pressed.emit()
 await create_timer(1.1).timeout
 ck(app.world_map_open,"map button opens")
 app.go_back()
 await create_timer(1.1).timeout
 print("restored ",before,app.world.player.camera.global_position)
 app.world.hide();app.hunt_stage=140
 app.show_screen("hunt_select")
 for i in 15:await process_frame
 var preview=app.find_child("ChapterPreview",true,false)
 print("preview ",preview)
 if preview:
  ck(preview.chapter==3,"ch04 entry")
  var e=InputEventScreenTouch.new()
  e.pressed=true;e.position=preview.size*.5+Vector2(160,-307)*preview._scale()
  preview._gui_input(e)
  if preview.chapter==3:preview._gui_input(e)
  print("arrow ",preview.chapter,app.modal,app.hunt_preparing,app.hunt_stage_is_unlocked(141))
  for i in 8:await process_frame
  var film=preview.get_node("ForestFilm")
  ck(film.chapter_number==5 and film.playback.stems.size()==1 and film.playback.cues.size()==0,"intro and single track")
  film.finish(false)
  for i in 4:await process_frame
  ck(app.screen=="hunt_select" and app.hunt_stage==141,"5-1 selection")
  await snap("select")
  e.position=preview.size*.5+Vector2(125,262)*preview._scale()
  preview._gui_input(e)
 else:quit(95);return
 var until=Time.get_ticks_msec()+20000
 while app.screen!="hunt" and Time.get_ticks_msec()<until:await process_frame
 if app.screen!="hunt":print("prep failed");quit(2);return
 var h=app.hunt
 await snap("prep")
 h.arrival_finished=true;h.settle_age=.25;h.start_combat()
 for i in 360:
  h._process(1./60.)
  if is_instance_valid(h.chapter_story_battle):break
 var b=h.chapter_story_battle
 ck(is_instance_valid(b) and h.running,"5-1 combat")
 for i in 1500:
  h._process(.0333)
  if i==75:await snap("fight")
  if i%50==0:await process_frame
  if h.result_shown:break
 for i in 260:await process_frame
 await snap("result")
 print("saved ",GameState.new(app.model.store,true).state.get(Catalog.CLEARS_KEY,{}).get("ch5-01"),app.model.state.get("river_neighbor"))
 ck(h.result_shown and h.rules.outcome=="win","5-1 victory")
 ck(GameState.new(app.model.store,true).state.get(Catalog.CLEARS_KEY,{}).get("ch5-01",false),"5-1 clear persisted")
 ck(app.hunt_stage_is_unlocked(142) and not app.hunt_stage_is_unlocked(143),"5-1 unlocks only 5-2")
 app.hunt_stage=142
 app.show_screen("hunt_select")
 for i in 15:await process_frame
 preview=app.find_child("ChapterPreview",true,false)
 ck(preview.chapter==4 and preview.selected==2 and not preview.has_node("ForestFilm"),"5-2 entry without replaying intro")
 ck(Catalog.story_number(150)==50 and Catalog.story_number(151)==0 and Catalog.encounter(51).is_empty(),"5-10 last stage")
 app.show_screen("relic_codex")
 app.settings.set_value("app","reduce_motion",true)
 var c=app.relic_codex
 c._open_study_book(0)
 c._change_chapter(4)
 ck(c.chapter==4 and c._can_play(),"book replay unlocked")
 await snap("book")
 c._play_record()
 for i in 6:await process_frame
 ck(c.player!=null and c.chapter_record.stems.size()==1,"book playback")
 c._close_record()
 for i in 5:await process_frame
 ck(not c.player and c.chapter==4,"return to book")
 print("checks ",count," failures ",failed)
 quit(failed)

func snap(n):
 for i in 6:await process_frame
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("ROX_STORY_TEST_PROFILE")+"/test-"+n+".png")
