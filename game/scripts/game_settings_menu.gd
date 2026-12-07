extends RefCounted

const BUG := preload("res://assets/ui/settings-v141/development.svg")

static func open(app: Node) -> void:
	var scroll: ScrollContainer = app.show_modal("게임 설정", "", [], false, true, false, Vector2(610, 400))
	var column := scroll.get_parent()
	var header: HBoxContainer = column.get_node("ModalHeader")
	var old_close := header.get_node("ModalClose")
	header.remove_child(old_close)
	old_close.queue_free()
	if OS.is_debug_build() or app.test_mode or ProjectSettings.get_setting("roxhistory/development/settings_entry", false):
		icon_button(app, header, BUG, "DevelopmentSettings", app.show_development_settings, "debug_click")
	var close := HudButtons.create_modal_close(header,app.close_modal,"SettingsClose")
	SharedPopupArt.close_icon(close)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for item in [
		["게임 설정", "전투 이펙트 표시", app.show_combat_effect_settings],
		["사운드 설정", "배경음 · 효과음 · 전투음의 음량과 켜짐 설정", app.show_sound_settings],
		["알림 설정", "받고 싶은 게임 알림을 설정합니다.", app.show_notification_settings],
		["게임 안내", "게임 이용 방법과 도움말을 확인합니다.", app.show_about],
	]:
		var row: DemoButton = app.button(list, "", item[2])
		row.custom_minimum_size = Vector2(0, 57)
		row.set_meta("semantic_text", item[0])
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color({"normal":"efe0ba", "hover":"efe0ba", "pressed":"e4c17d", "disabled":"e9ddc4", "focus":"f8df9a"}[state])
			style.border_color = Color("ab7939") if state=="focus" else Color("d5bd8b")
			style.set_border_width_all(1)
			style.set_corner_radius_all(7)
			row.add_theme_stylebox_override(state, style)
		row.set_meta("integrated_art", true)
		var text := VBoxContainer.new()
		row.add_child(text)
		text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		text.offset_left = 15
		text.offset_top = 8
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		app.label(text, item[0], 17, Color("49321e")).mouse_filter = Control.MOUSE_FILTER_IGNORE
		app.label(text, item[1], 12, Color("80613f")).mouse_filter = Control.MOUSE_FILTER_IGNORE
		var arrow: Label = app.label(row, "›", 23, Color("80613f"))
		arrow.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		arrow.position.x -= 20
		arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_process(false)
	var footer := Control.new()
	footer.custom_minimum_size.y = 48.0
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(footer)
	var version := String(ProjectSettings.get_setting("application/config/version"))
	var notes: DemoButton = app.button(footer, "", app.show_version_notes.bind(version))
	notes.name = "RunningVersionNotes"
	notes.set_meta("semantic_text", version)
	notes.custom_minimum_size = Vector2(78,48)
	for state in ["normal","hover","pressed","focus"]:
		notes.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var bold := FontVariation.new()
	bold.base_font = FigmaArt.NOTO
	bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):700.0}
	var version_label: Label = app.label(notes,version,20,Color("41280e"))
	version_label.name = "VersionLabel"
	version_label.add_theme_font_override("font",bold)
	version_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	version_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	version_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	version_label.offset_bottom = -1.0

	var patch_dialog := preload("res://patch_test/patch_dialog.gd")
	var apk_link: DemoButton = app.button(footer,"",func():
		app.toast(patch_dialog.copy_full_apk_link(patch_dialog.full_apk_version())))
	apk_link.name = "SettingsFullApkLink"
	apk_link.custom_minimum_size = Vector2(220,48)
	for state in ["normal","hover","pressed","focus"]:
		apk_link.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var apk_label: Label = app.label(apk_link,"APK v%s 링크 복사"%patch_dialog.full_apk_version(),15,Color("183d65"))
	apk_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	apk_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	apk_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	apk_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	apk_label.offset_bottom = -1.0

	var home: DemoButton = app.button(footer, "시작 화면", app.return_to_start_settings, true)
	home.name = "SettingsStartScreen"
	home.accessibility_name = "시작 화면"
	home.custom_minimum_size = Vector2(137, SharedPopupArt.WOOD_ACTION_HEIGHT)
	SharedPopupArt.button_style(home,"wood","gold")
	# Center the copy link in the footer independently of the outer actions.
	_anchor_footer_item(notes, 0.0, 0.0, 78.0, 48.0)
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
	var arrow := preload("res://assets/ui/d0024/09-bag-back-charcoal.svg")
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
	const LEVELS := ["ON", "최소", "OFF"]
	var done := return_action if return_action.is_valid() else app.show_game_settings as Callable
	var scroll: ScrollContainer = app.show_modal("게임 설정", "", [{"text": "확인", "primary": true, "action": done}], false, true, false, Vector2(510, 287))
	detail_header(app, scroll, "CombatEffectsBack", done)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 0)
	scroll.add_child(rows)
	app.label(rows, "전투 이펙트", 17, Color("49321e"))
	var slider := EffectSlider.new()
	slider.name = "CombatEffectSlider"
	slider.selected = app.battle_effect_level()
	slider.picked.connect(func(level: int):
		app.set_battle_effect_level(level)
		slider.selected = app.battle_effect_level()
		slider.queue_redraw())
	rows.add_child(slider)
	var labels := Control.new()
	labels.custom_minimum_size.y = 20.0
	rows.add_child(labels)
	for i in LEVELS.size():
		var label: Label = app.label(labels, LEVELS[i], 13, Color("49321e"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.anchor_left = i * .5
		label.anchor_right = i * .5
		var offset := (1 - i) * EffectSlider.INSET
		label.offset_left = offset - 20.0
		label.offset_right = offset + 20.0
	app.label(rows, "최소는 변신체 이펙트만 끄고, OFF는 전투 이펙트를 모두 끕니다.", 12, Color("725637"))


class EffectSlider extends Control:
	signal picked(level: int)
	const INSET := 16.0
	const NO_POINTER := -2
	var selected := 0
	var pointer := NO_POINTER
	var drag_x := 0.0

	func _ready() -> void:
		accessibility_name = "전투 이펙트 ON, 최소, OFF"
		custom_minimum_size.y = 38.0
		mouse_filter = MOUSE_FILTER_STOP
		focus_mode = FOCUS_ALL
		resized.connect(queue_redraw)

	func _draw() -> void:
		var y := size.y * .5
		var length := size.x - INSET * 2.0
		draw_line(Vector2(INSET, y), Vector2(size.x - INSET, y), Color("533a28"), 5, true)
		for i in 3:
			draw_circle(Vector2(INSET + length * i * .5, y), 2.0, Color("d0b78d"), true, -1.0, true)
		var x := INSET + length * selected * .5 if pointer == NO_POINTER else drag_x
		draw_circle(Vector2(x, y), 8.0, Color("795021"), true, -1.0, true)
		draw_circle(Vector2(x, y), 6.5, Color("edb650"), true, -1.0, true)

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
