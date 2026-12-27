extends RefCounted
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const KEY="first_march"
const SIZE=10
const RESOURCES=["grain","wood","stone"]
const CUT_SECONDS=1.7
const POLICY=preload("res://scripts/atlas212/rules.json")
var model
var rules:Dictionary

static func valid(d:Variant)->bool:
	if not d is Dictionary:return false
	if not d.get("free_used",false) is bool:return false
	if not BuildingRules.valid_number(d.get("reserve",0),0,1000000,true):return false
	if d.has("training"):
		if not d.training is Dictionary or not BuildingRules.valid_number(d.training.get("n"),1,20,true) or not BuildingRules.valid_number(d.training.get("end"),0,1e12):return false
	var mode=d.get("phase","idle")
	if mode=="idle":return true
	if mode not in ["out","ready","fight","won","back","failed","complete"]:return false
	if not BuildingRules.valid_number(d.get("target"),1,3,true) or d.get("size")!=SIZE or d.get("origin") not in VillageBounds.ORIGINS:return false
	for key in ["home","goal"]:
		if not d.get(key) is Array or d[key].size()!=2:return false
		for v in d[key]:
			if not BuildingRules.valid_number(v,0,1):return false
	for key in ["depart","arrive","back"]:
		if not BuildingRules.valid_number(d.get(key),0,1e12):return false
	if d.arrive<=d.depart or d.back<=0:return false
	if not BuildingRules.valid_number(d.get("left"),0,SIZE,true) or not BuildingRules.valid_number(d.get("enemy"),1,1000,true):return false
	if not BuildingRules.valid_number(d.get("right"),0,d.enemy,true):return false
	if mode=="fight":
		if not BuildingRules.valid_number(d.get("start"),0,1e12) or not BuildingRules.valid_number(d.get("tick"),.01,60):return false
		for key in ["unit_hp","unit_atk"]:
			if not BuildingRules.valid_number(d.get(key),1,100000,true):return false
		for key in ["command","foe"]:
			if not d.get(key) is Dictionary:return false
			for attr in ["attack","skill"]:
				if not BuildingRules.valid_number(d[key].get(attr),0,1000000):return false
	return mode!="back" or d.get("victory") is bool

func _init(owner_model,config:Dictionary=POLICY.data):
	model=owner_model
	rules=config

# The capability lives only on an isolated in-memory store, never in save data.
class TrialStore extends SaveStore:
	var snapshot:Dictionary
	var original:SaveStore
	var current:Dictionary
	func save_game(data:Dictionary,reset:bool=false)->bool:
		if blocked or reset or not valid(data):return false
		current=data.duplicate(true)
		return true
	func load_game()->Dictionary:
		return current.duplicate(true)
	func erase_progress()->bool:
		return false

static func review_build()->bool:
	return (OS.has_feature("editor") and "--test-ui" in OS.get_cmdline_user_args()) or OS.has_feature("atlas_qa")

func testing()->bool:
	return review_build() and model.store is TrialStore

func set_testing(active:bool)->void:
	if not review_build() or testing()==active or model.state.is_empty():return
	if active:
		var sandbox:=TrialStore.new("user://atlas-review")
		sandbox.original=model.store
		sandbox.snapshot=model.state
		sandbox.current=model.state.duplicate(true)
		model.store=sandbox
		model.state=sandbox.load_game()
	else:
		var sandbox:TrialStore=model.store
		model.store=sandbox.original
		model.state=sandbox.snapshot
	model.changed.emit()

func unlocked()->bool:
	return testing() or Catalog.is_unlocked(41,model.state.get(Catalog.CLEARS_KEY,{}))

func level()->int:
	var result:=0
	for item in model.state.get("facilities",[]):
		if item.kind=="training":result=maxi(result,int(item.level))
	return result

func record()->Dictionary:
	return model.state.get(KEY,{})

func base_index()->int:
	var i:=int(model.state.get("river_neighbor",0))
	return i if i in [1,2] else 0

func integrated()->bool:
	return base_index()!=0 and model.state.get("river_integrated",false)==true

func phase()->String:
	var d:=record()
	# Older saves retain the completed expedition after accepting the neighbor.
	if d.get("phase")=="complete" and base_index()!=0 and d.get("target")==base_index():
		return "idle"
	return d.get("phase","idle")

func integrate_river(serial:int)->bool:
	var d:=record()
	if base_index()==0 or integrated() or phase()!="complete" or d.get("target")!=3:return false
	if not d.get("victory",false) or d.get("serial")!=serial:return false
	var next:Dictionary=model.state.duplicate(true)
	next.river_integrated=true
	credit_supply(next,3)
	return model.commit(next)

func standby()->int:
	return int(record().get("reserve",0))

func write(d:Dictionary,next:Dictionary)->bool:
	next[KEY]=d
	return model.commit(next)

func recruit(now:float,n:int=SIZE,paid:=false)->bool:
	var lv:=level()
	if not rules.approved or not unlocked() or lv<1 or n<1:return false
	var d:=record().duplicate(true)
	var next:Dictionary=model.state.duplicate(true)
	if not d.get("free_used",false):
		if paid or n!=SIZE:return false
		d.free_used=true
		d.reserve=standby()+SIZE
	else:
		if not paid or not rules.approved or d.has("training") or n>int(rules.batch[mini(4,lv)-1]) or rules.grain_per_unit<=0:return false
		var grain:=int(rules.grain_per_unit)*n
		if int(next.get("grain",0))<grain:return false
		next.grain-=grain
		d.training={"n":n,"end":now+n*rules.train_seconds[mini(4,lv)-1]}
	return write(d,next)

func quote(home:Vector2,goal:Vector2)->Dictionary:
	if not rules.approved:return {}
	var seconds:=maxi(int(rules.get("min_march_seconds",30)),ceili(home.distance_to(goal)*rules.seconds_per_map))
	return {"cost":rules.cost,"out":seconds,"back":ceili(seconds*1.5)}

func has_leader()->bool:
	return HeroGrowth.owns(model.state,"han")

func missing()->String:
	if level()<1:return "훈련소 Lv.1 필요"
	if not has_leader():return "한결이 필요합니다"
	if standby()<SIZE:return "보병 %d명이 더 필요합니다"%(SIZE-standby())
	return ""

func send(now:float,target:int,home:Vector2,goal:Vector2,serial:int)->bool:
	if model.state.get("amsa_march176",{}).get("phase","idle")!="idle":return false
	if not unlocked() or phase()!="idle" or missing()!="":return false
	if integrated() or (target!=3 if base_index()!=0 else target not in [1,2]):return false
	if serial!=int(record().get("serial",0)):return false
	if not rules.approved:return false
	var q:=quote(home,goal)
	var next:Dictionary=model.state.duplicate(true)
	for key in RESOURCES:
		if int(next.get(key,0))<q.cost[key]:return false
		next[key]-=int(q.cost[key])
	var d:=record().duplicate(true)
	d.reserve=standby()-SIZE
	d.serial=serial+1
	d.phase="out"
	d.erase("victory")
	d.erase("tactics175")
	d.origin=next.region
	d.target=target
	d.depart=now
	d.arrive=now+q.out
	d.back=q.back
	d.size=SIZE
	d.enemy=int(rules.defenders[target-1])
	d.left=SIZE
	d.right=d.enemy
	d.paid=q.cost.duplicate()
	d.home=[home.x,home.y]
	d.goal=[goal.x,goal.y]
	return write(d,next)

# Shared between scouting and the real combat snapshot. No RNG or save writes.
func set_combat_stats(d:Dictionary,preview_level:int=0)->void:
	var level_now:int=preview_level if preview_level>0 else int(HeroGrowth.read(model.state,"han").level)
	var han:=HeroGrowth.equipped(model.state,"han",level_now)
	var foe:=Catalog.Expansion.stats(41,0)
	d.command=han
	d.foe=foe
	d.tick=rules.tick
	d.unit_hp=maxi(1,roundi(foe.hp/rules.rank_size))
	d.unit_atk=maxi(1,roundi(foe.attack/rules.squad_divisor))
	# Deterministic beat count from this roster only. Never retime an existing save.
	var turns:=int(fight(d,INF).turn)
	d.tick=10.0/maxi(1,turns)

func forecast(target:int)->Dictionary:
	if target<1 or target>rules.defenders.size() or not rules.approved:return {}
	var d:={"start":0.0,"size":SIZE,"enemy":int(rules.defenders[target-1])}
	set_combat_stats(d)
	var outcome:=fight(d,INF)
	return {"victory":outcome.left>0,"lost":SIZE-outcome.left,"left":outcome.left,
		"right":outcome.right,"turns":outcome.turn}

# Calculated only when opening a losing forecast. Use the same troops, gear and combat rules.
func next_win_level(target:int)->int:
	if target<1 or target>rules.defenders.size() or not rules.approved or not has_leader():return 0
	var current:=int(HeroGrowth.read(model.state,"han").level)
	for lv in range(current+1,HeroGrowth.cap(model.state,"han")+1):
		var d:={"start":0.0,"size":SIZE,"enemy":int(rules.defenders[target-1])}
		set_combat_stats(d,lv)
		if fight(d,INF).left>0:return lv
	return 0

func begin(now:float)->bool:
	if phase()!="ready" or record().has("tactics175"):return false
	var d:=record().duplicate(true)
	d.phase="fight"
	d.start=now+(0. if d.get("cut_seen",false) else CUT_SECONDS)
	d.cut_seen=true
	set_combat_stats(d)
	return write(d,model.state.duplicate(true))

func skip(now:float)->bool:
	if phase()!="fight" or record().start<=now:return false
	var d:=record().duplicate(true)
	d.start=now
	return write(d,model.state.duplicate(true))

# Recreate simultaneous exchanges from the departure roster and equipment snapshot.
# No intermediate frame or resume event can pay out or inflict an extra hit.
static func fight(d:Dictionary,now:float)->Dictionary:
	var hp:=int(d.size*d.unit_hp)
	var opposition:=int(d.enemy*d.unit_hp)
	var turn:=0
	var left:=int(d.size)
	var right:=int(d.enemy)
	while left>0 and right>0 and d.start+(turn+1)*d.tick<=now:
		turn+=1
		var dealt:=left*int(d.unit_atk)+int(d.command.attack)
		var taken:=right*int(d.unit_atk)+int(d.foe.attack)
		if turn%4==0:
			dealt+=int(d.command.skill)
			taken+=int(d.foe.skill)
		hp=maxi(0,hp-taken)
		opposition=maxi(0,opposition-dealt)
		left=ceili(float(hp)/d.unit_hp)
		right=ceili(float(opposition)/d.unit_hp)
	return {"left":left,"right":right,"turn":turn,"end":d.start+turn*d.tick}

func recall(now:float)->bool:
	if phase()!="won":return false
	var d:=record().duplicate(true)
	d.phase="back"
	d.depart=now
	d.arrive=now+d.back
	return write(d,model.state.duplicate(true))

func advance(now:float)->bool:
	var cur:=record()
	if cur.is_empty():return false
	var trained:bool=cur.has("training") and cur.training.end<=now
	var arrived:bool=phase() in ["out","back"] and now>=cur.arrive
	var result:Dictionary={}
	if phase()=="fight":
		result=fight(cur,now)
		if result.left>0 and result.right>0 and not trained:return false
	elif not trained and not arrived:return false
	var d:=cur.duplicate(true)
	if trained:
		d.reserve=standby()+int(d.training.n)
		d.erase("training")
	if arrived and phase()=="out":d.phase="ready"
	if not result.is_empty() and (result.left==0 or result.right==0):
		d.left=result.left
		d.right=result.right
		d.victory=result.left>0
		d.phase="won" if d.victory else "back"
		if not d.victory:
			d.depart=result.end
			d.arrive=result.end+d.back
	if d.get("phase","")=="back" and now>=d.arrive:
		d.reserve=int(d.reserve)+int(d.left)
		d.phase="complete" if d.victory else "failed"
	return write(d,model.state.duplicate(true))

func acknowledge()->bool:
	if phase()!="failed":return false
	var d:=record().duplicate(true)
	d.phase="idle"
	return write(d,model.state.duplicate(true))

# Pay only together with the first transition to each allied state.
func supply(site:int)->Array:
	var entry=rules.get("first_alliance_supply",{}).get(str(site),[])
	if entry.size()!=2 or not RESOURCES.has(entry[0]):return []
	return [entry[0],maxi(0,int(entry[1]))]

func credit_supply(next:Dictionary,site:int)->void:
	var entry:=supply(site)
	if entry.is_empty():return
	var key:String=entry[0]
	next[key]=mini(BuildingRules.MAX_RESOURCE,int(next.get(key,0))+int(entry[1]))

func ally(site:int,serial:int)->bool:
	var trip:=record()
	if base_index()!=0 or site not in [1,2] or phase()!="complete":return false
	if not trip.get("victory",false) or trip.get("target")!=site or trip.get("serial")!=serial:return false
	var next:Dictionary=model.state.duplicate(true)
	next.river_neighbor=site
	credit_supply(next,site)
	return model.commit(next)
