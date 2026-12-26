extends Control
const Field=preload("res://scripts/field_skin.gd")

signal confirmed(party: Array[String])
signal canceled

const ART := "res://assets/ui/hunt-party-02f/"
const DESIGN := Vector2(1440, 900)
const Policy = preload("res://scripts/hunt_formation_policy.gd")
const LIMIT := Policy.LIMIT
const SAVE_KEY := Policy.SAVE_KEY
const HAN := "han"
const PAPER := Color("fff2d2")
const MOSS := Color("c3d5ed")
const GOLD := Color("e5c280")
const ViewportLayout := preload("res://scripts/runtime_viewport_layout.gd")
const LEVEL_UP_PATH := "res://scripts/hero_level_up_screen.gd"
const LABELS := preload("res://scripts/hero_presentation_data.gd").DATA
var level_up_media: Script
const ROLE_ART := preload("res://scripts/hunt_readiness_art.gd")
const SERIF := preload(ART + "NotoSerifKR-Black.ttf")
const SANS := preload("res://assets/fonts/NotoSansKR.ttf")
const ALPHA := preload("res://shaders/packed_alpha_cutin.gdshader")
const PREVIEW_FEET := Vector2(503,678)
const PREVIEW_HEIGHT := 430.0 # Fixed framing includes Bau's overhead totem below the header.
# The roster rows and selected footer slots use the same approved face crops.
const ROSTER_FACES := [
	preload("res://assets/ui/hunt-roster-00110/han_roster.png"),
	preload("res://assets/ui/hunt-roster-00110/uram_roster.png"),
	preload("res://assets/ui/hunt-roster-00110/saebom_roster.png"),
	preload("res://assets/ui/hunt-roster-00110/gahui_roster.png"),
	preload("res://assets/ui/hunt-roster-00110/bau_roster.png"),
]
const ROSTER_FACE_BOUNDS := Rect2(54,3,68,68)
const CHECK := preload(ART + "retouch_check.svg")
const UNCHECK := preload(ART + "retouch_unchecked.svg")
const RECRUIT := preload(ART + "retouch_recruit.svg")
const DISPLAY_STATS := ["전투력", "HP", "공격력"]
const STAT_COLORS := [Color("ff8a80"), Color("91d5ff"), Color("ffdc77")]

var app
var owned: Array[String] = []
var eligible: Array[String] = []
var pending: Array[String] = []
var chapter_title := ""
var content: Control
var footer_back: ColorRect
var count_label: Label
var complete: Button
var card_ui: Array[Dictionary] = []
var footer_slots: Array[Dictionary] = []
var faces: Array[Texture2D] = []
var preview_layer: Control
var preview_index := -1
var tactics_enabled=false
var strategy_panel
var preview_name: TextureRect
var roster_layer: Control
const QA_RECRUIT_HOLD_MS := 750 # Same duration as the chapter record preview.
var qa_hold_id := ""
var qa_hold_pointer := -2
var qa_hold_origin := Vector2.ZERO
var qa_hold_started := 0
var poster: TextureRect
var video: VideoStreamPlayer
var gear:=preload("res://scripts/hero_gear_audio.gd").new()
var preview_voice := AudioStreamPlayer.new()
var packed_action_playing := false
var looping_preview := false
var bold := FontVariation.new()
var roster_semibold := FontVariation.new()
var roster_bold := FontVariation.new()


static func active_party(state: Dictionary, available: Array) -> Array[String]:
	return Policy.active_party(state, available)


func _ready() -> void:
	level_up_media = load(LEVEL_UP_PATH)
	name = "HuntPartyPicker"
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100
	bold.base_font = SANS
	bold.variation_embolden = .55
	roster_bold.base_font = SANS
	roster_bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700.0}
	roster_semibold.base_font = SANS
	roster_semibold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 650.0}
	picture(self, preload(ART + "01_meadow_original.png"), Rect2()).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var meadow := get_child(0) as TextureRect
	meadow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var wash := picture(self, preload(ART + "02_meadow_tone.png"), Rect2())
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	footer_back = ColorRect.new()
	footer_back.color = Color("0c1b30")
	footer_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(footer_back)
	content = Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.size = DESIGN
	add_child(content)
	resized.connect(fit)
	preview_voice.name = "HuntPartyPreviewVoice"
	preview_voice.bus = &"SFX"
	add_child(preview_voice)
	add_child(gear)
	build_portraits()
	build_hero()
	roster_layer = Control.new()
	roster_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(roster_layer)
	build_roster()
	build_footer()
	refresh()
	fit()


func fit() -> void:
	var safe := ViewportLayout.content_rect(size)
	var scale_factor := minf(safe.size.x / DESIGN.x, safe.size.y / DESIGN.y)
	content.scale = Vector2.ONE * scale_factor
	var extra := maxf(0., safe.size.y/scale_factor-DESIGN.y)
	var unfolded := extra > 40.
	content.position = safe.position if unfolded else safe.get_center()-DESIGN*scale_factor*.5
	for item in content.get_children():
		if not item is Control: continue
		if not item.has_meta("cover_position"): item.set_meta("cover_position", item.position)
		var base: Vector2 = item.get_meta("cover_position")
		var shift := 0.
		if unfolded:
			if base.y >= 716.: shift = extra
			elif item.name not in ["HuntPartyBack", "HuntPartyTitle"]: shift = extra*(115./187.)
		item.position = base + Vector2(0,shift)
	footer_back.position.y = content.position.y+(716.+(extra if unfolded else 0.))*scale_factor
	footer_back.size = Vector2(size.x,size.y-footer_back.position.y)


func build_hero() -> void:
	button(content, "HuntPartyBack", "뒤로가기", Rect2(54,29,62,62), canceled.emit, preload("res://assets/ui/combat-stone-00119/back.png"))
	var title := label(content, chapter_title, Rect2(130,34,610,43), 31, PAPER, roster_bold)
	title.name = "HuntPartyTitle"
	title.add_theme_color_override("font_shadow_color", Color("211a12"))
	title.add_theme_constant_override("shadow_offset_y", 1)

	picture(content, preload(ART + "04_han_ground_shadow.png"), Rect2(383,652,285,72))
	preview_layer = Control.new()
	preview_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(preview_layer)
	button(content, "HuntPartyHanMotion", "캐릭터 모션", Rect2(346,136,336,562), play_motion)

	picture(content, preload(ART + "retouch_rock_dark_gray.png"), Rect2(57,636,208,70))
	preview_name = picture(content, null, Rect2(81,602,154,82))
	preview_name.name = "HuntPartyCarvedName"
	var first := HeroGrowth.HEROES.find(pending[0]) if not pending.is_empty() else 0
	show_preview(maxi(first,0), false)


func preview_roster_row(index: int) -> void:
	show_preview(index)
	preview_voice.stop()
	preview_voice.stream = level_up_media.TOUCH_VOICES[index]
	preview_voice.volume_db=gear.VOICE[HeroGrowth.HEROES[index]]
	preview_voice.play()


func show_preview(index: int, animate := true) -> void:
	if index != preview_index:
		gear.cancel()
		preview_voice.stop()
		if is_instance_valid(video): video.stop()
		for child in preview_layer.get_children():
			preview_layer.remove_child(child)
			child.queue_free()
		video = null
		poster = null
		packed_action_playing = false
		preview_index = index
		if tactics_enabled:
			if not is_instance_valid(strategy_panel):
				strategy_panel=preload("res://scripts/hunt_strategy25.gd").new()
				content.add_child(strategy_panel)
			strategy_panel.preview(strategy_panel,index)
		var hero: Array = LABELS[index]
		preview_name.texture = load(ART + "retouch_name_" + str(hero[1]) + ".png")
		build_valley_actor(index, hero[1])
	if animate: play_motion()


func build_valley_actor(index: int, _id: String) -> void:
	var unit: float = PREVIEW_HEIGHT / level_up_media.CLIP_BODY_HEIGHT
	var bounds := Rect2(PREVIEW_FEET - level_up_media.CLIP_FOOT * unit, level_up_media.CLIP_SOURCE_SIZE * unit)
	looping_preview = true
	var material := ShaderMaterial.new()
	material.shader = ALPHA
	poster = picture(preview_layer, level_up_media.CLIP_STARTS[index][0], bounds)
	video = VideoStreamPlayer.new()
	video.expand = true
	video.stream = level_up_media.LEVEL_UP_CLIPS[index][0]
	video.position = bounds.position
	video.size = bounds.size
	video.material = material
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	video.hide()
	preview_layer.add_child(video)
	video.finished.connect(finish_motion)
	video.loop = true
	gear.arm(HeroGrowth.HEROES[index],app.audio,video,false)
	video.play()


func play_motion() -> void:
	if is_instance_valid(video):
		play_packed(true)


func play_packed(action: bool) -> void:
	cache_video_frame()
	poster.show()
	video.hide()
	video.stop()
	var clips: Array = level_up_media.LEVEL_UP_CLIPS[preview_index]
	var clip_index := 1 if action else 0
	video.stream = clips[clip_index]
	video.loop = not action
	gear.arm(HeroGrowth.HEROES[preview_index],app.audio,video,action)
	packed_action_playing = action
	video.play()


func _process(_delta: float) -> void:
	_update_qa_hold()
	gear.follow(video,app.application_active and is_visible_in_tree())
	preview_voice.stream_paused = not app.application_active
	if not is_instance_valid(video): return
	video.paused = not app.application_active
	if video.is_playing() and video.stream_position >= 1.0 / 24.0:
		video.show()
		poster.hide()


func finish_motion() -> void:
	if packed_action_playing:
		play_packed(false)
		return
	cache_video_frame()
	video.hide()
	poster.show()


func cache_video_frame() -> void:
	var texture := video.get_video_texture()
	if texture != null:
		var frame := texture.get_image()
		if frame != null and not frame.is_empty():
			poster.texture = ImageTexture.create_from_image(frame)
			poster.material = gear.plain


func build_portraits() -> void:
	faces.assign(ROSTER_FACES)


func roster_secondary(parent: Control, text: String, rect: Rect2, pixels: int) -> void:
	var line := label(parent, text, rect, pixels, Color("fff0d5"), roster_semibold)
	line.add_theme_color_override("font_shadow_color", Color(.12,.09,.05,.85))
	line.add_theme_constant_override("shadow_offset_x", 1)
	line.add_theme_constant_override("shadow_offset_y", 1)


func build_roster() -> void:
	var backing:=Field.metal(roster_layer,Rect2(890,72,520,604),1.5,134.)
	backing.name="HuntPartyRosterBackdrop"

	label(roster_layer, "동료 명단", Rect2(925,95,380,56), 39, PAPER, SERIF)
	roster_secondary(roster_layer, "얼굴을 눌러 동작을 확인하세요", Rect2(925,148,370,38), 18)
	var owned_label := label(roster_layer, "보유 %d / 전체 %d" % [owned.size(), LABELS.size()], Rect2(1182,110,184,29), 20, GOLD, bold)
	owned_label.name = "HuntPartyOwnedCount"
	owned_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	picture(roster_layer, preload(ART + "20_roster_header_divider.png"), Rect2(913,205,473,1))
	var guide := label(roster_layer, "출전할 동료는 체크 표시로 선택하세요.", Rect2(909,614,476,34), 18, PAPER, roster_bold)
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for col in DISPLAY_STATS.size():
		var header := label(roster_layer, DISPLAY_STATS[col], Rect2(1159+col*43,181,43,24), 14, STAT_COLORS[col], roster_bold)
		header.name = "HuntPartyStatHeader%d" % col
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gray := ShaderMaterial.new()
	gray.shader = Shader.new()
	gray.shader.code = "shader_type canvas_item; uniform bool desaturate = false; uniform float alpha_floor = 0.0; void fragment(){ if(desaturate){ COLOR.rgb = vec3(dot(COLOR.rgb, vec3(.299,.587,.114))); } COLOR.a = clamp((COLOR.a-alpha_floor)/(1.0-alpha_floor),0.0,1.0); }"
	for index in LABELS.size():
		var id := str(LABELS[index][1])
		var display_name := str(LABELS[index][0])
		var is_owned := id in owned
		var row := button(roster_layer, "HuntPartyRow_" + id, display_name + " 미리보기", Rect2(913,209+80*index,473,73), preview_roster_row.bind(index))
		var chosen:=Field.W.pane(row,Rect2(1,2,471,69),Color("294a68"),Color("f5cb7d"),8,0)
		var fill:=Field.V.plate(Color("1c344feb") if is_owned else Color("142941cc"),Color("728db42e"),8)
		row.add_theme_stylebox_override("normal",fill)
		label(row, "%02d" % (index+1), Rect2(14,23,38,28), 14, GOLD if is_owned else MOSS)
		var face := picture(row, ROSTER_FACES[index], ROSTER_FACE_BOUNDS)
		face.name = "HuntPartyRosterPortrait_" + id
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		# Han's approved PNG retains ~6% alpha on its outer background.
		# Remove that faint rectangle at display time, preserving original asset bytes.
		if id == HAN or not is_owned:
			var material := gray.duplicate() as ShaderMaterial
			material.set_shader_parameter("alpha_floor", .10 if id == HAN else 0.0)
			material.set_shader_parameter("desaturate", not is_owned)
			face.material = material
		if not is_owned:
			face.modulate.a = .79
		var role_texture: Texture2D = preload(ART + "08_role_melee.png") if id == HAN else ROLE_ART.role_texture(LABELS[index][3])
		picture(row, role_texture, Rect2(139,24,25,25))
		label(row, display_name, Rect2(170,17,68,39), 25, Color.WHITE, roster_bold)
		var level := int(HeroGrowth.read(app.model.state, id).level) if is_owned else 1
		var stats := HeroGrowth.equipped(app.model.state, id, level)
		# Match the current preparation screen's combat power calculation.
		var values := [preload("res://scripts/hunt_early_curve.gd").rating(stats), int(stats.hp), int(stats.attack)]
		for col in values.size():
			var value := label(row, str(values[col]), Rect2(246+col*43,22,43,29), 15, STAT_COLORS[col], roster_bold)
			value.name = "HuntPartyStat%d" % col
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		picture(row, preload(ART + "19_roster_row_divider.png"), Rect2(0,72,473,1))
		var check: TextureRect
		if is_owned:
			var toggle_button := button(row, "HuntPartyCheck_" + id, display_name + " 출전 선택", Rect2(378,9,54,54), select_from_check.bind(id,index))
			toggle_button.disabled = id not in eligible
			check = picture(toggle_button, UNCHECK, Rect2(13,11,32,32))
		else:
			picture(row, preload(ART + "16_lock_gold.png"), Rect2(102,43,22,22))
		if Policy.test_recruitment_enabled() and id in ["gahui","bau"] and not _story_owns(id):
			var recruit_area := button(row,"HuntPartyRecruit_"+id,display_name+" 테스트 전환 (길게 누르기)",Rect2(434,13,39,47),preview_roster_row.bind(index))
			row.gui_input.connect(_qa_hold_begin.bind(id, row))
			recruit_area.gui_input.connect(_qa_hold_begin.bind(id, recruit_area))
			var recruit := picture(recruit_area, RECRUIT, Rect2(2,6,35,35))
			recruit.name = "HuntPartyRecruitBadge"
			recruit.modulate = Color("92e8af") if is_owned else Color.WHITE
		card_ui.append({"id":id, "chosen":chosen, "check":check})


func _story_owns(id: String) -> bool:
	var story = HeroGrowth.Story
	return id in story.replay_opening_party(app.model.state.get(story.CLEARS_KEY, {}), app.model.state.get(story.RECRUITS_KEY, []))


func _qa_hold_begin(event: InputEvent, id: String, area: Control) -> void:
	if not qa_hold_id.is_empty(): return
	if event is InputEventScreenTouch and event.pressed:
		qa_hold_pointer = event.index
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		qa_hold_pointer = -1
	else:
		return
	qa_hold_id = id
	qa_hold_origin = area.get_global_transform_with_canvas() * event.position
	qa_hold_started = Time.get_ticks_msec()


func _input(event: InputEvent) -> void:
	if qa_hold_id.is_empty(): return
	if (event is InputEventScreenTouch and event.index == qa_hold_pointer and not event.pressed) or (event is InputEventMouseButton and qa_hold_pointer == -1 and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		qa_hold_id = ""
	elif (event is InputEventScreenDrag and event.index == qa_hold_pointer) or (event is InputEventMouseMotion and qa_hold_pointer == -1):
		if event.position.distance_to(qa_hold_origin) > 18.0 * content.scale.x:
			qa_hold_id = ""


func _update_qa_hold() -> void:
	if qa_hold_id.is_empty(): return
	if not is_visible_in_tree() or not app.application_active:
		qa_hold_id = ""
		return
	if Time.get_ticks_msec() - qa_hold_started < QA_RECRUIT_HOLD_MS: return
	var id := qa_hold_id
	qa_hold_id = ""
	if _story_owns(id) or not Policy.test_recruitment_enabled(): return
	var enabled := not HeroGrowth.owns(app.model.state, id)
	if enabled:
		Policy.recruit_for_test(id)
		if id not in owned: owned.append(id)
		if id not in eligible: eligible.append(id)
	else:
		Policy.disable_test_recruit(id)
		owned.erase(id)
		eligible.erase(id)
		pending.erase(id)
	for child in roster_layer.get_children():
		roster_layer.remove_child(child)
		child.queue_free()
	card_ui.clear()
	build_roster()
	refresh()
	var display_name: String = LABELS[HeroGrowth.HEROES.find(id)][0]
	app.toast(display_name + (" 테스트 켜짐" if enabled else " 테스트 꺼짐"))


func build_footer() -> void:
	Field.W.pane(content,Rect2(0,716,1440,184),Color("0c1b30f5"),Color.TRANSPARENT,0,0)
	Field.W.pane(content,Rect2(50,716,1340,2),Color("7996b997"),Color.TRANSPARENT,0,0)
	label(content, "사냥단 편성", Rect2(58,765,184,41), 27, PAPER, SERIF)
	count_label = label(content, "", Rect2(61,805,181,32), 20, Color("c6def0"))
	count_label.name = "HuntPartySelectedCount"
	for index in LIMIT:
		var slot := button(content, "HuntPartySlot%d" % index, "편성 칸", Rect2(248+119*index,756,90,90), remove_slot.bind(index))
		var empty := picture(slot, preload(ART + "27_deploy_empty.png"), Rect2(0,0,90,90))
		var frame := Panel.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.size = Vector2(90,90)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("182e47")
		style.border_color = Color("e3b261")
		style.set_border_width_all(2)
		style.set_corner_radius_all(13)
		frame.add_theme_stylebox_override("panel", style)
		slot.add_child(frame)
		var face := picture(frame, null, Rect2(7,1,76,76))
		face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var stripe := ColorRect.new()
		stripe.name = "HuntPartyNameStripe"
		stripe.color = Color(0.02,0.04,0.06,.90)
		stripe.position = Vector2(2,64)
		stripe.size = Vector2(86,24)
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(stripe)
		var name_label := label(frame, "", Rect2(2,64,86,24), 16, Color("fcedc4"), bold)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_constant_override("outline_size", 2)
		name_label.add_theme_color_override("font_outline_color", Color("16211a"))
		footer_slots.append({"button":slot, "empty":empty, "frame":frame, "face":face, "label":name_label})
	var back := button(content, "HuntPartyCancel", "취소", Rect2(966,774,154,61), canceled.emit, preload(ART + "23_cancel_silver.png"))
	label(back,"취소",Rect2(0,0,154,61),20,Color("212117"),roster_bold).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	complete = button(content, "HuntPartyConfirm", "편성 완료", Rect2(1136,774,247,61), confirm)
	var skin := NinePatchRect.new()
	skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skin.texture = preload(ART + "24_confirm_gold.png")
	skin.patch_margin_left = 12
	skin.patch_margin_right = 12
	skin.patch_margin_top = 12
	skin.patch_margin_bottom = 12
	complete.add_child(skin)
	skin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label(complete,"편성 완료",Rect2(0,0,247,61),20,Color("3d210b"),roster_bold).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func refresh() -> void:
	for row in card_ui:
		var selected: bool = row.id in pending
		row.chosen.visible = selected
		if row.check != null: row.check.texture = CHECK if selected else UNCHECK
	for index in footer_slots.size():
		var slot: Dictionary = footer_slots[index]
		var filled := index < pending.size()
		slot.empty.visible = not filled
		slot.frame.visible = filled
		slot.button.disabled = not filled
		if filled:
			var id := pending[index]
			var hero_index := HeroGrowth.HEROES.find(id)
			slot.face.texture = faces[hero_index]
			slot.label.text = LABELS[hero_index][0]
	count_label.text = "선택 %d / %d" % [pending.size(), LIMIT]
	complete.disabled = not Policy.valid(pending,eligible)


func select_from_check(id: String, index: int) -> void:
	show_preview(index,false)
	toggle(id)


func toggle(id: String) -> void:
	if id not in eligible:
		return
	if id in pending:
		pending.erase(id)
		app.audio.cue("pick_off")
	elif pending.size() < LIMIT:
		pending.append(id)
		app.audio.cue("pick_on")
		pending.sort_custom(func(a: String, b: String) -> bool: return HeroGrowth.HEROES.find(a) < HeroGrowth.HEROES.find(b))
	refresh()


func remove_slot(index: int) -> void:
	if index in range(pending.size()):
		toggle(pending[index])


func confirm() -> void:
	if Policy.valid(pending,eligible):
		confirmed.emit(pending.duplicate())


func picture(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var image: TextureRect = app.picture(parent, texture, rect)
	image.stretch_mode = TextureRect.STRETCH_SCALE
	return image


func label(parent: Control, text: String, rect: Rect2, pixels: int, color: Color, font: Font = SANS) -> Label:
	var line: Label = app.label(parent, text, pixels, color)
	line.position = rect.position
	line.size = rect.size
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_theme_font_override("font", font)
	return line


func button(parent: Control, key: String, accessible_name: String, rect: Rect2, action: Callable, texture: Texture2D = null) -> Button:
	var custom:=key.begins_with("HuntPartyRow_") or key.begins_with("HuntPartyCheck_") or key.begins_with("HuntPartySlot") or key in ["HuntPartyHanMotion","HuntPartyConfirm"]
	var control: Button = app.button(parent, "", action,false,"","" if custom else "ui")
	control.name = key
	control.accessibility_name = accessible_name
	control.custom_minimum_size = Vector2.ZERO
	control.position = rect.position
	control.size = rect.size
	for state in ["normal","hover","pressed","disabled","focus"]:
		control.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	if texture != null:
		picture(control,texture,Rect2(Vector2.ZERO,rect.size))
	return control
