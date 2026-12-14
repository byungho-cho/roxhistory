extends SceneTree
const C = preload("res://scripts/hunt_chapter_one_catalog.gd")
class Trial extends "res://scripts/hunt_duel_local_squad.gd":
	var starts := []
	var lands := []
	var blocked := 0

	func _begin(i:int,key:String,target:int)->void:
		super._begin(i,key,target)
		if i == ally_slots and units[1].hp > 0:
			starts.append([elapsed,key,target,units[i].feet.distance_to(units[target].feet)])

	func _damage(i:int,j:int,amount:int,key:String,stone_impact:=Vector2.INF)->void:
		var hp := int(units[j].hp)
		var alive:bool = units[1].hp > 0
		super._damage(i,j,amount,key,stone_impact)
		if i == ally_slots and alive:
			lands.append([elapsed,key,j,hp-units[j].hp])

	func _approach_enemy_slot(i:int,target:int,dt:float)->void:
		var before:Vector2=units[i].feet
		super._approach_enemy_slot(i,target,dt)
		if target==1 and before.distance_to(units[i].feet)<0.01:
			blocked+=1

	# Two allies on the collision boundary prevent a step toward Uram.
	func obstruct(distance:float,angle:float):
		var boss:=LANE_CENTER+FORWARD*61.
		units[3].feet=boss
		units[1].feet=boss-FORWARD.rotated(angle)*distance
		units[0].feet=boss-FORWARD.rotated(.55)*120.
		units[2].feet=boss-FORWARD.rotated(-.55)*120.

var failures := 0

func check(ok:bool,label:String):
	if not ok:
		failures+=1
		push_error(label)

func _initialize():run.call_deferred()

func run():
	if "--test-ui" not in OS.get_cmdline_user_args():
		quit(90)
		return
	for mode in ["default","blocked","offset","outside","evade","lesson"]:
		var b:=Trial.new()
		root.add_child(b)
		var stage:=5 if mode=="lesson" else 10
		check(b.configure_story_encounter(C.encounter(stage)),mode+" configure")
		b.setup(Callable(), Callable(), Callable(), Callable(), Callable(), Callable(), Callable(), Callable(), Callable(), 1.15, Callable(), Callable(), Callable(), Callable(), Callable(), true)
		b.set_process(false)
		b.set_physics_process(false)
		var boss:=b.units[b.ally_slots]
		var hp:=int(b.units[1].hp)
		if mode in ["blocked","outside","evade","offset"]:
			b.obstruct(129. if mode=="outside" else 127.09,.38 if mode=="offset" else 0.)
			if mode=="offset":
				check(boss.feet.distance_to(b._enemy_slot(3,1))>12.,"offset slot")
		# Hold Uram still so he cannot close the gap during the range checks.
		if mode=="outside":b.units[1].uram_splash_stun_until=2.
		var escaped:=false
		var parried:=false
		for frame in 120*28:
			if b.ended or b.units[1].hp<=0:break
			b._step(1.0/120)
			if mode=="lesson" and boss.move=="skill" and b._squad_guard_candidate()==b.ally_slots:
				b._request("chain",1)
				parried=true
			if mode=="lesson" and b.story_taught_parry:break
			if mode=="evade" and boss.move=="attack" and not escaped:
				b.units[1].feet-=Trial.FORWARD*30.
				b.units[1].uram_splash_stun_until=3.
				escaped=true
			if mode=="evade" and escaped and boss.contact<0.:break
			if mode=="outside" and frame>=119:break
			if mode=="offset" and frame>=1199:break
		var attacks:=b.starts.filter(func(e):return e[1]=="attack")
		var hits:=b.lands.filter(func(e):return e[1]=="attack" and e[3]>0)
		print(mode," starts=",b.starts," damage=",b.lands," blocked=",b.blocked," HP=",hp,"->",b.units[1].hp)
		match mode:
			"lesson":
				check(parried and b.story_taught_parry and b.starts.any(func(e):return e[1]=="skill" and e[0]>=20.),"1-5 first charge manual parry")
			"outside":
				check(b.blocked>0 and attacks.is_empty() and hp==b.units[1].hp,"keep approaching outside reach")
			"evade":
				check(escaped and hits.is_empty() and hp==b.units[1].hp and b.hits.any(func(h):return h.from==3 and h.result=="miss"),"recheck on contact")
			_:
				if mode=="default":
					check(b.units[1].sp>=2.999 and b.starts.all(func(e):return e[1]!="skill" or e[0]>=20.),"SP charged before earliest rush")
				if mode=="blocked":check(b.blocked>0 and attacks.size()>3,"continued basics when blocked")
				check(not attacks.is_empty() and attacks.size()==hits.size(),mode+" starts and hits")
				check(attacks.all(func(e):return e[2]==1 and e[3]<=128.) and hits.all(func(e):return e[2]==1),mode+" Uram in range")
		b.queue_free()
		await process_frame
	print("BOSS160 failures ",failures)
	quit(int(failures>0))
