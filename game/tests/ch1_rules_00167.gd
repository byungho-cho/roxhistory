extends SceneTree

const Squad = preload("res://scripts/hunt_duel_local_squad.gd")
const Catalog = preload("res://scripts/hunt_chapter_one_catalog.gd")
const Growth = preload("res://scripts/hero_growth.gd")
var failures := 0
var scene:PackedScene

func check(ok:bool, label:String):
	if not ok:
		failures += 1
		push_error(label)

func _initialize():run.call_deferred()

func run():
	if "--test-ui" not in OS.get_cmdline_user_args():
		quit(90)
		return

	var factors := {1:1.,2:1.30,3:1.69,5:2.8561,6:3.570125,10:8.71612548828125}
	for level:int in factors:
		for id in Growth.HEROES:
			var stats := Growth.stats_at(id,level)
			for key in Growth.STATS:
				check(stats[key] == roundi(Growth.BASE_STATS[id][key]*factors[level]),str([id,level,key]))
			if id == "han":check(stats.chain == roundi(120*factors[level]),"Han chain")
			if id == "uram":
				check(Squad._uram_tank_damage(10000,false,stats)==7000-5*(level-1),"fractional guard")
				check(Squad._uram_tank_damage(11,true,stats)==5,"taunt")
			print("STATS ",id," ",level," ",stats)

	if not OS.get_user_data_dir().replace("\\","/").contains("/qa-00167/"):quit(91);return
	scene=load("res://scenes/game.tscn")
	await fight(6,false)
	await fight(6,true)
	for stage in [7,8,9]:
		await fight(stage,false)
	print("RULES failures ",failures)
	quit(int(failures>0))

func fight(stage:int, replay:bool):
	var level := 1 if stage == 6 else 2
	var saved := {}
	for n in range(stage-1+int(replay and stage==6)):saved[Catalog.STAGE_KEYS[n]]=true
	var app = scene.instantiate()
	root.add_child(app)
	await process_frame
	app.application_active=true
	app.hunt_background_suppressed=true
	app.model=GameState.new(SaveStore.new("user://rules167-%d-%s" % [stage,replay]))
	check(app.model.start_new({},true),"new test profile")
	app.model.state[Catalog.INTRO_SEEN_KEY]=true
	app.model.state[Catalog.CLEARS_KEY]=saved
	app.model.state[Growth.SAVE_KEY]={}
	for id in Catalog.TEAM:app.model.state[Growth.SAVE_KEY][id]={"level":level,"xp":3}
	check(app.model.store.save_game(app.model.state),"save test profile")
	var loaded:Dictionary=app.model.store.load_game()
	for id in Catalog.TEAM:
		check(Growth.read(loaded,id)=={"level":level,"xp":3},"XP preserved")
	check(loaded.get(Catalog.CLEARS_KEY,{})==saved,"clears preserved")
	app.model.state=loaded
	await app.enter_game()
	await physics_frame
	await physics_frame
	app.hunt_stage=Catalog.route_id(stage)
	app.show_screen("hunt")
	await process_frame
	var h=app.hunt
	h.set_process(false)
	h.advance_arrival(h.arrival_duration)
	h.settle_age=.3
	h.start_combat()
	for f in 480:
		h._process(1./120.)
		if is_instance_valid(h.chapter_story_battle) and not is_instance_valid(h.stone_opening):break
	var b:Squad=h.chapter_story_battle
	var row:=b.story_encounter
	check(row.first_visit==(not replay),"save branch")
	b.charge_rng.seed=167
	print("CELLS ",h.assigned_cells," stats ",b.story_party_stats)
	var i := b.ally_slots
	var enemy := b.units[i]
	var tank := b.units[1]
	check(tank.max_hp == (102 if level==1 else 133),"Uram saved level")
	check(enemy.max_hp=={6:459,7:400,8:400,9:434}[stage],"juvenile HP")
	for deer in b.units.slice(i+1):
		if deer.id=="stag":check(deer.basic_damage==4,"stag damage")
	check(b._shows_charge_clock(i,enemy),"juvenile countdown from opening "+str(stage))
	for j in range(i+1,b.units.size()):
		check(not b._shows_charge_clock(j,b.units[j]),"no countdown on accompanying prey")
	var starts := 0
	var previous := 0.
	var attacks := {}
	var hit_index := 0
	var guards := 0
	var guided := false
	print("CASE ",stage," first=",row.first_visit," level=",level," team=",row.party)
	for frame in 60*100:
		b.tick(1./60.,false)
		var now := b.battle_elapsed()
		if b.charge_count > starts:
			starts=b.charge_count
			print("CHARGE ",starts," at=",now," target=",b.units[enemy.victim].id," HP=",tank.hp," SP=",tank.sp," next_interval=",b.charge_interval)
			check(now-previous>=19.999 and starts<=3,"start schedule")
			if starts<3:check(b.charge_interval>=20. and b.charge_interval<=30. and absf(b.next_charge-now-b.charge_interval)<.02,"start interval")
			previous=now
		for j in range(i+1,b.units.size()):
			var deer := b.units[j]
			check(deer.move!="skill","deer basic only")
			if deer.id=="stag" and deer.move=="attack" and not attacks.has(j):
				attacks[j]=now
				print("STAG ",j-i," ready=",deer.get("stag_ready_at",now)," first=",now)
				if stage==9 and j==i+2:check(absf(now-deer.get("stag_ready_at",now)-3.)<.03,"second stag delay")
		while hit_index<b.hits.size():
			var hit := b.hits[hit_index]
			hit_index+=1
			if hit.from==i and hit.type=="skill":
				print("CONTACT ",now," ",hit)
				if hit.result=="parried":guards+=1
		if b.ended:break
		if b.chain_window.guard_confirmed and b.chain_window.active():
			if not guided:print("GUIDE ",b.chain_window.actionable())
			guided=true
			if stage!=6 or replay:
				var slot:=b._role_index(b.chain_window.actionable())
				if slot>=0:b._request("chain",slot)
		elif b._squad_guard_candidate()==i and enemy.contact-enemy.age<.30 and not (stage==6 and row.first_visit and starts==1):
			b._request("chain",1)
		elif (stage!=6 or replay) and (now<9. or starts>0) and enemy.move!="skill":
			for slot in [0,2]:
				if b.units[slot].sp>=2.:b._request("skill",slot)
	check(b.ended and starts>0,"natural end and charge "+str(stage))
	check(b.story_auto_parry_used==(stage==6 and row.first_visit),"automation")
	if stage==6 and row.first_visit:check(guided and starts>=2 and guards>=2,"first auto and second manual")
	if replay:check(guards>=1,"manual retry parry")
	if stage==9:check(attacks.size()==2,"two stags")
	print("END ",b.story_outcome," time=",b.battle_elapsed()," stars=",Catalog.victory_stars(b.battle_elapsed(),90.) if b.story_outcome=="win" else 0," auto=",b.story_auto_parry_used," guards=",guards," hp=",b.units.map(func(u):return u.hp))
	app.queue_free()
	await process_frame
	await process_frame
