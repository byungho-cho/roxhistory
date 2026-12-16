extends Control

const VIDEO := "res://assets/video/chapter-two/chapter2_visual.ogv"
const LENGTH := 195.875
const ROOT := "res://assets/video/chapter-two/"
const KEY := "forest_record_completed"
const CUES := "res://data/chapter2_cues.json"
const TRACKS := ["chapter2_narrator.ogg","chapter2_ambience.ogg","chapter2_bgm.ogg","chapter2_hangyeol.ogg"]
var timeline: Dictionary
var shots: Array
var shot := AudioStreamPlayer.new()
var current := -1
var time := 0.0
var credits: Array[Texture2D] = []

static func watched(state: Dictionary) -> bool:
	return state.get(KEY,false) == true

static func complete(model) -> bool:
	if watched(model.state): return false
	var next: Dictionary = model.state.duplicate(true)
	next[KEY] = true
	preload("res://scripts/craft_rules.gd").add(next,"ores","universal",20)
	return model.commit(next)

func _init() -> void:
	timeline = JSON.parse_string(FileAccess.get_file_as_string(CUES))
	shots = timeline.one_shots
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280,720)
	for file in ["credits_text","credits_rule","codex_labels"]:
		credits.append(load(ROOT+file+".png"))
	for cue in shots:
		cue.clip = load(ROOT+cue.sound.get_file())
	shot.bus = &"SFX"
	add_child(shot)

func update_at(seconds: float) -> void:
	if seconds < 7.1 or time < 7.1 or seconds >= 177 or time >= 177:
		queue_redraw()
	time = seconds

func sync_shot(seconds: float, force: bool) -> void:
	var index := shots.size()-1
	while index >= 0 and seconds < shots[index].at: index -= 1
	if index == current and not force: return
	current = index
	shot.stop()
	if index < 0: return
	var cue: Dictionary = shots[index]
	var offset: float = seconds - cue.at
	if offset < cue.clip.get_length():
		shot.stream = cue.clip
		shot.volume_db = linear_to_db(cue.gain_linear)
		shot.play(offset)

func _draw() -> void:
	if time < 7:
		var logo := time < 4.166667
		var a := smoothstep(.36,1.9,time) if logo else smoothstep(4.17,4.6,time)
		a *= 1.0-smoothstep(3.85 if logo else 6.5,4.167 if logo else 7.0,time)
		var face := preload("res://assets/fonts/NanumBrushScript-Regular.ttf")
		var text := "해동실록" if logo else "제2장 숲길"
		draw_string_outline(face,Vector2(0,395),text,HORIZONTAL_ALIGNMENT_CENTER,1280,112,6,Color(0,0,0,.6*a))
		draw_string(face,Vector2(0,395),text,HORIZONTAL_ALIGNMENT_CENTER,1280,112,Color(1,.92,.73,a))
		if not logo: draw_string(face,Vector2(0,455),"선사 시대 · 구석기",HORIZONTAL_ALIGNMENT_CENTER,1280,46,Color(1,1,1,a))
	elif time >= 177.375 and time < 184.375:
		var a := smoothstep(177.375,178,time)*(1.-smoothstep(182.815,184.325,time))
		for i in 2: draw_texture(credits[i],Vector2.ZERO,Color(1,1,1,a))
	elif time >= 184.375 and time < 188.875:
		var t := time-184.375
		draw_texture(credits[2],Vector2(0,18*(1.-smoothstep(0,.85,t))),Color(1,1,1,smoothstep(0,.52,t)*(1.-smoothstep(3.54,4.32,t))))
