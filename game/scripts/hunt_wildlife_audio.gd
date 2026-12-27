extends Node

signal played(attacker: int, species: String, move: String, phase: String)

const SHARED_BASIC := preload("res://assets/audio/wildlife-sfx-0076/wildlife_basic_shared.wav")
const ADULT_BASIC := preload("res://assets/audio/wildlife-sfx-0076/adult_boar_basic.wav")
const FOREST_CHARGE := preload("res://assets/audio/wildlife-sfx-0076/stag_charge.wav")
const JUVENILE_CHARGE := preload("res://assets/audio/wildlife-sfx-0076/juvenile_boar_charge.wav")
const ADULT_CHARGE := preload("res://assets/audio/wildlife-sfx-0076/adult_boar_charge.wav")
const CHARGE_START := .50
const ADULT_BASIC_SPLIT := .235
# Start the contact fragment just before its principal transient.
const CHARGE_SPLIT := {"forest": 3.02, "juvenile": 2.25, "adult": 2.45}

var tracks: Dictionary = {}
var fragments: Dictionary = {}
var enabled := false
var paused := false

static func replaces(species: String, move: String) -> bool:
	return (move == "attack" and species in ["forest", "juvenile", "adult"]) or (
		move == "skill" and CHARGE_SPLIT.has(species))


func _ready() -> void:
	fragments["forest:attack"] = {"impact": SHARED_BASIC}
	fragments["juvenile:attack"] = fragments["forest:attack"]
	fragments["adult:attack"] = _split(ADULT_BASIC, 0.0, ADULT_BASIC_SPLIT)
	fragments["forest:skill"] = _split(FOREST_CHARGE, CHARGE_START, CHARGE_SPLIT.forest)
	fragments["juvenile:skill"] = _split(JUVENILE_CHARGE, CHARGE_START, CHARGE_SPLIT.juvenile)
	fragments["adult:skill"] = _split(ADULT_CHARGE, CHARGE_START, CHARGE_SPLIT.adult)


func _split(sound: AudioStreamWAV, from: float, at: float) -> Dictionary:
	return {"lead": _fragment(sound, from, at), "impact": _fragment(sound, at, sound.get_length())}


func _fragment(sound: AudioStreamWAV, from: float, to: float) -> AudioStreamWAV:
	var bytes_per_frame := 4 if sound.stereo else 2
	var slice := AudioStreamWAV.new()
	slice.format = sound.format
	slice.mix_rate = sound.mix_rate
	slice.stereo = sound.stereo
	slice.data = sound.data.slice(roundi(from * sound.mix_rate) * bytes_per_frame, roundi(to * sound.mix_rate) * bytes_per_frame)
	return slice


func _new_voice() -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.bus = &"Combat"
	voice.volume_db = -9.0
	add_child(voice)
	return voice


func _track(attacker: int) -> Dictionary:
	if not tracks.has(attacker):
		tracks[attacker] = {"lead": _new_voice(), "impact": _new_voice(), "species": "", "move": ""}
	return tracks[attacker]


func update(audible: bool, held: bool) -> void:
	enabled = audible
	paused = held
	for track: Dictionary in tracks.values():
		for voice: AudioStreamPlayer in [track.lead, track.impact]:
			if not audible: voice.stop()
			else: voice.stream_paused = held


const WARNINGS := {2:"wolf",3:"tiger",4:"bear_v2"}

func begin(attacker: int, species: String, move: String, boss_chapter := 0) -> void:
	if move=="skill" and WARNINGS.has(boss_chapter):
		var boss := _track(attacker)
		boss.lead.stop()
		boss.move=move
		boss.species=species
		boss.started=true
		if enabled and not paused:
			boss.lead.stream=load("res://assets/audio/field540/%s.wav" % WARNINGS[boss_chapter])
			boss.lead.volume_db=-15.
			boss.lead.play()
			played.emit(attacker,species,move,"warning")
		return
	if not replaces(species, move): return
	if move != "skill" and species != "adult": return
	var track := _track(attacker)
	track.lead.stop()
	track.species = species
	track.move = move
	track.started = false
	if move == "skill": _play_lead(attacker, track)


func advance(attacker: int, seconds_to_contact: float) -> void:
	var track: Dictionary = tracks.get(attacker, {})
	if not track.is_empty() and track.move == "attack" and not track.started and seconds_to_contact <= ADULT_BASIC_SPLIT:
		_play_lead(attacker, track)


func _play_lead(attacker: int, track: Dictionary) -> void:
	track.started = true
	if not enabled or paused: return
	track.lead.volume_db=-9.
	track.lead.stream = fragments["%s:%s" % [track.species, track.move]].lead
	track.lead.play()
	played.emit(attacker, track.species, track.move, "lead")


func cancel(attacker: int) -> void:
	if not tracks.has(attacker): return
	var track: Dictionary = tracks[attacker]
	track.lead.stop()
	track.move = ""


func contact(attacker: int, species: String, move: String) -> void:
	cancel(attacker)
	if not replaces(species, move): return
	if not enabled or paused: return
	var track := _track(attacker)
	track.impact.stream = fragments["%s:%s" % [species, move]].impact
	track.impact.play()
	played.emit(attacker, species, move, "impact")

func _exit_tree() -> void:
	enabled = false
	for track: Dictionary in tracks.values():
		for voice: AudioStreamPlayer in [track.lead, track.impact]:
			voice.stop()
			voice.stream = null
	tracks.clear()
