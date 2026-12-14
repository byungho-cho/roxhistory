extends SceneTree
var checks:=0
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures.append(label);push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
	var test_seed:=61106
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):test_seed=int(arg.trim_prefix("--seed="))
	seed(test_seed)
	var model=GameState.new(SaveStore.new("user://tests/job_concurrency_%s"%Time.get_ticks_usec()));model.start_new()
	var s = model.state.duplicate(true)
	s.built=true;s.reward_claimed=true;s.chief_level=1;s.chief_position=[1098,600]
	s.resident_count=2;s.family_joined=true;s.resident_guide_seen=true
	s.family_next_at=Time.get_unix_time_from_system()+100000;s.pending_family_count=0
	s.homes=[{'uid':'h1','style':1,'claimed':true,'level':2,'position':[650,800],'cost':{'wood':20,'stone':10}}]
	s.facilities=[{'uid':'ws','kind':'wood_store','level':2,'position':[1100,1450],'cost':{'wood':20,'stone':20}}, {'uid':'ss','kind':'stone_store','level':2,'position':[1450,1450],'cost':{'wood':20,'stone':20}}]
	check(model.commit(s),"valid resident fixture");var next:Dictionary
	var jobs:=ResidentJobs.new(model)
	jobs.assign("resident-0","wood");jobs.assign("resident-1","wood")
	var target:Dictionary={}
	for node in model.nodes():
		if node.kind=="wood":target=node;break
	next=model.state.duplicate(true);next.depleted[target.id]=int(target.charges)-1;model.commit(next)
	var balance:=int(model.state.wood)
	check(jobs.harvest("resident-0",target.id,1000),"First worker atomically owns last charge")
	check(not jobs.harvest("resident-1",target.id,1000),"Second worker cannot consume same last charge")
	check(model.state.wood==balance and jobs.entry("resident-1").cargo.is_empty(),"Last-charge contest grants no remote/duplicate credit")
	check(jobs.deposit("resident-0") and not jobs.deposit("resident-0") and not jobs.deposit("resident-1"),"Contested last charge can be deposited exactly once")

	var cap=ResourceStorage.capacity(model,"wood")
	var trial=model.state.duplicate(true);trial.wood=cap-3
	trial.resident_jobs["resident-0"].cargo={"kind":"wood","amount":10}
	check(model.commit(trial) and jobs.deposit("resident-0"),"partial drop")
	check(model.state.wood==cap and jobs.entry("resident-0").cargo.amount==7,"overflow retained")
	check(not jobs.deposit("resident-0"),"full store does not accept")
	var restored=GameState.new(model.store,true)
	jobs=ResidentJobs.new(restored)
	check(jobs.entry("resident-0").cargo.amount==7,"pending survives reload")
	trial=restored.state.duplicate(true);trial.wood-=10
	check(restored.commit(trial) and jobs.deposit("resident-0"),"deposit after spending")
	check(restored.state.wood==cap-3 and jobs.entry("resident-0").cargo.is_empty() and not jobs.deposit("resident-0"),"remainder paid exactly once")
	print("CARGO513 RESULT ",checks," failures ",failures)
	quit(int(not failures.is_empty()))
