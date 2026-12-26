class_name DevelopmentSettings
extends RefCounted
const Trim=preload("res://scripts/popup_trim.gd")
const FieldUI=preload("res://scripts/field_skin.gd")

# Add future options here; rows share the same scrollable list and touch sizes.
static func entries(app:Node)->Array[Dictionary]:
	var logs:=PerformanceDiagnostics.log_summary()
	var rows:Array[Dictionary]=[
		{"id":"ReviewAllMenus","title":"메뉴 모두 오픈 · 이번 실행만","kind":"toggle",
			"value":app.review_all_menus,"read":func():return app.review_all_menus,
			"changed":app.toggle_review_menus},
		{"id":"QuestPreview","title":"임무 표시줄 길게 눌러 미리보기","kind":"toggle",
			"value":app.quest_preview_enabled,"read":func():return app.quest_preview_enabled,
			"changed":app.set_quest_preview_enabled},
		{"id":"PerformanceShortcut","title":"마을에 디버그 버튼 표시","kind":"toggle",
			"value":app.debug_shortcut_visible(),"read":app.debug_shortcut_visible,
			"changed":app.set_debug_shortcut_visible},
		{"id":"PerformanceDiagnostics","title":"발열·성능 진단 기록 · 기기에만 저장","kind":"toggle",
			"value":PerformanceDiagnostics.enabled(app.settings),
			"read":func():return PerformanceDiagnostics.enabled(app.settings),
			"changed":app.set_performance_diagnostics},
		{"id":"PerformanceHud","title":"성능 HUD","kind":"toggle",
			"value":PerformanceDiagnostics.hud_enabled(app.settings),
			"read":func():return PerformanceDiagnostics.hud_enabled(app.settings),
			"changed":app.set_performance_hud},
		{"id":"PerformanceExport","title":"진단 기록 ZIP 내보내기","kind":"action",
			"button":"내보내기","action":app.export_performance_logs},
		{"id":"PerformanceDelete","title":"진단 로그 %d개 · %s"%[logs.count,String.humanize_size(logs.bytes)],"kind":"action",
			"button":"삭제","action":app.confirm_delete_performance_logs,"disabled":logs.count==0},
		{"id":"UnlimitedBuildings","title":"건축물 개수 제한 해제","kind":"toggle",
			"value":app.model.debug_unlimited_buildings,"read":func():return app.model.debug_unlimited_buildings,
			"changed":func(enabled:bool):app.model.debug_unlimited_buildings=enabled},
		{"id":"UnlimitedBuilders","title":"건설자 무제한","kind":"toggle",
			"value":app.model.debug_unlimited_builders,"read":func():return app.model.debug_unlimited_builders,
			"changed":func(enabled:bool):app.model.debug_unlimited_builders=enabled},
		{"id":"FastBuild","title":"건설·업그레이드 모두 5초","kind":"toggle",
			"value":app.model.debug_fast_build,"read":func():return app.model.debug_fast_build,
			"changed":func(enabled:bool):app.model.set_debug_fast_build(enabled)},
		{"id":"ShowBoundary","title":"빨간 마을 경계선","kind":"toggle",
			"value":app.model.debug_show_boundary,"read":func():return app.model.debug_show_boundary,
			"changed":func(enabled:bool):app.model.set_debug_show_boundary(enabled)},
		{"id":"FillResources","title":"자원 채우기 · 길게 누르면 100개씩 추가","kind":"toggle",
			"value":app.model.debug_resource_refill,"read":func():return app.model.debug_resource_refill,
			"changed":func(enabled:bool):app.model.set_debug_resource_refill(enabled)},
		{ "id":"ResetHeroGrowth", "title":"캐릭터 레벨 초기화", "kind":"action",
			"button":"초기화","action":app.confirm_hero_growth_reset,"disabled":app.model.state.is_empty()},
		{"id":"ResetProgress","title":"진행 초기화 · 설정 유지","kind":"action",
			"button":"초기화","action":app.confirm_progress_reset},
		{"id":"FullReset","title":"완전 초기화 · 설정 유지","kind":"action",
			"button":"초기화","action":app.confirm_development_reset}
	]

	if preload("res://scripts/atlas212/expedition.gd").review_build() and is_instance_valid(app.atlas) and not app.model.state.is_empty():
		rows.push_front({"id":"AtlasTrial","title":"월드맵 출정 테스트 · 4-10 조건 해제","kind":"toggle",
			"value":app.atlas.orders.testing(),"read":app.atlas.orders.testing,"changed":app.atlas.set_testing})
	return rows

static func open(app:Node)->void:
	var ui:=FieldUI.new(app)
	ui.begin("개발 설정",518.,app.show_game_settings,"ModalClose","DevelopmentBack")
	var scroll:=DevelopmentSettingsScroll.new()
	ui.panel.add_child(scroll)
	scroll.position=Vector2(33,166)
	scroll.size=Vector2(654,304)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var bar:=scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x=6
	bar.add_theme_stylebox_override("scroll",FieldUI.V.plate(ui.tile,ui.tile,4))
	for st in ["grabber","grabber_highlight","grabber_pressed"]:
		bar.add_theme_stylebox_override(st,FieldUI.V.plate(ui.edge,ui.edge,4))
	scroll.name="DevelopmentSettingsScroll"
	scroll.follow_focus=true
	populate(app,scroll,entries(app))
	var tabs:=HBoxContainer.new()
	tabs.name="DevTabs"
	tabs.add_theme_constant_override("separation",10)
	scroll.get_parent().add_child(tabs)
	tabs.position=Vector2(33,101)
	tabs.size=Vector2(654,50)
	for i in 3:
		var tab:Button=app.button(tabs,["마을·건설","성능·진단","초기화"][i],show_tab.bind(scroll,tabs,i),false,"","debug_click")
		tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size=Vector2(140,48)
		tab.add_theme_font_size_override("font_size",20)
		tab.add_theme_font_override("font",FieldUI.Ink.typeface(730))
	show_tab(scroll,tabs,0)
	var padding:=Control.new();padding.custom_minimum_size=Vector2(1,8)
	scroll.get_node("SettingsList").add_child(padding)

static func show_tab(scroll,tabs,index):
	for tab in tabs.get_children():
		var active:bool=tab.get_index()==index
		for st in ["normal","hover","pressed","focus"]:
			var fill:=Color("5b4827" if active else "223735")
			tab.add_theme_stylebox_override(st,FieldUI.V.plate(fill.lightened(.07) if st=="hover" else fill.darkened(.1) if st=="pressed" else fill,Color("ebc37c" if active else "506562"),9))
		for st in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
			tab.add_theme_color_override(st,Color("ffe0a4" if active else "d3e1da"))
	for row in scroll.get_node("SettingsList").get_children():
		var key=str(row.name)
		var group=1 if key.begins_with("Performance") else (2 if key.contains("Reset") else 0)
		row.visible=index==group
	scroll.scroll_vertical=0

static func populate(app:Node,scroll:ScrollContainer,settings:Array[Dictionary])->void:
	var list:=VBoxContainer.new()
	list.name="SettingsList"
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",4)
	scroll.add_child(list)
	for setting in settings:
		var panel:=PanelContainer.new()
		panel.custom_minimum_size.y=56
		panel.name=setting.id+"Row"
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("213635")
		style.set_corner_radius_all(8)
		style.set_content_margin_all(6)
		style.content_margin_top = 1
		style.content_margin_bottom = 1
		panel.add_theme_stylebox_override("panel",style)
		list.add_child(panel)
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",12)
		panel.add_child(row)
		var title:Label=app.label(row,setting.title,19,Color("fff2cd"))
		title.add_theme_font_override("font",FieldUI.Ink.typeface(640))
		title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		if setting.kind=="toggle":
			var toggle:=SettingsSwitch.new()
			toggle.name=setting.id+"Toggle"
			toggle.compact=false
			toggle.set_meta("setting_title",setting.title)
			row.add_child(toggle)
			toggle.show_state(setting.value)
			toggle.pressed.connect(func():
				var enabled := not toggle.enabled_state
				setting.changed.call(enabled)
				var actual:bool=setting.read.call() if setting.has("read") else enabled
				toggle.show_state(actual)
				app.audio.cue("debug_click"))
		else:
			var action:DemoButton=app.button(row,setting.button,setting.action,false,"","debug_click")
			action.name=setting.id+"Button"
			action.custom_minimum_size=Vector2(130,48)
			action.focus_mode=Control.FOCUS_ALL
			action.disabled=setting.get("disabled",false)
			action.add_theme_font_size_override("font_size",18)
			var destructive: bool = setting.id in ["ResetHeroGrowth","ResetProgress","FullReset","PerformanceDelete"]
			action.add_theme_font_override("font",FieldUI.Ink.typeface(720))
			Trim.face(action,"red" if destructive else "gold")
