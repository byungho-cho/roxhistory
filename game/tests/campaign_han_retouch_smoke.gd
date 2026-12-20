extends SceneTree

const Catalog := preload("res://scripts/hunt_chapter_one_catalog.gd")
const Trail := preload("res://scripts/han_hunt_motion/basic_trail.gd")
const Cast := preload("res://scripts/han_hunt_motion/cast_motion.gd")
var app
var checks := 0
var failed := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
	print("PASS " if ok else "FAIL ", label)


func open_hunt(number: int):
	await process_frame
	app.hunt_stage = Catalog.route_id(number)
	app.show_screen("hunt_select")
	for frame in 3:
		await process_frame
	app.prepare_selected_hunt()
	var deadline := Time.get_ticks_msec() + 25000
	while app.screen != "hunt" and Time.get_ticks_msec() < deadline:
		OS.delay_usec(1000)
		await process_frame
	check(app.screen == "hunt" and is_instance_valid(app.hunt), "production opens 1-%d" % number)
	if app.screen != "hunt" or not is_instance_valid(app.hunt):
		return null
	var hunt = app.hunt
	check(is_instance_valid(hunt.prep_han_view) and is_instance_valid(hunt.prep_han_view.approved_weapon), "approved Han is bound in preparation 1-%d" % number)
	hunt.arrival_finished = true
	hunt.settle_age = .25
	hunt.start_combat()
	hunt.set_process(false)
	for frame in 400:
		hunt._process(1.0 / 60.0)
		if is_instance_valid(hunt.chapter_story_battle):
			break
	check(is_instance_valid(hunt.chapter_story_battle), "production squad starts 1-%d" % number)
	return hunt.chapter_story_battle


func run() -> void:
	if not OS.get_cmdline_user_args().has("--test-ui"):
		quit(90)
		return
	app = load("res://scenes/game.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.application_active = true
	if not app.model.start_new({}, true):
		quit(91)
		return
	app.model.state[Catalog.INTRO_SEEN_KEY] = true
	app.model.state[Catalog.CLEARS_KEY] = {}
	await app.enter_game()
	for n in range(2, 11):
		if n > 2:
			app.model.state[Catalog.CLEARS_KEY][Catalog.STAGE_KEYS[n - 2]] = true
		app.model.state[Catalog.CLEARS_KEY][Catalog.STAGE_KEYS[0]] = true
		var battle = await open_hunt(n)
		if not is_instance_valid(battle):
			quit(92)
			return
		check(battle.story_han_trail is Trail and is_instance_valid(battle.story_han_view.approved_weapon), "live shared trail and sword 1-%d" % n)
		if n in [3, 4]:
			check_join(battle, n)
		if n in [2, 10]:
			await check_actions(battle, n)
	# 1-1 after recruitment enters the same squad engine with more than one hero selected.
	app.model.state[Catalog.CLEARS_KEY][Catalog.STAGE_KEYS[3]] = true
	var squad_replay = await open_hunt(1)
	check(is_instance_valid(squad_replay) and squad_replay.story_han_trail is Trail, "1-1 recruited squad replay uses the same retouch")
	print("CAMPAIGN HAN RESULT ", checks, " checks, ", failed, " failures")
	app.queue_free()
	await process_frame
	quit(int(failed > 0))


func check_actions(battle, number: int) -> void:
	var han: Dictionary = battle.units[0]
	var deer: Dictionary = battle.units[3]
	var stats: Dictionary = battle._campaign_ally_stats(0)
	han.feet = deer.feet - Vector2(45, 0)
	battle._begin(0, "attack", 3)
	check(is_equal_approx(float(han.next) - battle.elapsed, float(han.actor.duration)), "ordinary recovery has no idle gap 1-%d" % number)
	var basic_hp := int(deer.hp)
	for phase in [.25, .30, .38, .47, .74, 1.0]:
		await process_frame
		han.age = phase * float(han.actor.duration) / Trail.AUTHORED_SPAN
		battle._draw_pose(0.0)
		if phase == .47:
			check(battle.story_han_trail.ribbons[2].points.size() > battle.story_han_trail.samples.size(), "rounded live sword arc 1-%d" % number)
	check(battle.story_han_trail.ribbons[2].points.is_empty(), "sword trail clears after the swing 1-%d" % number)
	battle._resolve(0)
	check(basic_hp - int(deer.hp) == int(stats.attack) and deer.move != "hit", "one real hit and no flinch 1-%d" % number)
	battle._begin(0, "skill", 3)
	check(battle.story_han_res070.approved_hunt_motion and battle.story_han_res070.avatar is Cast.Quickdraw, "approved travelling spirit 1-%d" % number)
	var skill_hp := int(deer.hp)
	for hit in 4:
		check(is_equal_approx(float(han.contact), Cast.hit_time(false, hit)), "2SP contact %d in 1-%d" % [hit + 1, number])
		han.age = han.contact
		han.contact = -1.0
		battle._resolve(0)
	check(skill_hp - int(deer.hp) == int(stats.skill) and han.contact < 0.0, "2SP four hits preserve total 1-%d" % number)
	battle._begin(0, "chain", 3)
	var before := 0
	var after := 0
	for target in range(3, battle.units.size()):
		before += int(battle.units[target].hp)
	for hit in 3:
		check(is_equal_approx(float(han.contact), Cast.hit_time(true, hit)), "3SP contact %d in 1-%d" % [hit + 1, number])
		han.age = han.contact
		han.contact = -1.0
		battle._resolve(0)
	for target in range(3, battle.units.size()):
		after += int(battle.units[target].hp)
	check(before - after == int(stats.chain), "3SP three hits preserve total over all targets 1-%d" % number)


func check_join(battle, number: int) -> void:
	var delta := 1.0 / 60.0
	for frame in range(850):
		battle.tick(delta, false, delta)
		if battle.story_entry_active():
			break
	check(battle.story_entry_active(), "initial ally arrival appears in 1-%d" % number)
	if not battle.story_entry_active():
		return
	var frozen: float = battle.battle_elapsed()
	check(battle.dismiss_story_entry(), "story dialogue starts the scripted cast 1-%d" % number)
	var saw_retouch := false
	var time_frozen := true
	for frame in range(850):
		battle.tick(delta, false, delta)
		if battle.story_demo_active() and battle.story_demo.waiting_for_input():battle.story_demo.confirm_target(battle.story_demo.target)
		if not battle.story_controls_locked():
			break
		time_frozen = time_frozen and absf(battle.battle_elapsed() - frozen) < .001
		if is_instance_valid(battle.story_han_res070) and battle.story_han_res070.approved_hunt_motion:
			saw_retouch = true
	check(saw_retouch and time_frozen and not battle.story_controls_locked(), "retouched scripted finish, frozen timer and input resume in 1-%d" % number)