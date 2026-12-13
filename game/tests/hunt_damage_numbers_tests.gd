extends SceneTree

const Squad = preload("res://scripts/hunt_duel_local_squad.gd")
var checks := 0
var fails := 0

func _initialize() -> void:
	call_deferred("run")

func ck(ok: bool, message: String) -> void:
	checks += 1
	print("DAMAGE_NUMBERS ", "PASS " if ok else "FAIL ", message)
	if not ok:fails += 1

func run() -> void:
	root.size = Vector2i(960,540)
	var squad := Squad.new()
	root.add_child(squad)
	squad.setup()
	squad.local_melee_polish=true
	for i in squad.units.size():
		squad.units[i].next=9999.
		squad.units[i].feet=Vector2(250.+80.*i,260.+float(i%2)*24.)
	squad.units[5].hp=4
	squad._damage(3,0,7,"attack")
	squad.units[1].sp=3.0
	squad._request("chain",1)
	squad._resolve(1)
	for frame in 75:
		squad.elapsed+=1./120.
		squad._advance_uram_ordinary_wave()
	var entries: Array = squad.damage_numbers.entries
	var enemies := entries.filter(func(e):return e.victim>=3)
	ck(entries.size()==4 and enemies.size()==3,"real Uram field resolution records all three enemies and distinct incoming ally")
	ck(enemies.size()==3 and enemies[0].born==enemies[1].born and enemies[1].born==enemies[2].born,"three enemy numbers born on the same frame")
	ck(enemies.size()==3 and enemies[0].victim!=enemies[1].victim and enemies[1].victim!=enemies[2].victim and enemies[0].victim!=enemies[2].victim,"separate live labels attach to all three victims")
	var tail := enemies.filter(func(e):return e.victim==5)
	ck(tail.size()==1 and tail[0].loss==4,"lethal excess from AoE displays remaining four HP, not nominal damage")
	squad._damage(3,1,0,"attack")
	squad._damage(0,5,55,"skill")
	squad._miss(0,3,"attack")
	ck(entries.size()==4,"zero damage, misses and defeated targets add no label")
	squad.damage_numbers._process(.12)
	squad._damage(3,0,2,"attack")
	ck(entries.size()==5 and entries.back().victim==0 and entries.back().loss==2 and entries.back().born>entries[0].born and entries.back().lane>0,"legitimate near-simultaneous damage to the same victim stays separate")
	squad.damage_numbers._process(.70)
	ck(entries.is_empty(),"entries expire and leave no persistent overlay")
	var anchor_hp := int(squad.units[1].hp)
	squad._begin(1,"chain",3)
	squad.units[1].guard_source=3
	squad.units[1].age=.2
	squad._damage(3,1,23,"attack")
	ck(int(squad.units[1].hp)==anchor_hp and squad.damage_numbers.entries.filter(func(e):return e.victim==1).is_empty(),"true parry creates no damage number over the defender")
	squad.free()

	print("DAMAGE_NUMBERS ",checks-fails,"/",checks)
	quit(fails)
