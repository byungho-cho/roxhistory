extends SceneTree
const R=preload("res://scripts/stone218/run.gd")
const C=preload("res://scripts/hunt_chapter_one_catalog.gd")
func _initialize(): run.call_deferred()
func run():
 if not OS.get_user_data_dir().contains("RoxLine25Review"):quit(91);return
 var store=SaveStore.new("user://stone"+str(Time.get_ticks_usec()))
 var m=GameState.new(store)
 assert(m.start_new({"debug_unlimited_buildings":false},true))
 assert(not R.begin(m))
 var s=m.state.duplicate(true)
 s[C.CLEARS_KEY]={}
 for i in 40:s[C.CLEARS_KEY][C.ALL_KEYS[i]]=true
 assert(not R.allowed(s))
 assert(BuildingRules.REQUIRED_HQ.shrine==4)
 s.facilities=[{"kind":"shrine","level":1,"uid":"test","site":1,"cost":{"wood":2,"stone":2}}]
 var locked=s.duplicate(true)
 locked[C.CLEARS_KEY].erase("ch4-10")
 assert(not R.allowed(locked))
 s.bangudae_gate_seen=true
 s.hunt_party_selection=["han","uram","saebom"]
 assert(m.commit(s))
 assert(R.CARDS.data.size()==50)
 for key in R.CARDS.data:
  var d={"units":{"a":{"hp":80,"max_hp":100,"shield":0},"b":{"hp":100,"max_hp":100,"shield":0},"c":{"hp":0,"max_hp":100,"shield":0}},"history":[],"effects":{}}
  R.apply_card(d,key)
  assert(d.units.c.hp==0 and d.history.size()==1)
  if key=="HEL-5":assert(d.units.a.hp==100 and d.units.a.shield==10 and d.units.b.shield==30)
  if key.begins_with("ATK") or key.begins_with("GRD"):
   R.apply_card(d,key)
   assert(d.effects[key.left(3)]==2*int(R.CARDS.data[key][3]))
 var regen={"units":{"a":{"hp":50,"max_hp":100,"shield":0}},"history":[],"effects":{}}
 R.apply_card(regen,"REG-3")
 assert(regen.units.a.hp==60)
 R.apply_card(regen,"ATK-1")
 assert(regen.units.a.hp==70)
 assert(R.hit(100,{"BAS":10,"SKL":20,"ATK":5},true,"attack")==115)
 assert(R.hit(100,{"BAS":10,"SKL":20,"ATK":5},true,"skill")==125)
 var trial=GameState.new(SaveStore.new("user://trial"+str(Time.get_ticks_usec())))
 assert(trial.start_new({"debug_unlimited_buildings":true},true))
 assert(R.begin(trial))
 for wave in [1,2,3]:
  var d=trial.state.dungeon_run
  assert(R.choose(trial,d.id,wave,d.offers[1]))
  assert(R.finish(trial,d.id,wave,true,{"han":100,"uram":100,"saebom":100},25))
 assert(not trial.state.has("dungeon_books") and not trial.state.has("dungeon_daily"))
 assert(R.hit(100,{"GRD":40,"WRD":25},false,"special")==50)
 var u={"stone_shield":30}
 assert(R.absorb(u,10)==0 and R.absorb(u,30)==10)
 m.state.dungeon_run={"room":"outside","id":"old"}
 assert(not R.begin(m))
 store.blocked=true
 assert(not R.begin(m,"old") and m.state.dungeon_run.id=="old")
 store.blocked=false
 assert(R.begin(m,"old"))
 var run=m.state.dungeon_run
 assert(R.choose(m,run.id,1,run.offers[0]))
 assert(R.finish(m,run.id,1,false,{},5))
 assert(R.used(m.state,R.today())==0)
 for k in 6:
  assert(R.begin(m))
  for w in range(1,4):
   var d=m.state.dungeon_run
   m=GameState.new(store)
   assert(m.state.dungeon_run.offers==d.offers)
   assert(R.choose(m,d.id,w,d.offers[0]))
   assert(not R.choose(m,d.id,w,d.offers[0]))
   var start=m.state.dungeon_run.duplicate(true)
   m=GameState.new(store)
   assert(m.state.dungeon_run.history==start.history and m.state.dungeon_run.units==start.units)
   var hp={"han":100,"uram":0,"saebom":50}
   if w==3:
    store.blocked=true
    assert(not R.finish(m,d.id,w,true,hp,25))
    assert(R.used(m.state,R.today())==k-1 and m.state.dungeon_run.id==d.id)
    store.blocked=false
   assert(R.finish(m,d.id,w,true,hp,301 if k==0 else 25))
   assert(not R.finish(m,d.id,w,true,hp,5))
   m=GameState.new(store)
   if k==0:break
  assert(not m.state.has(R.SLOT))
  assert(R.used(m.state,R.today())==k)
  if k>0:assert(m.state.dungeon_books[R.ROLE]==k)
 assert(not R.begin(m) and R.used(m.state,"next")==0)
 print("PASS Stone 50 cards, 5 clears, reload, double taps, replacement, loss, timeout")
 quit()
