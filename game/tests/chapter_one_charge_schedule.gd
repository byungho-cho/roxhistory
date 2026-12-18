extends SceneTree

const Squad = preload("res://scripts/hunt_duel_local_squad.gd")
const Catalog = preload("res://scripts/hunt_chapter_one_catalog.gd")
var failures := 0

func check(ok:bool, label:String):
	if not ok:
		failures += 1
		push_error(label)

func _initialize():run.call_deferred()

func run():
	if "--test-ui" not in OS.get_cmdline_user_args():
		quit(90)
		return
	for mode in ["middle", "final", "normal", "first", "retry", "absent", "fallen", "inside", "outside"]:
		var stage := 5 if mode == "middle" else 10 if mode == "final" else 6
		var b := Squad.new()
		root.add_child(b)
		var row := Catalog.encounter(stage)
		row.first_visit = mode not in ["retry","normal"]
		if mode == "absent":
			row.free_formation = true
			row.party = ["han", "saebom"]
			row.opening_party = row.party
		check(b.configure_story_encounter(row), mode)
		b.setup(Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),1.15,Callable(),Callable(),Callable(),Callable(),Callable(),true)
		b.set_process(false)
		b.set_physics_process(false)
		var i := b.ally_slots
		var enemy := b.units[i]
		check(b._shows_charge_clock(i,enemy),mode+" opening clock")
		if mode == "normal":
			b.charge_rng.seed = 167
			for k in 3:
				b.elapsed = b.next_charge - .01
				check(not b._enemy_skill_turn(i,enemy),"no early juvenile charge")
				b.elapsed = b.next_charge
				check(b._enemy_skill_turn(i,enemy),"ready at deadline")
				check(not b._enemy_skill_turn(i+1,b.units[i+1]),"deer cannot charge")
				b._begin(i,"skill",1)
				check(not b._shows_charge_clock(i,enemy),"ring replaces countdown while charging")
				var due := b.next_charge
				if k<2:check(due-b.elapsed >= 20. and due-b.elapsed <= 30.,"from start")
				b.elapsed += 1.
				b._play(enemy,"idle")
				check(b._shows_charge_clock(i,enemy)==(k<2),"clock returns only for remaining charges")
				check(b.next_charge == due,"no redraw on interruption")
			b.elapsed += 31.
			check(b.charge_count==3 and not b._enemy_skill_turn(i,enemy),"normal cap")
		elif stage != 6:
			b.charge_rng.seed = 517
			b.elapsed = 19.95
			enemy.uram_splash_stun_until = 21.
			check(not b._enemy_skill_turn(i,enemy),"no early charge")
			for frame in 18:b._step(1./120.)
			check(b.charge_count == 0 and b.battle_elapsed() > b.next_charge, "stun does not freeze deadline")
			enemy.uram_splash_stun_until = 0.
			for k in 3:
				check(b._enemy_skill_turn(i,enemy), "due after recovery")
				b._begin(i,"skill",1)
				check(b.charge_count == k + 1, "consume on start")
				b.elapsed += .3
				b._play(enemy,"idle")
				if k == 2:break
				var delta := b.next_charge - b.battle_elapsed()
				check(delta >= 20. and delta <= (40. if stage == 5 else 50.),"interval from interruption")
				var due := b.next_charge
				b._play(enemy,"idle")
				check(b.next_charge == due and not b._enemy_skill_turn(i,enemy),"single draw")
				b.elapsed = due
			b.elapsed += 60.
			check(not b._enemy_skill_turn(i,enemy),"cap of three")
		elif mode in ["inside","outside"]:
			# Prevent a step towards the preferred slot; test the actual reach boundary.
			b.opening_ready=false
			b.units[1].uram_splash_stun_until=3.
			enemy.feet=Squad.LANE_CENTER+Squad.FORWARD*61.
			b.units[1].feet=enemy.feet-Squad.FORWARD*(127. if mode=="inside" else 129.)
			b.units[0].feet=enemy.feet-Squad.FORWARD.rotated(.55)*120.
			b.units[2].feet=enemy.feet-Squad.FORWARD.rotated(-.55)*120.
			for frame in 80:b._step(1./120.)
			check((enemy.move=="attack")==(mode=="inside"),mode+" blocked basic")
			if mode=="inside":
				b._play(enemy,"idle")
				b.units[1].sp=3.
				b.units[1].uram_splash_stun_until=0.
				b.elapsed=b.next_charge
				enemy.next=b.elapsed
				b._step(1./120.)
				check(enemy.move=="skill","charge inside actual reach")
		else:
			if mode=="first":
				var scheduled=b.elapsed
				b.elapsed=b.next_charge
				b.units[1].sp=0.
				check(b._enemy_skill_turn(i,enemy),"charge never waits for Uram SP")
				b.units[1].sp=1.
				b.elapsed=scheduled
			if mode=="absent":check(b.units[1].hp == 0, "missing Uram")
			for frame in 120*55:
				if mode=="fallen" and frame==360:b.units[1].hp=0
				if b.ended:break
				b._step(1./120.)
			check(b.charge_count <= 3 and b.hits.size()>0, "charge cap and continuing attacks "+mode)
			check(not b._story_teaching_first_charge() and not b.hits.any(func(hit):return hit.get("result","")=="parried"),"no parry without input "+mode)
			if mode in ["first","retry"]:check(b.charge_count>=1 and not b.story_taught_parry,"ordinary charge "+mode)
		print("CHARGE ", mode, " count=", b.charge_count, " hits=", b.hits.size())
		b.queue_free()
		await process_frame
	print("CHARGE failures ", failures)
	quit(int(failures>0))
