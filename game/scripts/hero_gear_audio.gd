extends AudioStreamPlayer
const VOICE := {"han":-9.0,"uram":-9.5,"saebom":-9.0,"gahui":-11.0,"bau":-11.0}
const GEAR := {"han":-16.0,"uram":-16.5,"saebom":-14.0,"gahui":-13.0,"bau":-15.5}
var armed:=false
const TRACKS=preload("gear190/tracks.gd").PATHS
const ORDER=["uram","saebom","gahui","bau"]
const SHADERS=[preload("gear190/gear.gdshader"),preload("gear190/blade.gdshader"),preload("gear190/ice.gdshader")]
const MASK=preload("gear190/gem_staff_blade.png")
var plain:=ShaderMaterial.new()
var fx:=ShaderMaterial.new()
var layer:=AudioStreamPlayer.new()
var motes:Node2D
var player:VideoStreamPlayer
var id:=""
var action:=false
var path:Array
var last:=-1.
var played:=false
var start:=0.
var finish:=0.

func _ready()->void:
	plain.shader=preload("res://shaders/packed_alpha_cutin.gdshader")
	layer.bus=&"SFX"
	add_child(layer)

func arm(hero:String,audio:Node,video:VideoStreamPlayer,is_action:bool)->void:
	cancel()
	player=video
	player.material=plain
	id=hero
	action=is_action
	if action:
		bus=&"SFX"
		stream=audio.streams["gear_"+id]
		volume_db=GEAR[id]
		armed=true
	path=TRACKS[id+("-path" if action else "-idlepath")]
	start=0. if action or id=="han" else 3.
	finish=(2.62 if action else 4.) if id=="han" else start+path.size()/24.
	layer.stream=load("res://scripts/gear190/"+id+("-action.wav" if action else "-idle.wav"))
	fx.shader=SHADERS[(2 if action else 1) if id=="han" else 0]
	if id=="han":
		if action:
			fx.set_shader_parameter("show_fx",true)
			motes=preload("gear190/shards.gd").new()
			video.add_child(motes)
		else:
			fx.set_shader_parameter("effect",true)
			fx.set_shader_parameter("mask_map",MASK)
	else:
		fx.set_shader_parameter("who",ORDER.find(id))
		fx.set_shader_parameter("act",action)

func cancel()->void:
	stop()
	armed=false
	layer.stop()
	if is_instance_valid(player):player.material=plain
	player=null
	_clear_motes()
	played=false
	last=-1.

func _clear_motes()->void:
	if is_instance_valid(motes):
		motes.hide()
		motes.queue_free()
	motes=null

func suspend()->void:
	stream_paused=true
	layer.stream_paused=true

func follow(video:VideoStreamPlayer,active:bool)->void:
	stream_paused=not active
	layer.stream_paused=not active
	if not active or not is_instance_valid(video) or player!=video or not video.is_playing():return
	var pos:=video.stream_position
	if pos<1./24.:return
	if armed:
		armed=false
		if pos<stream.get_length():play(pos)
	if pos+.01<last:
		cancel()
		return
	last=pos
	var cue:=2.84 if id=="han" and not action else start
	if not played and pos>=cue:
		played=true
		if pos-cue<layer.stream.get_length():layer.play(pos-cue)
	if pos<start:return
	if pos>=finish:
		video.material=plain
		_clear_motes()
		return
	if not video.visible:return
	var sec:=pos-start
	var index:=mini(floori(sec*24.),path.size()-1)
	if id=="han" and action:
		for i in path.size():
			if path[i][0]>floori(sec*24.):break
			index=i
		var key:Array=path[index]
		fx.set_shader_parameter("tip",Vector2(key[1],key[2]))
		fx.set_shader_parameter("socket",Vector2(key[3],key[4]))
		fx.set_shader_parameter("jewel",Vector2(key[5],key[6]))
		fx.set_shader_parameter("half_span",float(key[7]))
		fx.set_shader_parameter("sec",sec)
		if is_instance_valid(motes):
			motes.unit=video.size.x/960.
			motes.sec=sec
			motes.queue_redraw()
	elif id=="han":
		var key:Array=path[index]
		fx.set_shader_parameter("blade_grip",Vector4(key[0],key[1],key[2],key[3]))
		fx.set_shader_parameter("gem",Vector2(key[4],key[5]))
		fx.set_shader_parameter("seconds",sec)
		fx.set_shader_parameter("gain",key[6])
	else:
		var key:Array=path[index]
		fx.set_shader_parameter("path",Vector4(key[0],key[1],key[2],key[3]))
		fx.set_shader_parameter("sec",sec)
	if video.material!=fx:video.material=fx

func _exit_tree()->void:
	cancel()
