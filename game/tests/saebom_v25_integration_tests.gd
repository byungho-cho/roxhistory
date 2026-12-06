extends SceneTree

const Squad := preload("res://scripts/hunt_duel_local_squad.gd")
const Catalog := preload("res://scripts/hunt_chapter_one_catalog.gd")
const Arc := preload("res://scripts/saebom_approved/arc_review.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	print("PASS " if ok else "FAIL ", message)
	failures += int(not ok)

func reset_cast(fight) -> void:
	for unit in fight.units:
		unit.next = 999.0
		unit.rally = 0.0
	var caster: Dictionary = fight.units[2]
	var target: Dictionary = fight.units[3]
	caster.hp = caster.max_hp
	caster.feet = Vector2(300, 260)
	caster.approved_drawn = true
	caster.erase("charge_recoil_at")
	target.hp = 10000
	target.feet = caster.feet + Vector2(fight._gap(2), 0)
	fight.ended = false
	fight.story_outcome = ""
	fight._play(caster, "idle")
	fight._begin(2, "skill", 3)

func run() -> void:
	var fight := Squad.new()
	root.add_child(fight)
	check(fight.configure_story_encounter(Catalog.encounter(10)), "production three-ally encounter accepted")
	fight.setup(Callable(), Callable(), Callable(), Callable(), Callable(), Callable(), Callable(),
		Callable(), Callable(), 1.15, Callable(), Callable(), Callable(), Callable(), Callable(), true)
	fight.set_process(false)
	check(fight.campaign_saebom.model.scene_file_path.ends_with("saebom_approved/sandals.glb"), "approved sandal rig uses an exported PackedScene")
	reset_cast(fight)
	var caster: Dictionary = fight.units[2]
	var target: Dictionary = fight.units[3]
	check(is_equal_approx(caster.actor.duration, 1.875) and is_equal_approx(caster.contact, 56.0 / 48.0), "v25 duration and first visual contact")
	var total: int = fight._campaign_ally_stats(2).skill
	var before: int = target.hp
	var parts: Array[int] = []
	for beat in 5:
		var previous: int = target.hp
		caster.age = Arc.HITS[beat] / Arc.ACTION_FPS
		caster.contact = -1.0
		fight._resolve(2)
		parts.append(previous - int(target.hp))
	check(before - int(target.hp) == total and caster.warp_hit == 5, "visual cuts and final contact preserve existing total")
	check(parts == [0,0,0,0,total], "only the final frame applies the complete skill total")
	reset_cast(fight)
	before = target.hp
	for tick in 4:
		fight._step(.4)
	check(caster.warp_hit == 5 and before - int(target.hp) == total, "slow frames retain every due contact without duplicating damage")
	reset_cast(fight)
	before = target.hp
	caster.rally = fight.elapsed + 5.0
	for beat in 5:
		caster.age = Arc.HITS[beat] / Arc.ACTION_FPS
		caster.contact = -1.0
		fight._resolve(2)
		caster.rally = 0.0
	check(before - int(target.hp) == roundi(total * 1.2), "buff expiration cannot change a committed five-hit total")
	fight._play(caster, "idle")
	fight._draw_pose(0.0)
	check(caster.actor.preview.display.visible and is_equal_approx(caster.actor.preview.display.self_modulate.a, 1.0), "skill returns to the 3D model")
	check(is_zero_approx(fight.campaign_saebom.rim.light_energy), "idle restores normal lighting")
	reset_cast(fight)
	caster.age = 21.0 / Arc.ACTION_FPS
	fight._draw_pose(0.0)
	check(is_zero_approx(caster.actor.preview.display.self_modulate.a), "2D skill hides the 3D body")
	caster.age = 55.5 / Arc.ACTION_FPS
	fight._draw_pose(0.0)
	check(not caster.actor.preview.display.visible, "warp return gap cannot expose a duplicate body")
	caster.age = 56.0 / Arc.ACTION_FPS
	fight._draw_pose(0.0)
	check(caster.actor.preview.display.visible and is_equal_approx(caster.actor.preview.display.self_modulate.a, 1.0), "frame 56 resumes 3D recovery")
	fight._play(caster, "hit")
	fight._draw_pose(0.0)
	check(fight.warp_departures.is_empty() and is_zero_approx(fight.campaign_saebom.rim.light_energy), "interrupted cast clears trails and highlight")
	reset_cast(fight)
	caster.age = .5
	fight._draw_pose(0.0)
	for enemy in fight.units.slice(3):
		enemy.hp = 0
	fight._check_battle_end()
	fight._paint_campaign_saebom()
	check(fight.ended and fight.warp_departures.is_empty() and is_zero_approx(fight.campaign_cast_dim()), "battle end clears warp effects and dim")
	check(caster.actor.preview.display.visible and caster.actor.preview.display.self_modulate == Color.WHITE, "battle end restores body visibility")
	var multiple:=Squad.new();root.add_child(multiple)
	check(multiple.configure_story_encounter(Catalog.encounter(8)),"multi-enemy production encounter accepted")
	multiple.setup(Callable(), Callable(), Callable(), Callable(), Callable(), Callable(), Callable(),Callable(), Callable(),1.15,Callable(),Callable(),Callable(),Callable(),Callable(),true)
	reset_cast(multiple)
	var untouched:=multiple.units.slice(4).map(func(u):return u.hp)
	for beat in 5:multiple.units[2].age=Arc.HITS[beat]/Arc.ACTION_FPS;multiple.units[2].contact=-1.;multiple._resolve(2)
	check(multiple.units.slice(4).map(func(u):return u.hp)==untouched,"ordinary skill keeps its existing single target in a multi-enemy fight")
	check(multiple.damage_numbers.entries.filter(func(ev):return ev.victim==3).size()==1,"final impact creates one aggregate damage number")
	var final_number=multiple.damage_numbers.entries.filter(func(ev):return ev.victim==3)[0]
	check(final_number.font_size==32 and final_number.from_ring,"aggregate number is large and anchored at the target floor ring")
	multiple.queue_free()
	fight.queue_free()
	await process_frame
	print("SAEBOM V25 failures ", failures)
	quit(int(failures > 0))
