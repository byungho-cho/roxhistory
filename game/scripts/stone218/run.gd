extends RefCounted

const SLOT := "dungeon_run"
const ROOM := "bangudae_water"
const LIMIT := 5
const STAGES := [32,38,40]
const TUNING := [[100,100],[120,110],[150,125]]
const CLOCK := 300.0
const ROLE := "무예"
const BONUS := 0.10
const CARDS = preload("res://scripts/stone218/cards.json")
const PARTY = preload("res://scripts/hunt_party_picker.gd")
const LABELS := {"ATK":"공격력","BAS":"평타","SKL":"스킬","WOU":"적 최대 체력","GRD":"피해 감소","WRD":"특수 피해 감소","REG":"매 웨이브 회복","SHD":"보호막","HEL":"즉시 회복","RES":"집중 회복"}

static func today()->String:
	return Time.get_date_string_from_system()

static func used(state:Dictionary,day:String)->int:
	var log:Dictionary=state.get("dungeon_daily",{})
	return int(log.get("count",0)) if log.get("day")==day else 0

static func allowed(state:Dictionary)->bool:
	return GameState.gate_ready(state) or state.get("debug_unlimited_buildings",false)

static func draw()->Array:
	var result:=[]
	for group in ["공격","방어","회복"]:
		var pool:=[]
		for key in CARDS.data:
			if CARDS.data[key][0]==group:pool.append(key)
		result.append(pool.pick_random())
	return result

static func begin(model,replace_id:String="")->bool:
	var state:Dictionary=model.state
	if not allowed(state):return false
	var previous:Dictionary=state.get(SLOT,{})
	if not previous.is_empty() and (previous.id!=replace_id or previous.room==ROOM):return false
	var trial:=not GameState.gate_ready(state)
	if not trial and used(state,today())>=LIMIT:return false
	var eligible:=[]
	for hero in HeroGrowth.HEROES:
		if HeroGrowth.owns(state,hero):eligible.append(hero)
	var party:Array=PARTY.active_party(state,eligible)
	if trial:party=["han","uram","saebom"]
	if party.is_empty():return false
	var run:={"id":Crypto.new().generate_random_bytes(12).hex_encode(),"room":ROOM,"dungeon":"bangudae",
		"wave":1,"phase":"cards","trial":trial,"party":party,"units":{},"offers":draw(),"history":[],"effects":{},"remaining":CLOCK}
	for hero in party:
		var level:int=20 if trial else HeroGrowth.read(state,hero).level
		var hp:int=HeroGrowth.equipped(state,hero,level).hp
		run.units[hero]={"max_hp":hp,"hp":hp,"shield":0,"level":level}
	var next:=state.duplicate(true)
	next[SLOT]=run
	return model.commit(next)

static func heal(unit:Dictionary,pct:int,overflow:=false)->void:
	if unit.hp<=0 or pct<=0:return
	var healed:int=unit.hp+roundi(unit.max_hp*pct*.01)
	if overflow:unit.shield+=maxi(0,healed-unit.max_hp)
	unit.hp=mini(unit.max_hp,healed)

static func apply_card(run:Dictionary,key:String)->void:
	var type:=key.get_slice("-",0)
	var pct:=int(CARDS.data[key][3])
	if type not in ["SHD","HEL","RES"]:run.effects[type]=int(run.effects.get(type,0))+pct
	for unit in run.units.values():
		if unit.hp<=0:continue
		if type=="SHD":unit.shield+=roundi(unit.max_hp*pct*.01)
		if type=="RES" and unit.hp*2<=unit.max_hp:heal(unit,pct)
		if type=="HEL":heal(unit,pct,true)
		heal(unit,run.effects.get("REG",0))
	run.history.append(key)
	run.phase="fight"

static func choose(model,id:String,wave:int,key:String)->bool:
	var next:Dictionary=model.state.duplicate(true)
	var run:Dictionary=next.get(SLOT,{})
	if run.get("id")!=id or run.wave!=wave or run.phase!="cards" or key not in run.offers:return false
	if run.room!=ROOM or not can_resume(next,run):return false
	apply_card(run,key)
	return model.commit(next)

static func can_resume(state:Dictionary,run:Dictionary)->bool:
	if run.trial:return state.get("debug_unlimited_buildings",false)
	return GameState.gate_ready(state) and used(state,today())<LIMIT

static func finish(model,id:String,wave:int,win:bool,hp:Dictionary,elapsed:float)->bool:
	var next:Dictionary=model.state.duplicate(true)
	var run:Dictionary=next.get(SLOT,{})
	if run.get("id")!=id or run.wave!=wave or run.phase!="fight" or run.room!=ROOM:return false
	run.remaining-=maxf(0,elapsed)
	if win and run.remaining>0:
		if not can_resume(next,run):return false
		var living:=false
		for hero in run.units:
			var unit:Dictionary=run.units[hero]
			if not hp.has(hero):return false
			unit.hp=clampi(hp[hero],0,unit.max_hp) if unit.hp>0 else 0
			unit.shield=0
			living=living or unit.hp>0
		if not living:return false
		if wave<3:
			run.wave+=1
			run.phase="cards"
			run.offers=draw()
			return model.commit(next)
		if not run.trial:
			var day:=today()
			if used(next,day)>=LIMIT:return false
			next.dungeon_daily={"day":day,"count":used(next,day)+1}
			var books:Dictionary=next.get("dungeon_books",{})
			books[ROLE]=int(books.get(ROLE,0))+1
			var bonus:=randf()<BONUS
			if bonus:books["공용"]=int(books.get("공용",0))+1
			next.dungeon_books=books
			next.dungeon_receipt={"id":id,"room":ROOM,"bonus":bonus}
	next.erase(SLOT)
	return model.commit(next)

static func hit(amount:int,bonus:Dictionary,outgoing:bool,kind:String)->int:
	if amount<=0:return amount
	if outgoing:
		var pct:=int(bonus.get("ATK",0))+int(bonus.get("BAS" if kind=="attack" else "SKL",0))
		return roundi(amount*(100+pct)*.01)
	var reduction:=int(bonus.get("GRD",0))+(int(bonus.get("WRD",0)) if kind!="attack" else 0)
	return maxi(1,roundi(amount*(100-mini(50,reduction))*.01))

static func absorb(unit:Dictionary,damage:int)->int:
	var absorbed:=mini(unit.get("stone_shield",0),maxi(0,damage))
	unit.stone_shield-=absorbed
	return damage-absorbed
