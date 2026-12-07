extends Control
## Lab-only adapter around the production combat implementation; no campaign tuning.
signal exited
const Squad := preload("res://scripts/hunt_duel_local_squad.gd")
const Catalog := preload("res://scripts/hunt_chapter_one_catalog.gd")
const MotionView := preload("res://scripts/motion_lab_view.gd")
const HuntAudio := preload("res://scripts/hunt_audio.gd")
const PreyArt := preload("res://scripts/hunt_production_prey_effects.gd")
const Checkpoint := preload("res://scripts/motion_lab_checkpoint.gd")
const HanCast := preload("res://scripts/han_res070/cast.gd")
var checkpoint: Checkpoint
var fixture_builds := 0
# The approved Han atlas/meshes are also prepared once. Production casts keep
# their normal disposable lifecycle; only this laboratory owns resident casts.
class ResidentHanCast extends HanCast:
	func begin(chain: bool, started_at: float, ready_clock: float, source, lens: Camera3D, projection: Callable, goal: Vector2, front_depth: int) -> void:
		if avatar == null:
			super.begin(chain,started_at,ready_clock,source,lens,projection,goal,front_depth)
			return
		tempo=preload("res://scripts/combat_action_tempo.gd").rate("hangyeol","chain" if chain else "skill")
		started=started_at
		ready_at=ready_clock
		contact_at=-1.0
		target=goal
		active=true
		show()
		if not ultimate: avatar.case3d.show()
		model.show_battle_ready(ready_at)
		feet.clear()
		for side in ["Left","Right"]: feet.append(model.bone_world(model.rig.find_bone(side+"Foot")))
	func cancel() -> void:
		active=false
		hide()
		if not ultimate and is_instance_valid(avatar.case3d): avatar.case3d.hide()
# A single-target lab has no second ally to peel for. Select its declared
# training target while retaining the production taunt timing/mark/damage resolver.
class SoloPreview extends Squad:
	var ordinary_only := false
	var resident_skill: HanCast
	var resident_chain: HanCast
	func _start_story_han_res070(unit: Dictionary, target: int, ultimate: bool) -> void:
		if resident_skill == null:
			super._start_story_han_res070(unit,target,ultimate)
			return
		if is_instance_valid(story_han_res070) and story_han_res070.active: story_han_res070.cancel()
		story_han_blade.clear_history()
		story_han_crescents.finish_pose()
		story_han_res070=resident_chain if ultimate else resident_skill
		story_han_cast_motion.reset()
		story_han_swish_played=false
		var floor_point: Vector2=units[target].feet if target>=3 and target<units.size() else unit.feet
		story_han_res070.begin(ultimate,elapsed,elapsed,story_han_view,unit.actor.preview.camera,story_han_blade.projection,floor_point,600)
		story_contact_audio.emit(HanRes070.ULTIMATE_SOUND if ultimate else HanRes070.SKILL_SOUND,3)
	func _taunt_target_for_uram() -> int:
		return 3 if units.size() > 3 and units[3].hp > 0 else -1
	func _begin_uram_spirit_parry(fallback: int) -> void:
		if ordinary_only: _begin_uram_slam(fallback)
		else: super._begin_uram_spirit_parry(fallback)

const Stage := preload("res://scripts/motion_lab_stage.gd")
const ACTIONS := {"idle":"대기","walk":"걷기","run":"달리기","ready":"전투 준비","hit":"일반 피격","heavy":"큰 피격","down":"넉다운(일어서기)","death":"사망","attack":"평타","skill":"일반스킬","chain":"궁극기"}
var stage: Stage
var common_motion := false
var ready_lead := 0.0
var ready_from_moving := false

var app: Node
var hero := "hangyeol"
var view := MotionView.new()
var field := Control.new()
var battle: Squad
var sound: HuntAudio
var slot := 0
var motion := "idle"
var age := 0.0
var parry_at := INF
var durations := {}

func _ally_origin() -> Vector2:
	# Keep the common deer anchor; the fist caster must be inside native melee
	# reach rather than bypassing the production contact/range resolver.
	return Stage.ALLY+Vector2(4,0) if hero=="uram" else Stage.ALLY

func _ready() -> void:
	name = "CampaignMotionLab"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	slot = Squad.HEROES.find(hero)
	var actions := ACTIONS.duplicate()
	if hero == "uram":
		actions.parry = "패링"
	if hero != "hangyeol": actions.stop = "감속·정지"
	else: actions.flight = "날아가기"
	for key in actions: durations[key] = 3.0 if key not in ["skill","chain"] else (21.0 if hero == "uram" and key == "skill" else 7.0)
	add_child(view)
	view.setup(app, hero, field, actions, durations, _play, _exit)
	view.select_initial("idle")

func stop_preview_audio() -> void:
	if is_instance_valid(sound):
		sound.update(false, false)
		for player in sound.pool: player.stop()
		sound.han_attack.stop()

func _reset() -> void:
	if checkpoint != null:
		stop_preview_audio()
		battle._clear_story_entry_casts()
		if battle.han_cinema != null: battle.han_cinema.finish()
		checkpoint.restore()
		sound.update(not is_instance_valid(app) or (app.application_active and bool(app.settings.get_value("app","sound",true))),false)
		view.background.self_modulate=Color.WHITE
		return
	var reset_started := Time.get_ticks_usec()
	stop_preview_audio()
	battle = SoloPreview.new()
	fixture_builds += 1
	battle.set_meta("laboratory_reuse_grip",true)
	var previous_freed := Time.get_ticks_usec()
	var row := Catalog.encounter(10)
	row.party = ["han","uram","saebom"]
	row.opening_party = row.party.duplicate()
	row.story_join = []
	row.prey = ["forest"]
	row.first_visit = false
	row.free_replay = true
	battle.configure_story_encounter(row)
	field.add_child(battle)
	sound = HuntAudio.new()
	battle.add_child(sound)
	sound.update(not is_instance_valid(app) or bool(app.settings.get_value("app","sound",true)),false)
	battle.wildlife_audio = sound.wildlife
	battle.story_contact_audio.connect(sound.cue)
	battle.story_audio_clock.connect(sound.sample_action)
	battle.setup(Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),1.15,Callable(),Callable(),Callable(),Callable(),Callable(),true)
	var battle_built := Time.get_ticks_usec()
	battle.setup_chapter_charge_fx(PreyArt.new().ring_band)
	battle.story_entry_done = true
	battle.story_first_charge_resolved = true
	battle.han_entry_draw_at = INF
	battle.hud_parent.hide()
	for i in battle.units.size():
		var unit: Dictionary = battle.units[i]
		unit.next = INF
		unit.hp = int(unit.max_hp) if i in [slot,3] else 0
		unit.story_dormant = i not in [slot,3]
		unit.actor.preview.visible = i in [slot,3]
		if i not in [slot,3]: unit.actor.preview.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		unit.ring.visible = i in [slot,3]
	battle.units[slot].feet = _ally_origin()
	battle.units[slot].approved_drawn = true
	battle.units[3].feet = Stage.ENEMY
	# Disposable target survives the demonstration; damage still uses production rules.
	battle.units[3].hp = 10000
	battle.units[3].max_hp = 10000
	stage = Stage.new()
	stage.setup(battle,battle.units[3].actor)
	var stage_built := Time.get_ticks_usec()
	battle._draw_pose(0.0)
	if hero == "hangyeol":
		for ultimate in [false,true]:
			var cast := ResidentHanCast.new()
			cast.approved_hunt_motion=true
			battle.han_ground_layer.add_child(cast)
			cast.begin(ultimate,0.0,0.0,battle.story_han_view,battle.units[0].actor.preview.camera,battle.story_han_blade.projection,battle.units[3].feet,600)
			cast.cancel()
			if ultimate: battle.resident_chain=cast
			else: battle.resident_skill=cast
	# Prepare the alternate Uram rigs once, before retaining the idle fixture.
	if hero == "uram":
		var art = battle.units[1].actor.preview.combat_art
		art._rig_for_clip("10_SingleBash")
		art._get_spirit_guard()
	for index in battle.units.size(): sound.wildlife._track(index)
	common_motion=true
	motion="idle"
	_process(0.0)
	checkpoint=Checkpoint.new()
	checkpoint.capture(battle)
	print("LAB_RESET ",JSON.stringify({"free_ms":(previous_freed-reset_started)/1000.0,"setup_ms":(battle_built-previous_freed)/1000.0,"stage_ms":(stage_built-battle_built)/1000.0,"pose_ms":(Time.get_ticks_usec()-stage_built)/1000.0}))

func _play(key: String) -> void:
	ready_from_moving = key == "ready" and motion in ["walk","run"]
	var anchor := _ally_origin()
	if ready_from_moving and is_instance_valid(battle): anchor = battle.units[slot].feet
	_reset()
	motion = key
	age = 0.0
	parry_at = INF
	var caster: Dictionary = battle.units[slot]
	caster.feet = anchor
	caster.sp = 3.0
	common_motion = key in ["idle","walk","run","ready","stop","hit","heavy","down","flight"]
	if hero == "uram" and key == "parry":
		battle._begin(3,"skill",slot)
		parry_at = maxf(0.0, float(battle.units[3].contact) - .20)
	elif hero == "uram" and key == "chain":
		battle.ordinary_only = true
		battle._request("chain",slot)
	elif key in ["skill","chain"]:
		battle._request(key,slot)
	elif common_motion:
		battle._play(caster,"idle")
	elif key == "heavy":
		if hero == "saebom":
			caster.charge_recoil_at = battle.elapsed
		battle._play(caster,"hit")
	elif key == "death":
		caster.hp = 0
		battle._play(caster,"death")
	else:
		if key == "attack": battle._begin(slot,key,3)
		else: battle._play(caster,key)
	battle._draw_pose(0.0)
	_refresh_durations()
	view.update_nameplate(caster.feet)
	_process(0.0)

func _process(delta: float) -> void:
	if not is_instance_valid(battle): return
	var running: bool = not is_instance_valid(app) or app.application_active
	var audible: bool = not is_instance_valid(app) or bool(app.settings.get_value("app","sound",true))
	sound.update(running and audible,false)
	if not running: return
	var held: Vector2 = battle.units[slot].feet
	var dt := delta * view.speed
	age += dt
	if common_motion and motion in ["walk","run"]:
		var travel := minf(age,2.0)*(22.0 if motion=="walk" else 35.0)
		battle.units[slot].feet = _ally_origin()+(Vector2.ZERO if view.fixed_path else Vector2(travel,-travel*.12))
	if motion == "death":
		battle.elapsed += dt
		battle.units[slot].age += dt
		battle._draw_pose(dt)
	else:
		if common_motion:
			battle.elapsed += dt
			battle.units[slot].age += dt
			battle._draw_pose(dt)
		else: battle.tick(dt,false)
	if age >= parry_at:
		parry_at = INF
		battle._request("chain",slot)
	if view.fixed_path and motion in ["walk","run"]:
		battle.units[slot].feet = held
		battle._draw_pose(0.0)
	for unit in battle.units:
		unit.next = INF
		unit.ring.hide()
	battle.bars_paint.hide()
	if common_motion: _sample_common()
	stage.sample(age,battle._squad_hp_anchor(battle.units[slot])+Vector2(0,16),battle.units[slot].feet,float(battle.units[slot].hp)/battle.units[slot].max_hp,float(battle.units[3].hp)/battle.units[3].max_hp,battle.units[3].move,battle.units[3].age)
	battle.hud_parent.hide()
	var caster: Dictionary = battle.units[slot]
	view.update_nameplate(caster.feet)
	if hero == "saebom" and motion == "chain":
		view.set_action_status("아군 강화 · 자신 포함 · 5초" if float(caster.rally) > battle.elapsed else "강화 종료")
	elif hero == "uram" and motion == "skill":
		var left := maxf(0.0,float(battle.units[3].get("uram_taunted_until",0.0))-battle.elapsed)
		view.set_action_status("도발 · %.1f초" % left if left > 0.0 else "도발 대기/종료")
	elif hero == "uram" and motion == "parry":
		for hit in battle.hits:
			if hit.get("result") == "parried": view.set_action_status("패링 성공")
	view.background.self_modulate = Color.WHITE.lerp(Color.BLACK,battle.campaign_cast_dim())

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_exit()
		get_viewport().set_input_as_handled()

func _exit() -> void:
	stop_preview_audio()
	exited.emit()

func _sample_common() -> void:
	var clip := ""
	var t := age
	if hero == "hangyeol":
		var han = battle.story_han_view
		clip = {"idle":"retouch_idle","walk":"retouch_travel_walk","run":"retouch_travel_run","ready":"retouch_ready","hit":"retouch_hit","heavy":"retouch_heavy","down":"retouch_knockdown","flight":"retouch_flight"}.get(motion,"")
		if motion == "down" and t >= han.ap.get_animation(clip).length:
			t -= han.ap.get_animation(clip).length
			clip = "retouch_stand"
		if motion in ["idle","walk","run"]: t = fposmod(t,han.ap.get_animation(clip).length)
		if motion == "ready" and t >= han.ap.get_animation(clip).length: han.show_battle_ready(t); return
		han.sample_han_clip(clip,minf(t,han.ap.get_animation(clip).length))
	elif hero == "uram":
		var art = battle.units[1].actor.preview.combat_art
		if motion in ["idle","walk","run","ready"]:
			if motion=="ready":art.sample_review_ready(t)
			elif motion=="idle":art.sample_review_idle(t)
			else:art.sample_review_walk(t,motion=="run")
			return
		clip = {"idle":"01_Approach","walk":"06_Approach","run":"07_Approach","stop":"08_Approach","ready":"09_EquipGuard","hit":"13_Hit","heavy":"14_HeavyHit","down":"15_Knockdown"}.get(motion,"")
		if motion == "ready":
			clip = "08_Approach" if t < ready_lead else "09_EquipGuard"
			if t >= ready_lead: t -= ready_lead
		if motion == "down" and t >= art.authored_length(clip):
			t -= art.authored_length(clip)
			clip = "16_Stand"
		if motion in ["idle","walk","run"]: t = fposmod(t,art.authored_length(clip))
		art.sample_authored(clip,minf(t,art.authored_length(clip)))
	else:
		var art = battle.campaign_saebom
		if motion != "down":
			if motion == "ready":
				var move := "stop" if age < ready_lead else "draw" if age < ready_lead+art.span("draw") else "idle"
				art.sync(move,age if move == "stop" else age-ready_lead if move == "draw" else age-ready_lead-art.span("draw"))
			else: art.sync("rest" if motion=="idle" else motion,age)
		else:
			clip = "15_Knockdown"
			if t >= art.player.get_animation(clip).length:
				t -= art.player.get_animation(clip).length
				clip = "16_Stand"
			art.player.play(clip,0.0)
			art.player.pause()
			art.player.seek(minf(t,art.player.get_animation(clip).length),true)
			art.rig.force_update_all_bone_transforms()
			art.view.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _refresh_durations() -> void:
	ready_lead = 0.0
	if hero == "hangyeol":
		var player: AnimationPlayer = battle.story_han_view.ap
		durations.down = player.get_animation("retouch_knockdown").length+player.get_animation("retouch_stand").length
		durations.flight = player.get_animation("retouch_flight").length
		durations.ready = player.get_animation("retouch_ready").length+.5
	elif hero == "uram":
		var art = battle.units[1].actor.preview.combat_art
		ready_lead = 0.0
		durations.down = art.authored_length("15_Knockdown")+art.authored_length("16_Stand")
		durations.ready = .94
		durations.chain = 3.45/preload("res://scripts/combat_action_tempo.gd").rate("uram","chain")
		durations.attack = (1.2/1.15)/preload("res://scripts/combat_action_tempo.gd").rate("uram","attack")+.40
		if motion=="parry":durations.parry=parry_at+.20+1.82
		durations.stop = art.authored_length("08_Approach")
	else:
		var art = battle.campaign_saebom
		ready_lead = art.span("stop") if ready_from_moving else 0.0
		durations.down = art.player.get_animation("15_Knockdown").length+art.player.get_animation("16_Stand").length
		durations.ready = ready_lead+art.span("draw")+.5
		durations.stop = art.span("stop")
