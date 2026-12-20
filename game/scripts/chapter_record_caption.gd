extends Control

const REFERENCE_SIZE := Vector2(1280, 720)
const LOWER_BASELINE := 657.0
const LINE_GAP := 10.0
const FACE := preload("res://assets/fonts/NanumBrushScript-Regular.ttf")
const STROKE := preload("res://assets/ui/haedong-study/chapter-brush-stroke.svg")
const INK := Color("20170e")
const CREAM := Color("fffaf3")
const GOLD := Color("ffd475")
const SPEAKERS := {
	"ch4-08": ["어른", Color("f4e1b4")], "ch4-22": ["새봄", Color("d3ebc3")],
	"ch2-08": ["한결", Color("f4e1b4")], "ch3-16": ["우람", Color("c9e7eb")],
	"ch1-21": ["한결", Color("f4e1b4")], "ch1-22": ["한결", Color("f4e1b4")],
	"ch1-23": ["새봄", Color("d3ebc3")], "ch1-24": ["우람", Color("c9e7eb")],
	"ch1-25": ["새봄", Color("d3ebc3")], "ch1-26": ["한결", Color("f4e1b4")],
}

class CaptionLine:
	var text: String
	var shaped := TextLine.new()
	var origin: Vector2
	var character_offset: int
	var emphasis: Array[Vector2i] = []
	var words: Array[Vector2] = []

var brush_font := FontVariation.new()
var text_server := TextServerManager.get_primary_interface()
var lines: Array[CaptionLine] = []
var highlight_words: Array[String] = []
var font_size := 55
var speaker_length := 0
var speaker_color := CREAM
var body_color := CREAM
var text_length := 0
var visible_characters := 0
var content_height := 0.0
var stroke_progress := 0.0
var lower_caption := true
var screen_frame := Rect2()
var screen_footer_center := 0.0
var screen_caption_guard := 0.0
var widest_line := 0.0


func _ready() -> void:
	name = "ChapterRecordCaption"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	brush_font.base_font = FACE
	brush_font.spacing_glyph = 1
	get_parent().resized.connect(_fit_video)
	_fit_video()
	hide()


func show_cue(cue: Dictionary) -> void:
	var id: String = cue.id
	var speaker: Array = ["한결", GOLD] if id == "han01" else SPEAKERS.get(id, [])
	var prefix: String = "" if speaker.is_empty() else str(speaker[0]) + "  "
	speaker_length = prefix.length()
	speaker_color = CREAM if speaker.is_empty() else speaker[1]
	var centered := bool(cue.get("centered", false))
	body_color = GOLD if id == "ch1-11" or centered else CREAM
	font_size = 120 if id == "ch1-11" else 92 if id == "ch1-12" else int(cue.get("font_size", 55))
	text_length = cue.text.length()
	accessibility_name = prefix + cue.text
	visible_characters = 0
	stroke_progress = 0.0
	lines.clear()
	highlight_words.clear()
	var body: String = cue.text
	for word: String in cue.get("highlights", cue.get("highlight", [])):
		if not word.is_empty() and body.contains(word):
			highlight_words.append(word)
	highlight_words.sort_custom(func(a: String, b: String): return body.find(a) < body.find(b))

	widest_line = 0.0
	var text_lines := (prefix + str(cue.text)).split("\n")
	lower_caption = not centered and id not in ["ch1-11", "ch1-12"]
	var baseline := 390.0 if id == "ch1-11" or centered else 401.0 if id == "ch1-12" else LOWER_BASELINE
	for i in text_lines.size():
		var line := CaptionLine.new()
		line.text = text_lines[i]
		line.shaped.add_string(line.text, brush_font, font_size, "ko")
		var line_width := line.shaped.get_line_width()
		widest_line = maxf(widest_line, line_width)
		line.origin = Vector2((REFERENCE_SIZE.x - line_width) * 0.5,
			baseline - (text_lines.size() - 1 - i) * (roundf(font_size * 0.91) + LINE_GAP))
		if not lines.is_empty():
			var previous := lines[-1]
			line.character_offset = previous.character_offset + previous.text.length() + 1
		for word in highlight_words:
			_add_emphasis(line, word)
		lines.append(line)

	var top := lines[0].origin.y - lines[0].shaped.get_line_ascent()
	content_height = baseline + lines[-1].shaped.get_line_descent() - top
	_fit_screen()
	queue_redraw()


func _add_emphasis(line: CaptionLine, word: String) -> void:
	var start := line.text.find(word)
	if start < 0:
		return
	var end := start + word.length()
	var spans := text_server.shaped_text_get_selection(line.shaped.get_rid(), start, end)
	if spans.is_empty():
		return
	line.words.append(spans[0])
	var ink_end := end
	while ink_end < line.text.length() and line.text[ink_end] in [".", ",", "!", "?", "…"]:
		ink_end += 1
	line.emphasis.append(Vector2i(start, ink_end))


func set_reveal(fraction: float, underline := 0.0) -> void:
	var count := speaker_length + floori(text_length * clampf(fraction, 0.0, 1.0))
	if visible_characters != count or not is_equal_approx(stroke_progress, underline):
		visible_characters = count
		stroke_progress = underline
		queue_redraw()
	show()


func _draw() -> void:
	var brush_index := 0
	for line in lines:
		var count := mini(visible_characters - line.character_offset, line.text.length())
		if count <= 0:
			continue
		var rid := line.shaped.get_rid()
		var right := -1.0 if count == line.text.length() else _span_x(line, 0, count).y + .01
		text_server.shaped_text_draw_outline(rid, get_canvas_item(), line.origin, -1.0, right, maxi(4, roundi(font_size * .043)), INK)
		_draw_brush_ink(rid, line.origin, -1.0, right, body_color)
		if line.character_offset == 0 and speaker_length > 0:
			_color_span(line, 0, mini(speaker_length, count), speaker_color)
		for i in line.words.size():
			var progress := clampf(stroke_progress - brush_index, 0.0, 1.0)
			if progress > 0.0:
				var span := line.emphasis[i]
				_color_span(line, span.x, mini(span.y, count), GOLD)
				_draw_stroke(line.origin, line.words[i], progress)
			brush_index += 1


func _span_x(line: CaptionLine, start: int, end: int) -> Vector2:
	var spans := text_server.shaped_text_get_selection(line.shaped.get_rid(), start, end)
	return spans[0] if not spans.is_empty() else Vector2.ZERO


func _color_span(line: CaptionLine, start: int, end: int, color: Color) -> void:
	if end <= start:
		return
	var bounds := _span_x(line, start, end)
	_draw_brush_ink(line.shaped.get_rid(), line.origin, bounds.x - .01, bounds.y + .01, color)


func _draw_brush_ink(rid: RID, origin: Vector2, left: float, right: float, color: Color) -> void:
	# Synthetic font emboldening collapses the fine stroke in 날. Apply weight
	# at draw time so every glyph keeps the original brush outlines.
	var weight := float(font_size) * .019
	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2.ZERO]:
		text_server.shaped_text_draw(rid, get_canvas_item(), origin + direction * weight, left, right, color)


func _draw_stroke(origin: Vector2, span: Vector2, progress: float) -> void:
	var height := roundf(font_size * .145)
	var width := span.y - span.x + height
	var tip := smoothstep(0.0, 1.0, progress)
	var into := Rect2(origin + Vector2(span.x - height * .45, height * .68), Vector2(width * tip, height))
	var source := Rect2(Vector2.ZERO, Vector2(STROKE.get_width() * tip, STROKE.get_height()))
	draw_texture_rect_region(STROKE, into, source)


func _fit_video() -> void:
	var video := get_parent() as VideoStreamPlayer
	size = REFERENCE_SIZE
	scale = video.size / REFERENCE_SIZE


func move_to_screen(parent: Control) -> void:
	get_parent().resized.disconnect(_fit_video)
	reparent(parent, false)


func layout_on_screen(frame: Rect2, footer_center: float, caption_guard: float) -> void:
	screen_frame = frame
	screen_footer_center = footer_center
	screen_caption_guard = caption_guard
	_fit_screen()


func _fit_screen() -> void:
	if not screen_frame.has_area():
		return
	var ratio := minf(screen_frame.size.x / REFERENCE_SIZE.x, screen_frame.size.y / REFERENCE_SIZE.y)
	if lower_caption and widest_line > 0.0:
		var available_width := maxf(screen_frame.size.x * .5, screen_frame.size.x - screen_caption_guard * 2.0)
		ratio = minf(ratio, available_width / widest_line)
	scale = Vector2.ONE * ratio
	position = screen_frame.get_center() - REFERENCE_SIZE * ratio * .5
	if lower_caption and not lines.is_empty():
		var last_line := lines[-1]
		var center := last_line.origin.y + (last_line.shaped.get_line_descent() - last_line.shaped.get_line_ascent()) * .5
		position.y = screen_footer_center - center * ratio


func get_content_height() -> float:
	return content_height
