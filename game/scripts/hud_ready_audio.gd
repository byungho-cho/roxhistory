extends Node
## One cue per actual update. A simultaneous 3SP edge wins over any 2SP edge.
const STREAMS={2:preload("res://assets/ui/hunt-integrated-00117/hud_ready_2sp.wav"),3:preload("res://assets/ui/hunt-integrated-00117/hud_ready_3sp.wav")}
var pending:=0
var played:Array[int]=[]
var player:AudioStreamPlayer

static func submit(tree:SceneTree,cost:int)->void:
	var bus=tree.root.get_node_or_null("HUDReadyAudio")
	if bus==null:
		bus=load("res://scripts/hud_ready_audio.gd").new()
		bus.name="HUDReadyAudio";tree.root.add_child(bus)
	bus.pending=maxi(bus.pending,cost)
	if not bus.has_meta("queued"):
		bus.set_meta("queued",true);bus.flush.call_deferred()

func flush()->void:
	remove_meta("queued")
	if pending==0:return
	if player==null:
		player=AudioStreamPlayer.new();player.volume_db=-12.;player.bus=&"Combat";add_child(player)
	player.stream=STREAMS[pending];played.append(pending);pending=0;player.play()
