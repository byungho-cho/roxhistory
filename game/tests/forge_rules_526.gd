extends SceneTree
const Rules=preload("res://scripts/forge_rules.gd")
const Screen=preload("res://scripts/equipment_forge.gd")
var safe=Vector2.ZERO
var model
var audio:=DemoSoundscape.new()
var fails:=0
func go_back():pass
func ck(ok:bool,msg:String):
 if not ok:
  fails+=1
  push_error(msg)
func _initialize():run.call_deferred()
func run():
 root.add_child(audio)
 audio.configure(true,true,true,false)
 var store=SaveStore.new("user://forge-test-"+str(Time.get_ticks_usec()))
 model=GameState.new(store)
 ck(model.start_new({},true),"new")
 var state=model.state.duplicate(true)
 state[HuntChapterOneCatalog.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true}
 state[HuntChapterOneCatalog.RECRUITS_KEY]=["han","uram","saebom","gahui","bau"]
 state.gems={}
 state.hero_growth={}
 for id in Rules.COLORS:
  state.gems[Rules.COLORS[id]]=6
  state.hero_growth[id]={"level":3,"xp":0}
 ck(model.commit(state),"setup")
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 var screen=Screen.new()
 screen.app=self
 root.add_child(screen)
 screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 root.size=Vector2i(1280,720)
 await process_frame
 for id in Rules.COLORS:
  screen.choose(id)
  var key=Rules.COLORS[id]
  var count=audio.events.count("craft_enhance")
  screen.enhance(id,0)
  screen.enhance(id,0)
  ck(audio.events.count("craft_enhance")==count+1,"enhance once "+id)
  ck(model.state.gems[key]==5 and model.state.gear_ranks[id]==1,"duplicate "+id)
  ck(store.load_game().gear_ranks[id]==1,"restore "+id)
  screen.set_process(false)
  screen._process(.45)
  ck(screen.locked and screen.glow.visible,"gleam")
  if screen.locked:screen._process(2.)
  ck(not screen.locked and not screen.glow.visible,"clear")
  ck(not Rules.enhance(model,id,0),"stale")
  ck(Rules.enhance(model,id,1) and Rules.enhance(model,id,2),"upgrade")
  ck(not Rules.enhance(model,id,3),"cap")
  var stats=HeroGrowth.equipped(model.state,id,3)
  var base=HeroGrowth.stats_at(id,3)
  ck(stats.attack==base.attack+3 and stats.skill==base.skill+3 and stats.hp==base.hp,"damage")
  if id=="saebom":ck(stats.wind_bonus==3,"wind")
  if id=="han":ck(stats.chain==base.chain+3,"chain")
  if id=="uram":ck(stats.taunt==roundi(base.skill*.5)+3,"taunt")
 var sample=model.state.duplicate(true)
 sample.hero_growth.han.level=10
 sample.gear_ranks.han=7
 sample.gems.blue=0
 ck(model.commit(sample),"low")
 ck(not Rules.enhance(model,"han",7),"short")
 sample=model.state.duplicate(true)
 sample.gems.blue=1
 ck(model.commit(sample),"ready")
 store.blocked=true
 ck(not Rules.enhance(model,"han",7) and model.state.gems.blue==1 and model.state.gear_ranks.han==7,"rollback")
 store.blocked=false
 ck(Rules.enhance(model,"han",7) and not Rules.enhance(model,"han",8),"8")
 var declined=sample.duplicate(true)
 declined.gear_ranks.han=9
 ck(not store.valid(declined),"invalid rank")
 declined.gems.blue=-1
 ck(not store.valid(declined),"invalid count")
 screen.queue_free()
 audio.stop_effects()
 audio.queue_free()
 model=null
 for i in 20: await process_frame
 await process_frame
 print("FORGE DONE failures ",fails)
 quit(fails)
