extends Control

signal confirmed(party: Array[String])
signal canceled

const ART := "res://assets/ui/hunt-party-02f/"
const DESIGN := Vector2(1440, 900)
const LIMIT := 5
const SAVE_KEY := "hunt_party_selection"
const HAN := "han"
const PAPER := Color("fff2d2")
const MOSS := Color("b7bfab")
const GOLD := Color("e5c280")
const ViewportLayout := preload("res://scripts/viewport_layout.gd")
const LABELS := preload("res://scripts/hero_level_up_screen.gd").DATA
const SERIF := preload(ART + "NotoSerifKR-Black.ttf")
const SANS := preload("res://assets/fonts/NotoSansKR.ttf")
const ALPHA := preload("res://shaders/packed_alpha_cutin.gdshader")
const HERO := preload("res://assets/ui/hero-level-up/valley/han-start.png")
const MOTION := preload("res://assets/ui/hero-level-up/valley/han-action.ogv")
const HEADS := [
	preload(ART + "09_roster_han.png"),
	preload(ART + "10_roster_uram.png"),
	preload(ART + "11_roster_saebom.png"),
	preload(ART + "12_roster_gahui_locked.png"),
	preload(ART + "13_roster_bau_locked.png")
]
const ROLES := ["근거리 공격", "방어 · 패링", "원거리 지원", "치유 · 원거리", "주술 · 범위 공격"]
const CHECK := preload(ART + "14_check_selected.png")
const UNCHECK := preload(ART + "15_check_empty.png")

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
var poster: TextureRect
var video: VideoStreamPlayer
var bold := FontVariation.new()


static func active_party(state: Dictionary, available: Array) -> Array[String]:
	var saved: Variant = state.get(SAVE_KEY)
	var result: Array[String] = []
	for id: String in available:
		if id == HAN or not saved is Array or id in saved:
			result.append(id)
	return result


func _ready() -> void:
	name = "HuntPartyPicker"
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100
	bold.base_font = SANS
	bold.variation_embolden = .55
	picture(self, preload(ART + "01_meadow_original.png"), Rect2()).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var meadow := get_child(0) as TextureRect
	meadow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var wash := picture(self, preload(ART + "02_meadow_tone.png"), Rect2())
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	footer_back = ColorRect.new()
	footer_back.color = Color("0b150f")
	footer_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(footer_back)
	content = Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.size = DESIGN
	add_child(content)
	resized.connect(fit)
	build_hero()
	build_roster()
	build_footer()
	refresh()
	fit()


func fit() -> void:
	var safe := ViewportLayout.content_rect(size)
	var scale_factor := minf(safe.size.x / DESIGN.x, safe.size.y / DESIGN.y)
	content.scale = Vector2.ONE * scale_factor
	content.position = safe.get_center() - DESIGN * scale_factor * .5
	footer_back.position.y = content.position.y + 716.0 * scale_factor
	footer_back.size = Vector2(size.x, size.y - footer_back.position.y)


func build_hero() -> void:
	button(content, "HuntPartyBack", "뒤로가기", Rect2(54,29,62,62), canceled.emit, preload(ART + "05_back_gold.png"))
	label(content, chapter_title, Rect2(130,34,610,37), 23, MOSS, bold)
	label(content, "함께 출전할 동료를 고르세요.", Rect2(131,71,610,30), 16, MOSS)
	picture(content, preload(ART + "21_panel_divider.png"), Rect2(866,88,1,613))
	picture(content, preload(ART + "04_han_ground_shadow.png"), Rect2(383,652,285,72))
	var material := ShaderMaterial.new()
	material.shader = ALPHA
	# The existing level-up render is packed RGB and alpha. Use its authored foot anchor.
	var unit := 523.0 / 728.0
	var world_rect := Rect2(Vector2(503,678) - Vector2(552,792) * unit, Vector2(1112,834) * unit)
	poster = picture(content, HERO, world_rect)
	poster.material = material
	video = VideoStreamPlayer.new()
	video.expand = true
	video.stream = MOTION
	video.volume_db = -80
	video.position = world_rect.position
	video.size = world_rect.size
	video.material = material
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	video.hide()
	video.finished.connect(finish_motion)
	content.add_child(video)
	button(content, "HuntPartyHanMotion", "한결 모션", Rect2(346,136,336,562), play_motion)
	picture(content, preload(ART + "06_transition_shade.png"), Rect2(0,669,1440,47))
	picture(content, preload(ART + "07_nameplate_rock.png"), Rect2(42.6,624,247.3,95))
	picture(content, preload(ART + "08_role_melee.png"), Rect2(87,604,66,66))
	label(content, str(LABELS[0][0]), Rect2(163,609.5,170,58), 41, PAPER, SERIF)


func play_motion() -> void:
	video.stop()
	video.hide()
	poster.show()
	video.play()
	while is_inside_tree() and video.is_playing() and video.stream_position < 1.0 / 24.0:
		await get_tree().process_frame
	if is_inside_tree() and video.is_playing():
		video.show()
		poster.hide()


func finish_motion() -> void:
	video.hide()
	poster.show()


func build_roster() -> void:
	label(content, "동료 명단", Rect2(913,95,380,56), 39, PAPER, SERIF)
	label(content, "동료를 눌러 출전에 넣거나 뺄 수 있어요.", Rect2(915,148,473,38), 16, MOSS)
	var owned_label := label(content, "보유 %d / 전체 %d" % [owned.size(), LABELS.size()], Rect2(1202,162,184,29), 20, GOLD, bold)
	owned_label.name = "HuntPartyOwnedCount"
	owned_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	picture(content, preload(ART + "20_roster_header_divider.png"), Rect2(913,194,473,1))
	var gray := ShaderMaterial.new()
	gray.shader = Shader.new()
	gray.shader.code = "shader_type canvas_item; void fragment(){ COLOR.rgb = vec3(dot(COLOR.rgb, vec3(.299,.587,.114))); }"
	for index in LABELS.size():
		var id := str(LABELS[index][1])
		var display_name := str(LABELS[index][0])
		var is_owned := id in owned
		var row := button(content, "HuntPartyRow_" + id, display_name, Rect2(913,209+80*index,473,73), toggle.bind(id))
		row.disabled = id not in eligible or id == HAN
		var chosen := picture(row, preload(ART + "18_roster_selected_row_bg.png"), Rect2(0,0,473,72))
		label(row, "%02d" % (index+1), Rect2(14,23,38,28), 14, GOLD if is_owned else MOSS)
		var bounds := Rect2(63.16,3,49.68,68) if id == "gahui" else Rect2(54,3,68,68)
		var face := picture(row, HEADS[index], bounds)
		if not is_owned:
			face.material = gray
			face.modulate.a = .79
		label(row, display_name, Rect2(138,8,230,31), 21, PAPER if is_owned else Color("a8b2a0"), bold)
		label(row, ROLES[index], Rect2(139,37,233,27), 14, MOSS if is_owned else Color("8b9786"))
		picture(row, preload(ART + "19_roster_row_divider.png"), Rect2(0,72,473,1))
		var check := picture(row, UNCHECK, Rect2(396,20,32,32))
		check.visible = is_owned
		if not is_owned:
			picture(row, preload(ART + "16_lock_gold.png"), Rect2(102,43,22,22))
			picture(row, preload(ART + "17_recruit_gold.png"), Rect2(371,20,82,32))
			var recruit := label(row, "모집", Rect2(371,21,82,30), 15, Color("38240f"), bold)
			recruit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card_ui.append({"id":id, "chosen":chosen, "check":check})


func build_footer() -> void:
	picture(content, preload(ART + "22_footer_shade.png"), Rect2(0,716,1440,184))
	label(content, "사냥단 편성", Rect2(58,765,184,41), 27, PAPER, SERIF)
	count_label = label(content, "", Rect2(61,805,181,32), 17, Color("a3b5a3"))
	count_label.name = "HuntPartySelectedCount"
	for index in LIMIT:
		var slot := button(content, "HuntPartySlot%d" % index, "편성 칸", Rect2(248+119*index,756,90,90), remove_slot.bind(index))
		var empty := picture(slot, preload(ART + "27_deploy_empty.png"), Rect2(0,0,90,90))
		var frame := Panel.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.size = Vector2(90,90)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("27372b")
		style.border_color = Color("e3b261")
		style.set_border_width_all(2)
		style.set_corner_radius_all(13)
		frame.add_theme_stylebox_override("panel", style)
		slot.add_child(frame)
		var face := picture(frame, null, Rect2(2,2,86,86))
		var name_label := label(frame, "", Rect2(1,60,88,26), 16, Color("fcedc4"), bold)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_constant_override("outline_size", 5)
		name_label.add_theme_color_override("font_outline_color", Color("16211a"))
		footer_slots.append({"button":slot, "empty":empty, "frame":frame, "face":face, "label":name_label})
	var back := button(content, "HuntPartyCancel", "취소", Rect2(966,774,154,61), canceled.emit, preload(ART + "23_cancel_silver.png"))
	label(back,"취소",Rect2(0,10,154,40),20,Color("212117"),bold).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	complete = button(content, "HuntPartyConfirm", "편성 완료", Rect2(1136,774,247,61), confirm, preload(ART + "24_confirm_gold.png"))
	label(complete,"편성 완료",Rect2(0,6,247,48),20,Color("3d210b"),bold).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func refresh() -> void:
	for row in card_ui:
		var selected: bool = row.id in pending
		row.chosen.visible = selected
		row.check.texture = CHECK if selected else UNCHECK
	for index in footer_slots.size():
		var slot: Dictionary = footer_slots[index]
		var filled := index < pending.size()
		slot.empty.visible = not filled
		slot.frame.visible = filled
		slot.button.disabled = not filled or pending[index] == HAN
		if filled:
			var id := pending[index]
			var hero_index := HeroGrowth.HEROES.find(id)
			slot.face.texture = HEADS[hero_index]
			slot.label.text = LABELS[hero_index][0]
	count_label.text = "선택 %d / %d" % [pending.size(), LIMIT]
	complete.disabled = pending.is_empty()


func toggle(id: String) -> void:
	if id == HAN or id not in eligible:
		return
	if id in pending:
		pending.erase(id)
	elif pending.size() < LIMIT:
		pending.append(id)
		pending.sort_custom(func(a: String, b: String) -> bool: return HeroGrowth.HEROES.find(a) < HeroGrowth.HEROES.find(b))
	refresh()


func remove_slot(index: int) -> void:
	if index in range(pending.size()):
		toggle(pending[index])


func confirm() -> void:
	if not pending.is_empty():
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
	var control: Button = app.button(parent, "", action)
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
