extends SceneTree
const C=preload("res://scripts/hunt_chapter_one_catalog.gd")
class Owner extends Node:
 var model: GameState
var failures:=0
func check(ok,label):
 print(("FAIL " if not ok else "PASS ")+label)
 if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
 if not OS.get_user_data_dir().replace("\\","/").contains("Atlas165/state/"):quit(91);return
 var dir="user://founder-check-"+str(Time.get_ticks_usec())
 var m=GameState.new(SaveStore.new(dir))
 m.start_new({},true)
 var s=m.state.duplicate(true)
 s.chief_level=5
 s.era253="cards"
 s.hunt_ch1_completed={"ch4-10":true}
 s.hunt_ch1_recruited=["bau"]
 s.hero_growth={"bau":{"level":10,"xp":10}}
 s.tutorial_skipped=true
 check(m.commit(s),"fixture")
 var retained=m.state.duplicate(true)
 var app=Owner.new()
 app.model=m
 var book=load("res://scripts/relic_codex.gd").new()
 book.app=app
 check(not HeroGrowth.owns(m.state,"dangun"),"no grant on preview")
 m.store.blocked=true
 check(not m.era_advance("intro") and m.era_phase()=="cards" and not HeroGrowth.owns(m.state,"dangun"),"write failure")
 m.store.blocked=false
 check(m.era_advance("intro"),"confirm")
 check(not m.era_advance("intro"),"double suppressed")
 var again=GameState.new(SaveStore.new(dir))
 check(again.era_phase()=="intro" and not HeroGrowth.owns(again.state,"dangun") and again.state.hunt_ch1_recruited==["bau"] and again.state.founders162.gojoseon=={"site":"asadal"},"reload site only")
 check(not book.founding_available(),"bond needs both allies")
 var saved=again.state.duplicate(true)
 saved.hunt_ch1_recruited.append("uram")
 check(m.commit(saved) and not book.founding_available(),"no Saebom")
 saved=m.state.duplicate(true)
 saved.hunt_ch1_recruited.append("saebom")
 check(m.commit(saved) and not book.founding_available(),"no bond without Dangun")
 saved=m.state.duplicate(true)
 saved.hunt_ch1_recruited.append("dangun")
 check(m.commit(saved) and book.founding_available(),"old owner retains bond")
 check(m.era_advance("wave") and not m.era_advance("intro"),"resume to wave")
 retained.hunt_ch1_recruited.append("dangun")
 retained.hero_growth.dangun={"level":13,"xp":7}
 retained.founders162={"gojoseon":{"site":"asadal","hero":"dangun","bond":"gaegukseoyak"}}
 retained.hunt_last_stage=146
 retained.hunt_entered_chapter=5
 check(m.commit(retained) and m.era_advance("intro"),"already owned")
 var disk=m.store.load_game()
 check(disk.hunt_ch1_recruited.count("dangun")==1 and HeroGrowth.read(disk,"dangun")==HeroGrowth.read(retained,"dangun") and HeroGrowth.read(disk,"bau")==HeroGrowth.read(retained,"bau") and disk.hunt_last_stage==146 and disk.founders162==retained.founders162,"preserve prior reward and growth")
 check(not HeroGrowth.can_feed(disk,"dangun"),"no unsupported progression")
 book.free()
 app.free()
 quit(failures)
