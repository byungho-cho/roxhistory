extends Control

const ViewportLayout = preload("res://scripts/runtime_viewport_layout.gd")

const NOTES := preload("res://patch_test/patch_notes.gd")
const HISTORY_SCROLL := preload("res://patch_test/history_scroll.gd")
const INK := Color("e6eee6")
const VERSION_INK := Color("ffda8a")

var version: String
var dismiss: Callable
const PANEL_RATIO := .8
var paper: Control
var margins: MarginContainer
var scroll: ScrollContainer

var offered: Array

func _init(current_version: String, close: Callable, preview: Array = []) -> void:
	offered = preview
	version = current_version
	dismiss = close

func _ready() -> void:
	name = "UpdateNotesPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper = preload("res://scripts/story_dialog.gd").new()
	add_child(paper)
	paper.decorate("notes",Vector2(800,500),"업데이트 내역",dismiss,"UpdateNotesClose")
	margins = MarginContainer.new()
	margins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left","top","right","bottom"]:
		margins.add_theme_constant_override("margin_"+side,110 if side=="top" else 24 if side=="bottom" else 32)
	add_child(margins)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation",10)
	margins.add_child(layout)
	scroll = HISTORY_SCROLL.new()
	scroll.name = "UpdateHistoryScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var slider:=scroll.get_v_scroll_bar()
	var styles=preload("res://scripts/village_ui.gd")
	var rail:=styles.plate(Color("071818"),Color("304441"),4)
	rail.set_content_margin_all(5)
	slider.add_theme_stylebox_override("scroll",rail)
	for style in ["grabber","grabber_highlight","grabber_pressed"]:
		slider.add_theme_stylebox_override(style,styles.plate(Color("bc9b67"),Color("ffdf97"),5))
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",10)
	var gutter:=MarginContainer.new()
	gutter.add_theme_constant_override("margin_right",10)
	gutter.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(gutter)
	gutter.add_child(list)
	var bold := FontVariation.new()
	bold.base_font = FigmaArt.NOTO
	bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):580.0}
	var versions := NOTES.recent_versions(version)
	if not offered.is_empty() and not versions.has(version):
		versions.push_front(version)
		versions = versions.slice(0,20)
	for item in versions:
		var section := VBoxContainer.new()
		section.add_theme_constant_override("separation",4)
		var entry:=PanelContainer.new()
		entry.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var recent:=item==versions[0]
		var tile:=styles.plate(Color("233f39") if recent else Color("192f2e"),Color("b59560") if recent else Color("394c45"),10)
		tile.set_content_margin_all(12)
		tile.content_margin_left=16
		entry.add_theme_stylebox_override("panel",tile)
		list.add_child(entry)
		entry.add_child(section)
		var heading := text_label(item,18,paper.font(750))
		heading.add_theme_color_override("font_color",VERSION_INK)
		heading.name = "Version_"+item.replace(".","_")
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",10)
		section.add_child(row)
		row.add_child(heading)
		if recent:
			var tag:=text_label("이번 업데이트",14,paper.font(780))
			var badge:=styles.plate(Color("f4d08a"),Color.TRANSPARENT,6)
			badge.content_margin_left=8
			badge.content_margin_right=8
			tag.add_theme_stylebox_override("normal",badge)
			tag.add_theme_color_override("font_color",Color("352208"))
			tag.autowrap_mode=TextServer.AUTOWRAP_OFF
			tag.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			row.add_child(tag)
		heading.autowrap_mode=TextServer.AUTOWRAP_OFF
		var indent := MarginContainer.new()
		indent.add_theme_constant_override("margin_left",0)
		section.add_child(indent)
		var bullets := VBoxContainer.new()
		bullets.add_theme_constant_override("separation",3)
		indent.add_child(bullets)
		for line: String in (offered if item == version and not offered.is_empty() else NOTES.rows(item)):
			var bullet := text_label("• "+line,17,bold)
			bullet.add_theme_constant_override("line_spacing",1)
			bullets.add_child(bullet)
	resized.connect(fit)
	fit()
	pivot_offset=size*.5
	preload("res://scripts/story_dialog.gd").introduce(self)

func text_label(value: String, point: int, font: Font) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",point)
	label.add_theme_color_override("font_color",INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func fit() -> void:
	var room := ViewportLayout.content_rect(size)
	room = room.grow(-minf(12.0,minf(room.size.x,room.size.y)*.08))
	var panel_size := (room.size-Vector2(50,50)).min(Vector2(828,532))
	room = Rect2(room.get_center() - panel_size * .5,panel_size)
	paper.position = room.position
	paper.size = room.size
	margins.position = room.position
	margins.size = room.size
