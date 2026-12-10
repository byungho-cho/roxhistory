extends Control
## Figma 5643:2788. Charge drives growth; the ready event owns only the short landing.
const Art=preload("res://scripts/hunt_match_art.gd")
const DIR="res://assets/ui/hud-00120/"
const BURSTS={
	"hangyeol":[preload(DIR+"han-cast-ring.svg"),preload(DIR+"han-cast-flash.svg"),preload(DIR+"han-spark-small.svg")],
	"saebom":[preload(DIR+"saebom-cast-ring.svg"),preload(DIR+"saebom-cast-flash.svg"),preload(DIR+"saebom-spark-small.svg")],
	"warm":[preload(DIR+"cast-ring.svg"),preload(DIR+"cast-flash.svg"),preload(DIR+"spark-small.svg")]
}
var ready_age:=INF
var cast_age:=INF
var was_ready:=false
var cast_count:=0
var disc:Panel
var icon:TextureRect
var burst:Control
var flash:TextureRect
var ring:TextureRect
var gradient:TextureRect
var sparks:Array[TextureRect]=[]

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	disc=Panel.new();disc.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var skin:=StyleBoxFlat.new();skin.bg_color=Color("18130e");skin.border_color=Color("a57840")
	skin.set_border_width_all(3);skin.set_corner_radius_all(33)
	disc.add_theme_stylebox_override("panel",skin);disc.size=Vector2.ONE*66.;disc.pivot_offset=Vector2.ONE*33.
	add_child(disc)
	gradient=Art.picture(disc,null,Rect2(3.4,3.4,59.2,59.2))
	icon=Art.picture(disc,null,Rect2(0,0,66,66));icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	burst=Control.new();burst.mouse_filter=Control.MOUSE_FILTER_IGNORE;burst.position=Vector2(86,-3);burst.size=Vector2.ONE*180.;burst.pivot_offset=Vector2.ONE*90.;add_child(burst)
	ring=Art.picture(burst,preload("res://assets/ui/hud-00120/cast-ring.svg"),Rect2(17,17,146,146))
	flash=Art.picture(burst,preload("res://assets/ui/hud-00120/cast-flash.svg"),Rect2(43,43,94,94))
	var points=[Vector2(159.11,99.26),Vector2(138.52,146.11),Vector2(89.43,169.99),Vector2(42.69,143.95),Vector2(12.41,102.69),Vector2(16.28,48.25),Vector2(62.2,20.78),Vector2(113.07,15.2),Vector2(158.29,45.77)]
	for i in points.size():
		var edge:=7. if i in [0,3,6] else 4.
		sparks.append(Art.picture(burst,preload("res://assets/ui/hud-00120/spark-large.svg") if edge==7. else preload("res://assets/ui/hud-00120/spark-small.svg"),Rect2(points[i],Vector2.ONE*edge)))
	burst.hide()

func reset(texture:Texture2D,background:Texture2D=null,hero:="uram")->void:
	icon.texture=texture
	gradient.texture=background
	var palette:Array=BURSTS.get(hero,BURSTS.hangyeol if hero=="gahui" else BURSTS.warm)
	ring.texture=palette[0];flash.texture=palette[1]
	for i in sparks.size():
		if i not in [0,3,6]:sparks[i].texture=palette[2]
	ready_age=INF;cast_age=INF;was_ready=false;cast_count=0

func cast_started()->void:
	# Called by the encounter only after a validated action actually starts.
	cast_age=0.;ready_age=INF;was_ready=false;cast_count+=1

func sample(progress:float,charged:bool,living:bool,allowed:bool,paused:bool,delta:float)->bool:
	var dt:=0. if paused else maxf(delta,0.)
	cast_age+=dt
	if charged and not was_ready:ready_age=0.
	elif charged:ready_age+=dt
	else:ready_age=INF
	was_ready=charged
	visible=living and allowed
	if not living:
		cast_age=INF;ready_age=INF;was_ready=false
	var edge:=lerpf(33.,66.,clampf(progress,0.,1.))
	var center:=Vector2(176,8)
	var alpha:=.88+.12*clampf(progress,0.,1.)
	if charged:
		# 66->42 in .10s; .22s fall, .055s landed hold, .10s expansion.
		edge=lerpf(66.,42.24,1.-pow(1.-clampf(ready_age/.10,0.,1.),3.))
		if ready_age>=.10:
			alpha=.8
			center.y+=79.*pow(clampf((ready_age-.10)/.22,0.,1.),2.)
		if ready_age>=.375:
			var grow:=clampf((ready_age-.375)/.10,0.,1.)
			edge=lerpf(42.24,152.46,1.-pow(1.-grow,3.));alpha=lerpf(.8,1.,grow)
		if ready_age>=.475:edge=lerpf(152.46,144.,smoothstep(0.,.11,ready_age-.475));alpha=1.
	disc.scale=Vector2.ONE*edge/66.
	disc.position=center-Vector2.ONE*33.
	disc.modulate.a=alpha
	burst.visible=visible and cast_age<.31
	if burst.visible:
		var t:=clampf(cast_age/.31,0.,1.)
		burst.scale=Vector2.ONE*lerpf(.65,1.26,1.-pow(1.-t,3.))
		burst.modulate.a=.94*sin(PI*t)
		flash.modulate.a=1.-clampf((cast_age-.07)/.115,0.,1.)
	return visible and charged and ready_age>=.375
