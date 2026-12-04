extends RichTextLabel

const REFERENCE_SIZE := Vector2(1280, 720)
const NARRATION_FONT := preload("res://assets/ui/hunt-prep-02e/NotoSerifKR-Bold.ttf")
const DIALOGUE_FONT := preload("res://assets/fonts/NotoSansKR.ttf")
const CREAM := Color("eee9dc")
const GOLD := Color("f2d341")
# Speaker colors and the two centered emphasis cards follow the previous approved picture.
const SPEAKERS := {
	"ch1-21": ["한결", Color("f4e1b4")], "ch1-22": ["한결", Color("f4e1b4")],
	"ch1-23": ["새봄", Color("cde4c8")], "ch1-24": ["우람", Color("c9e7eb")],
	"ch1-25": ["새봄", Color("cde4c8")], "ch1-26": ["한결", Color("f4e1b4")],
}

var reference_position := Vector2.ZERO
var speaker_length := 0
var text_length := 0


func _ready() -> void:
	name = "ChapterRecordCaption"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	scroll_active = false
	selection_enabled = false
	autowrap_mode = TextServer.AUTOWRAP_OFF
	visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	add_theme_color_override("font_outline_color", Color("15130f"))
	var video := get_parent() as VideoStreamPlayer
	video.resized.connect(_fit_video)
	_fit_video()
	hide()


func show_cue(cue: Dictionary) -> void:
	var id: String = cue.id
	var line: String = cue.text
	var speaker: Array = SPEAKERS.get(id, [])
	var central := id in ["ch1-11", "ch1-12"]
	var dialogue := not speaker.is_empty()
	var font_size := 108 if id == "ch1-11" else 75 if id == "ch1-12" else 31 if dialogue else 40
	var font: Font = NARRATION_FONT
	if dialogue:
		var bold := FontVariation.new()
		bold.base_font = DIALOGUE_FONT
		bold.variation_opentype = { "wght": 700 }
		font = bold
	add_theme_font_override("normal_font", font)
	add_theme_font_size_override("normal_font_size", font_size)
	add_theme_constant_override("outline_size", 12 if central else 6 if dialogue else 8)
	add_theme_constant_override("line_separation", 1)
	add_theme_color_override("default_color", Color.WHITE if dialogue else CREAM)
	clear()
	push_paragraph(HORIZONTAL_ALIGNMENT_CENTER)
	speaker_length = 0
	if dialogue:
		var prefix: String = str(speaker[0]) + "  "
		push_color(speaker[1])
		add_text(prefix)
		pop()
		speaker_length = prefix.length()
	_append_highlights(line, cue.get("highlights", []))
	pop()
	text_length = line.length()
	size = Vector2(1188, 172)
	# Anchor the full block before revealing it so the first line never jumps.
	var bottom := 670.0
	if id == "ch1-11":
		bottom = 397.0
	elif id == "ch1-12":
		bottom = 411.0
	reference_position = Vector2(46.0, bottom - get_content_height())
	_fit_video()
	visible_characters = 0


func set_reveal(fraction: float) -> void:
	visible_characters = speaker_length + floori(text_length * clampf(fraction, 0.0, 1.0))
	show()


func _append_highlights(line: String, highlights: Array) -> void:
	var start := 0
	while start < line.length():
		var nearest := -1
		var word := ""
		for item: String in highlights:
			var found := line.find(item, start)
			if found >= 0 and (nearest < 0 or found < nearest):
				nearest = found
				word = item
		if nearest < 0:
			add_text(line.substr(start))
			break
		add_text(line.substr(start, nearest - start))
		push_color(GOLD)
		push_underline()
		add_text(word)
		pop()
		pop()
		start = nearest + word.length()


func _fit_video() -> void:
	var video := get_parent() as VideoStreamPlayer
	scale = video.size / REFERENCE_SIZE
	position = reference_position * scale
