extends Node
# Stage clocks drive cues so skipping a landing never schedules a late impact.
const DIR := "res://assets/audio/selection523/"
var players:Dictionary[String,AudioStreamPlayer]={}
var chapter:=0
var last:=-1.
var first_call:=true
var random:=RandomNumberGenerator.new()

# Keep calls aligned with the animal's animation. Thin out whole 10 s cycles.
const ACTIVE_CYCLES := [0,1,3,7]
var quiet_cycle := 0
var filter_bus: StringName
var birds: AudioEffectLowPassFilter
var presence := 1.

func activity() -> void:
	# Rearm the next authored cue, without restarting any player.
	quiet_cycle = maxi(0, floori(last / 10.))

func _route_ambient() -> void:
	filter_bus=StringName("HuntAmbience_%d" % get_instance_id())
	AudioServer.add_bus()
	var index:=AudioServer.bus_count-1
	AudioServer.set_bus_name(index,filter_bus)
	AudioServer.set_bus_send(index,&"Environment")
	birds=AudioEffectLowPassFilter.new()
	birds.db=AudioEffectFilter.FILTER_24DB
	birds.resonance=.12
	birds.cutoff_hz=20000.
	AudioServer.add_bus_effect(index,birds)
	players.ambient.bus=filter_bus

func _exit_tree() -> void:
	stop()

func configure(index:int)->void:
	stop()
	chapter=index
	quiet_cycle=0
	presence=1.
	first_call=true
	add_clip("ambient",true)
	add_clip("arrival")
	if chapter==1:
		add_clip("snort")
		add_clip("scrape")
	else:
		add_clip("roar")
		if chapter==2:add_clip("answer")
	_route_ambient()
	players.ambient.play()

func add_clip(key:String,loop:=false)->void:
	var player:=AudioStreamPlayer.new()
	player.bus=&"Environment" if loop else &"SFX"
	var clip:AudioStreamOggVorbis=load(DIR+key+str(chapter)+".ogg")
	clip.loop=loop
	player.stream=clip
	if chapter==1 and key=="arrival":player.volume_db=-6.
	add_child(player)
	players[key]=player

func stop()->void:
	for p in players.values():
		p.stop()
		p.queue_free()
	players.clear()
	if birds:
		var index:=AudioServer.get_bus_index(filter_bus)
		if index>0:AudioServer.remove_bus(index)
		birds=null
	last=-1.

func pause(value:bool)->void:
	for p in players.values():
		p.stream_paused=value

func skip(pos:float)->void:
	players.arrival.stop()
	last=pos
	activity()

func crossed(pos:float,start:float,period:=10.)->bool:
	if pos<start:return false
	return start+floorf((pos-start)/period)*period>last

func advance(pos:float)->void:
	if last<0.:players.arrival.play()
	if birds:
		# Bird calls are baked into the 12.3 s loop. Preserve water and wind.
		var cycle:=floori(pos/10.)-quiet_cycle
		var dt:=clampf(pos-maxf(last,0.),0.,.20)
		var audible:=cycle in ACTIVE_CYCLES
		presence=move_toward(presence,1. if audible else 0.,dt*.68)
		birds.cutoff_hz=540.*pow(20000./540.,presence)
	var start:float=[0.,3.,6.,5.,3.6][chapter]
	if crossed(pos,start) and floori((pos-start)/10.)-quiet_cycle in ACTIVE_CYCLES:
		if chapter==1:players.snort.play()
		else:players.roar.play()
	if chapter==1 and (crossed(pos,8.,30.) or crossed(pos,25.6,30.)) and floori(pos/10.)-quiet_cycle in ACTIVE_CYCLES:
		players.scrape.play()
	if chapter==2 and crossed(pos,9.) and floori((pos-9.)/10.)-quiet_cycle in ACTIVE_CYCLES:
		if first_call or random.randf()<.35:players.answer.play()
		first_call=false
	last=pos
