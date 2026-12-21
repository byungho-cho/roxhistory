extends RefCounted
const Run = preload("res://scripts/stone218/run.gd")
const HERO_NAMES := {"han":"한결","uram":"우람","saebom":"새봄","gahui":"가희","bau":"바우"}

static func _frame(scroll:ScrollContainer)->void:
	var panel:FigmaPanelContainer=scroll.get_parent().get_parent()
	panel.paper=null
	panel.shared_shell=null
	var frame:=StyleBoxFlat.new()
	frame.bg_color=Color("151226fa")
	frame.set_content_margin_all(SharedPopupArt.INSET)
	frame.border_color=Color("a59271")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(18)
	frame.shadow_size=12
	panel.add_theme_stylebox_override("panel",frame)
	var title:Label=panel.find_child("ModalTitle",true,false)
	title.add_theme_color_override("font_color",Color("ffe5ac"))
	panel.queue_redraw()

static func open(app)->void:
	var state:Dictionary=app.model.state
	var active:Dictionary=state.get(Run.SLOT,{})
	var count:=maxi(0,Run.LIMIT-Run.used(state,Run.today()))
	var trial:=not GameState.gate_ready(state)
	var note:="Lv.20   ·   3웨이브   ·   남은 성공 횟수  %d / 5"%count
	if trial:note="개발 체험  ·  보상과 횟수는 기록하지 않습니다" if Run.allowed(state) else "4-10 승리와 신당 완공이 필요합니다."
	var scroll:ScrollContainer=app.show_modal("반구대 암각화","",[],false,false,false,Vector2(1100,550))
	_frame(scroll)
	var box:=VBoxContainer.new()
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	box.add_theme_constant_override("separation",9)
	_line(box,note,19,Color("ffe4a7"))
	var row:=HBoxContainer.new()
	row.size_flags_vertical=Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation",10)
	box.add_child(row)
	var sheet:Texture2D=preload("res://scripts/stone218/books.png")
	for key in Run.ROOMS:
		var info:Dictionary=Run.ROOMS[key]
		var resume:bool=active.get("room")==key
		var locked:=not Run.can_resume(state,active) if resume else not Run.allowed(state) or (not trial and count<=0)
		var btn:=Button.new()
		btn.name=key
		btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size.y=242
		btn.disabled=locked
		row.add_child(btn)
		var tint:=Color(info.tint)
		for mode in ["normal","hover","pressed","focus","disabled"]:
			var plate:=StyleBoxFlat.new()
			plate.bg_color=Color("211c34") if mode=="normal" else Color("363048") if mode=="hover" else Color("161324")
			plate.border_color=tint if resume or mode!="normal" else Color("83778e")
			plate.set_border_width_all(2)
			plate.set_corner_radius_all(14)
			btn.add_theme_stylebox_override(mode,plate)
		var stack:=VBoxContainer.new()
		btn.add_child(stack)
		stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.alignment=BoxContainer.ALIGNMENT_CENTER
		stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_line(stack,info.title,22,Color("fff0d2"))
		var book:=TextureRect.new()
		var clip:=AtlasTexture.new()
		clip.atlas=sheet
		clip.region=Rect2(roundi(info.book*sheet.get_width()/5.),108,floori(sheet.get_width()/5.),507)
		book.texture=clip
		book.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		book.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		book.custom_minimum_size.y=100
		book.mouse_filter=Control.MOUSE_FILTER_IGNORE
		stack.add_child(book)
		_line(stack,info.role+" 해동비기",19,tint)
		_line(stack,info.boss if not resume else "%d웨이브 · %s"%[active.wave,"카드 선택" if active.phase=="cards" else "전투"],16,Color("dacee2"))
		_line(stack,("잠김" if not Run.allowed(state) else "횟수 소진") if locked else ("이어하기  ›" if resume else "입장  ›"),18,Color("ffdc8d"))
		btn.pressed.connect(enter.bind(app,key))
	_line(box,"네 방의 횟수를 공유합니다.  ·  전용 비기 1권 확정   +   공용 비기 10%",16,Color("f3e5ca"))

static func _line(parent:Control,text:String,px:int,color:Color)->void:
	var label:=Label.new()
	label.text=text
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.theme=DemoArt.theme()
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",color)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)

static func enter(app,room:String=Run.ROOM)->void:
	var run:Dictionary=app.model.state.get(Run.SLOT,{})
	if not Run.ROOMS.has(room) or app.has_meta("stone_run"):return
	if not run.is_empty() and run.room!=room:
		app.show_modal("기존 던전 진행을 초기화할까요?","%s에 입장하면 기존 던전 진행이 초기화됩니다. 이어하기는 한 곳만 저장됩니다."%Run.ROOMS[room].title,[{"text":"취소","action":open.bind(app)},{"text":"초기화하고 입장","action":replace.bind(app,run.id,room),"primary":true}])
		return
	if run.is_empty():
		replace(app,"",room)
	elif Run.can_resume(app.model.state,run):
		if run.phase=="cards":cards(app)
		else:fight(app)

static func replace(app,id:String,room:String)->void:
	if Run.begin(app.model,id,room):cards(app)
	else:app.toast("입장 기록을 저장하지 못했습니다.")

static func cards(app)->void:
	var run:Dictionary=app.model.state[Run.SLOT]
	var scroll:ScrollContainer=app.show_modal("%s   ·   %d / 3 웨이브"%[Run.ROOMS[run.room].title,run.wave],"",[{"text":"나중에","action":app.close_modal}],false,false,false,Vector2(980,490))
	_frame(scroll)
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
	app.hunt_stage=HuntChapterOneCatalog.route_id(Run.ROOMS[run.room].stage if run.wave==3 else Run.STAGES[int(run.wave)-1])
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
		msg="체험 완료 · 보상 없음" if run.trial else Run.ROOMS[run.room].role+" 비기 1권"+("  ·  공용 비기 1권" if app.model.state.dungeon_receipt.bonus else "")
	msg+="\n\n오늘 남은 성공 횟수   %d / 5"%(Run.LIMIT-Run.used(app.model.state,Run.today()))
	app.show_modal(Run.ROOMS[run.room].title+"   ·   "+("승리" if won else "패배"),msg,[{"text":"마을로","action":app.close_modal,"primary":true}])
