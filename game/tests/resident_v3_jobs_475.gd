extends SceneTree
var app
var checks := 0
var failures := 0
var cues := []

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String):
	checks += 1
	print('RESIDENT475_JOB ', 'PASS ' if ok else 'FAIL ', label)
	if not ok: failures += 1

func run():
	if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
	app = load('res://scenes/game.tscn').instantiate();root.add_child(app)
	await process_frame
	app.application_active = true;app.model.start_new({},true)
	var s = app.model.state.duplicate(true)
	s.built=true;s.reward_claimed=true;s.chief_level=1;s.chief_position=[1098,600]
	s.resident_count=2;s.family_joined=true;s.resident_guide_seen=true
	s.family_next_at=Time.get_unix_time_from_system()+100000;s.pending_family_count=0
	s.homes=[{'uid':'h1','style':1,'claimed':true,'level':1,'position':[650,800],'cost':{'wood':20,'stone':10}}]
	s.facilities=[{'uid':'ws','kind':'wood_store','level':1,'position':[1100,1450],'cost':{'wood':20,'stone':20}}, {'uid':'ss','kind':'stone_store','level':1,'position':[1450,1450],'cost':{'wood':20,'stone':20}}]
	check(app.model.commit(s), 'current resident admission and store fixture accepted')
	await app.enter_game(false,false);app.world.refresh_residents();await process_frame
	check(app.world.residents.size() == 2, 'both approved PNG residents instantiated')
	for actor in app.world.residents:actor.set_physics_process(false)
	app.world.player.set_physics_process(false)
	app.world.feedback.sound_cue.connect(func(kind):cues.append(kind))
	for index in 2:
		var worker = app.world.residents[index]
		var kind = 'wood' if worker.variant == 'sturdy_male' else 'stone'
		var jobs = worker.jobs
		check(jobs.assign(worker.resident_id,kind), kind+' native assignment accepted')
		var target := {}
		for node in app.model.nodes():
			if node.kind == kind and app.model.gather_available(node.id,worker.resident_id):target=node;break
		check(not target.is_empty(), kind+' current resource target exists')
		if target.is_empty():continue
		worker.position=DemoConfig.point(target.position)+Vector2(0,65)
		worker.job_kind=kind;worker.job_target=target.id;worker.gather_visual_target=DemoConfig.point(target.position)
		check(app.model.claim_gather(target.id,worker.resident_id), kind+' normal resource claim accepted')
		worker.job_phase='harvest';worker.job_timer=worker.gather_seconds()
		var work_seconds = worker.job_timer
		var balance = int(app.model.state[kind])
		var old_depleted = int(app.model.state.depleted.get(target.id,0))
		cues.clear()
		app.world.feedback.particles.clear()
		var effects_before = app.world.feedback.particles.size()
		var ticks := 0
		while worker.job_phase == 'harvest' and ticks < 3600:
			worker._job_tick(1.0/30.0)
			worker.resident_sprite.pose(Vector2(0,1),false,kind,work_seconds-worker.job_timer,0.,{},'',0.)
			ticks+=1
		check(absf(float(ticks)/30.0-work_seconds) <= .034,kind+' original work duration unchanged')
		check(app.world.feedback.particles.size()>effects_before,kind+' native contact effects retained')
		check(int(app.model.state[kind]) == balance,kind+' no remote stock credit while carrying')
		check(int(app.model.state.depleted.get(target.id,0)) == old_depleted+1,kind+' single resource charge consumed')
		var cargo = jobs.entry(worker.resident_id).cargo
		check(cargo.get('kind') == kind and cargo.get('amount') == int(DemoConfig.get_data().gather_yield),kind+' native cargo yield unchanged')
		worker.resident_sprite.pose(Vector2(0,1),true,'',0.,0.,cargo,'',0.)
		check(worker.resident_sprite.shown_state == 'carry_'+kind,kind+' actual cargo drives correct atlas')
		var loaded_scale = worker.resident_sprite.scale
		worker.depot_home=ResourceStorage.destination(app.model,kind,worker.position)
		worker.job_depot=worker.depot_home+Vector2(0,90)
		worker.position=worker.job_depot
		worker._job_tick(1.0/30.0)
		check(jobs.entry(worker.resident_id).cargo.is_empty() and int(app.model.state[kind]) == balance+int(DemoConfig.get_data().gather_yield),kind+' arrival deposits exactly once')
		check(jobs.assign(worker.resident_id,'idle'),kind+' return to idle accepted')
		worker._job_tick(1.0/30.0)
		check(int(app.model.state[kind]) == balance+int(DemoConfig.get_data().gather_yield),kind+' repeated tick cannot duplicate cargo')
		worker.resident_sprite.pose(Vector2(0,1),false,'',0.,0.,{},'',0.)
		check(worker.resident_sprite.scale == loaded_scale,kind+' unload retains exact body scale')
	check(ResidentJobs.valid_saved_jobs(app.model.state),'native job/cargo save stays valid')
	print('RESIDENT475_JOBS RESULT ',checks,' checks ',failures,' failures')
	app.queue_free();await process_frame
	quit(int(failures>0))
