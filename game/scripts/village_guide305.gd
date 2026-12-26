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
	{"id":"shrine","title":"하늘에 닿는 기원","goal":"신당을 완공하세요.","tip":"4-10 승리와 신당 완공 후 반구대 던전이 열려요.","kind":"shrine","reward":[50,45,15]}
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
	for row in STEPS:
		if facts.get(row.id,false) and row.id not in done:done.append(row.id)

static func current(s:Dictionary)->int:
	if active(s):
		for i in STEPS.size():
			if STEPS[i].id not in s.get(DONE,[]):return START+i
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
