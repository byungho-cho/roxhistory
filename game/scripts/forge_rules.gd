extends RefCounted

const COLORS := {"han":"blue","uram":"orange","saebom":"gold","gahui":"silver","bau":"red"}
const GEMS := ["blue","orange","gold","silver","red","green","purple","teal","universal"]
const COST := 1

static func valid(s:Dictionary)->bool:
	for field in ["gems","gear_ranks"]:
		var counts:Variant=s.get(field,{})
		if not counts is Dictionary:return false
		for key in counts:
			if field=="gear_ranks" and not COLORS.has(key):return false
			if field=="gems" and key not in GEMS:return false
			if not BuildingRules.valid_number(counts[key],0,8 if field=="gear_ranks" else BuildingRules.MAX_RESOURCE,true):return false
	return true

static func quote(state:Dictionary,id:String)->Dictionary:
	if not COLORS.has(id):return {}
	var level:=int(HeroGrowth.read(state,id).level)
	var cap:=mini(8,level)
	var rank:=int(state.get("gear_ranks",{}).get(id,0))
	var count:=int(state.get("gems",{}).get(COLORS[id],0))
	var reason:=""
	if not HeroGrowth.owns(state,id):reason="모집 후 강화할 수 있어요"
	elif rank>=cap:reason="강화 한도에 도달했어요"
	elif count<COST:reason="강화 보석이 부족해요"
	return {"level":level,"rank":rank,"cap":cap,"count":count,"cost":COST,"reason":reason}

# Compare the displayed rank with the live save, including after a queued tap.
static func enhance(model,id:String,expected:int)->bool:
	if model.busy:return false
	var offer:=quote(model.state,id)
	if offer.is_empty() or offer.rank!=expected or offer.reason!="":return false
	var next:Dictionary=model.state.duplicate(true)
	if not next.has("gear_ranks"):next.gear_ranks={}
	next.gear_ranks[id]=expected+1
	next.gems[COLORS[id]]=offer.count-offer.cost
	model.busy=true
	var saved:bool=model.commit(next)
	model.busy=false
	return saved
