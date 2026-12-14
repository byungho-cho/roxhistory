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
	check(preload("res://tests/village_jobs_fixture.gd").prepare(model),"Prepare two residents and stores");var next:Dictionary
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
	check(ResourceStorage.delivery_name(model,"wood")=="제재소" and ResourceStorage.delivery_name(model,"stone")=="채석장","Material routes use their respective depots")
	check(ResourceStorage.delivery_name(model,"grain")=="주민 움집","Grain goes home")
	check("제재소" in ResourceStorage.shortage_hint(model,{"wood":cap+1}),"An unaffordable capacity directs to expansion")
	check(ResourceStorage.shortage_hint(model,{"wood":cap}).is_empty(),"No hint when affordable")
	var restored=GameState.new(model.store,true)
	jobs=ResidentJobs.new(restored)
	check(jobs.entry("resident-0").cargo.amount==7,"pending survives reload")
	trial=restored.state.duplicate(true);trial.wood-=10
	check(restored.commit(trial) and jobs.deposit("resident-0"),"deposit after spending")
	check(restored.state.wood==cap-3 and jobs.entry("resident-0").cargo.is_empty() and not jobs.deposit("resident-0"),"remainder paid exactly once")
	print("CARGO513 RESULT ",checks," failures ",failures)
	quit(int(not failures.is_empty()))
