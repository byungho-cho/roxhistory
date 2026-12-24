class_name ResidentJobs
extends RefCounted
## Persist only intent and paid-for cargo. Travel/work progress can safely restart.
var model: GameState
const MAX_RESIDENTS := 15
const BUILDING_JOBS := {"farm":"farmer", "outpost":"guard", "stone_store":"stone", "wood_store":"wood"}
const JOBS := ["idle", "wood", "stone", "farmer", "guard"]
func _init(game:GameState)->void:model=game

static func valid_id(id:String,count:int=MAX_RESIDENTS)->bool:
	if not id.begins_with("resident-"):return false
	var suffix:=id.trim_prefix("resident-")
	if not suffix.is_valid_int():return false
	var index:=int(suffix)
	return suffix==str(index) and index>=0 and index<mini(count,MAX_RESIDENTS)

static func valid_saved_jobs(s:Dictionary)->bool:
	if not s.has("resident_jobs"):return true
	if not s.resident_jobs is Dictionary:return false
	for id in s.resident_jobs:
		if not id is String or not id in ResidentAdmission.ids(s):return false
		var item:Variant=s.resident_jobs[id]
		if not item is Dictionary or not item.get("job") in JOBS or not item.get("cargo") is Dictionary:return false
		var cargo:Dictionary=item.cargo
		if cargo.is_empty():continue
		if not cargo.get("kind") in ["wood","stone","grain"]:return false
		var amount:Variant=cargo.get("amount")
		if not (amount is int or amount is float) or not is_finite(float(amount)) or amount!=int(amount) or amount<1 or amount>10000:return false
	return true

func available(id:String)->bool:
	if model.state.is_empty():return false
	# Physics checks membership for every resident. Avoid rebuilding the full
	# roster per actor, including on older saves with only a resident count.
	if model.state.has("resident_roster"):return id in model.state.resident_roster
	if not id.begins_with("resident-"):return false
	var index:=id.trim_prefix("resident-").to_int()
	return index>=0 and index<ResidentAdmission.count(model.state) and id=="resident-%d"%index
func entry(id:String)->Dictionary:
	return model.state.get("resident_jobs",{}).get(id,{"job":"idle","cargo":{}}).duplicate(true)
func assigned_count(job: String) -> int:
	var count := 0
	for id in ResidentAdmission.ids(model.state):
		if entry(id).job == job:count += 1
	return count

func gatherer_limit(job: String) -> int:
	var store := ResourceStorage.building(model,job)
	return 0 if store.is_empty() else clampi(int(store.get("level",1)),1,4)

func assign(id:String,job:String,building:String="")->bool:
	if model.busy or not available(id) or not job in JOBS:return false
	if job in ["farmer","guard"]:
		var found:=model.lookup_building(building)
		if found.is_empty() or found.kind!=("farm" if job=="farmer" else "outpost"):return false
		var occupant:=assigned_to(building)
		if not occupant.is_empty() and occupant!=id:return false
	if job in ["wood","stone"] and not building.is_empty():
		var found:=model.lookup_building(building)
		if found.is_empty() or found.kind!=ResourceStorage.STORE_KINDS[job]:return false
	if job in ["wood","stone"] and (gatherer_limit(job)==0 or (entry(id).job != job and assigned_count(job)>=gatherer_limit(job))):return false
	var next:=model.state.duplicate(true)
	var item:=entry(id);item.job=job;item.building=building if job in ["farmer","guard","wood","stone"] else ""
	if not next.has("resident_jobs"):next.resident_jobs={}
	next.resident_jobs[id]=item
	# Persist only with the first guided assignment. Existing farmers never opt in retroactively.
	if job=="farmer" and next.get("guided_intro",false) and not next.get("tutorial_skipped",false) and FirstQuests.current(model.state)==7:
		var cycle:=FarmProduction.entry(model,building)
		if cycle.phase=="prepare":
			if not next.has("farm_cycles"):next.farm_cycles={}
			cycle.first_sowing=true
			next.farm_cycles[building]=cycle
	var ok:=_commit(next)
	if ok:model.release_gather(id)
	return ok
func replace_assignment(occupant: String, id: String, job: String, building: String) -> bool:
	if model.busy or occupant == id or not available(occupant) or not available(id):
		return false
	if job in ["wood","stone"] and gatherer_limit(job)==0: return false
	var old := entry(occupant)
	var incoming := entry(id)
	if old.job != job or old.get("building","") != building or incoming.job != "idle" or job == "idle":
		return false
	var next := model.state.duplicate(true)
	old.job = "idle"
	old.building = ""
	incoming.job = job
	incoming.building = building
	next.resident_jobs[occupant] = old
	next.resident_jobs[id] = incoming
	if not _commit(next):
		return false
	model.release_gather(occupant)
	model.release_gather(id)
	return true

func _commit(next:Dictionary)->bool:
	model.busy=true
	var ok:=model.commit(next)
	model.busy=false
	return ok
func harvest(id:String,node_id:String,now:float=-1.0)->bool:
	if model.busy or not available(id) or model.chief_level()<=0 or not model.gather_available(node_id,id):return false
	var item:=entry(id)
	if item.job not in ["wood","stone"] or gatherer_limit(item.job)==0 or not item.cargo.is_empty():return false
	if now<0:now=Time.get_unix_time_from_system()
	if not is_finite(now):return false
	for node in model.nodes():
		if node.id!=node_id or node.kind!=item.job:continue
		var count:=int(model.state.depleted.get(node_id,0))
		if count>=int(node.charges):return false
		var amount:=int(DemoConfig.get_data().gather_yield)
		if amount<=0 or amount>10000:return false
		var next:=model.state.duplicate(true)
		next.depleted[node_id]=count+1
		if count+1>=int(node.charges):
			if not next.has("respawn_due"):next.respawn_due={}
			next.respawn_due[node_id]=now+randf_range(GameState.RESPAWN_MIN_SECONDS,GameState.RESPAWN_MAX_SECONDS)
		item.cargo={"kind":node.kind,"amount":amount}
		if not next.has("resident_jobs"):next.resident_jobs={}
		next.resident_jobs[id]=item
		return _commit(next)
	return false

# A full depot leaves the undelivered portion on the worker, including across saves.
func deposit(id:String)->bool:
	if model.busy or not available(id):return false
	var item:=entry(id)
	if item.cargo.is_empty():return false
	var kind:=str(item.cargo.kind);var amount:=int(item.cargo.amount)
	if not ResourceStorage.destination(model,kind,Vector2.ZERO).is_finite():return false

	var next:=model.state.duplicate(true)
	var guided:bool=kind=="grain" and item.cargo.has("first_plot")
	var delivered:=ResourceStorage.cargo_room(model,item.cargo) if guided else ResourceStorage.receive(model,next,kind,amount)
	if guided:next[kind]=int(next.get(kind,0))+delivered
	if delivered==0:return false
	if delivered==amount:item.cargo={}
	else:item.cargo.amount=amount-delivered
	next.resident_jobs[id]=item
	if not _commit(next):return false
	if guided:model.first_grain_stored.emit(id,delivered,amount-delivered)
	return true

func assigned_to(building:String)->String:
	for id in assigned_ids(building):return id
	return ""

static func clear_unavailable_gatherers(state: Dictionary) -> void:
	var kinds := []
	for building: Dictionary in state.get("facilities",[]):
		kinds.append(building.kind)
	for item: Dictionary in state.get("resident_jobs",{}).values():
		if item.job in ResourceStorage.STORE_KINDS and not ResourceStorage.STORE_KINDS[item.job] in kinds:
			item.job = "idle"
			item.building = ""

static func clear_building(next:Dictionary,key:String)->void:
	clear_unavailable_gatherers(next)
	for item in next.get("resident_jobs",{}).values():
		if item.get("building","")==key:
			if not key.begins_with("wood_store:") and not key.begins_with("stone_store:"):item.job="idle"
			item.building=""

static func remove_excess(next:Dictionary,count:int)->void:
	var roster:=ResidentAdmission.ids(next)
	var departed:Array=[]
	if not next.has("held_cargo"):next.held_cargo=[]
	for i in mini(count,roster.size()):
		var index:=randi_range(0,roster.size()-1);var id:String=roster[index]
		var item:Dictionary=next.get("resident_jobs",{}).get(id,{})
		if not item.get("cargo",{}).is_empty():
			var cargo:Dictionary=item.cargo
			next[cargo.kind]=int(next.get(cargo.kind,0))+int(cargo.amount)
		if next.has("resident_jobs"):next.resident_jobs.erase(id)
		departed.append(id);roster.remove_at(index)
	next.resident_roster=roster;next.resident_count=roster.size();next.last_departed=departed

func assigned_ids(building_key:String)->Array[String]:
	var result:Array[String]=[]
	var found:=model.lookup_building(building_key)
	if found.is_empty():return result
	for id in ResidentAdmission.ids(model.state):
		var item:=entry(id)
		if found.kind in ["stone_store","wood_store"]:
			if ResourceStorage.STORE_KINDS.get(item.job,"")==found.kind:result.append(id)
		elif item.get("building","")==building_key and item.job in ["farmer","guard"]:result.append(id)
	return result
