extends RefCounted

const BUG := preload("res://assets/ui/settings-v141/development.svg")

const Field=preload("res://scripts/field_skin.gd")

static func open(app: Node) -> void:
	var ui:=Field.new(app)
	ui.begin("게임 설정",518.,Callable(),"SettingsClose")
	if OS.is_debug_build() or app.test_mode or ProjectSettings.get_setting("roxhistory/development/settings_entry",false):
		icon_button(app,ui.panel,BUG,"DevelopmentSettings",app.show_development_settings,"debug_click")
		var dev:Control=ui.panel.get_node("DevelopmentSettings")
		dev.position=Vector2(618,23)
		dev.size=Vector2(48,48)
		dev.modulate=Color("d3c29c")
	var y:=104.
	for item in [
		["전투 이펙트","전투 중에 표시할 효과의 범위를 정해요","full",app.show_combat_effect_settings],
		["사운드 설정","배경음과 효과음, 전투음을 조절해요","audio",app.show_sound_settings],
		["알림 설정","받고 싶은 알림을 선택해요","bell",app.show_notification_settings],
		["게임 안내","주민 배정부터 자동사냥까지 살펴봐요","book",app.show_about],
	]:
		var row:=ui.hit(ui.panel,"Entry"+item[2],item[0],Rect2(30,y,660,76),item[3])
		for key in ["normal","hover","pressed"]:
			row.add_theme_stylebox_override(key, Field.V.plate(ui.tile.lightened(.08) if key!="normal" else ui.tile,Color(ui.edge,.35),10))
		ui.channel_icon(row,item[2],Vector2(40,38))
		ui.label(row,item[0],Rect2(82,6,530,35),21,ui.text)
		ui.label(row,item[1],Rect2(82,40,530,28),16,ui.soft,false,500)
		row.draw.connect(func():Field.glyph(row,Vector2(622,38),"next",ui.edge,.9))
		y+=84.
	var footer := Control.new()
	footer.position=Vector2(31,445)
	footer.size=Vector2(658,52)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.panel.add_child(footer)

	var version := String(ProjectSettings.get_setting("application/config/version"))
	var notes: DemoButton = app.button(footer, "", app.show_version_notes.bind(version))
	notes.name = "RunningVersionNotes"
	notes.accessibility_name="업데이트 내역 "+version
	notes.set_meta("semantic_text", version)
	notes.custom_minimum_size = Vector2(78,48)
	for state in ["normal","hover","pressed","focus"]:
		notes.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var bold := FontVariation.new()
	bold.base_font = FigmaArt.NOTO
	bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):700.0}
	var version_label: Label = app.label(notes,"업데이트 내역  ›",18,ui.bright)
	version_label.name = "VersionLabel"
	version_label.add_theme_font_override("font",bold)
	version_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	version_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	version_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	version_label.offset_bottom = -1.0

	var patch_dialog := preload("res://patch_test/patch_dialog.gd")
	var apk_link: DemoButton = app.button(footer,"",func():
		app.toast(patch_dialog.copy_full_apk_link(patch_dialog.full_apk_version())))
	apk_link.name = "SettingsFullApkLink"
	apk_link.custom_minimum_size = Vector2(220,48)
	for state in ["normal","hover","pressed","focus"]:
		apk_link.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var apk_label: Label = app.label(apk_link,"APK v%s 링크 복사"%patch_dialog.full_apk_version(),15,ui.soft)
	apk_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	apk_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	apk_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	apk_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	apk_label.offset_bottom = -1.0

	var home: DemoButton = app.button(footer, "시작 화면", app.return_to_start_settings, true)
	home.name = "SettingsStartScreen"
	home.accessibility_name = "시작 화면"
	home.custom_minimum_size = Vector2(137, SharedPopupArt.WOOD_ACTION_HEIGHT)
	Field.V.action(home)
	# Center the copy link in the footer independently of the outer actions.
	_anchor_footer_item(notes, 0.0, 0.0, 172.0, 48.0)
	_anchor_footer_item(apk_link, .5, -110.0, 110.0, 48.0)
	_anchor_footer_item(home, 1.0, -137.0, 0.0, SharedPopupArt.WOOD_ACTION_HEIGHT)

static func _anchor_footer_item(item: Control, edge: float, from_x: float, to_x: float, height: float) -> void:
	item.anchor_left = edge
	item.anchor_right = edge
	item.anchor_top = 1.0
	item.anchor_bottom = 1.0
	item.offset_left = from_x
	item.offset_right = to_x
	item.offset_top = -height
	item.offset_bottom = 0.0

static func detail_header(app: Node, scroll: ScrollContainer, back_id: String, return_action := Callable()) -> void:
	var action: Callable = return_action if return_action.is_valid() else app.show_game_settings
	var header: HBoxContainer = scroll.get_parent().get_node("ModalHeader")
	var back: DemoButton = app.button(header,"",action)
	back.name=back_id
	back.accessibility_name="뒤로가기"
	back.custom_minimum_size=Vector2.ONE*48
	for state in ["normal","hover","pressed","focus"]:
		back.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var arrow := preload("res://assets/ui/combat-stone-00119/back.png")
	var icon: TextureRect = app.picture(back,arrow,Rect2())
	icon.name = "Icon"
	SharedPopupArt.align_header_icon(back,arrow,20.0,true)
	header.move_child(back,0)
	var close := header.get_node("ModalClose") as Button
	if close.pressed.is_connected(app.close_modal): close.pressed.disconnect(app.close_modal)
	close.pressed.connect(action)
	app.overlay.set_meta("back_action",action)

static func icon_button(app: Node, header: Control, texture: Texture2D, id: String, action: Callable, cue := "ui") -> void:
	var control: DemoButton = app.button(header, "", action, false, "", cue)
	control.name = id
	var diameter := 48.0
	control.custom_minimum_size = Vector2.ONE*diameter
	for state in ["normal","hover","pressed","focus"]:
		control.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var icon: TextureRect = app.picture(control,texture,Rect2())
	icon.name = "Icon"
	SharedPopupArt.align_header_icon(control,texture,20.0)


static func open_combat_effects(app: Node, return_action: Callable) -> void:
	var done := return_action if return_action.is_valid() else app.show_game_settings as Callable
	var ui:=Field.new(app)
	ui.begin("전투 이펙트",398.,done if not return_action.is_valid() else Callable(),"ModalClose","CombatEffectsBack")
	var slider:=EffectSlider.new()
	slider.name="CombatEffectSlider"
	slider.position=Vector2(30,108)
	slider.size=Vector2(660,148)
	slider.selected=app.battle_effect_level()
	slider.ui=ui
	ui.panel.add_child(slider)
	var help:=ui.label(ui.panel,"",Rect2(30,262,660,49),18,ui.soft,true,550)
	var update:=func():
		help.text=["변신체와 스킬 이펙트를 모두 표시해요.","변신체를 숨기고 스킬 이펙트는 표시해요.","전투 이펙트를 모두 숨겨요."][slider.selected]
		slider.queue_redraw()
	slider.picked.connect(func(level: int):
		app.set_battle_effect_level(level)
		slider.selected = app.battle_effect_level()
		update.call())
	update.call()
	Field.W.rule(ui.panel,31,314,658)
	ui.primary("확인",done,329.)

class EffectSlider extends Control:
	signal picked(level: int)
	const INSET := 110.0
	var ui
	const NO_POINTER := -2
	var selected := 0
	var pointer := NO_POINTER
	var drag_x := 0.0

	func _ready() -> void:
		accessibility_name = "전투 이펙트 ON, 최소, OFF"
		custom_minimum_size.y = 100.
		mouse_filter = MOUSE_FILTER_STOP
		focus_mode = FOCUS_ALL
		resized.connect(queue_redraw)

	func _draw() -> void:
		var preview:=selected if pointer==NO_POINTER else clampi(floori(drag_x/220.),0,2)
		for i in 3:
			var x:=i*220.
			var yes:=preview==i
			var r:=Rect2(x+5,1,210,144)
			var col:Color=Field.GOLD if yes else ui.soft
			var fill:Color=ui.tile.lightened(.078) if yes else ui.tile
			draw_style_box(Field.V.plate(fill,col if yes else Color(ui.edge,.33),11),r)
			if yes:draw_style_box(Field.V.plate(Color.TRANSPARENT,Color(col,.34),9),r.grow(-5))
			Field.glyph(self,Vector2(x+110,50),["full","star","off"][i],col,1.66)
			draw_string(Field.Ink.typeface(720),Vector2(x+5,100),["전체","최소","끄기"][i],HORIZONTAL_ALIGNMENT_CENTER,210,21,col)
			draw_circle(Vector2(x+110,122),6.,col if yes else Color(ui.edge,.6),yes,-1. if yes else 1.3,true)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch and event.pressed and not event.canceled:
			_begin(event.index, event.position.x)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_begin(-1, event.position.x)
		elif event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT, KEY_RIGHT]:
			picked.emit(clampi(selected + (1 if event.keycode == KEY_RIGHT else -1), 0, 2))
			accept_event()

	func _begin(id: int, x: float) -> void:
		if pointer == NO_POINTER:
			pointer = id
			_drag(x)
		accept_event()

	func _input(event: InputEvent) -> void:
		if pointer == NO_POINTER:
			return
		if event is InputEventScreenTouch and event.index == pointer and (not event.pressed or event.canceled):
			_finish(event.position, not event.canceled)
		elif event is InputEventMouseButton and pointer == -1 and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_finish(event.position, true)
		elif (event is InputEventScreenDrag and event.index == pointer) or (event is InputEventMouseMotion and pointer == -1):
			_drag((get_global_transform_with_canvas().affine_inverse() * event.position).x)
			get_viewport().set_input_as_handled()

	func _drag(x: float) -> void:
		drag_x = clampf(x, INSET, size.x - INSET)
		queue_redraw()

	func _finish(screen_point: Vector2, commit: bool) -> void:
		var local := get_global_transform_with_canvas().affine_inverse() * screen_point
		pointer = NO_POINTER
		if commit and Rect2(Vector2.ZERO, size).grow(12.0).has_point(local):
			picked.emit(clampi(roundi(inverse_lerp(INSET, size.x - INSET, local.x) * 2.0), 0, 2))
		queue_redraw()
		get_viewport().set_input_as_handled()

	func _notification(what: int) -> void:
		if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_VISIBILITY_CHANGED]:
			pointer = NO_POINTER
			queue_redraw()
