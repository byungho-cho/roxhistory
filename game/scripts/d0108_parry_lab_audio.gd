extends "res://scripts/hunt_audio.gd"
## Successful parry audio is scoped to the disposable 1-5 lab only.
const CONTACT=preload("res://assets/audio/uram-parry-lab/v1/Uram-Parry-Contact-Chang-v1.wav")
const COUNTER=preload("res://assets/audio/uram-parry-lab/v1/Uram-Parry-Orange-Counter-v1.wav")
var contact_voice:=AudioStreamPlayer.new()
var counter_voice:=AudioStreamPlayer.new()
var last_contact:=-INF
var last_counter:=-INF
var lab_audio_events:Array[Dictionary]=[]
func _ready()->void:
 super._ready()
 for player in [contact_voice,counter_voice]:
  player.bus=&"Combat";player.volume_db=-6.;add_child(player)
 contact_voice.stream=CONTACT;counter_voice.stream=COUNTER
func cue(id:String,priority:=1)->void:
 var battle=get_parent()
 var cast:Dictionary=battle.uram_res072.parry if battle.uram_res072!=null else {}
 if id=="campaign_uram_parry":
  if cast.has("hit_at") and float(cast.at)!=last_contact:
   last_contact=float(cast.at)
   _play_lab(contact_voice,"contact",battle.elapsed)
  return
 if id=="campaign_uram_counter" and battle.percentage_counter and cast.has("hit_at") and cast.get("counter_applied",false):
  if float(cast.at)!=last_counter:
   last_counter=float(cast.at)
   _play_lab(counter_voice,"counter",battle.elapsed)
  return
 super.cue(id,priority)
func _play_lab(player:AudioStreamPlayer,kind:String,at:float)->void:
 if not enabled or paused:return
 player.volume_db=-6.;player.play()
 lab_audio_events.append({"kind":kind,"at":at,"gain_db":player.volume_db,"stream":player.stream.resource_path})
func update(audible:bool,held:bool)->void:
 super.update(audible,held)
 if not audible or held:stop_lab_sounds()
func stop_lab_sounds()->void:
 contact_voice.stop();counter_voice.stop()
func _exit_tree()->void:
 stop_lab_sounds()
 super._exit_tree()
