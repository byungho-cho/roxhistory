extends AudioStreamPlayer
const VOICE := {"han":-9.0,"uram":-9.5,"saebom":-9.0,"gahui":-11.0,"bau":-11.0}
const GEAR := {"han":-16.0,"uram":-16.5,"saebom":-14.0,"gahui":-13.0,"bau":-15.5}
var armed:=false

func arm(hero:String,audio:Node)->void:
	cancel()
	if hero.is_empty():return
	bus=&"SFX"
	stream=audio.streams["gear_"+hero]
	volume_db=GEAR[hero]
	armed=true

func cancel()->void:
	stop()
	armed=false

func follow(video:VideoStreamPlayer,active:bool)->void:
	stream_paused=not active
	if not armed or not active or not is_instance_valid(video):return
	if video.is_playing() and video.stream_position>=1./24.:
		armed=false
		if video.stream_position<stream.get_length():play(video.stream_position)
