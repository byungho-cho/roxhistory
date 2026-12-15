extends Node
# Stage clocks drive cues so skipping a landing never schedules a late impact.
const DIR := "res://assets/audio/selection523/"
var players:Dictionary[String,AudioStreamPlayer]={}
var chapter:=0
var last:=-1.
var first_call:=true
var random:=RandomNumberGenerator.new()

func configure(index:int)->void:
	stop()
	chapter=index
	first_call=true
	add_clip("ambient",true)
	add_clip("arrival")
	if chapter==1:
		add_clip("snort")
		add_clip("scrape")
	else:
		add_clip("roar")
		if chapter==2:add_clip("answer")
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
	last=-1.

func pause(value:bool)->void:
	for p in players.values():
		p.stream_paused=value

func skip(pos:float)->void:
	players.arrival.stop()
	last=pos

func crossed(pos:float,start:float,period:=10.)->bool:
	if pos<start:return false
	return start+floorf((pos-start)/period)*period>last

func advance(pos:float)->void:
	if last<0.:players.arrival.play()
	match chapter:
		1:
			if crossed(pos,3.):players.snort.play()
			if crossed(pos,8.,30.) or crossed(pos,25.6,30.):players.scrape.play()
		2:
			if crossed(pos,6.):players.roar.play()
			if crossed(pos,9.):
				if first_call or random.randf()<.35:players.answer.play()
				first_call=false
		3:
			if crossed(pos,5.):players.roar.play()
		4:
			if crossed(pos,3.6):players.roar.play()
	last=pos
