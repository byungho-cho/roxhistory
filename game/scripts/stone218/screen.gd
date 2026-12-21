extends RefCounted
const Run = preload("res://scripts/stone218/run.gd")
const HERO_NAMES := {"han":"한결","uram":"우람","saebom":"새봄","gahui":"가희","bau":"바우"}

static func open(app)->void:
	var s:Dictionary=app.model.state
	var run:Dictionary=s.get(Run.SLOT,{})
	var test:=not GameState.gate_ready(s)
	var count:=Run.LIMIT-Run.used(s,Run.today())
	var body:="물빛 석단   ·   Lv.20   ·   3웨이브\n카드를 한 장 고른 뒤 전투를 시작합니다.\n\n"
	body+="오늘 남은 성공 횟수   %d / 5\n무예 비기 1권 확정   ·   공용 비기 추가 10%%\n\n"%count
	body+="잠금  |  수호   ·   지혜   ·   술법   ·   다음 던전"
	var caption:="입장"
	var locked:=not Run.allowed(s) or (not test and count<=0)
	if test:body+="\n\n"+("개발 체험 · 보상과 횟수는 기록하지 않습니다." if Run.allowed(s) else "4-10 승리와 신당 완공이 필요합니다.")
	if run.get("room")==Run.ROOM:
		caption="이어하기"
		body+="\n\n%d웨이브 · %s"%[run.wave,"카드 선택" if run.phase=="cards" else "전투 시작 전"]
		locked=not Run.can_resume(s,run)
		if run.trial:body+="  ·  체험"
	app.show_modal("반구대 암각화",body,[{"text":"닫기","action":app.close_modal},{"text":caption,"action":enter.bind(app),"primary":true,"disabled":locked}],false,false,false,Vector2(780,500))

static func enter(app)->void:
	var run:Dictionary=app.model.state.get(Run.SLOT,{})
	if not run.is_empty() and run.room!=Run.ROOM:
		app.show_modal("기존 던전 진행을 초기화할까요?","이어하기는 던전 하나만 저장됩니다. 새 던전에 입장하면 기존 던전 진행이 초기화됩니다.",[{"text":"취소","action":app.close_modal},{"text":"초기화하고 입장","action":replace.bind(app,run.id),"primary":true}])
		return
	if run.is_empty():
		replace(app,"")
	elif Run.can_resume(app.model.state,run):
		if run.phase=="cards":cards(app)
		else:fight(app)

static func replace(app,id:String)->void:
	if Run.begin(app.model,id):cards(app)
	else:app.toast("입장 기록을 저장하지 못했습니다.")

static func cards(app)->void:
	var run:Dictionary=app.model.state[Run.SLOT]
	var scroll:ScrollContainer=app.show_modal("물빛 석단   ·   %d / 3 웨이브"%run.wave,"",[{"text":"나중에","action":app.close_modal}],false,false,false,Vector2(980,490))
	var row:=HBoxContainer.new()
	scroll.add_child(row)
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.size_flags_vertical=Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation",12)
	for key in run.offers:
		var data:Array=Run.CARDS.data[key]
		var type:String=key.get_slice("-",0)
		var button:=Button.new()
		row.add_child(button)
		button.name=key
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.theme=DemoArt.theme()
		button.add_theme_font_size_override("font_size",18)
		button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var target:="모든 적" if type=="WOU" else "생존 아군"
		var desc:String=Run.LABELS[type]
		if type=="RES":target="체력 50% 이하 생존 아군"
		if type=="HEL":desc="회복 · 초과분 보호막"
		button.text="%s\n\n%s\n\n%s\n%s  %d%%\n\n%s"%[data[0],data[1],target,desc,data[3],str(data[4]).replace("·","\n")]
		for mode in ["normal","hover","pressed","focus"]:
			var plate:=StyleBoxFlat.new()
			plate.bg_color=Color({"공격":"582e29","방어":"1c3b53","회복":"16443d"}[data[0]])
			plate.border_color=Color("efc785") if mode=="normal" else Color("fff6dc")
			plate.set_border_width_all(2 if mode=="normal" else 4)
			plate.set_corner_radius_all(14)
			plate.content_margin_left=8
			plate.content_margin_right=8
			button.add_theme_stylebox_override(mode,plate)
		button.add_theme_color_override("font_color",Color("fff1ce"))
		button.pressed.connect(pick.bind(app,run.id,int(run.wave),key))

static func pick(app,id:String,wave:int,key:String)->void:
	if Run.choose(app.model,id,wave,key):fight(app)
	else:app.toast("카드를 저장하지 못했습니다. 진행 기록을 확인해 주세요.")

static func fight(app)->void:
	if app.has_meta("stone_run"):return
	var run:Dictionary=app.model.state[Run.SLOT]
	if run.phase!="fight" or not Run.can_resume(app.model.state,run):return
	app.close_modal()
	app.set_meta("stone_run",run.duplicate(true))
	app.set_meta("before_stone",app.hunt_stage)
	app.hunt_stage=HuntChapterOneCatalog.route_id(Run.STAGES[int(run.wave)-1])
	app.show_screen("hunt")

static func leave(app)->void:
	app.hunt_stage=app.get_meta("before_stone")
	app.show_screen("play")
	app.remove_meta("stone_run")
	app.remove_meta("before_stone")

static func result(app,battle,won:bool)->void:
	var run:Dictionary=app.get_meta("stone_run")
	var hp:={}
	for i in battle.ally_slots:
		var hero:String=HeroGrowth.HEROES[i]
		if hero in run.units:hp[hero]=battle.units[i].hp
	var elapsed:float=battle.battle_elapsed()
	won=won and elapsed<run.remaining
	var saved:=Run.finish(app.model,run.id,run.wave,won,hp,elapsed)
	leave(app)
	if not saved:
		app.toast("저장하지 못했습니다. 신당에서 이어가세요.")
		return
	if won and run.wave<3:
		cards(app)
		return
	var msg:="시간이 다 됐습니다." if elapsed>=run.remaining else "다시 준비해 도전하세요."
	if won:
		msg="체험 완료 · 보상 없음" if run.trial else "무예 비기 1권"+("  ·  공용 비기 1권" if app.model.state.dungeon_receipt.bonus else "")
	msg+="\n\n오늘 남은 성공 횟수   %d / 5"%(Run.LIMIT-Run.used(app.model.state,Run.today()))
	app.show_modal("물빛 석단   ·   "+("승리" if won else "패배"),msg,[{"text":"마을로","action":app.close_modal,"primary":true}])
