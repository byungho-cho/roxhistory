extends Node
signal section_started(index:int,authored_at:float)
## Reposition existing PCM cue sections at authored action events. Each section
## keeps its original sample rate/pitch and tail; no whole-track time stretching.
var players:Array[AudioStreamPlayer]=[]
var events:Array[float]=[]
var fired:Dictionary={}
var previous:=-1.0
func configure(stream:AudioStreamWAV, points:Array, gain_db:=0.0, bus_name:=&"Combat")->void:
	assert(players.is_empty())
	var bytes_per_frame:=(2 if stream.format==AudioStreamWAV.FORMAT_16_BITS else 1)*(2 if stream.stereo else 1)
	assert(stream.format in [AudioStreamWAV.FORMAT_8_BITS,AudioStreamWAV.FORMAT_16_BITS])
	for i in points.size():
		var start:float=points[i]
		var finish:float=points[i+1] if i+1<points.size() else stream.get_length()
		var part:=AudioStreamWAV.new()
		part.format=stream.format;part.mix_rate=stream.mix_rate;part.stereo=stream.stereo
		part.data=stream.data.slice(roundi(start*stream.mix_rate)*bytes_per_frame,roundi(finish*stream.mix_rate)*bytes_per_frame)
		# A tiny runtime seam ramp avoids clicks when adjacent PCM cues overlap.
		if stream.format==AudioStreamWAV.FORMAT_16_BITS:
			var pcm:=part.data
			var frames:=pcm.size()/bytes_per_frame
			var fade:=mini(roundi(stream.mix_rate*.002),frames/4)
			for frame in fade:
				for channel in (2 if stream.stereo else 1):
					var left:=frame*bytes_per_frame+channel*2
					var right:=(frames-1-frame)*bytes_per_frame+channel*2
					pcm.encode_s16(left,roundi(pcm.decode_s16(left)*float(frame)/maxi(1,fade)))
					pcm.encode_s16(right,roundi(pcm.decode_s16(right)*float(frame)/maxi(1,fade)))
			part.data=pcm
		var player:=AudioStreamPlayer.new();add_child(player);player.stream=part
		player.bus=bus_name;player.volume_db=gain_db;player.pitch_scale=1.0
		players.append(player);events.append(start)
func begin()->void:
	cancel();previous=-1.0
func sample(authored_age:float,enabled:=true)->void:
	for i in events.size():
		if authored_age>=events[i] and not fired.has(i):
			fired[i]=true
			if enabled:
				players[i].play()
				section_started.emit(i,events[i])
	previous=authored_age
func pause(value:bool)->void:
	for player in players:player.stream_paused=value
func cancel()->void:
	for player in players:player.stop()
	fired.clear();previous=-1.0
