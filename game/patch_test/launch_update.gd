extends Control

const ViewportLayout := preload("res://scripts/runtime_viewport_layout.gd")
const DESIGN_SIZE := Vector2(1280, 720)
const TITLE_SIZE := Vector2(400, 198) * 1.4
const LANE := Rect2(302, 600, 677, 36)
const START_X := 327.0
const END_X := 952.0
const CORNER_MARGIN := 48.0
const CORNER_ICON_INSET := 8.0
const SPEAKER_ON := preload("res://assets/ui/haedongrok-launch/update-speaker-on@2x.png")
const SPEAKER_MUTED := preload("res://assets/ui/haedongrok-launch/update-speaker-muted.png")
const SETTINGS := preload("res://assets/ui/haedongrok-launch/update-settings@2x.png")
const HAN_IDLE := preload("res://assets/ui/haedongrok-launch/han-idle.png")
const HAN_CELEBRATE := preload("res://assets/ui/haedongrok-launch/han-celebrate.png")
const HAN_RUN := [
	preload("res://assets/ui/haedongrok-launch/han-run-01.png"),
	preload("res://assets/ui/haedongrok-launch/han-run-02.png"),
	preload("res://assets/ui/haedongrok-launch/han-run-03.png"),
]

signal sound_requested
signal settings_requested
signal primary_requested
signal secondary_requested
signal notes_requested

var design := Control.new()
var fill := Control.new()
var runner: TextureRect
var title_art: TextureRect
var title_material := ShaderMaterial.new()
var title_sparkles := Control.new()
var speaker: TextureRect
var status: Label
var transfer: Control
var transfer_received: Label
var transfer_total: Label
var download_bar: ProgressBar
var download_text: Label
var instruction: Label
var percent: Label
var primary: Button
var restart_prompt: Label
var restart_action := false
var secondary: Button
var notes: Button
var sound_control: Button
var settings_control: Button
var dust := Control.new()
var ambience := Control.new()
var ambience_material := ShaderMaterial.new()
var elapsed := 0.0
var run_time := 0.0
var last_advance := -1.0
var progress := 0.0
var complete := false
var bold := FontVariation.new()


func _ready() -> void:
	add_child(preload("res://patch_test/native_download_recovery.gd").new(get_parent()))
	mouse_filter = MOUSE_FILTER_STOP
	bold.base_font = FigmaArt.NOTO
	bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700.0}
	var backdrop := art(self, preload("res://assets/ui/haedongrok-launch/update-village-dusk.jpg"), Rect2())
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ambience_material.shader = preload("res://patch_test/download_ambience.gdshader")
	backdrop.material = ambience_material
	ambience.name = "DownloadMeteors"
	ambience.mouse_filter = MOUSE_FILTER_IGNORE
	ambience.hide()
	add_child(ambience)
	ambience.draw.connect(draw_ambience)
	design.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(design)
	design.size = DESIGN_SIZE
	var title_frame := AtlasTexture.new()
	title_frame.atlas = preload("res://assets/ui/haedongrok-launch/update-title-animation-24fps.png")
	title_frame.region = Rect2(2800, 990, 400, 198)
	title_frame.filter_clip = true
	title_art = art(design, title_frame, Rect2((DESIGN_SIZE - TITLE_SIZE) * .5, TITLE_SIZE))
	title_material.shader = preload("res://patch_test/title_shine.gdshader")
	title_art.material = title_material
	title_sparkles.mouse_filter = MOUSE_FILTER_IGNORE
	title_art.add_child(title_sparkles)
	title_sparkles.draw.connect(draw_title_sparkles)
	art(design, preload("res://assets/ui/haedongrok-launch/update-lane-empty.png"), LANE)
	fill.position = LANE.position
	fill.size = Vector2(0, LANE.size.y)
	fill.clip_contents = true
	fill.mouse_filter = MOUSE_FILTER_IGNORE
	design.add_child(fill)
	art(fill, preload("res://assets/ui/haedongrok-launch/update-lane-full.png"), Rect2(Vector2.ZERO, LANE.size))
	var deer := art(design, preload("res://assets/ui/haedongrok-launch/deer-idle.png"), Rect2())
	place_at_feet(deer, deer.texture, Vector2(955, 607))
	dust.mouse_filter = MOUSE_FILTER_IGNORE
	design.add_child(dust)
	dust.draw.connect(draw_dust.bind(dust))
	runner = art(design, HAN_IDLE, Rect2())
	sound_control = action("", Rect2(1192, 16, 64, 64), func(): sound_requested.emit())
	sound_control.name = "UpdateSpeaker"
	speaker = art(sound_control, SPEAKER_ON, Rect2(CORNER_ICON_INSET, CORNER_ICON_INSET, 48, 48))
	settings_control = action("", Rect2(1192, 640, 64, 64), func(): settings_requested.emit())
	settings_control.name = "UpdateSettings"
	settings_control.accessibility_name = "설정"
	art(settings_control, SETTINGS, Rect2(CORNER_ICON_INSET, CORNER_ICON_INSET, 48, 48))
	make_label("InstalledVersion", Rect2(32, 649, 240, 26), 16)
	make_label("InstalledBuildDate", Rect2(32, 674, 240, 22), 13)
	status = make_label("UpdateStatus", Rect2(305, 658, 560, 32), 19)
	transfer = Control.new()
	transfer.name = "UpdateTransfer"
	transfer.mouse_filter = MOUSE_FILTER_IGNORE
	design.add_child(transfer)
	transfer.position = Vector2(LANE.get_center().x - 134, 658)
	transfer.size = Vector2(240, 32)
	var digits := FontVariation.new()
	digits.base_font = bold
	digits.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1}
	transfer_received = make_label("Received", Rect2(0, 0, 120, 32), 19)
	transfer_received.reparent(transfer, false)
	transfer_received.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	transfer_received.add_theme_font_override("font", digits)
	transfer_total = make_label("Total", Rect2(120, 0, 120, 32), 19)
	transfer_total.reparent(transfer, false)
	transfer_total.add_theme_font_override("font", digits)
	transfer.hide()
	download_bar = get_parent().get("progress_bar")
	download_text = get_parent().get("progress_text")
	instruction = make_label("RestartInstruction", Rect2(302, 544, 677, 35), 16)
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.hide()
	percent = make_label("UpdatePercent", Rect2(865, 652, 110, 44), 28)
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	percent.add_theme_color_override("font_color", Color("ffe0a3"))
	notes = action("", Rect2(24, 644, 248, 58), func(): notes_requested.emit())
	notes.name = "UpdateVersionNotes"
	notes.accessibility_name = "변경 내역"
	for state in ["normal", "hover", "pressed", "focus"]:
		notes.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	secondary = action("", Rect2(32, 77, 168, 40), func(): secondary_requested.emit())
	var action_width := 260.0
	primary = action("", Rect2(LANE.get_center().x - action_width * .5, 486, action_width, SharedPopupArt.WOOD_ACTION_HEIGHT), func(): primary_requested.emit())
	SharedPopupArt.button_style(primary, "wood", "gold")
	primary.name = "LaunchUpdatePrimary"
	restart_prompt = make_label("RestartPrompt", Rect2(0, 0, LANE.size.x, SharedPopupArt.WOOD_ACTION_HEIGHT), 26)
	restart_prompt.text = "터치하여 게임 재실행하기"
	restart_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	restart_prompt.mouse_filter = MOUSE_FILTER_IGNORE
	restart_prompt.reparent(primary, false)
	restart_prompt.hide()
	secondary.name = "LaunchUpdateSecondary"
	resized.connect(fit)
	fit()
	set_progress(0.0)
	visibility_changed.connect(reset_animation)
	# The native bootstrap may restore a transfer before creating this view.
	# Keep this in the patchable view as well as in the newer controller.
	restore_controller_state.call_deferred()


func fit() -> void:
	var bounds := ViewportLayout.content_rect(size)
	var ratio := minf(bounds.size.x / DESIGN_SIZE.x, bounds.size.y / DESIGN_SIZE.y)
	design.scale = Vector2.ONE * ratio
	if ratio <= 0.0: return
	var centered := bounds.get_center() - DESIGN_SIZE * ratio * 0.5
	design.position = Vector2(centered.x, bounds.end.y - DESIGN_SIZE.y * ratio)
	var title_center := Vector2(bounds.get_center().x, bounds.position.y + bounds.size.y / 3.0)
	title_art.position = (title_center - design.position) / ratio - title_art.size * .5
	var touch_bounds := ViewportLayout.startup_controls_rect(size)
	var design_end := (touch_bounds.end - design.position) / ratio
	sound_control.position = Vector2(design_end.x - 88.0, (touch_bounds.position.y - design.position.y) / ratio + 16.0)
	settings_control.position = design_end - settings_control.size - Vector2.ONE * (CORNER_MARGIN - CORNER_ICON_INSET)


func present_version(version: String, build_date: String) -> void:
	design.get_node("InstalledVersion").text = "v" + version
	design.get_node("InstalledBuildDate").text = build_date


func set_sound(enabled: bool) -> void:
	speaker.texture = SPEAKER_ON if enabled else SPEAKER_MUTED
	sound_control.accessibility_name = "소리 끄기" if enabled else "소리 켜기"


func present(message: String, detail: String, primary_text: String, secondary_text: String, has_notes: bool, can_act: bool) -> void:
	status.text = message
	status.tooltip_text = detail
	status.mouse_filter = MOUSE_FILTER_PASS if not detail.is_empty() else MOUSE_FILTER_IGNORE
	var restarting := primary_text == "게임 재실행"
	if restarting != restart_action:
		restart_action = restarting
		if restarting:
			for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
				primary.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			primary.position.x = LANE.position.x
			primary.size.x = LANE.size.x
			restart_prompt.modulate.a = 1.0
		else:
			SharedPopupArt.button_style(primary, "wood", "gold")
			primary.size.x = 260.0
			primary.position.x = LANE.get_center().x - primary.size.x * .5
	restart_prompt.visible = restarting
	primary.text = "" if restarting else primary_text
	primary.accessibility_name = restart_prompt.text if restarting else primary_text
	primary.tooltip_text = ""
	primary.visible = not primary_text.is_empty()
	primary.disabled = not can_act
	# The installed updater can still request this action after loading a newer view.
	secondary.text = "" if secondary_text == "다운로드 취소" else secondary_text
	if secondary.text.is_empty() and primary_text == "다시 시도":
		secondary.text = "현재 버전으로 시작"
	secondary.visible = not secondary.text.is_empty()
	transfer.visible = not transfer_total.text.is_empty() and (download_bar.visible or (complete and primary_text in ["게임 재실행", "설치하기"]))
	notes.visible = has_notes
	instruction.visible = primary_text == "게임 재실행"
	instruction.text = "앱이 닫히면 아이콘을 눌러 다시 열어 주세요." if OS.has_feature("android") else "재실행하면 새 버전이 적용됩니다."


func set_restart_countdown(remaining: float, failed := false) -> void:
	restart_prompt.text = "터치하여 다시 시작하기" if failed else "업데이트 완료 · %d초 후 게임을 시작합니다" % ceili(maxf(0.0,remaining))
	primary.accessibility_name = restart_prompt.text
	instruction.text = "터치하여 다시 시도해 주세요." if failed else "터치하면 바로 시작합니다."
	instruction.visible = true


func set_progress(value: float) -> void:
	var next := clampf(value, 0.0, 1.0)
	if next < 1.0:
		complete = false
	if next > progress and not complete:
		last_advance = elapsed
	elif next < progress:
		last_advance = -1.0
	progress = next
	var foot_x := lerpf(START_X, END_X, progress)
	fill.size.x = LANE.size.x if complete else foot_x - LANE.position.x if progress > 0.0 else 0.0
	var percentage := "%d%%" % floori(progress * 100.0 + 0.001)
	if percent.text != percentage:
		percent.text = percentage
	_sync_transfer_labels()
	place_at_feet(runner, HAN_CELEBRATE if complete else HAN_IDLE, Vector2(955 if complete else foot_x, 610))


func _sync_transfer_labels() -> void:
	# The embedded updater and the current one share this progress-text format.
	var progress_parts := download_text.text.split("·", false, 1)
	if progress_parts.size() != 2:
		return
	var amounts := progress_parts[1].split("/", false, 1)
	if amounts.size() != 2:
		return
	var received := amounts[0].strip_edges()
	var total := "/" + amounts[1].strip_edges()
	if transfer_total.text != total:
		transfer_total.text = total
	if transfer_received.text != received:
		transfer_received.text = received


func mark_verified() -> void:
	complete = true
	set_progress(1.0)


func reset_animation() -> void:
	if visible:
		elapsed = 0.0
		last_advance = -1.0
		restore_controller_state()


func restore_controller_state() -> void:
	if not is_inside_tree(): return
	var controller := get_parent()
	if controller.has_method("render_phase"):
		controller.render_phase()
		set_progress(download_bar.value / 100.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	elapsed += delta
	title_material.set_shader_parameter("shine_time", elapsed)
	title_sparkles.queue_redraw()
	if restart_action:
		restart_prompt.modulate.a = .55 + .45 * (.5 + .5 * cos(elapsed * TAU / 1.8))
	var moving := not complete and last_advance >= 0.0 and elapsed - last_advance < 0.18
	run_time = run_time + delta if moving else 0.0
	var pose: Texture2D = HAN_CELEBRATE if complete else HAN_RUN[floori(run_time * 12.0) % HAN_RUN.size()] if moving else HAN_IDLE
	place_at_feet(runner, pose, Vector2(955 if complete else lerpf(START_X, END_X, progress), 610))
	dust.queue_redraw()
	ambience.visible = download_bar.visible and not complete
	ambience_material.set_shader_parameter("animating", ambience.visible)
	if ambience.visible:
		ambience_material.set_shader_parameter("animation_time", elapsed)
		ambience.queue_redraw()


func draw_title_sparkles() -> void:
	const SPOTS := [Vector2(92, 43), Vector2(205, 55), Vector2(329, 47)]
	for index in SPOTS.size():
		var phase := (fposmod(elapsed, 7.5) - .8 - index * .65) / .85
		if phase < 0.0 or phase > 1.0:
			continue
		var alpha := pow(sin(phase * PI), 3.0)
		var at: Vector2 = SPOTS[index] * 1.4
		var radius := 3.0 + alpha * 2.5
		title_sparkles.draw_circle(at, radius * 1.6, Color(1.0, .85, .45, alpha * .12))
		title_sparkles.draw_line(at - Vector2(radius, 0), at + Vector2(radius, 0), Color(1.0, .94, .70, alpha * .85), 1.0, true)
		title_sparkles.draw_line(at - Vector2(0, radius), at + Vector2(0, radius), Color(1.0, .98, .83, alpha), 1.0, true)


func draw_ambience() -> void:
	# Match the background's covered aspect ratio on cover, Fold and tablet screens.
	var ratio := maxf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	var offset := (size - DESIGN_SIZE * ratio) * .5
	ambience.draw_set_transform(offset, 0.0, Vector2.ONE * ratio)
	const STARS := [Vector2(245, 78), Vector2(340, 150), Vector2(420, 95),
		Vector2(870, 70), Vector2(950, 165), Vector2(1040, 100),
		Vector2(900, 225), Vector2(375, 215)]
	for index in STARS.size():
		var phase := elapsed * (.8 + index * .035) + index * 1.73
		var alpha := .15 + .7 * pow(.5 + .5 * sin(phase), 2.0)
		var at: Vector2 = STARS[index]
		ambience.draw_circle(at, 3.0, Color(.72, .83, 1.0, alpha * .1))
		ambience.draw_circle(at, .85, Color(.9, .94, 1.0, alpha))
		if index % 3 == 0:
			ambience.draw_line(at - Vector2(1.8, 0), at + Vector2(1.8, 0), Color(.88, .92, 1.0, alpha * .35), .6, true)
			ambience.draw_line(at - Vector2(0, 1.8), at + Vector2(0, 1.8), Color(.88, .92, 1.0, alpha * .35), .6, true)
	const STARTS := [Vector2(1100, 70), Vector2(390, 65)]
	const FLIGHTS := [Vector2(-160, 105), Vector2(-120, 80)]
	for index in STARTS.size():
		var age := fposmod(elapsed, 18.0) - 2.0 - index * 1.35
		if age < 0.0 or age > .95:
			continue
		var phase := age / .95
		var alpha := sin(phase * PI)
		var head: Vector2 = STARTS[index] + FLIGHTS[index] * phase
		var direction: Vector2 = FLIGHTS[index].normalized()
		for segment in range(10):
			var tip := head - direction * segment * 6.0
			var tail := tip - direction * 6.0
			var strength := alpha * pow(1.0 - segment / 10.0, 2.0)
			ambience.draw_line(tip, tail, Color(.65, .82, 1.0, strength * .10), 5.0, true)
			ambience.draw_line(tip, tail, Color(.87, .93, 1.0, strength * .8), 1.2, true)
		ambience.draw_circle(head, 1.6, Color(1.0, .97, .87, alpha * .9))
	ambience.draw_set_transform(Vector2.ZERO)


func draw_dust(layer: Control) -> void:
	var age := elapsed - last_advance
	if complete or last_advance < 0.0 or age > 0.28: return
	var feet := Vector2(lerpf(START_X, END_X, progress), 610)
	for index in range(3):
		var drift := fposmod(elapsed * 4.0 + index * 0.36, 1.0)
		var alpha := (1.0 - drift) * (1.0 - age / 0.28)
		layer.draw_circle(feet - Vector2(14.0 + drift * 17.0, drift * 5.0 - 2.0), 2.0 + drift * 3.0, Color(0.87, 0.68, 0.43, alpha * 0.48))


func place_at_feet(sprite: TextureRect, texture: Texture2D, feet: Vector2) -> void:
	sprite.texture = texture
	sprite.size = texture.get_size()
	sprite.position = feet - Vector2(sprite.size.x * 0.5, sprite.size.y)


func art(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var sprite := TextureRect.new()
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.mouse_filter = MOUSE_FILTER_IGNORE
	sprite.texture = texture
	parent.add_child(sprite)
	sprite.position = rect.position
	sprite.size = rect.size
	return sprite


func make_label(id: String, rect: Rect2, font_size: int) -> Label:
	var label := Label.new()
	label.name = id
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", bold)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("ede3cc"))
	label.add_theme_color_override("font_outline_color", Color("302216"))
	label.add_theme_constant_override("outline_size", 3)
	design.add_child(label)
	label.position = rect.position
	label.size = rect.size
	return label


func action(text: String, rect: Rect2, handler: Callable) -> Button:
	var button := DemoButton.new()
	button.set_process(false)
	button.text = text
	button.focus_mode = FOCUS_NONE
	button.add_theme_font_override("font", bold)
	button.add_theme_font_size_override("font_size", 18)
	if text.is_empty() and rect.size.x == 64:
		for state in ["normal", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	else:
		for state in ["normal", "hover", "pressed", "disabled"]:
			var plate := StyleBoxFlat.new()
			plate.bg_color = Color("533821dc") if state == "normal" else Color("765333ed")
			plate.border_color = Color("bd9458")
			plate.set_border_width_all(1)
			plate.set_corner_radius_all(7)
			button.add_theme_stylebox_override(state, plate)
	button.pressed.connect(handler)
	design.add_child(button)
	button.position = rect.position
	button.size = rect.size
	return button
