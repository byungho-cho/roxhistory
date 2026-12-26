extends RefCounted

# Save receipts by stable ID. Journal positions are only used for presentation.
const START := 8
const DONE := "village_guide_done"
const PAID := "village_guide_paid"
const INITIAL := [[100,0,0],[0,100,0],[0,0,100],[40,25,50],[30,35,50],[50,45,50],[30,25,50],[35,30,50]]
const STEPS := [
	{"id":"return","title":"첫 사냥의 결실","goal":"1-1에서 첫 승리를 거두세요.","tip":"첫 승리 보상으로 두 번째 움집을 준비하세요.","kind":"hunt","reward":[75,65,20]},
	{"id":"neighbor","title":"새로운 이웃","goal":"주민 움집을 두 채까지 지으세요.","tip":"건설에서 움집을 한 채 더 지으세요.","kind":"hut","reward":[25,35,20]},
	{"id":"mill","title":"풍부한 숲의 선물","goal":"제재소를 지으세요.","tip":"움집과 농장이 있으면 제재소를 지을 수 있어요.","kind":"wood_store","reward":[30,25,20]},
	{"id":"logger","title":"나무꾼의 하루","goal":"제재소에 주민을 배정하세요.","tip":"빈자리가 없다면 움집을 확장해 이웃을 맞으세요.","kind":"wood","reward":[25,30,20]},
	{"id":"pit","title":"단단한 돌의 쓰임","goal":"채석장을 지으세요.","tip":"석재를 모으고 저장할 자리를 마련해요.","kind":"stone_store","reward":[25,30,20]},
	{"id":"mason","title":"돌을 다루는 사람들","goal":"채석장에 주민을 배정하세요.","tip":"주민을 선택해 석재 채집을 맡기세요.","kind":"stone","reward":[40,35,20]},
	{"id":"fire","title":"따뜻한 불씨","goal":"마을에 화덕을 지으세요.","tip":"촌장집 2단계부터 건설할 수 있어요.","kind":"hearth","reward":[30,25,15]},
	{"id":"friend","title":"믿음직한 동료","goal":"우람을 동료로 맞이하세요.","tip":"1-3에서 승리하면 우람이 함께해요.","kind":"hunt","reward":[30,35,15]},
	{"id":"grow","title":"강해지는 우리","goal":"영웅 한 명을 2레벨로 키우세요.","tip":"사냥에서 얻은 고기로 영웅을 성장시키세요.","kind":"hero","reward":[35,30,15]},
	{"id":"train","title":"마을의 수호자","goal":"훈련소를 지으세요.","tip":"촌장집 2단계부터 건설할 수 있어요.","kind":"training","reward":[80,75,15]},
	{"id":"chief3","title":"더 넓은 터전","goal":"촌장집을 3단계로 확장하세요.","tip":"초소를 지을 수 있게 돼요.","kind":"chief","reward":[75,75,15]},
	{"id":"guard","title":"마을을 지켜라","goal":"초소를 짓고 경비를 배정하세요.","tip":"초소를 완공한 뒤 근무할 주민을 고르세요.","kind":"outpost","reward":[90,85,15]},
	{"id":"chief4","title":"번영하는 마을","goal":"촌장집을 4단계로 확장하세요.","tip":"신당을 지을 수 있게 돼요.","kind":"chief","reward":[35,40,15]},
	{"id":"shrine","title":"하늘에 닿는 기원","goal":"신당을 완공하세요.","tip":"4-10 승리와 신당 완공 후 반구대 던전이 열려요.","kind":"shrine","reward":[50,45,15]},
	{"id":"homes4","title":"더 많은 이웃","goal":"주민 네 명이 살 자리를 마련하세요.","tip":"움집을 확장해 빈자리를 늘리세요.","kind":"hut","reward":[65,50,10]},
	{"id":"field2","title":"풍요로운 들판","goal":"농장 한 곳을 Lv.2로 확장하세요.","tip":"농장을 확장하면 곡식을 더 많이 보관해요.","kind":"farm","reward":[55,45,10]},
	{"id":"mill3","title":"숲의 힘","goal":"제재소 Lv.3을 달성하세요.","tip":"목재 저장량과 나무꾼 자리가 늘어나요.","kind":"wood_store","reward":[80,80,15]},
	{"id":"pit3","title":"돌의 힘","goal":"채석장 Lv.3을 달성하세요.","tip":"석재 저장량과 석공 자리가 늘어나요.","kind":"stone_store","reward":[85,75,15]},
	{"id":"thrive","title":"마을의 번영","goal":"주민 세 명과 목재·석재 생산을 갖추세요.","tip":"나무꾼과 석공이 한 명씩 함께 일해야 해요.","kind":"hut","reward":[95,80,20]},
	{"id":"stores4","title":"새로운 시대의 준비","goal":"제재소와 채석장을 모두 Lv.4로 확장하세요.","tip":"두 시설이 준비되면 촌장집을 확장할 수 있어요.","kind":"wood_store","reward":[180,155,25]},
	{"id":"cliff","title":"바위에 새긴 약속","goal":"4-10에서 승리하세요.","tip":"사냥에서 얻은 고기로 영웅을 키워 보세요.","kind":"hunt","reward":[120,85,15]},
	{"id":"gate","title":"신비로운 돌문","goal":"반구대 던전에 처음 방문하세요.","tip":"선택 임무예요. 신당에서 돌문을 열 수 있어요.","kind":"shrine","reward":[30,30,20],"optional":true},
	{"id":"chief5","title":"부족에서 국가로","goal":"촌장집 Lv.5를 완공하세요.","tip":"두 시설을 Lv.4까지 확장한 뒤 공사를 시작하세요.","kind":"chief","reward":[65,60,25]},
	{"id":"dawn","title":"새로운 역사의 시작","goal":"고조선의 첫 터를 선택하고 개막을 마치세요.","tip":"4-10 승리와 촌장집 Lv.5가 필요해요.","kind":"chief","reward":[90,85,40]}
]

static func active(s:Dictionary)->bool:
	return s.get("hunt_ch1_completed",{}).get("ch1-01",false) or "return" in s.get(DONE,[])

static func valid(s:Dictionary)->bool:
	for key in [DONE,PAID]:
		var ids:Variant=s.get(key,[])
		if not ids is Array or ids.size()>STEPS.size():return false
		for id in ids:
			if not id is String or ids.count(id)>1:return false
			if key==PAID and id not in s.get(DONE,[]):return false
			if not STEPS.any(func(step):return step.id==id):return false
	return true

static func remember(s:Dictionary)->void:
	if s.is_empty():return
	var done:Array=s.get(DONE,[])
	s[DONE]=done
	if done.size()==STEPS.size():return
	var level:=int(s.get("chief_level",0))
	var facts:={"return":active(s),"neighbor":s.get("homes",[]).size()>=2,"chief3":level>=3,"chief4":level>=4,
		"friend":s.get("hunt_ch1_completed",{}).get("ch1-03",false) or "uram" in s.get("hunt_ch1_recruited",[])}
	for b in s.get("facilities",[]):
		var key:String={"wood_store":"mill","stone_store":"pit","training":"train","hearth":"fire","shrine":"shrine"}.get(b.kind,"")
		if key!="":facts[key]=true
	for item in s.get("resident_jobs",{}).values():
		var key:String={"wood":"logger","stone":"mason","guard":"guard"}.get(item.job,"")
		if key!="" and (key!="guard" or not str(item.get("building","")).is_empty()):facts[key]=true
	for hero in s.get("hero_growth",{}).values():
		if int(hero.get("level",1))>=2:facts.grow=true
	var slots:=0
	for home in s.get("homes",[]):slots+=[1,2,3,5][clampi(int(home.get("level",1)),1,4)-1]
	var levels:={"wood_store":0,"stone_store":0,"farm":0}
	for b in s.get("facilities",[]):
		if levels.has(b.kind):levels[b.kind]=maxi(levels[b.kind],int(b.get("level",1)))
	var workers:={}
	for id in ResidentAdmission.ids(s):
		var role:String=s.get("resident_jobs",{}).get(id,{}).get("job","")
		if role in ["wood","stone"]:workers[role]=true
	facts.homes4=slots>=4
	facts.field2=levels.farm>=2
	facts.mill3=levels.wood_store>=3
	facts.pit3=levels.stone_store>=3
	facts.thrive=ResidentAdmission.count(s)>=3 and workers.size()==2 and levels.wood_store>0 and levels.stone_store>0
	facts.stores4=mini(levels.wood_store,levels.stone_store)>=4
	facts.cliff=s.get("hunt_ch1_completed",{}).get("ch4-10",false)
	facts.gate=s.get("bangudae_gate_seen",false) or s.get("bangudae_intro306_seen",false)
	facts.chief5=level>=5
	facts.dawn=facts.chief5 and facts.cliff and s.get("era253","done")=="done"
	for row in STEPS:
		if facts.get(row.id,false) and row.id not in done:done.append(row.id)

static func current(s:Dictionary)->int:
	if active(s):
		for i in STEPS.size():
			if not STEPS[i].get("optional",false) and STEPS[i].id not in s.get(DONE,[]):return START+i
	return -1

static func pending(s:Dictionary)->Array[int]:
	var ids:Array[int]=[]
	if active(s):
		for i in STEPS.size():
			var key:String=STEPS[i].id
			if key in s.get(DONE,[]) and key not in s.get(PAID,[]):ids.append(i+START)
	return ids

static func reward(index:int)->Array:
	return INITIAL[index] if index<START else STEPS[index-START].reward

static func total(indices:Array)->Array:
	var result:=[0,0,0]
	for index in indices:
		var amounts:=reward(index)
		for i in 3:result[i]+=amounts[i]
	return result

static func grant(next:Dictionary,indices:Array,initial_ids:Array)->void:
	for index in indices:
		if index<START:next.quests_claimed.append(initial_ids[index])
		else:
			if not next.has(PAID):next[PAID]=[]
			next[PAID].append(STEPS[index-START].id)
	var amounts:=total(indices)
	for i in 3:
		var kind:String=["wood","stone","grain"][i]
		next[kind]=int(next.get(kind,0))+amounts[i]

static func optional(i:int)->bool:
	return i>=START and i<START+STEPS.size() and STEPS[i-START].get("optional",false)

static func target(action:String,text:String,key:String="",extra:String="")->Dictionary:
	return {"action":action,"text":text,"key":key,"extra":extra}

static func site(m,kind:String)->String:
	if kind=="chief":return kind
	var pick:=""
	var best:=999
	var group:String="homes" if kind=="hut" else "outposts" if kind=="outpost" else "facilities"
	var entries:Array=m.state.get(group,[])
	for ix in entries.size():
		var b:Dictionary=entries[ix]
		if group=="facilities" and b.kind!=kind:continue
		var lv:=int(b.get("level",1))
		if lv<best:
			best=lv
			pick=m.home_key(ix) if kind=="hut" else kind+":"+str(b.uid)
	return pick

static func work(m,kind:String,key_hint:String)->Dictionary:
	var s:Dictionary=m.state
	if kind=="chief" and s.has("chief_upgrade"):return target("site","촌장집 확장 중 · 자리를 비워도 돼요","chief")
	for job in s.get("construction_jobs",[]):
		if job.kind==kind:return target("job",BuildingWorkflow.building_name(job.kind)+" 건설 중 · 자리를 비워도 돼요",job.uid)
	for key in OwnedBuildingUpgrades.keys(m):
		var b:Dictionary=m.lookup_building(key)
		if key_hint==key and b.data.has("upgrade"):return target("site",BuildingWorkflow.building_name(b.kind)+" 확장 중 · 자리를 비워도 돼요",key)
	if s.has("chief_upgrade"):return target("site","촌장집 확장 중 · 자리를 비워도 돼요","chief")
	for job in s.get("construction_jobs",[]):return target("job",BuildingWorkflow.building_name(job.kind)+" 건설 중 · 자리를 비워도 돼요",job.uid)
	for key in OwnedBuildingUpgrades.keys(m):
		var b:Dictionary=m.lookup_building(key)
		if b.data.has("upgrade"):return target("site",BuildingWorkflow.building_name(b.kind)+" 확장 중 · 자리를 비워도 돼요",key)
	return {}

static func facility(m,kind:String,upgrade:=true)->Dictionary:
	var key:=site(m,kind) if upgrade else ""
	var label:=BuildingWorkflow.building_name(kind)
	var to:=1 if key=="" else int(m.lookup_building(key).data.get("level",1))+1
	if kind in ["wood_store","stone_store","farm"] and key=="":
		if m.built_count()==0:return facility(m,"hut",false)
		if kind!="farm" and site(m,"farm")=="":return facility(m,"farm",false)
	if kind=="hut" and key!="" and to>4:return target("people","주민 배정 확인하기")
	if kind=="hut" and key=="" and m.chief_level()>0 and m.built_count()>=m.home_limit():return facility(m,"chief")
	if m.chief_level()<BuildingRules.minimum_chief(kind,to):return facility(m,"chief")
	if kind=="chief" and to==5 and not m.state.has("chief_upgrade") and m.chief_needs_chapter_four():return target("hunt","4-10 승리 후 촌장집을 확장하세요")
	var price:Dictionary=m.building_cost(kind,to)
	for need in ResourceStorage.expansion_needs(m,price):
		if not need.ok:return facility(m,need.kind)
	if m.pending_construction_count(kind)>0 or (key!="" and m.lookup_building(key).data.has("upgrade")) or not m.builder_available():
		var running:=work(m,kind,key)
		if not running.is_empty():
			running.waiting=true
			return running
	for k in ["wood","stone"]:
		var gap:=int(price.get(k,0))-int(m.state.get(k,0))
		if gap>0:return target("gather","%s %d개 더 모으기 · %s"%["목재" if k=="wood" else "석재",gap,label],k)
	if key=="":return target("build",label+" 건설하기",kind)
	return target("site","%s Lv.%d 확장하기"%[label,to],key)

static func staffing(m,role:String)->Dictionary:
	var label:String={"wood":"나무꾼","stone":"석공","guard":"경비"}[role]
	var kind:String=ResourceStorage.STORE_KINDS.get(role,"outpost")
	var key:=site(m,kind)
	if key=="":return facility(m,kind)
	var jobs:=ResidentJobs.new(m)
	for id in ResidentAdmission.ids(m.state):
		if jobs.entry(id).job=="idle":return target("assign",label+" 배정하기",key)
	if m.resident_count()<ResidentAdmission.MAX_RESIDENTS:
		var free:int=m.resident_capacity()-m.resident_count()
		if free<maxi(1,m.family_visitor_count()) and m.resident_capacity()<ResidentAdmission.MAX_RESIDENTS:return facility(m,"hut")
		if m.family_available():return target("visit","새 이웃 맞이하기 · "+label+" 배정")
		if m.resident_count()==0:return target("people","다음 이웃을 기다리고 있어요")
	return target("people","주민 업무 변경 · "+label+" 배정")

static func route(m,index:int)->Dictionary:
	var step:Dictionary=STEPS[index-START]
	match step.id:
		"return","friend","cliff":return target("hunt",step.goal)
		"grow":
			if m.state.get("guided_intro",false) and not m.state.get("tutorial_skipped",false) and not m.state.get("hunt_ch1_completed",{}).get("ch1-03",false) and not HeroGrowth.owns(m.state,"uram"):return target("hunt","1-3 승리 후 영웅을 키울 수 있어요")
			return target("hero","고기로 영웅을 Lv.2로 키우세요") if int(m.state.get("meat",0))>0 else target("hunt","사냥에서 성장에 쓸 고기를 모으세요")
		"neighbor":return facility(m,"hut",false)
		"logger","mason":return staffing(m,step.kind)
		"guard":return staffing(m,"guard")
		"thrive":
			if m.resident_count()<3:
				if m.resident_capacity()-m.resident_count()<maxi(1,m.family_visitor_count()):return facility(m,"hut")
				if m.family_available():return target("visit","새 이웃 맞이하기 · 주민 %d/3명"%m.resident_count())
				return target("people","다음 이웃을 기다려요 · 주민 %d/3명"%m.resident_count())
			return staffing(m,"wood" if ResidentJobs.new(m).assigned_count("wood")==0 else "stone")
		"stores4","chief5":
			var pair:=PackedStringArray()
			var first:=""
			for row in ResourceStorage.expansion_needs(m,BuildingRules.cost("chief",5)):
				pair.append("%s %d/%d"%[row.name,mini(row.level,row.target),row.target])
				if not row.ok and first=="":first=row.kind
			if first!="":
				var go:=facility(m,first)
				go.extra="    ·    ".join(pair)
				return go
			return facility(m,"chief")
		"gate":
			if not m.state.get("hunt_ch1_completed",{}).get("ch4-10",false):return target("hunt","4-10 승리 후 돌문이 열려요")
			var key:=site(m,"shrine")
			return facility(m,"shrine") if key=="" else target("site","신당에서 반구대 던전 입장",key)
		"dawn":
			if not m.state.get("hunt_ch1_completed",{}).get("ch4-10",false):return target("hunt","4-10에서 승리하세요")
			if m.chief_level()<5:return facility(m,"chief")
			return target("era","고조선 개막 이어가기")
	return facility(m,step.kind)
