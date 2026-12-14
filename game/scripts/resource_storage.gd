class_name ResourceStorage
extends RefCounted
const STORE_KINDS:={"wood":"wood_store","stone":"stone_store"}
const LIMITS:=[300,500,1000,2000]
static func building(model:GameState,kind:String)->Dictionary:
	for item in model.facilities():
		if item.kind==STORE_KINDS.get(kind,""):return item
	return {}
static func capacity(model:GameState,kind:String)->int:
	if kind=="grain":
		var total:=100
		for home in model.homes():total+=100*clampi(int(home.get("level",1)),1,4)
		return total
	var store:=building(model,kind)
	return LIMITS[clampi(int(store.get("level",1)),1,4)-1] if not store.is_empty() else 100
static func room(model:GameState,kind:String)->int:
	return maxi(0,capacity(model,kind)-int(model.state.get(kind,0)))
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

static func shortage_hint(model:GameState,cost:Dictionary)->String:
	var missing:=PackedStringArray()
	var sources:=PackedStringArray()
	for kind in ["wood","stone"]:
		var price:=int(cost.get(kind,0))
		if price<=int(model.state.get(kind,0)):continue
		if price>capacity(model,kind):
			var store:Dictionary=building(model,kind)
			var name:="제재소" if kind=="wood" else "채석장"
			if store.is_empty():return "저장 한도 초과 · "+name+" 건설 필요"
			if int(store.level)<LIMITS.size():return "저장 한도 초과 · "+name+" 확장 필요"
			return "저장 한도를 초과했어요"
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
