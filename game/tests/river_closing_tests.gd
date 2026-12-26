extends SceneTree
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
var errors:=0
var checks:=0
var app
var output=OS.get_environment("QA566")
func _initialize():run.call_deferred()
func ck(ok,what):
 checks+=1
 if not ok:
  print("FAIL ",what)
  errors+=1
func snap(label):
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_jpg(output+"/"+label+".jpg")
func run():
 if output=="" or not OS.get_user_data_dir().replace("\\","/").begins_with(output+"/qa-"):quit(90);return
 app=load("res://scenes/game.tscn").instantiate()
 root.add_child(app)
 await process_frame
 for path in ["skip","repeat","loss","failed_save","interrupt","complete"]:
  await attempt(path)
 print("DONE checks=",checks," failures=",errors)
 app.queue_free()
 for i in 6:await process_frame
 quit(errors)
func attempt(path):
 print("CHECK ",path)
 if path!="repeat":
  ck(app.model.start_new({},true),"fresh")
  var s=app.model.state.duplicate(true)
  s[Catalog.CLEARS_KEY]={}
  for i in 49:s[Catalog.CLEARS_KEY][Catalog.ALL_KEYS[i]]=true
  s.river_intro_seen=true
  s.hunt_cleared=6
  s[Catalog.INTRO_SEEN_KEY]=true
  s.hero_growth={}
  for id in ["han","saebom","uram"]:s.hero_growth[id]={"level":20,"xp":0}
  ck(app.model.commit(s),"5-9 saved")
 var previous=app.model.state.get("meat",0)
 app.hunt_stage=150
 app.hunt=null
 app.show_screen("hunt")
 for i in 6:await process_frame
 var h=app.hunt
 ck(h.chapter_story_number==50 and h.chapter_closing==null,"5-10 ready")
 h.rules.outcome="loss" if path=="loss" else "win"
 if path!="loss":h.rules.hunter_hp=100
 if path=="failed_save":app.model.store.blocked=true
 h.show_result()
 app.model.store.blocked=false
 for i in 6:await process_frame
 var saved=GameState.new(app.model.store,true).state
 var cleared=path not in ["loss","failed_save"]
 ck(saved[Catalog.CLEARS_KEY].get("ch5-10",false)==cleared,"persistent clear")
 var film=h.chapter_closing
 var expect=path in ["skip","complete","interrupt"]
 ck(is_instance_valid(film)==expect,"eligibility "+path)
 print("CHECK saved ",saved.get("meat",0)," previous ",previous," film ",film)
 if is_instance_valid(film):
  ck(film.playback.stems.size()==1,"one stream")
  ck(abs(film.playback.stems[0].stream.get_length()-32.25)<.05,"audio length")
  ck(h.power_result==null,"no early result")
  film.playback.toggle_user_pause()
  ck(film.video.paused and film.playback.stems[0].stream_paused,"pause")
  film.playback.toggle_user_pause()
  if path=="skip":
   film.toggle()
   ck(not app.settings.get_value("app","sound",true),"mute")
   film.toggle()
   ck(app.settings.get_value("app","sound",false),"restore")
   film.playback.set_suspended(true)
   ck(film.video.paused and film.playback.stems[0].stream_paused,"background")
   film.playback.set_suspended(false)
   await create_timer(.35).timeout
   film.playback._release_fast(true)
   ck(film.playback.held309 and not film.playback.stems[0].playing and h.power_result==null,"skip holds final frame")
   await create_timer(.35).timeout
   film.playback._release_fast(true)
  elif path=="interrupt":film.video.stop()
  else:
   var captured=false
   for i in 2550:
    await process_frame
    if i==180:await snap("map")
    if i==620:await snap("march")
    if i==1810:await snap("victory")
    if film.playback.held309:
     captured=true
     ck(not is_instance_valid(app.record_credits) and h.power_result==null,"creative closing without extra credits")
     await snap("final")
     await create_timer(.35).timeout
     film.playback._release_fast(true)
     break
   ck(captured,"natural end held")
   for i in 60:await process_frame
 for i in 5:await process_frame
 ck(not is_instance_valid(app.record_credits) and not is_instance_valid(h.chapter_closing),"cleared")
 ck(is_instance_valid(h.power_result),"result "+path)
 if is_instance_valid(h.power_result):
  ck(h.power_result.won==(path!="loss"),"outcome")
  var meat=int(h.power_result.reward.get("meat",0))
  ck(saved.get("meat",0)-previous==meat and (meat>0)==cleared,"ordinary payout")
 h.show_result()
 if cleared:ck(app.record_hunt_win(3,h).is_empty(),"duplicate callback")
 var final=GameState.new(app.model.store,true).state
 ck(final.get("meat",0)==saved.get("meat",0) and final[Catalog.CLEARS_KEY]==saved[Catalog.CLEARS_KEY],"no replay payout")
 if path=="complete":
  for i in 100:await process_frame
  await snap("result")
