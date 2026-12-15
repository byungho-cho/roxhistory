extends Node
## One cue per actual update. A simultaneous 3SP edge wins over any 2SP edge.
const STREAMS={2:preload("res://assets/ui/hunt-integrated-00117/hud_ready_2sp.wav"),3:preload("res://assets/ui/hunt-integrated-00117/hud_ready_3sp.wav")}
var pending:=0
var played:Array[int]=[]
var player:AudioStreamPlayer

static func submit(hud_parent:Node,cost:int)->void:
	if not is_instance_valid(hud_parent) or not hud_parent.is_inside_tree():return
	var bus=hud_parent.get_node_or_null("HUDReadyAudio")
	if bus==null:
		bus=load("res://scripts/hud_ready_audio.gd").new()
		bus.name="HUDReadyAudio";hud_parent.add_child(bus)
	bus.pending=maxi(bus.pending,cost)
	if not bus.has_meta("queued"):
		bus.set_meta("queued",true);bus.flush.call_deferred()

func flush()->void:
	remove_meta("queued")
	if pending==0 or not is_inside_tree():return
	if player==null:
		player=AudioStreamPlayer.new();player.volume_db=-12.;player.bus=&"Combat";add_child(player)
	player.stream=STREAMS[pending];played.append(pending);pending=0;player.play()

# The cue belongs to this encounter, including deferred edges on its final frame.
func _exit_tree()->void:
	pending=0
	if is_instance_valid(player):
		player.stop()
		player.stream=null
