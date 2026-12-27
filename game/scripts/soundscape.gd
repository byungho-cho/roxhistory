class_name DemoSoundscape
extends Node

var labor_voice:AudioStreamPlayer
var next_labor:=0.
var repeat_labor:=0.
var last_labor:=""
var enabled := false
var active := true
var in_world := false
var in_region := false
var region_site := "amsa"
var region_exit:=-1.0

func start_settlement_fade() -> void:
	if in_region:region_exit=0.0

var site_fire: AudioStreamPlayer
# Water, breeze, hearth and selection pitch. Only active on the first settlement map.
const SITE_MIX := {
	"amsa":Vector4(-16.0,-21.0,-19.0,1.0),
	"jeongok":Vector4(-27.0,-10.0,-15.5,.89),
	"dongsam":Vector4(-11.5,-15.0,-60.0,1.13)
}
const SCENE_MUSIC := {
	"village": preload("res://assets/audio/d0003-bgm/A09-10-warm-horizon.ogg"),
	"world_map": preload("res://assets/audio/d0003-bgm/A09-11-moving-landscape.ogg"),
	"title": preload("res://assets/audio/d0002-bgm/RoxHistory_Title_BGM_edit_candidate_v01.ogg"),
	"hunt_preparation": preload("res://assets/audio/d0002-bgm/RoxHistory_Hunt_Preparation_BGM_edit_candidate_v01.ogg"),
	"hunt_battle": preload("res://assets/audio/d0002-bgm/RoxHistory_Hunt_Battle_BGM_edit_candidate_v01.ogg"),
}
const SCENE_MUSIC_DB := {"village": -12.0, "world_map": -12.0, "title": -10.0, "hunt_preparation": -13.0, "hunt_battle": -14.0}
var scene_music_players: Dictionary[String, AudioStreamPlayer] = {}
var scene_music := ""
const HUNT_VS_RAMP_LEAD_SECONDS := 2.0
const HUNT_VS_SKIP_FADE_SECONDS := .5
const HUNT_VS_BGM_DB := -80.0
const HUNT_RESULT_SCENE := "hunt_result"
const HUNT_RESULT_FADE_SECONDS := .8
var hunt_result_fade_left := 0.0
var hunt_result_start_gain := 0.0
var hunt_vs_visual_active := false
var hunt_vs_tail := 0.0
var hunt_vs_gain_progress := 1.0
var ducked := false
var voices: Array[AudioStreamPlayer] = []
var resource_receipt_voices: Dictionary[String, AudioStreamPlayer] = {}

const RESOURCE_RECEIPT_DB := {"gain":-2.0,"reward_confirm":-2.0,"reward_grain":-8.0,"reward_stone":-8.0,"reward_wood":-8.0}
const TOWN_DIR := "res://assets/audio/town171/"
const TOWN_UI := ["action_click","bag_close","bag_open","building_select","construction_close","construction_open","guide_dismiss","guide_open","map_close","map_open","popup_close","popup_open","quest_click","ui"]
const TOWN_VARIANTS := ["ui","quest_click","action_click","wood","stone","break","build"]
const PAGE_AUDIO := ["folio_open","leaf_next","leaf_back","folio_close","folio_shift","hero_shift","study_in"]
const PARTY_AUDIO := ["pick_on","pick_off","deploy"]
const TOWN_GAIN := {"field_bind":-15.5,"field_clash_b":-10.5,"field_rally_b":-15.0,"field_troops":-15.0,"field_rally":-15.0,"field_oath":-13.0,"field_draft":-13.0,"field_break":-9.0,"field_clash":-10.0,"field_call":-13.0,"field_boots":-15.0,"atlas_drift":-14.5,"atlas_ridge":-13.5,"atlas_hearth":-14.0,"quest_arrive":-11.0,"hero_rise":-10.0,"upgrade_fanfare":-12.5,"unlock_once":-12.0}
const SPATIAL_DB := {"home":-25.0,"fire":-25.0,"leaves":-27.0}
var town_sources := {}
var town_players: Dictionary[String,AudioStreamPlayer] = {}
var town_pans: Dictionary[String,AudioEffectPanner] = {}
var rotation := {}
var reply_left := 0.0
var town_zoom := 1.0
var recorded_work:AudioStreamPlayer
var river: AudioStreamPlayer
var hearth: AudioStreamPlayer
var hearth_proximity := 0.0
var wind: AudioStreamPlayer
var bgm: AudioStreamPlayer
var streams := {}
var events: Array[String] = []
var river_proximity := 0.5
var bird_wait := 11.0
var nature_random := RandomNumberGenerator.new()
var last_interface_ms := -1000
const APPROVED := {
	"debug_click":"menu-stone-tap", "bird":"bird-calls",
	"reward":"reward-obtain", "river":"river-flow",
	"hearth":"hearth-fire",
}
const REGION_MUSIC_DB := -10.0
const REGION_WATER_DB := -25.0
const INTERFACE_GAP_MS := 75
const ACTION_CUES := ["prompt_open","prompt_warn","prompt_page","prompt_close","prompt_yes","prompt_done","ui","debug_click","quest_click","action_click","popup_open","popup_close","map_open","map_close","bag_open","bag_close","construction_open","construction_close"]

func _ready() -> void:
	nature_random.randomize()
	for action in ["enhance", "refine", "dismantle"]:
		streams["craft_" + action] = load("res://assets/audio/field540/" + action + ".wav")
	streams["relocation_landing"] = preload("res://assets/ui/d0020/building-placement-impact-v2.wav")
	for key in ["select","a303_bgm","wood_0","wood_1","stone_0","stone_1","build_0","build_1","gain"]:
		streams[key] = load("res://assets/audio/"+key+".wav")
	for key in APPROVED:
		streams[key] = load("res://assets/audio/d0004-approved/"+APPROVED[key]+".wav")
	streams["building_select"] = preload("res://assets/audio/village-selection-00132/building-select-b.wav")
	streams["quest_click"] = preload("res://assets/audio/d0001-approved/quest-click.wav")
	streams["action_click"] = streams["quest_click"]
	streams["ui"] = streams["quest_click"]
	add_to_group(&"popup_mixer")
	streams["prompt_open"] = preload("res://scripts/prompt_tones/open.res")
	streams["prompt_warn"] = preload("res://scripts/prompt_tones/warn.res")
	streams["prompt_page"] = preload("res://scripts/prompt_tones/page.res")
	streams["prompt_close"] = preload("res://scripts/prompt_tones/close.res")
	streams["prompt_yes"] = preload("res://scripts/prompt_tones/yes.res")
	streams["prompt_done"] = preload("res://scripts/prompt_tones/done.res")
	streams["popup_open"] = preload("res://assets/audio/d0001-approved/popup-open.mp3")
	streams["guide_open"] = preload("res://assets/audio/d0045/guide-open-A.wav")
	streams["guide_dismiss"] = preload("res://assets/audio/d0045/guide-dismiss-D.wav")
	streams["upgrade_insufficient"] = preload("res://assets/audio/d0045/upgrade-insufficient-1A.wav")
	streams["raise116"]=preload("res://scripts/rise129.res")
	streams["knock129"]=preload("res://scripts/knock129.res")
	streams["chief129"]=preload("res://scripts/chief129.res")
	streams["settle116"]=preload("res://scripts/open132.res")
	streams["drop132"]=preload("res://scripts/drop132.res")
	streams["nail132"]=preload("res://scripts/nail132.res")
	streams["pin132"]=preload("res://scripts/pin132.res")
	streams["join128"]=preload("res://scripts/join128.res")
	streams["roof128"]=preload("res://scripts/roof128.res")
	streams["timber116"]=preload("res://scripts/timber116.res")
	streams["upgrade_diamond_complete"] = preload("res://assets/audio/d0046/upgrade-diamond-complete-3B.wav")
	streams["upgrade_spend"] = preload("res://assets/audio/d0045/upgrade-spend-2A.wav")
	streams["reward_confirm"] = reward_confirmation(streams["reward"])
	streams["bag_open"] = preload("res://assets/ui/d0024/07-sfx-parchment-swipe.wav")
	streams["bag_close"] = streams["bag_open"]
	streams["construction_open"] = preload("res://assets/audio/d0004-approved/popup-open.wav")
	streams["construction_close"] = preload("res://assets/ui/d0020/building-placement-impact-v2.wav")
	streams["popup_close"] = preload("res://assets/audio/d0001-approved/popup-close.mp3")
	streams["field_bind"] = preload("res://scripts/atlas212/bind.res")
	streams["field_clash_b"] = preload("res://scripts/atlas212/clash_b.res")
	streams["field_rally_b"] = preload("res://scripts/atlas212/rally_b.res")
	streams["field_rally"] = preload("res://scripts/atlas212/rally.res")
	streams["field_troops"] = preload("res://scripts/atlas212/troops.res")
	streams["field_boots"] = preload("res://scripts/atlas212/boots.res")
	streams["field_call"] = preload("res://scripts/atlas212/call.res")
	streams["field_clash"] = preload("res://scripts/atlas212/clash.res")
	streams["field_break"] = preload("res://scripts/atlas212/break.res")
	streams["field_draft"] = preload("res://scripts/atlas212/draft.res")
	streams["field_oath"] = preload("res://scripts/atlas212/oath.res")
	streams["atlas_drift"] = preload("res://scripts/atlas212/drift.res")
	streams["atlas_ridge"] = preload("res://scripts/atlas212/ridge.res")
	streams["atlas_hearth"] = preload("res://scripts/atlas212/hearth.res")
	streams["map_open"] = preload("res://assets/audio/d0001-approved/map-open.mp3")
	streams["map_close"] = preload("res://assets/audio/d0001-approved/map-close.mp3")
	streams["wind"] = preload("res://assets/audio/village-sfx-v02/village-wind-b02.wav")
	streams["hunt_impact"] = streams["stone_0"]
	labor_voice=AudioStreamPlayer.new();labor_voice.bus=&"SFX";add_child(labor_voice)
	recorded_work=AudioStreamPlayer.new();recorded_work.name="RecordedActionVoice";recorded_work.bus=&"SFX";add_child(recorded_work)
	for i in 6:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"SFX"
		add_child(voice); voices.append(voice)
	for key in ["action_click", "air", "bag_close", "bag_open", "break", "build", "building_select", "call0", "call2", "complete", "construction_close", "construction_open", "deploy", "fire", "folio_close", "folio_open", "folio_shift", "gear_bau", "gear_gahui", "gear_han", "gear_saebom", "gear_uram", "guide_dismiss", "guide_open", "hero_rise", "hero_shift", "home", "journey", "leaf_back", "leaf_next", "leaves", "map_close", "map_open", "pick_off", "pick_on", "popup_close", "popup_open", "quest_arrive", "quest_click", "reward_grain", "reward_stone", "reward_wood", "stone", "study_in", "ui", "unlock_once", "upgrade_fanfare", "wood"]:
		var prefix: String = "town_" if key in TOWN_UI or key in TOWN_VARIANTS or key in ["air","fire","leaves","home","call0","call2"] else ""
		for i in (3 if key in TOWN_VARIANTS else 1):
			var file: String = key + (str(i) if key in TOWN_VARIANTS else "")
			streams[prefix+file] = load(TOWN_DIR+file+".wav")
	for key in ["air","home","fire","leaves","call0","call2"]:
		var bus := &"Environment"
		if key != "air":
			bus = StringName("Town_"+key)
			town_pans[key] = AudioServer.get_bus_effect(AudioServer.get_bus_index(bus),0)
		if key in ["call0","call2"]:
			var call_player := AudioStreamPlayer.new()
			call_player.stream = streams["town_"+key]
			call_player.bus = bus
			call_player.pitch_scale = .925 if key=="call2" else 1.
			add_child(call_player)
			town_players[key]=call_player
			town_pans[key].pan = .41 if key=="call2" else -.32
		else:
			town_players[key]=ambience("town_"+key,-60,bus)
	for key: String in RESOURCE_RECEIPT_DB:
		var receipt := AudioStreamPlayer.new()
		receipt.bus = &"SFX"
		receipt.stream = streams[key]
		receipt.volume_db = RESOURCE_RECEIPT_DB[key]
		receipt.max_polyphony = 3
		add_child(receipt)
		resource_receipt_voices[key] = receipt
	river = ambience("river",-30,&"Environment")
	hearth = ambience("hearth",-60,&"Environment")
	wind = ambience("wind",-35,&"Environment")
	site_fire = AudioStreamPlayer.new()
	site_fire.stream = town_players.fire.stream
	site_fire.bus = &"Environment"
	site_fire.volume_db = -60
	add_child(site_fire)
	bgm = ambience("a303_bgm",-60,&"BGM")
	for key: String in SCENE_MUSIC:
		var stream: AudioStreamOggVorbis = SCENE_MUSIC[key].duplicate()
		stream.loop = true
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = &"BGM"
		add_child(player)
		scene_music_players[key] = player

func reward_confirmation(source: AudioStreamWAV) -> AudioStreamWAV:
	# The legacy cue has a separate absorption sound after the confirmation.
	var clip: AudioStreamWAV = source.duplicate()
	var channels := 2 if source.stereo else 1
	var sample_count := roundi(source.mix_rate*.50)*channels
	var fade_samples := roundi(source.mix_rate*.025)*channels
	var pcm := source.data.slice(0,sample_count*2)
	for i in range(sample_count-fade_samples,sample_count):
		var value := pcm.decode_s16(i*2)
		pcm.encode_s16(i*2,roundi(value*float(sample_count-1-i)/fade_samples))
	clip.data = pcm
	return clip

func ambience(key: String, volume: float, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	var stream: AudioStreamWAV = streams[key].duplicate()
	var loop_frames := roundi(stream.get_length()*stream.mix_rate)
	# Godot 4.5's WAV mixer may read loop_end inclusively, even though it wraps
	# at this offset. A head-frame guard makes that read safe and periodic;
	# the original master and the N-frame loop interval remain unchanged.
	# https://github.com/godotengine/godot/issues/119778
	if stream.format in [AudioStreamWAV.FORMAT_8_BITS,AudioStreamWAV.FORMAT_16_BITS]:
		var frame_bytes := (2 if stream.stereo else 1)*(2 if stream.format==AudioStreamWAV.FORMAT_16_BITS else 1)
		var guarded := stream.data
		guarded.append_array(guarded.slice(0,frame_bytes))
		stream.data = guarded
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = loop_frames
	player.stream = stream; player.volume_db = volume; player.bus = bus
	add_child(player)
	return player

func configure(sound: bool, foreground: bool, playing: bool, popup: bool, region: bool = false, title: bool = false, hunt_music: String = "", world_map: bool = false) -> void:
	if not region:region_exit=-1.0
	var was_nature := in_region or in_world
	if (in_world and not playing) or (in_region and not region): stop_effects()
	var was_audible := enabled and active
	if not sound or not foreground: stop_summon()
	enabled = sound; active = foreground; in_world = playing; ducked = popup; in_region = region
	var previous_scene := scene_music
	scene_music = "title" if title else ("world_map" if world_map else "village") if playing else hunt_music
	if scene_music != previous_scene:
		hunt_result_fade_left = 0.0
		if scene_music == HUNT_RESULT_SCENE:
			var battle_player := scene_music_players["hunt_battle"]
			if battle_player.playing and not battle_player.stream_paused:
				hunt_result_start_gain = db_to_linear(battle_player.volume_db)
				hunt_result_fade_left = HUNT_RESULT_FADE_SECONDS
	if hunt_music != "hunt_battle":
		hunt_vs_visual_active = false
		hunt_vs_tail = 0.0
		hunt_vs_gain_progress = 1.0
	sync_scene_music()
	if popup or not playing or world_map:stop_work()
	if not was_nature and (in_region or in_world): bird_wait = nature_random.randf_range(9,14)
	if enabled and active and not was_audible: last_interface_ms = -1000
	if not enabled or not active:
		stop_effects()
		if bgm and bgm.playing:
			bgm.stream_paused = true
			bgm.volume_db = -60
		if bgm and not in_region: bgm.stop()
	elif bgm:
		if in_region:
			if bgm.stream_paused: bgm.stream_paused = false
			elif not bgm.playing:
				bgm.volume_db = -60
				bgm.play()
		elif bgm.stream_paused: bgm.stop()
	if not enabled or not active or not (scene_music=="world_map" or in_region or town_audible()):
		if river: river.stop(); wind.stop()
	elif river and not river.playing:
		river.volume_db = -55; wind.volume_db = -55
		river.play()
	if in_region and enabled and active:
		if not wind.playing:
			wind.volume_db=-60
			wind.play()
		if not site_fire.playing:
			site_fire.volume_db=-60
			site_fire.play()
	else:
		wind.stop()
		site_fire.stop()
	if not town_audible():
		for layer in town_players.values(): layer.stop()
		reply_left = 0.
	trace_status("configure")

func trace_status(reason: String) -> void:
	if "--test-ui" not in OS.get_cmdline_user_args(): return
	var village := scene_music_players["village"]
	print("PLAY_AUDIO_STATE "+JSON.stringify({"reason":reason,"enabled":enabled,"active":active,"world":in_world,"playing":village.playing,"paused":village.stream_paused,"position":village.get_playback_position(),"db":village.volume_db}))
	print("A303_AUDIO_STATE "+JSON.stringify({"reason":reason,"enabled":enabled,"active":active,"region":in_region,"bgm":bgm.playing,"paused":bgm.stream_paused,"position":bgm.get_playback_position(),"music_db":bgm.volume_db,"water":river.playing,"wind":wind.playing,"events":events,"ticks_ms":Time.get_ticks_msec()}))

# Driven by page, ink and reveal markers. Invalidate delayed callbacks on skip.
var summon_serial := 0
var summon_step := 0
var summon_voice: AudioStreamPlayer

func stop_summon() -> void:
	summon_serial += 1
	summon_step = 0
	if is_instance_valid(summon_voice): summon_voice.stop()

func start_summon() -> int:
	stop_summon()
	summon_step = 1
	return summon_serial

func summon_marker(serial: int, marker: String) -> void:
	if serial != summon_serial: return
	if summon_step == 1 and marker == "page": summon_step = 2
	elif summon_step == 2 and marker == "ink": summon_step = 3
	elif summon_step == 3 and marker in ["normal", "rare", "elite"]: summon_step = 0
	else: return
	if not enabled or not active: return
	if not is_instance_valid(summon_voice):
		summon_voice = AudioStreamPlayer.new()
		summon_voice.bus = &"SFX"
		add_child(summon_voice)
	summon_voice.stream = streams["leaf_next"] if marker == "page" else load("res://assets/audio/field540/" + marker + ".wav")
	summon_voice.volume_db = -12.
	summon_voice.play()
	remember_cue("summon_" + marker)

func stop_effects() -> void:
	stop_summon()
	if labor_voice:labor_voice.stop()
	if recorded_work:recorded_work.stop()
	for voice in voices: voice.stop()
	for receipt in resource_receipt_voices.values(): receipt.stop()

func stop_build()->void:
	if recorded_work.stream and recorded_work.stream.resource_path.begins_with(TOWN_DIR+"build"):
		recorded_work.stop()

func stop_work() -> void:
	if recorded_work:recorded_work.stop()

func interface_time_ms() -> int:
	return Time.get_ticks_msec()

func story_cue(id: String) -> void:
	if not enabled or not active:return
	var key:="story_"+id
	if not streams.has(key):
		var file:=("res://story_finish/" if id=="settled" else "res://village_story/")+key+".wav"
		streams[key]=load(file)
	if streams.get(key)!=null:cue(key)

func cue(key: String) -> void:
	if not enabled or not active: return
	if key in ["resident_wood","resident_stone"]:
		if not town_audible() or ducked or next_labor>0. or labor_voice.playing or recorded_work.playing:return
		if last_labor==key and repeat_labor>0.:return
		var material:=key.trim_prefix("resident_")
		var n:=rotate_index(key,3)
		labor_voice.stream=streams["town_"+material+str(n)]
		labor_voice.volume_db=-18.5+clampf((town_zoom-1.3)*7.,-6.,2.)
		labor_voice.play()
		last_labor=key
		next_labor=1.08+.12*n
		repeat_labor=3.42+.26*n
		return
	if resource_receipt_voices.has(key):
		resource_receipt_voices[key].play()
		remember_cue(key)
		return
	if key in ["wood","stone","build","demolish"]:
		if not town_audible() or ducked:return
		recorded_work.stop()
		recorded_work.stream = town_clip("break" if key=="demolish" else key)
		recorded_work.volume_db = -2.0 if key in ["wood","stone"] else -10.0
		recorded_work.pitch_scale = 1.0
		recorded_work.play()
		remember_cue("recorded_"+key)
		return
	if key=="construction_close" and scene_music=="world_map":return
	var local_ui := key in TOWN_UI and (in_world or key in ["bag_open","bag_close"])
	var short_tap := key in ["ui","select","building_select"] or (in_world and key in ["quest_click","action_click"])
	if short_tap:
		var now := interface_time_ms()
		if now-last_interface_ms < INTERFACE_GAP_MS: return
		last_interface_ms = now
		# UI and region cues share one audible slot, even after the rate gate.
		# Replace their previous tail instead of stacking up to four 250ms cues.
		for previous in voices:
			if previous.get_meta("short_tap",false):previous.stop()
	if key in ACTION_CUES:
		for previous in voices:
			if previous.has_meta("action_cue") and previous.get_meta("action_cue"):
				previous.stop()
	if not local_ui and not streams.has(key):return
	var group := key if key=="atlas_drift" else "page" if key in PAGE_AUDIO else ("party" if key in PARTY_AUDIO else "")
	if not group.is_empty():
		for old in voices:
			if old.get_meta("group","")==group: old.stop()
	var voice: AudioStreamPlayer = null
	for candidate in voices:
		if not candidate.playing: voice = candidate; break
	if voice == null: return # Bounded pool; never stack unbounded effects.
	voice.stream = town_clip(key) if local_ui else streams[key]
	voice.bus = &"Environment" if key == "bird" else &"SFX"
	voice.set_meta("short_tap",short_tap)
	voice.set_meta("group",group)
	voice.set_meta("action_cue",key in ACTION_CUES)
	voice.volume_db = -20.0 if key == "bird" else float(TOWN_GAIN.get(key,-12.0))
	if key in ["join128","roof128","nail132","pin132"]:voice.volume_db=-12.
	elif key=="drop132":voice.volume_db=-14.
	elif key=="timber116":voice.volume_db=-14.
	elif key in ["settle116","raise116","chief129"]:voice.volume_db=-9.
	if key.begins_with("story_"):voice.volume_db-=4.0
	if not local_ui and key in ["bag_close","construction_close"]: voice.volume_db -= 5.0
	voice.pitch_scale = nature_random.randf_range(.96,1.02) if key == "bird" else 1.0
	if in_region and key=="select":
		var site:Vector4=SITE_MIX.get(region_site,SITE_MIX.amsa)
		voice.pitch_scale=site.w
		voice.volume_db-=1.5
	if key in ["field_clash","field_boots","field_troops"]:voice.pitch_scale=[1.,.94,1.05,.98][rotate_index(key,4)]
	if key=="field_clash_b":voice.pitch_scale=[.97,1.026,.935,1.01][rotate_index(key,4)]
	if key=="field_break":voice.pitch_scale=[.946,1.019,.985][rotate_index(key,3)]
	if key in ["leaf_next","leaf_back","hero_shift"]:
		voice.pitch_scale=[1.0,1.065,.967,1.024][rotate_index(key,4)]
	voice.play()
	remember_cue(key)
	if key in ["ui","select","bird"]: trace_status(key)

func remember_cue(key: String) -> void:
	events.append(key)
	if events.size()>96: events.pop_front()

func sync_scene_music() -> void:
	for key: String in scene_music_players:
		var player := scene_music_players[key]
		if not enabled or not active:
			if key != scene_music:
				player.stop()
			elif player.playing:
				player.stream_paused = true
			player.volume_db = -60.0
		elif key == scene_music:
			if key=="hunt_battle" and mountain_battle and hunt_vs_visual_active:continue
			if player.stream_paused:
				player.stream_paused = false
			elif not player.playing:
				player.volume_db = -60.0
				player.play()
		elif player.stream_paused:
			player.stop()

var common_battle_music: AudioStreamOggVorbis
var mountain_battle := false

func begin_hunt_vs(chapter := 1) -> void:
	var player := scene_music_players["hunt_battle"]
	if common_battle_music == null: common_battle_music = player.stream
	mountain_battle = chapter == 4
	if mountain_battle:
		player.stop()
		var track: AudioStreamOggVorbis = load("res://assets/audio/field540/ch04_battle_under_rock.ogg").duplicate()
		track.loop = true
		track.loop_offset = 4.0
		player.stream = track
	elif player.stream != common_battle_music:
		player.stream = common_battle_music
	hunt_vs_visual_active = true
	hunt_vs_tail = 0.0
	hunt_vs_gain_progress = 0.0
	for key in ["hunt_preparation", "hunt_battle"]:
		scene_music_players[key].volume_db = HUNT_VS_BGM_DB


func present_hunt_vs_music(remaining_seconds: float) -> void:
	if hunt_vs_visual_active:
		hunt_vs_gain_progress = 1.0 - clampf(remaining_seconds / HUNT_VS_RAMP_LEAD_SECONDS, 0.0, 1.0)


func hold_hunt_vs_cue(cue_tail: float) -> void:
	hunt_vs_tail = maxf(hunt_vs_tail, cue_tail)


func release_hunt_vs() -> void:
	hunt_vs_visual_active = false
	if mountain_battle and scene_music=="hunt_battle":sync_scene_music()


func stop_hunt_result_bgm() -> void:
	if scene_music == HUNT_RESULT_SCENE:
		hunt_result_fade_left = 0.0
		scene_music_players["hunt_battle"].stop()


func fade_scene_music(delta: float) -> void:
	if hunt_vs_tail > 0.0:
		hunt_vs_tail = maxf(0.0, hunt_vs_tail - delta)
	elif not hunt_vs_visual_active and hunt_vs_gain_progress < 1.0:
		hunt_vs_gain_progress = minf(hunt_vs_gain_progress + delta / HUNT_VS_SKIP_FADE_SECONDS, 1.0)
	for key: String in scene_music_players:
		var player := scene_music_players[key]
		if not player.playing or player.stream_paused:continue
		if key == "hunt_battle" and scene_music == HUNT_RESULT_SCENE:
			hunt_result_fade_left = maxf(0.0, hunt_result_fade_left - delta)
			if hunt_result_fade_left == 0.0:
				stop_hunt_result_bgm()
			else:
				player.volume_db = linear_to_db(hunt_result_start_gain * hunt_result_fade_left / HUNT_RESULT_FADE_SECONDS)
			continue
		var selected := key == scene_music
		var target := float(SCENE_MUSIC_DB[key]) - (6.0 if ducked else 0.0) if selected else -60.0
		if selected and key=="village":
			target = -16.0 if ducked else -12.0
			if player.volume_db < -16.1:
				player.volume_db=linear_to_db(lerpf(db_to_linear(player.volume_db),db_to_linear(target),1.-exp(-delta*4.5)))
			else:
				player.volume_db=move_toward(player.volume_db,target,delta*(20.0 if ducked else 8.0))
		elif key in ["village","hunt_preparation"] and scene_music in ["village","hunt_preparation"]:
			player.volume_db=linear_to_db(lerpf(db_to_linear(player.volume_db),db_to_linear(target),1.-exp(-delta*4.5)))
			if not selected and player.volume_db < -59.: player.stop()
		elif selected and key == "hunt_battle" and (hunt_vs_visual_active or hunt_vs_gain_progress < 1.0):
			var progress := smoothstep(0.0, 1.0, hunt_vs_gain_progress)
			player.volume_db = linear_to_db(lerpf(db_to_linear(HUNT_VS_BGM_DB), db_to_linear(target), progress))
		else:
			player.volume_db = move_toward(player.volume_db, target, delta * 100.0)
		if not selected and player.volume_db <= -60.0:player.stop()

func _process(delta: float) -> void:
	if not enabled or not active: return
	next_labor=maxf(0.,next_labor-delta)
	repeat_labor=maxf(0.,repeat_labor-delta)
	if labor_voice.playing and (not town_audible() or ducked):labor_voice.stop()
	fade_scene_music(delta)
	if region_exit>=0.0:region_exit=minf(.60,region_exit+delta)
	var crossing:=smoothstep(.04,.60,region_exit)
	if in_region and region_exit>=0.0:
		# Let a call in progress settle into the transition before the scene changes.
		for voice in voices:
			if voice.playing and voice.stream==streams.get("bird"):
				voice.volume_db=-20.0-40.0*smoothstep(.01,.53,region_exit)
	if bgm and bgm.playing and not bgm.stream_paused:
		var target := REGION_MUSIC_DB-6.0*crossing+(-3.0 if ducked else 0.0) if in_region else -60.0
		bgm.volume_db = move_toward(bgm.volume_db,target,delta*(75 if scene_music=="village" and not in_region else 100))
		if not in_region and bgm.volume_db <= -59.9: bgm.stop()
	if river and river.playing:
		var duck := (-8.0 if ducked else 0.0)-30.0*crossing
		var mix_site:Vector4=SITE_MIX.get(region_site,SITE_MIX.amsa)
		if in_region:
			wind.volume_db=move_toward(wind.volume_db,mix_site.y+duck,delta*65)
			site_fire.volume_db=move_toward(site_fire.volume_db,mix_site.z+duck,delta*75)
		var water_level := mix_site.x if in_region else lerpf(-36.0206,-26.0206,river_proximity)
		if town_audible(): water_level = lerpf(-60., -26., smoothstep(.12,.88,river_proximity))
		river.volume_db = move_toward(river.volume_db,water_level+duck,delta*(54 if in_region else 22))

	if town_audible(): mix_town(delta)
	elif in_region and not ducked and region_exit<0.0:
		bird_wait-=delta
		if bird_wait<=0:
			cue("bird")
			bird_wait=nature_random.randf_range(22,36)

func rotate_index(key:String,count:int)->int:
	var i:=int(rotation.get(key,0))
	rotation[key]=(i+1)%count
	return i

func town_clip(key:String)->AudioStream:
	return streams["town_"+key+(str(rotate_index(key,3)) if key in TOWN_VARIANTS else "")]

func town_audible()->bool:
	return in_world and scene_music=="village" and active and enabled

func position_town(cam:Camera2D, points:Dictionary)->void:
	var center:=cam.get_screen_center_position()
	town_zoom=cam.zoom.x
	town_sources.clear()
	for key in points:
		var best:=INF
		for pos:Vector2 in points[key]:
			var offset:Vector2=(pos-center)*cam.zoom
			if offset.length_squared()<best:
				best=offset.length_squared()
				town_sources[key]=offset

func mix_town(delta:float)->void:
	var drop:float=-5. if ducked else 0.
	var weight:=1.-exp(-delta*7.)
	for key in ["air","home","fire","leaves"]:
		var player:=town_players[key]
		if key=="air" or not town_sources.has(key) or town_sources[key].length()>560.:
			player.stop()
			continue
		if not player.playing:
			player.volume_db=-60.
			player.play()
		var offset:Vector2=town_sources[key]
		var target:float=float(SPATIAL_DB[key])-35.*smoothstep(48.,545.,offset.length())+clampf((town_zoom-1.45)*6.,-4.,2.)
		if key=="home":target-=7.
		town_pans[key].pan=lerpf(town_pans[key].pan,clampf(offset.x/650.,-.56,.56),weight)
		player.volume_db=lerpf(player.volume_db,target+drop,weight)
	town_players.call0.volume_db=-19.5+drop
	town_players.call2.volume_db=-25.8+drop
	if reply_left>0.:
		reply_left-=delta
		if reply_left<=0.:town_players.call2.play()
	bird_wait-=delta
	if bird_wait<=0. and not ducked:
		town_players.call0.play()
		reply_left=2.44
		bird_wait=nature_random.randf_range(22,36)
