extends SceneTree
const Catalog := preload("res://scripts/hunt_chapter_one_catalog.gd")
const Growth := preload("res://scripts/hero_growth.gd")
var app
var checks := 0
var failures := 0
func _initialize(): call_deferred("run")
func check(ok:bool,label:String):
	checks += 1
	failures += int(not ok)
	print("D0090 ","PASS " if ok else "FAIL ",label)
func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("D0090-QA"): quit(90); return
	app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.application_active = true
	app.screen = "play"
	app.model.start_new({},true)
	var saved: Dictionary = app.model.state.duplicate(true)
	app.start_motion_lab()
	await process_frame
	app.open_parry_lab()
	await process_frame
	var lab = app.parry_lab
	var b = lab.battle
	lab.set_process(false)
	check(b.units.size()==4 and b.units[3].id=="juvenile","three heroes and one real juvenile midboss")
	check(b.units[3].max_hp==Catalog.prey_stats(5,"juvenile").hp*10,"boss HP 765 -> 7650")
	for i in 3:
		var level = Growth.read(app.model.state,Growth.HEROES[i]).level
		check(b.units[i].hp==Growth.stats_at(Growth.HEROES[i],level).hp*10,"grown hero HP x10 "+str(i))
	check(is_inf(b.story_encounter.seconds),"laboratory has no deadline")
	check(Catalog.encounter(5).seconds==60,"campaign 1-5 keeps 60s deadline")
	check(lab.get("timer")==null,"laboratory has no timer label")
	var stats := Catalog.prey_stats(5,"juvenile")
	check(b.units[3].basic_damage==stats.attack and b.units[3].skill_damage==stats.skill,"boss attack and skill damage unchanged")
	for i in 3: check(b.units[i].home.is_equal_approx(b.story_allied_placement[i]),"production preparation placement "+str(i))
	print("D0090 BASELINE boss hp=",stats.hp," attack=",stats.attack," skill=",stats.skill," -> LAB hp=",b.units[3].max_hp," attack=",b.units[3].basic_damage," skill=",b.units[3].skill_damage)
	for i in 3: b.units[i].next=INF
	b.units[3].next=INF
	var original := int(b.units[3].hp)
	b._begin(3,"skill",1)
	var contact: float = b.units[3].contact
	for pair in [[.621,false],[.619,true],[.069,false]]:
		b.units[3].move="skill"
		b.units[3].victim=1
		b.units[3].contact=contact
		b.units[3].age=contact-float(pair[0])
		check((b._squad_guard_candidate()==3)==pair[1],"actual input remaining="+str(pair[0]))
	# The real incoming hit, actual guard decision and delayed counter resolver.
	b.units[1].sp=3.0
	b.units[1].move="idle"
	b.units[3].age=contact-.30
	b._request("chain",1)
	var before: int = b.units[1].hp
	for i in 120: b.tick(1.0/120.0,false)
	check(b.units[1].hp==before,"successful parry blocks incoming damage")
	check(b.lab_counter_count==1,"counter applies once")
	check(b.counter_records.size()==1,"single HP event replaces counter")
	if b.counter_records.size():
		var record: Dictionary = b.counter_records[0]
		check(record.damage==floori(record.before*.1) and record.after==record.before-record.damage,"remaining HP 10 percent review rounding")
		check(is_equal_approx(float(b.units[3].uram_splash_stun_until)-float(record.at),5.0),"successful parry stun 5s")
		print("D0090 COUNTER ",JSON.stringify(record))
	print("D0090 TIMING contact=",contact," guard_remaining=(",b.URAM_GUARD_LATEST,",",b.URAM_GUARD_EARLIEST,")")
	if DisplayServer.get_name()!="headless":
		lab.restart_battle()
		b=lab.battle
		b._begin(3,"skill",1)
		b.units[3].age=1.4
		b._draw_pose(0)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("E:/RoxHistory/Renders/D0090-Followup/parry-lab.png")
	lab.restart_battle()
	check(lab.battle.units[3].hp==original,"restart restores only fixture")
	b=lab.battle
	for unit in b.units: unit.next=INF
	b.units[1].sp=3
	b._request("chain",1)
	for unit in b.units: unit.next=INF
	for i in 360: b.tick(1.0/120.0,false)
	check(b.lab_counter_count==0,"ordinary 3SP does not use percentage rule")
	var expected: int = b._campaign_ally_stats(1).skill
	check(b.units[3].hp==original-expected,"ordinary 3SP keeps existing damage")
	check(b.units[3].has("uram_splash_stun_until") and b.units[3].uram_splash_stun_until<=b.elapsed+3.00001,"ordinary 3SP stun remains 3s")
	check(app.model.state==saved,"entry combat restart do not write campaign save")
	# Exercise the actual end resolver after 61 seconds, not merely the config.
	lab.restart_battle()
	b = lab.battle
	for unit in b.units: unit.next = INF
	for frame in 610: b.tick(.1,false)
	check(b.battle_elapsed()>60.9 and not b.ended,"both living sides continue beyond 61 seconds")
	check(b._target(3)>=0 and b._target(0)>=0,"61s fixture still has two living sides")
	lab._return_to_duel()
	await process_frame
	check(app.motion_lab_character=="hangyeol","return to 1v1")
	print("D0090 PARRY checks ",checks," failures ",failures)
	quit(1 if failures else 0)
