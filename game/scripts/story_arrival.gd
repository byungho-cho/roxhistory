extends Control

var hero: String
var app
var age:=0.
var art: Texture2D
var voice:=AudioStreamPlayer.new()

func _ready():
	name="StoryArrival"
	mouse_filter=MOUSE_FILTER_IGNORE
	z_as_relative=false
	z_index=4001
	art=load("res://assets/ui/hero-level-up/casual-00122/"+hero+"-idle-start.png")
	voice.bus=&"SFX"
	voice.stream=preload("res://assets/ui/folio181/companion_join.wav")
	add_child(voice)
	if app.audio.enabled and app.audio.active:
		voice.volume_db=-9.
		voice.play()
		app.audio.remember_cue("companion_join")

func _process(dt):
	voice.stream_paused=not app.application_active
	if not app.application_active:return
	age+=dt
	if age>=2.35:
		queue_free()
		return
	queue_redraw()

func _draw():
	var fade=smoothstep(0.,.19,age)*(1.-smoothstep(1.88,2.35,age))
	var k=minf(size.x/960.,size.y/540.)
	var pt=size*.5
	draw_rect(Rect2(Vector2.ZERO,size),Color(.035,.025,.02,.81*fade))
	var extent=art.get_size()*(362.*k/art.get_height())
	draw_texture_rect(art,Rect2(pt-extent*.5+Vector2(0,-34+22*(1.-fade))*k,extent),false,Color(1,1,1,fade))
	var ink=Color("ffda89",fade)
	draw_line(pt+Vector2(-177,157)*k,pt+Vector2(177,157)*k,ink,1.5,true)
	draw_string(FigmaArt.TITLE,pt+Vector2(-250,205)*k,("가희" if hero=="gahui" else "바우")+" 합류",HORIZONTAL_ALIGNMENT_CENTER,500*k,roundi(37*k),ink)
