extends RefCounted

const SLOT := "dungeon_run"
const ROOM := "bangudae_water"
const LIMIT := 5
const STAGES := [32,38,40]
const TUNING := [[100,100],[120,110],[150,125]]
const CLOCK := 300.0
const ROLE := "무예"
# Numbers are final per-unit HP, normal hit and telegraph damage (v0.2).
# Unversioned water runs keep their original 0.570.583 roster and tuning.
const ROOMS := {
 "bangudae_water":{"title":"물빛 석단","role":ROLE,"book":2,"boss":"큰 멧돼지","stage":40,"tint":"ffb89d","waves":[
  [["forest",9000,32],["forest",9000,32]],
  [["forest",7750,28],["juvenile",9500,35],["juvenile",9500,35]],
  [["adult",36000,49,361],["juvenile",7250,30]]]},
 "bangudae_echo":{"title":"메아리 회랑","role":"수호","book":1,"boss":"회색늑대","stage":20,"tint":"a6dcff","waves":[
  [["Wolf",8650,34],["Wolf",8650,34]],
  [["Wolf",8900,33],["Wolf",8900,33],["Boar",9750,36]],
  [["Wolf",35250,50,343],["Wolf",7500,32]]]},
 "bangudae_shade":{"title":"물그늘 제단","role":"지혜","book":3,"boss":"호랑이","stage":30,"tint":"b5efc2","waves":[
  [["ForestFox",8750,33],["ForestFox",8750,33]],
  [["ForestFox",8500,32],["ForestFox",8500,32],["Wolf",10000,37]],
  [["Tiger",35750,51,352],["ForestFox",7250,30]]]},
 "bangudae_deep":{"title":"깊은 석실","role":"술법","book":4,"boss":"불곰","stage":40,"tint":"dcc3ff","waves":[
  [["BlackBear",9400,31],["BlackBear",9400,31]],
  [["BlackBear",9200,32],["BlackBear",9200,32],["Wolf",8900,33]],
  [["BrownBear",37000,48,370],["BlackBear",7400,29]]]}
}

# Freeze the pre-four-room checkpoint independently of campaign balance.
static func legacy_boss_wave(index:int)->Dictionary:
	var stats:=preload("res://scripts/hunt_expansion.gd").stats(40 if index==0 else 31,0)
	if index==0:stats.hp=30200
	return stats

static func modern(run:Dictionary)->bool:
	return run.get("layout",0)==2

const TEMPO63={
 "bangudae_water":["속공","적 체력 감소 · 빠른 돌파", [87,87,89], [100,100,100], 100],
 "bangudae_echo":["반격","강한 돌진 · 패링으로 반격", [96,96,105], [91,91,88], 134],
 "bangudae_shade":["지구전","초반 맹공 · 회복으로 버티기", [104,105,96], [106,106,94], 95],
 "bangudae_deep":["결전","장기전 · 불곰 체력 증가", [100,100,124], [94,94,92], 100]
}
static func profiled(run:Dictionary)->bool:
	return modern(run) and run.get("profile_version",0)==63

static func wave_data(run:Dictionary)->Array:
	var i:=int(run.wave)-1
	var base:Array=ROOMS[run.room].waves[i]
	if not profiled(run):return base
	var profile:Array=TEMPO63[run.room]
	var rows:=base.duplicate(true)
	for row in rows:
		if i!=2 or row.size()==4:
			row[1]=roundi(row[1]*profile[2][i]*.01)
		row[2]=roundi(row[2]*profile[3][i]*.01)
		if row.size()==4:row[3]=roundi(row[3]*profile[4]*.01)
	return rows

static func configure(row:Dictionary,run:Dictionary)->void:
	row.schedule=[[10,20,30],[12,20,30],[13,18,24]][int(run.wave)-1]
	if not modern(run):
		if run.wave==3:
			row.prey.append("forest")
			row.forest_species.append("Marten")
		return
	row.prey=[]
	row.forest_species=[]
	row.dangerous=[]
	row.charges=0
	row.prey_level=20
	for data in wave_data(run):
		var boss:bool=data.size()==4
		row.forest_species.append(data[0])
		row.prey.append("adult" if boss else ("juvenile" if data[0] in ["juvenile","Boar"] else "forest"))
		if boss:
			row.dangerous=[0]
			row.charges=3

static func stats(run:Dictionary,index:int)->Dictionary:
	var data:Array=wave_data(run)[index]
	return {"hp":data[1],"attack":data[2],"skill":data[3] if data.size()==4 else 0,"level":20}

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

# Only filter new rolls. Saved offers stay legal and are never redrawn on resume.
static func draw(run:Dictionary={})->Array:
	var focus:=false
	var missing:=false
	var regen_gain:=false
	var effects:Dictionary=run.get("effects",{})
	for unit in run.get("units",{}).values():
		if unit.hp<=0:continue
		focus=focus or unit.hp*2<=unit.max_hp
		missing=missing or unit.hp<unit.max_hp
		regen_gain=regen_gain or unit.hp+roundi(unit.max_hp*effects.get("REG",0)*.01)<unit.max_hp
	var pools:={"공격":[],"방어":[],"회복":[]}
	for key in CARDS.data:
		var kind:String=key.left(3)
		if not run.is_empty():
			if kind=="RES" and not focus:continue
			if kind=="REG" and run.wave==3 and not regen_gain:continue
			if kind=="WRD" and effects.get("GRD",0)+effects.get("WRD",0)>=50:continue
		pools[CARDS.data[key][0]].append(key)
	var offense=pools["공격"].pick_random()
	var recovery=pools["회복"].pick_random()
	# At full health overflow and shield would otherwise offer the same one-wave effect.
	if not run.is_empty() and not missing and recovery.begins_with("HEL"):
		pools["방어"]=pools["방어"].filter(func(key):return not key.begins_with("SHD"))
	return [offense,pools["방어"].pick_random(),recovery]

static func begin(model,replace_id:String="",room:String=ROOM)->bool:
	var state:Dictionary=model.state
	if not ROOMS.has(room) or not allowed(state):return false
	var previous:Dictionary=state.get(SLOT,{})
	if not previous.is_empty() and (previous.id!=replace_id or previous.room==room):return false
	var trial:=not GameState.gate_ready(state)
	if not trial and used(state,today())>=LIMIT:return false
	var eligible:=[]
	for hero in HeroGrowth.HEROES:
		if HeroGrowth.owns(state,hero):eligible.append(hero)
	var party:Array=PARTY.active_party(state,eligible)
	if trial:party=["han","uram","saebom"]
	if party.is_empty():return false
	var run:={"id":Crypto.new().generate_random_bytes(12).hex_encode(),"room":room,"layout":2,"profile_version":63,"dungeon":"bangudae",
		"wave":1,"phase":"cards","trial":trial,"party":party,"units":{},"offers":[],"history":[],"effects":{},"remaining":CLOCK}
	for hero in party:
		var level:int=20 if trial else HeroGrowth.read(state,hero).level
		var hp:int=HeroGrowth.equipped(state,hero,level).hp
		run.units[hero]={"max_hp":hp,"hp":hp,"shield":0,"level":level}
	run.offers=draw(run)
	var next:=state.duplicate(true)
	next[SLOT]=run
	return model.commit(next)

static func heal(unit:Dictionary,pct:int,overflow:=false)->void:
	if unit.hp<=0 or pct<=0:return
	var healed:int=unit.hp+roundi(unit.max_hp*pct*.01)
	if overflow:unit.shield+=maxi(0,healed-unit.max_hp)
	unit.hp=mini(unit.max_hp,healed)

static func card_for_wave(run:Dictionary,key:String)->Array:
	var data:Array=CARDS.data[key].duplicate()
	if key.begins_with("REG-") and run.get("wave",1)==3:
		data[3]=roundi(float(data[3])*1.5)
		data[2]="마지막 웨이브 회복"
		data[4]="이번 웨이브 시작 시 1회"
	return data

static func reduction_for(bonus:Dictionary,normal:bool)->int:
	var ward:=int(bonus.get("WRD",0))
	return mini(50,int(bonus.get("GRD",0))+(floori(ward*.25) if normal else ward))

static func apply_card(run:Dictionary,key:String)->void:
	var type:=key.get_slice("-",0)
	var pct:=int(card_for_wave(run,key)[3])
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
	if not ROOMS.has(run.room) or not can_resume(next,run):return false
	apply_card(run,key)
	return model.commit(next)

static func can_resume(state:Dictionary,run:Dictionary)->bool:
	if run.trial:return state.get("debug_unlimited_buildings",false)
	return GameState.gate_ready(state) and used(state,today())<LIMIT

static func finish(model,id:String,wave:int,win:bool,hp:Dictionary,elapsed:float)->bool:
	var next:Dictionary=model.state.duplicate(true)
	var run:Dictionary=next.get(SLOT,{})
	if run.get("id")!=id or run.wave!=wave or run.phase!="fight" or not ROOMS.has(run.room):return false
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
			run.offers=draw(run) if modern(run) else draw()
			return model.commit(next)
		if not run.trial:
			var day:=today()
			if used(next,day)>=LIMIT:return false
			next.dungeon_daily={"day":day,"count":used(next,day)+1}
			var books:Dictionary=next.get("dungeon_books",{})
			var role:String=ROOMS[run.room].role
			books[role]=int(books.get(role,0))+1
			var bonus:=randf()<BONUS
			if bonus:books["공용"]=int(books.get("공용",0))+1
			next.dungeon_books=books
			next.dungeon_receipt={"id":id,"room":run.room,"bonus":bonus}
	next.erase(SLOT)
	return model.commit(next)

static func hit(amount:int,bonus:Dictionary,outgoing:bool,kind:String)->int:
	if amount<=0:return amount
	if outgoing:
		var pct:=int(bonus.get("ATK",0))+int(bonus.get("BAS" if kind=="attack" else "SKL",0))
		return roundi(amount*(100+pct)*.01)
	var reduction:=reduction_for(bonus,kind=="attack")
	return maxi(1,roundi(amount*(100-mini(50,reduction))*.01))

static func absorb(unit:Dictionary,damage:int)->int:
	var absorbed:=mini(unit.get("stone_shield",0),maxi(0,damage))
	unit.stone_shield-=absorbed
	return damage-absorbed
