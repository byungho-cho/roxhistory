extends Control

const ViewportLayout = preload("res://scripts/runtime_viewport_layout.gd")

const INK := Color("fff3d1")
const MUTED := Color("d0e2dd")
const PAPER_SIZE := Vector2(500,356)
const FONT := preload("res://assets/fonts/NotoSansKR.ttf")
const GOLD := preload("res://assets/ui/d0049/button-wood-gold.png")
const METAL := preload("res://assets/ui/d0049/button-wood-gray.png")
const PATCH_NOTES := preload("res://patch_test/patch_notes.gd")

var meter:Control
var panel_height:=PAPER_SIZE.y
var native_touch_buttons := false
var center_actions := true
var paper: Control
var heading: Label
var body: Label
var hint: Label
var version_row: HBoxContainer
var version_before: Label
var version_after: Label
var progress_bar: ProgressBar
var progress_text: Label
var close_button: Button
var update_button: Button
var primary_art: NinePatchRect
var secondary_art: NinePatchRect
var notes_button: Button
var notes_panel: Control
var notes_version := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper = Control.new()
	paper.size = PAPER_SIZE
	paper.mouse_filter = Control.MOUSE_FILTER_STOP if native_touch_buttons else Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	var frame=preload("res://scripts/story_dialog.gd").new()
	paper.add_child(frame)
	frame.decorate("patch",PAPER_SIZE,"")
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var content := SharedPopupArt.content_rect(PAPER_SIZE)
	heading = label(Rect2(content.position,Vector2(content.size.x,42)),25,850)
	body = label(Rect2(content.position.x,73,content.size.x,55),16,530)
	hint = label(Rect2(content.position.x,184,content.size.x,45),14,500)
	for y in [133,175]:
		var line := ColorRect.new()
		line.color = Color("a8815499")
		line.position = Vector2(content.position.x,y)
		line.size = Vector2(content.size.x,1)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_to_group("patch_version_rule")
		paper.add_child(line)
	version_row = HBoxContainer.new()
	version_row.position = Vector2(content.position.x,134)
	version_row.size = Vector2(content.size.x,40)
	version_row.alignment = BoxContainer.ALIGNMENT_CENTER
	version_row.add_theme_constant_override("separation",9)
	version_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(version_row)
	version_before = make_label(16,400,MUTED)
	version_after = make_label(17,700,INK)
	version_row.add_child(version_before)
	version_row.add_child(version_after)
	progress_bar = ProgressBar.new()
	progress_bar.position = Vector2(46,141)
	progress_bar.size = Vector2(408,26)
	progress_bar.show_percentage = false
	progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := StyleBoxFlat.new()
	track.bg_color = Color("102120")
	track.border_color = Color("987844")
	track.set_border_width_all(2)
	track.set_corner_radius_all(7)
	progress_bar.add_theme_stylebox_override("background",track)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("ffe395"),Color("e6ac4a"),Color("c87e32")])
	ramp.offsets = PackedFloat32Array([0,.47,1])
	var gradient := GradientTexture2D.new()
	gradient.gradient = ramp
	gradient.fill_to = Vector2(0,1)
	var fill := StyleBoxTexture.new()
	fill.texture = gradient
	fill.set_expand_margin_all(-2)
	progress_bar.add_theme_stylebox_override("fill",fill)
	paper.add_child(progress_bar)
	progress_text = make_label(17,700,Color("fff5d9"))
	progress_text.add_theme_color_override("font_outline_color",Color("4c2d16"))
	progress_text.add_theme_constant_override("outline_size",4)
	progress_bar.add_child(progress_text)
	progress_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	meter=preload("res://scripts/prompt_transfer.gd").new()
	paper.add_child(meter)
	meter.attach(progress_bar,preload("res://scripts/story_dialog.gd").reduced(self))
	close_button = make_button()
	update_button = make_button()
	secondary_art = button_art(close_button,METAL)
	primary_art = button_art(update_button,GOLD)
	notes_button = make_button()
	notes_button.name = "UpdateNotesButton"
	notes_button.position = Vector2(PAPER_SIZE.x-60,18)
	notes_button.size = Vector2(40,42)
	for state in ["normal","hover","pressed","focus"]:
		notes_button.add_theme_stylebox_override(state,preload("res://scripts/village_ui.gd").plate(Color("2d4842"),Color("cbab71"),20))
	notes_button.accessibility_name="업데이트 내역"
	var question := make_label(22,700,INK)
	question.text = "?"
	notes_button.add_child(question)
	question.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	notes_button.pressed.connect(show_notes)
	visibility_changed.connect(func():
		if not is_visible_in_tree():
			close_notes())
	resized.connect(fit_paper)
	fit_paper()

func fit_paper() -> void:
	var available := get_viewport_rect().size
	var bounds := ViewportLayout.content_rect(available)
	var inset := bounds.position.max(available - bounds.end)
	var factor := clampf(minf((available.x-inset.x*2-16)/PAPER_SIZE.x,(available.y-inset.y*2-16)/panel_height),.1,1.0)
	custom_minimum_size = Vector2(PAPER_SIZE.x,panel_height)*factor
	paper.scale = Vector2.ONE*factor
	paper.position.y = 0.0

func make_label(font_size: int, weight: int, ink: Color) -> Label:
	var text := Label.new()
	var font := FontVariation.new()
	font.base_font = FONT
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):float(weight)}
	text.add_theme_font_override("font",font)
	text.add_theme_font_size_override("font_size",font_size)
	text.add_theme_color_override("font_color",ink)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return text

func label(rect: Rect2, font_size: int, weight: int) -> Label:
	var text := make_label(font_size,weight,INK)
	text.position = rect.position
	text.size = rect.size
	paper.add_child(text)
	return text

func make_button() -> Button:
	var button: Button = DemoButton.new() if native_touch_buttons else Button.new()
	button.add_theme_color_override("font_color",Color.TRANSPARENT)
	for state in ["normal","hover","pressed","focus","disabled"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	paper.add_child(button)
	return button

func button_art(button: Button, texture: Texture2D) -> NinePatchRect:
	var art := NinePatchRect.new()
	var frame=paper.get_child(0)
	frame.style_action(button,texture==METAL)
	art.visible=false
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(art)
	var text := make_label(18,700,INK if texture==METAL else Color("38210c"))
	text.name = "Caption"
	button.add_child(text)
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return art

func set_action(button: Button, art: NinePatchRect, value: String, x: float, width: float) -> void:
	button.visible = not value.is_empty()
	var height := 50.0
	button.position = Vector2(x,panel_height-28-height)
	button.size = Vector2(width,height)
	button.accessibility_name = value
	art.size = button.size*2.0
	button.get_node("Caption").text = value

func render(title: String, description: String, note: String, current: String, next: String, downloading: bool,
		secondary: String, primary: String, single_width: float = 195.0) -> void:
	heading.text = title
	body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	heading.position = Vector2.ONE*SharedPopupArt.INSET+Vector2(0,-9)
	body.text = description
	hint.text = note
	version_row.visible = not next.is_empty()
	version_before.text = current
	version_after.text = next
	for child in paper.get_children():
		if child.is_in_group("patch_version_rule"):child.visible = version_row.visible
	progress_bar.visible = downloading
	meter.phase(downloading,not next.is_empty() and secondary.is_empty() and not primary.is_empty())
	notes_version = next if not primary.is_empty() else ""
	if downloading:
		var controller := get_parent().get_parent()
		var info: Variant = controller.get("candidate")
		if info is Dictionary:
			notes_version = str(info.get("version",""))
	notes_button.visible = not PATCH_NOTES.rows(notes_version).is_empty() or not _offered_notes(notes_version).is_empty()
	var status_only:=next.is_empty() and not downloading
	var gap:=0.0 if status_only else 50.0
	body.position.y=72.0
	body.size.y=55.0
	hint.position.y=130.0+gap
	hint.size.y=44.0
	panel_height=145.+gap+(40. if note!="" else 0.)+(83. if secondary!="" or primary!="" else 0.)
	paper.size.y=panel_height
	paper.get_child(0).size.y=panel_height
	fit_paper()
	var both := not secondary.is_empty() and not primary.is_empty()
	var group_width := 372.0 if both else single_width
	var x := (PAPER_SIZE.x-group_width)*.5 if center_actions else PAPER_SIZE.x-SharedPopupArt.INSET-group_width
	set_action(close_button,secondary_art,secondary,x,180 if both else single_width)
	set_action(update_button,primary_art,primary,x+192 if both else x,180 if both else single_width)

func _offered_notes(version: String) -> Array:
	if version.is_empty() or not PATCH_NOTES.rows(version).is_empty():return []
	var controller := get_parent().get_parent()
	if not "candidate" in controller:return []
	var offer: Dictionary = controller.candidate
	if offer.get("version") != version or not offer.get("notes") is Array:return []
	return offer.notes.filter(func(line):return line is String and not line.strip_edges().is_empty())

func show_notes(version := "") -> void:
	var selected_version := version if not version.is_empty() else notes_version
	if PATCH_NOTES.recent_versions(selected_version).is_empty() or is_instance_valid(notes_panel):
		return
	notes_panel = preload("res://patch_test/patch_history.gd").new(selected_version,close_notes,_offered_notes(selected_version))
	get_parent().get_parent().add_child(notes_panel)

func close_notes() -> void:
	if is_instance_valid(notes_panel):
		notes_panel.hide()
		notes_panel.queue_free()
		notes_panel = null
