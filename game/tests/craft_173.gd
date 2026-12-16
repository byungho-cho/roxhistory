extends SceneTree
const Rules=preload("res://scripts/craft_rules.gd")
const Forge=preload("res://scripts/forge_rules.gd")
const Book=preload("res://scripts/relic_codex.gd")
var errors:=0
func check(value:bool,caption:String):
	if not value:
		push_error(caption)
		errors+=1
func _initialize():
	var hist:={}
	for i in 100:
		var n:=Rules.yield_for(i)
		hist[n]=hist.get(n,0)+1
	check(hist=={3:11,4:19,5:30,6:19,7:11,8:6,9:3,10:1},"distribution")
	var store:=SaveStore.new("user://craft-test-"+str(Time.get_ticks_usec()))
	var model:=GameState.new(store)
	check(model.start_new({},true),"new")
	var s:=model.state.duplicate(true)
	check(not s.has("ores") and not s.has("gems"),"no test inventory")
	check(Rules.grant(s,"video") and not Rules.grant(s,"video") and s.ores.universal==20,"video")
	check(not s.has("relics") and not Book._relic_found(s,0,0),"no axe")
	for id in Rules.COLORS:
		check(Rules.grant(s,id) and not Rules.grant(s,id),"once "+id)
	check(model.commit(s),"commit")
	store.blocked=true
	check(Rules.exchange(model,false,{"handaxe":1},0).is_empty() and model.state.relics.handaxe==1,"rollback")
	store.blocked=false
	var loot:=Rules.exchange(model,false,{"handaxe":1,"chopper":1},0)
	check(loot.size()==2 and loot.blue in range(3,11) and loot.orange in range(3,11),"bulk")
	s=store.load_game()
	check(Book._relic_found(s,0,0) and Book._relic_found(s,0,1) and s.relics.handaxe==0,"codex")
	check(not Rules.grant(s,"video") and not Rules.grant(s,"chopper") and not Rules.grant(s,"handaxe"),"reload")
	s.ores.blue=4
	check(model.commit(s),"fixture")
	check(Rules.exchange(model,true,{"blue":1},1).is_empty(),"4 and no mixing")
	check(Rules.exchange(model,true,{"blue":1,"universal":1},1).is_empty(),"multiple")
	check(Rules.exchange(model,true,{"universal":4},1)=={"universal":4} and not Forge.enhance(model,"han",0),"universal")
	s=model.state.duplicate(true)
	s.ores.blue=5
	check(model.commit(s),"fixture2")
	check(Rules.exchange(model,true,{"blue":1},2)=={"blue":1} and model.state.ores.blue==0,"5")
	check(Forge.enhance(model,"han",0) and not Forge.enhance(model,"han",0),"forge")
	s=model.state.duplicate(true)
	s.ores.blue=17
	check(model.commit(s),"fixture3")
	check(Rules.exchange(model,true,{"blue":3},3)=={"blue":3} and Rules.exchange(model,true,{"blue":1},3).is_empty(),"17 and double")
	s=store.load_game()
	check(s.gear_ranks.han==1 and s.gems.blue==3 and s.ores.blue==2 and s.gems.universal==4,"restart")
	print("CRAFT failures ",errors)
	quit(errors)
