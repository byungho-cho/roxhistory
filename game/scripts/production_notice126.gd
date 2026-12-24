extends RefCounted

# Read-only, shared by the timer and roster. Growth continues without a farmer.
static func farm(model:GameState,key:String,cycle:Dictionary,worker:String)->String:
	var rec:=model.lookup_building(key)
	if rec.is_empty():return ""
	if rec.data.has("upgrade"):return "공사 중"
	if cycle.phase=="grow":return ""
	if cycle.phase in ["ready","harvest"]:
		if model.built_count()==0:return "움집 필요"
		if ResourceStorage.crop_room(model,cycle)<=0:return "곡식 창고 가득"
	if worker.is_empty():return "농부 필요"
	return ""

static func work(model:GameState,job:String,key:String)->String:
	if job in ["wood","stone"]:
		if ResourceStorage.building(model,job).is_empty():return ""
		if ResourceStorage.room(model,job)==0:return "목재 창고 가득" if job=="wood" else "석재 창고 가득"
	if job=="farmer" and not key.is_empty():
		return farm(model,key,FarmProduction.entry(model,key),ResidentJobs.new(model).assigned_to(key))
	return ""

static func remedy(reason:String)->String:
	match reason:
		"공사 중":return "공사 후 재개"
		"농부 필요":return "농부 배정  ›"
		"움집 필요":return "움집 건설"
		"곡식 창고 가득":return "곡식 사용"
	return ""
