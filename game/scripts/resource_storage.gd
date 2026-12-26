class_name ResourceStorage
extends RefCounted
const STORE_KINDS:={"wood":"wood_store","stone":"stone_store"}
static func building(model:GameState,kind:String)->Dictionary:
	for item in model.facilities():
		if item.kind==STORE_KINDS.get(kind,""):return item
	return {}
static func capacity(model:GameState,kind:String)->int:
	if kind=="grain":
		var total:=100
		for farm in model.facilities():
			if farm.kind=="farm":total+=BuildingRules.storage("farm",int(farm.get("level",1)))
		return total
	if not STORE_KINDS.has(kind):return 0
	var store:=building(model,kind)
	return BuildingRules.storage(STORE_KINDS[kind],int(store.get("level",0)))
static func room(model:GameState,kind:String)->int:
	return maxi(0,capacity(model,kind)-int(model.state.get(kind,0)))
# Only the first guided cut carries this marker. Quest rewards can already exceed capacity.
static func crop_room(model:GameState,cycle:Dictionary)->int:
	if cycle.get("first_sowing",false) and not model.state.get("tutorial_skipped",false):
		return maxi(0,BuildingRules.MAX_RESOURCE-int(model.state.get("grain",0)))
	return room(model,"grain")

static func cargo_room(model:GameState,cargo:Dictionary)->int:
	var kind:=str(cargo.get("kind",""))
	if kind=="grain" and cargo.has("first_plot") and not model.state.get("tutorial_skipped",false):
		return clampi(int(cargo.amount),0,maxi(0,BuildingRules.MAX_RESOURCE-int(model.state.get(kind,0))))
	return room(model,kind)

static func receive(model:GameState,next:Dictionary,kind:String,amount:int)->int:
	# Only new gathering/delivery uses this. Existing balances and refunds are never clamped.
	var accepted:=mini(maxi(0,capacity(model,kind)-int(next.get(kind,0))),maxi(0,amount))
	next[kind]=int(next.get(kind,0))+accepted
	return accepted
static func destination(model:GameState,kind:String,from:Vector2)->Vector2:
	if kind=="grain":return model.nearest_home(from)
	var store:=building(model,kind)
	if not store.is_empty():return model.entry_position(store)
	return model.building_position("chief") if model.chief_level()>0 else Vector2.INF
static func destination_exists(model:GameState,kind:String,point:Vector2)->bool:
	if kind!="grain":return destination(model,kind,point)==point
	for home in model.homes():
		if model.entry_position(home)==point:return true
	return false

static func delivery_name(model:GameState,kind:String)->String:
	if kind=="grain":return "주민 움집"
	if building(model,kind).is_empty():return "촌장집"
	return "제재소" if kind=="wood" else "채석장"

static func expansion_needs(model:GameState,cost:Dictionary)->Array[Dictionary]:
	var rows:Array[Dictionary]=[]
	for material in STORE_KINDS:
		var price:=int(cost.get(material,0))
		var kind:String=STORE_KINDS[material]
		if price<=BuildingRules.storage(kind,0):continue
		var target:=1
		while target<BuildingRules.max_level(kind) and BuildingRules.storage(kind,target)<price:target+=1
		var level:=int(building(model,material).get("level",0))
		rows.append({"kind":kind,"name":"제재소" if material=="wood" else "채석장","level":level,"target":target,"ok":capacity(model,material)>=price})
	return rows

static func capacity_hint(model:GameState,cost:Dictionary)->String:
	var issues:=PackedStringArray()
	for row in expansion_needs(model,cost):
		if not row.ok:issues.append("%s Lv.%d"%[row.name,row.target])
	return " · ".join(issues)+" 필요" if not issues.is_empty() else ""

static func shortage_hint(model:GameState,cost:Dictionary)->String:
	var limits:=capacity_hint(model,cost)
	if not limits.is_empty():return limits
	var missing:=PackedStringArray()
	var sources:=PackedStringArray()
	for kind in ["wood","stone"]:
		var price:=int(cost.get(kind,0))
		if price<=int(model.state.get(kind,0)):continue
		missing.append(kind)
		sources.append("나무" if kind=="wood" else "바위")
	if missing.is_empty():return ""
	for node in model.nodes():
		if node.kind in missing and model.can_gather_active_node(node,"hero"):
			missing.erase(node.kind)
			if missing.is_empty():break
	if not missing.is_empty():
		return ("나무" if missing[0]=="wood" else "바위")+" 채집은 잠시 후 시도하세요"
	return "마을에서 "+"·".join(sources)+"를 눌러 채집하세요"

static func gather_reason(model:GameState,id:String)->String:
	for node in model.nodes():
		if node.id==id and room(model,node.kind)<=0:return "%s 저장 공간이 가득 찼어요"%("목재" if node.kind=="wood" else "석재")
	return "다른 채집자가 선택한 대상이에요"
