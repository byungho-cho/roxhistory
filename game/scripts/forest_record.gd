extends Control

const VIDEO := "res://assets/video/chapter-two/chapter2_visual.ogv"
const LENGTH := 107.458333
const ROOT := "res://assets/video/chapter-two/"
const KEY := "forest_record_completed"
const CUES := "res://data/chapter2_cues.json"
static func watched(state: Dictionary) -> bool:
	return state.get(KEY,false) == true

static func complete(model) -> bool:
	if watched(model.state): return false
	var next: Dictionary = model.state.duplicate(true)
	next[KEY] = true
	preload("res://scripts/craft_rules.gd").add(next,"ores","universal",20)
	return model.commit(next)
