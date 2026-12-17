extends RefCounted

const COLORS := {"handaxe":"blue","chopper":"orange"}
const LABEL := {"scraper":"긁개","burin":"새기개","pottery":"빗살무늬 토기","mill":"갈돌과 갈판","spindle":"가락바퀴","needle":"뼈바늘","handaxe":"주먹도끼","chopper":"찍개","blue":"파란","orange":"주황","gold":"금빛","silver":"은빛","red":"빨간","green":"초록","purple":"보라","teal":"청록","universal":"만능"}
const KEYS := {"relics": ["handaxe","chopper","scraper","burin","pottery","mill","spindle","needle"], "ores":preload("res://scripts/forge_rules.gd").GEMS}
const FLAGS := {"craft_claims":["video","handaxe","chopper","scraper","burin","pottery","mill","spindle","needle"],"craft_discovery":["handaxe","chopper","scraper","burin","pottery","mill","spindle","needle"]}

static func valid(s:Dictionary)->bool:
	if not BuildingRules.valid_number(s.get("craft_revision",0),0,2147483647,true):return false
	for field in KEYS.keys()+FLAGS.keys():
		var data:Variant=s.get(field,{})
		if not data is Dictionary:return false
		for id in data:
			if KEYS.has(field):
				if id not in KEYS[field] or not BuildingRules.valid_number(data[id],0,BuildingRules.MAX_RESOURCE,true):return false
			elif id not in FLAGS[field] or not data[id] is bool:return false
	return true

static func add(s:Dictionary,field:String,id:String,n:int):
	if not s.has(field):s[field]={}
	s[field][id]=int(s[field].get(id,0))+n

# Caller commits this copy together with chapter progress and meat.
static func grant(s:Dictionary,id:String)->bool:
	if id not in FLAGS.craft_claims or s.get("craft_claims",{}).get(id,false):return false
	if not s.has("craft_claims"):s.craft_claims={}
	s.craft_claims[id]=true
	if id=="video":
		add(s,"ores","universal",20)
	else:
		add(s,"relics",id,1)
		if not s.has("craft_discovery"):s.craft_discovery={}
		s.craft_discovery[id]=true
	return true

static func yield_for(roll:int)->int:
	for i in 8:
		if roll<[11,30,60,79,90,96,99,100][i]:return i+3
	return 10

static func exchange(model,refine:bool,request:Dictionary,revision:int)->Dictionary:
	if model.busy or request.is_empty() or revision!=int(model.state.get("craft_revision",0)):return {}
	var s:Dictionary=model.state.duplicate(true)
	var field:="ores" if refine else "relics"
	if refine and request.size()!=1:return {}
	var receipt:={}
	for id in request:
		if not refine and not COLORS.has(id):return {}
		if id not in KEYS[field] or not request[id] is int or request[id]<=0:return {}
		var units:int=request[id]
		var available:=int(s.get(field,{}).get(id,0))
		if units>available/(5 if refine else 1):return {}
		add(s,field,id,-units*(5 if refine else 1))
		if refine:
			receipt[id]=units
			add(s,"gems",id,units)
		else:
			var total:=0
			for i in units:total+=yield_for(randi_range(0,99))
			receipt[COLORS[id]]=total
			add(s,"ores",COLORS[id],total)
	s.craft_revision=revision+1
	model.busy=true
	var ok:bool=model.commit(s)
	model.busy=false
	return receipt if ok else {}

static func inventory(s:Dictionary)->Array:
	var result:=[]
	for field in ["relics","ores","gems"]:
		for id in s.get(field,{}):
			var n:=int(s[field][id])
			if n>0:
				var prefix:String={"relics":"relic-","ores":"ore-","gems":"gem-"}[field]
				var suffix:String={"relics":"","ores":" 광석","gems":" 보석"}[field]
				result.append([prefix+id,LABEL[id]+suffix,n])
	return result
