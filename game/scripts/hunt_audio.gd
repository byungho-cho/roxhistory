extends Node

const SoundTimeline := preload("res://scripts/action_sound_timeline.gd")
var basic_cycle:=0
var calm:=false
var assist_mix:=false
var mix_clock:=0.
var last_foley:=-10.
const BASIC_PITCH:=[1.,.986,1.012,.995,1.007]
var han_skill_sound:=SoundTimeline.new()
var blade_finish:=SoundTimeline.new()
var finish_playing:=false
var solo_sound:=SoundTimeline.new()
var solo_active:=false
var bom_skill_sound:=SoundTimeline.new()

const ROOT := "res://assets/audio/hunt-d0003/"
const APPROVED := {
	"S07":"popup-open", "S08":"popup-close",
	"S11":"vs-collision", "S12":"battle-start", "S16":"normal-hit", "S18":"heavy-hit",
	"S20":"cooperative-attack", "S22":"deer-hurt", "S23":"orb-full", "S24":"skill-ready",
	"S27":"hunt-failure",
}
const APPROVED_ROOT := "res://assets/audio/d0004-approved/"
const LEVELS := {
	"S02":-18.0,"S03":-20.0,"S04":-16.0,"S05":-18.0,"S06":-18.0,
	"S07":-18.0,"S08":-18.0,"S09":-15.0,"S10":-17.0,"S11":-11.0,"S12":-12.0,
	"S15":-15.0,"S16":-12.0,"S18":-9.0,
	"S20":-10.0,"S21":-15.0,"S22":-18.0,"S23":-16.0,"S24":-16.0,
	"S25":-20.0,"S27":-12.0,
}

const COMBAT_CUES := ["monster_death","S12","S15","S16","S18","S20","S21","S22","S23","S24","S25","S27"]
const HUNT_GAIN := 1.30
const VS_COLLISION := preload("res://assets/ui/d0026/vs-collision.wav")
const DUEL_SOUND_ROOT := "res://assets/audio/hunt-duel-lab/"
const DUEL_CONTACT_CUES := ["han_basic","han_skill","han_chain","uram_basic","uram_skill","uram_chain","bom_basic","bom_skill","bom_chain","deer_basic","deer_skill","deer_hit","boar_basic","boar_skill","boar_hit","ally_hit","enemy_death"]
const HUNT_PRESENTATION_CUES := ["S09","S10","S11","boar_warning","uram_strike","uram_parry","uram_hurt"]

const CAMPAIGN_SOUND_ROOT := "res://assets/audio/campaign-combat-388/"
const CAMPAIGN_CUES := ["han_basic","han_skill","han_chain","han_hit","han_heavy_hit","han_death","bom_basic","bom_skill","bom_chain","uram_basic","uram_skill","uram_counter","uram_parry"]

const WildlifeAudio := preload("res://scripts/hunt_wildlife_audio.gd")
const HAN_ATTACK_STREAMS := {
	"res070_han_first": preload("res://scripts/han196/first.wav"),
	"res070_han_second": preload("res://scripts/han196/second.wav"),
	"res070_han_basic": preload("res://scripts/han196/solo.wav"),
	"res070_han_skill": preload("res://scripts/han196/draw.wav"),
	"res070_han_chain": preload("res://assets/audio/han-res070/03-Han-Ultimate-Spear-Rain.wav"),
}

var wildlife := WildlifeAudio.new()
var han_attack := AudioStreamPlayer.new()
var streams := {}
var pool: Array[AudioStreamPlayer] = []
var priorities: Array[int] = []
var recent := {}
var enabled := false
var paused := false

func _ready() -> void:
	add_child(wildlife)
	add_child(blade_finish)
	add_child(solo_sound)
	solo_sound.configure(preload("res://scripts/han137/HanSolo285.wav"),[0.],-7.)
	add_child(han_attack)
	blade_finish.configure(preload("res://scripts/han196/finish.wav"),[0.,.80,1.30,1.80,2.49,3.05,4.04],-7.)
	han_attack.bus = &"Combat"
	han_attack.volume_db = -9.0
	for id in ["S02", "S03", "S04", "S05", "S06"]:
		streams[id] = preload("res://assets/audio/d0001-approved/quest-click.wav")
	streams["S07"] = preload("res://assets/audio/d0001-approved/popup-open.mp3")
	streams["S08"] = preload("res://assets/audio/d0001-approved/popup-close.mp3")
	streams["S09"] = preload("res://assets/audio/d0006-approved/actor-entry-70.mp3")
	streams["S10"] = preload("res://assets/audio/d0006-approved/vs-entry.mp3")
	streams["S11"] = VS_COLLISION
	streams["S15"] = preload("res://assets/audio/d0006-approved/spear-flight.mp3")
	streams["S18"] = preload("res://assets/audio/d0006-approved/heavy-hit.mp3")
	streams["monster_death"] = preload("res://assets/audio/d0006-approved/monster-death.mp3")
	# Resolve replacements first so retired prototype WAVs are never loaded.
	for id in LEVELS:
		if not streams.has(id):
			var path := APPROVED_ROOT+str(APPROVED[id]) if APPROVED.has(id) else ROOT+str(id)
			streams[id] = load(path+".wav")
	for id: String in DUEL_CONTACT_CUES:
		streams[id] = load(DUEL_SOUND_ROOT+id+".wav")
	for cue_name: String in CAMPAIGN_CUES:
		var cue_path := CAMPAIGN_SOUND_ROOT + cue_name + ".wav"
		if ResourceLoader.exists(cue_path): streams["campaign_" + cue_name] = load(cue_path)
	streams["campaign_bom_skill"] = preload("res://scripts/saebom_approved/spin-four.wav") if preload("res://scripts/hunt_model_selection.gd").legacy else preload("res://scripts/combat_retouch_00125/saebom-general.wav")
	streams["campaign_uram_right"] = preload("res://scripts/retouch170/right.wav")
	streams["campaign_uram_left"] = preload("res://scripts/retouch170/left.wav")
	streams["campaign_uram_rise_right"] = preload("res://scripts/retouch170/rise_right.wav")
	streams["campaign_uram_rise_left"] = preload("res://scripts/retouch170/rise_left.wav")
	streams["campaign_uram_heavy"] = preload("res://scripts/retouch170/heavy.wav")
	streams["campaign_uram_skill"] = preload("res://scripts/retouch170/skill.wav")
	streams["campaign_uram_swing"] = preload("res://scripts/retouch170/swing.wav")
	streams["campaign_uram_up"] = preload("res://scripts/retouch170/up.wav")
	streams["campaign_uram_weight"] = preload("res://scripts/retouch170/weight.wav")
	streams["campaign_uram_breath"] = preload("res://scripts/retouch170/breath.wav")
	streams["campaign_bom_arc"] = preload("res://scripts/retouch170/arc.wav")
	streams["campaign_bom_solo"] = preload("res://scripts/retouch170/solo.wav")
	streams["campaign_bom_rise"] = preload("res://scripts/retouch170/rise.wav")
	streams["campaign_bom_touch0"] = preload("res://scripts/retouch170/touch0.wav")
	streams["campaign_bom_touch1"] = preload("res://scripts/retouch170/touch1.wav")
	streams["campaign_bom_touch2"] = preload("res://scripts/retouch170/touch2.wav")
	streams["campaign_bom_touch3"] = preload("res://scripts/retouch170/touch3.wav")
	streams["campaign_uram_alert"] = preload("res://assets/uram501/alert.wav")
	streams["campaign_uram_ground"] = preload("res://assets/audio/uram-2sp-weight/uram-ground-thump.wav")
	add_child(han_skill_sound);han_skill_sound.configure(HAN_ATTACK_STREAMS["res070_han_skill"],[0.,.86,1.70,1.80,1.90,2.0])
	for i in range(2,6): han_skill_sound.events[i]=1.70+float(i-2)*.10/.70
	add_child(bom_skill_sound);bom_skill_sound.configure(streams["campaign_bom_skill"],[0.,7./48.,16./48.,25./48.,34./48.,43./48.,56./48.,58./48.,60./48.,62./48.,64./48.] if preload("res://scripts/hunt_model_selection.gd").legacy else [0.,.40,.78,.90,1.25,1.35,1.60,1.70,1.8333333333,2.6],-9.)
	if not preload("res://scripts/hunt_model_selection.gd").legacy:
		var frames:=[0,8,18,26,37,42,47,51,52]
		var clips:=[preload("res://scripts/retouch170/warp0.wav"),preload("res://scripts/retouch170/warp1.wav"),preload("res://scripts/retouch170/warp2.wav"),preload("res://scripts/retouch170/warp3.wav"),preload("res://scripts/retouch170/warp4.wav"),preload("res://scripts/retouch170/warp5.wav"),preload("res://scripts/retouch170/warp6.wav"),preload("res://scripts/retouch170/warp7.wav"),preload("res://scripts/retouch170/warp8.wav")]
		bom_skill_sound.events.clear()
		for j in frames.size():
			bom_skill_sound.events.append(frames[j]/30.)
			bom_skill_sound.players[j].stream=clips[j]

	for index in 6:
		var player := AudioStreamPlayer.new()
		add_child(player)
		pool.append(player)
		priorities.append(0)


func _exit_tree() -> void:
	han_skill_sound.cancel();bom_skill_sound.cancel();blade_finish.cancel();solo_sound.cancel();solo_active=false
	han_attack.stop()
	for player in pool:
		player.stop()
		player.stream = null
	streams.clear()


func update(audible: bool, held: bool) -> void:
	enabled = audible
	wildlife.update(audible, held)
	if not enabled: han_attack.stop()
	han_attack.stream_paused = held
	if paused != held or not enabled:
		for player in pool:
			if not enabled or player.stream != streams["S07"]:player.stop()
	paused = held
	for track in [han_skill_sound,bom_skill_sound,blade_finish,solo_sound]:
		track.pause(held)
		if not audible:
			for voice in track.players:voice.stop()


const FIST_GAIN := {"campaign_uram_right":.42,"campaign_uram_left":.52,"campaign_uram_heavy":.67,"campaign_uram_rise_left":.35,"campaign_uram_rise_right":.61}
func cue(id: String, priority := 1) -> void:
	if id=="campaign_bom_cancel":
		stop_cue("campaign_bom_skill")
		bom_skill_sound.cancel()
		return
	if id=="han_solo285":
		han_attack.stop()
		han_skill_sound.cancel()
		blade_finish.cancel()
		finish_playing=false
		solo_active=true
		solo_sound.begin()
		solo_sound.sample(0.,enabled and not paused)
		return
	if id=="han_finish196":
		solo_sound.cancel()
		solo_active=false
		han_attack.stop()
		han_skill_sound.cancel()
		finish_playing=true
		blade_finish.begin()
		blade_finish.sample(0.,enabled and not paused)
		return
	if id == "res070_han_cancel":
		blade_finish.cancel();solo_sound.cancel();solo_active=false
		finish_playing=false
		han_skill_sound.cancel()
		han_attack.stop()
		return
	if id in ["res070_han_skill","campaign_bom_skill"]:
		var timeline:=han_skill_sound if id=="res070_han_skill" else bom_skill_sound
		if id=="res070_han_skill":han_attack.stop()
		timeline.begin();timeline.sample(0.,enabled and not paused)
		return
	if not enabled or paused:return
	if HAN_ATTACK_STREAMS.has(id):
		han_attack.stop()
		han_attack.stream = HAN_ATTACK_STREAMS[id]
		var basic:=id in ["res070_han_first","res070_han_second"]
		han_attack.pitch_scale=BASIC_PITCH[basic_cycle] if basic else 1.
		if id=="res070_han_second":basic_cycle=(basic_cycle+1)%BASIC_PITCH.size()
		han_attack.volume_db = 0.0 if id == "res070_han_skill" else -9.0
		if calm and basic:han_attack.volume_db-=(4.5 if assist_mix else 2.4)
		han_attack.play()
		return
	if not streams.has(id):
		if not id.begins_with("campaign_"):return
		id = id.trim_prefix("campaign_")
		if not streams.has(id):return
	# Only the secondary impact layer is shared. Never thin warning or skill cues.
	if assist_mix and id in ["deer_hit","boar_hit","campaign_han_hit","ally_hit"]:
		if mix_clock>=last_foley and mix_clock-last_foley<.24:return
		last_foley=mix_clock
	var now := Time.get_ticks_msec()
	var gap := 420 if id == "S22" else 0 if id.begins_with("campaign_") or id in DUEL_CONTACT_CUES or id in ["S15","S16","S18"] else 90
	var cue_key: String = APPROVED.get(id,id)
	if id != "enemy_death" and now-int(recent.get(cue_key,-1000))<gap:return
	if APPROVED.has(id) or id in ["S02", "S03", "S04", "S05", "S06"]:
		for voice in pool:
			if voice.playing and voice.stream == streams[id]:
				if id == "S22":return
				voice.stop()
	var slot := -1
	for index in pool.size():
		if not pool[index].playing:
			slot = index
			break
		if priorities[index]<priority and (slot<0 or priorities[index]<priorities[slot]):
			slot = index
	if slot<0:return
	recent[cue_key] = now
	priorities[slot] = priority
	var player := pool[slot]
	player.stop()
	player.bus = &"Combat" if id in COMBAT_CUES or id in DUEL_CONTACT_CUES or id.begins_with("campaign_") else &"SFX"
	player.stream = streams[id]
	player.volume_db = -7.0 if id=="campaign_uram_ground" else -9.0 if id in DUEL_CONTACT_CUES or id.begins_with("campaign_") else linear_to_db(.125) if id == "S09" else float(LEVELS.get(id, -12.0))
	if FIST_GAIN.has(id):player.volume_db=linear_to_db(FIST_GAIN[id])
	elif id in COMBAT_CUES or id in HUNT_PRESENTATION_CUES:
		player.volume_db += linear_to_db(HUNT_GAIN)
	if calm and (id.ends_with("_basic") or id in FIST_GAIN or id in ["campaign_bom_arc","campaign_bom_solo","campaign_bom_rise","S16","S22","ally_hit"]):
		player.volume_db-=2.
	if assist_mix:
		if id in ["deer_hit","boar_hit","ally_hit","campaign_han_hit"]:player.volume_db-=6.
		elif id.begins_with("campaign_bom_touch") or id in FIST_GAIN or id in ["campaign_uram_swing","campaign_uram_up","campaign_uram_weight","campaign_uram_breath","campaign_bom_arc","campaign_bom_solo","campaign_bom_rise"]:player.volume_db-=3.5
	player.play()

func sample_action(hero:String,move:String,age:float)->void:
	if solo_active and hero in ["han","hangyeol"] and move!="chain":solo_sound.cancel();solo_active=false
	if finish_playing and hero in ["hangyeol","han"]:
		if move=="chain":blade_finish.sample(age,enabled and not paused)
		else:
			blade_finish.cancel();solo_sound.cancel();solo_active=false
			finish_playing=false
	if move!="skill":return
	if hero in ["han","hangyeol"]:han_skill_sound.sample(age,enabled and not paused)
	elif hero=="saebom":bom_skill_sound.sample(age,enabled and not paused)

func stop_cue(id: String) -> void:
	recent.erase(APPROVED.get(id,id))
	for player in pool:
		if player.stream == streams.get(id):
			player.stop()
