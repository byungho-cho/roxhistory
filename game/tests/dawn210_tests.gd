extends SceneTree
var bad=0
func check(ok,what):
 print("DAWN ", "PASS " if ok else "FAIL ",what)
 if not ok:bad+=1
func _initialize():
 var m=GameState.new(SaveStore.new("user://dawn_test_%d"%Time.get_ticks_usec()))
 m.start_new()
 var s=m.state.duplicate(true)
 s.built=true;s.reward_claimed=true;s.chief_level=4;s.tutorial_skipped=true
 s.wood=900;s.stone=850;s.diamonds=40;s.debug_fast_build=false
 var now=Time.get_unix_time_from_system()
 check(m.commit(s),"legacy 4")
 check(not m.dawn_capacity({"wood":900,"stone":850}),"overfilled stock cannot bypass capacity")
 var job={"kind":"chief","from":4,"to":5,"cost":{"wood":30,"stone":20},"started_at":now,"finishes_at":now+260.,"clock_duration":260.}
 s=m.state.duplicate(true)
 s.chief_upgrade=job
 check(m.commit(s) and not m.finish_chief_upgrade(now+259.),"running")
 check(m.cancel_upgrade("chief") and m.state.wood==927 and m.state.stone==868 and not m.state.has("dawn210_pending"),"refund")
 check(m.commit(s) and m.finish_chief_upgrade(now+261.),"online completion")
 check(m.store.load_game().get("era253","")=="cards" and not m.finish_chief_upgrade(now+262.),"exactly once")
 check(m.visual_chief_level()==4 and not m.era_advance("intro"),"needs victory")
 var ready=m.state.duplicate(true)
 ready.hunt_ch1_completed={}
 for key in preload("res://scripts/hunt_chapter_one_catalog.gd").ALL_KEYS.slice(0,40):ready.hunt_ch1_completed[key]=true
 check(m.commit(ready) and m.era_ready(),"both conditions")
 check(m.era_advance("intro") and not m.era_advance("intro") and m.visual_chief_level()==4,"choose once")
 check(m.store.load_game().get("era253")=="intro","restore intro")
 check(m.era_advance("wave") and not m.era_advance("wave") and m.visual_chief_level()==5,"wave once")
 check(m.store.load_game().get("era253")=="wave" and m.state.wood==ready.wood and m.state.stone==ready.stone,"recover without charge")
 var done=m.state.duplicate(true)
 done.erase("era253")
 check(m.commit(done) and m.store.load_game().chief_level==5 and not m.store.load_game().has("dawn210_pending"),"legacy 5")
 check(not m.can_upgrade_chief() and not m.instant_upgrade("chief",6),"cap")
 done.chief_level=4;done.dawn210_pending=true
 check(not m.store.valid(done),"bad event")
 done.erase("dawn210_pending");job.to=6;done.chief_upgrade=job
 check(not m.store.valid(done),"bad timer")
 for kind in BuildingRules.KINDS:
  if kind=="chief":continue
  for level in range(1,5):
   var era=load("res://scripts/dawn210/era_artwork.gd")
   var tag=era.skin(5,kind,level)
   check(era.skin(4,kind,level)=="legacy" and tag.begins_with("simple_")==(level<4 and kind!="shrine") and era.get_tex(tag)!=null,kind+str(level))
 check(BuildingVisuals.shrine_texture(4).atlas==preload("res://assets/village588/unit08.png"),"stone shrine icon")
 check(BuildingVisuals.shrine_texture(5).atlas==load("res://assets/village588/unit55.png"),"dawn shrine icon")
 quit(bad)
