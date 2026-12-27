extends Node
signal sound_played(index:int,db:float)
const PAGES=[preload("res://beasts272/p0.webp"),preload("res://beasts272/p1.webp"),preload("res://beasts272/p2.webp"),preload("res://beasts272/p3.webp")]
const CLIPS=[preload("res://boar271/land.wav"),preload("res://beasts272/howl.wav")]
var voice:=AudioStreamPlayer.new()
var mist:=GradientTexture2D.new()
var mode:="idle"
var phase:=0.
var next_call:=10.
var impact:=5.
var song:=6.
var reduced:=false
var frame:=154
var blocked:={}
var body:=Rect2()
var gleam:=0.
func tap(at:Vector2)->bool:
	if not body.has_point(at) or mode=="entry":return false
	var local:Vector2=(at-body.position)/body.size
	if ((local-Vector2(.435,.59))/Vector2(.34,.405)).length_squared()>1.:return false
	gleam=.16
	if mode=="idle":
		next_call=0.
		advance(.001)
	return true

func _ready():
	voice.bus=&"SFX"
	add_child(voice)
	var g:=Gradient.new()
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	mist.gradient=g
	mist.width=64
	mist.height=64
	mist.fill=GradientTexture2D.FILL_RADIAL
	mist.fill_from=Vector2(.5,.5)
	mist.fill_to=Vector2(1,.5)

func reset(first:=false,still:=false):
	voice.stop()
	voice.stream=null
	voice.stream_paused=false
	reduced=still
	mode="entry" if first and not still else "idle"
	phase=0.
	body=Rect2()
	gleam=0.
	next_call=10.
	impact=5.
	song=6.
	frame=6 if mode=="entry" else 154

func emit_fx(id:int):
	voice.stream=CLIPS[id]
	voice.volume_db=-6. if id==0 else -2.
	voice.play()
	sound_played.emit(0 if id==0 else 3,voice.volume_db)

func advance(dt:float):
	gleam=maxf(0.,gleam-dt)
	if reduced:return
	var prev:=phase
	phase+=dt
	impact+=dt
	song+=dt
	next_call-=dt
	if mode=="entry":
		frame=mini(154,6+floori(phase*24.+.0001))
		if prev<20./24. and phase>=20./24.:
			impact=0.
			emit_fx(0)
		if prev<34./24. and phase>=34./24.:
			next_call=9.72
			song=0.
			emit_fx(1)
		if frame>=154:
			phase=0.
			mode="idle"
	elif mode=="idle":
		frame=154+roundi(7.-7.*cos(TAU*phase/2.65))
		if next_call<=0.:
			mode="howl"
			phase=0.
			frame=154
			next_call=10.
	else:
		if prev<.28 and phase>=.28:
			song=0.
			emit_fx(1)
		if phase<.8:frame=154-mini(17,floori(phase*22.5))
		else:frame=mini(154,88+floori((phase-.8)*24.))
		if frame==154 and phase>1.:
			phase=0.
			mode="idle"

func paint(c:Control,edge:float):
	var col:=frame-6 if frame<60 else (54+(frame-60)/4 if frame<137 else 74+frame-137)
	var base:=Vector2(minf(378.,edge-145.),415.)
	var u:=.89
	# Keep the extended tail inside narrow views at impact. Keep the foot anchor fixed.
	if mode=="entry" and edge-base.x<168.:
		var fit:=minf(.89,(edge-base.x-4.)/184.)
		u=lerpf(.89,fit,smoothstep(15.,25.,float(frame))*(1.-smoothstep(29.,43.,float(frame))))
	var left:=clampf((26.-frame)/20.,0.,1.)
	var margin:=edge-base.x
	var dx:=0.
	if frame<26:
		# Keep the portion outside the source camera at or beyond the viewport.
		var start:=margin-84.
		var mid:=maxf(margin-172.,start*.59)
		if frame<15:dx=lerpf(start,mid,(frame-6.)/9.)
		else:dx=mid*pow((26.-frame)/11.,1.19)
		if frame<=14:dx=maxf(dx,margin-165.)
		if frame==15:dx=maxf(dx,margin-244.)
	var anchor:=base+Vector2(dx,0)
	var ink:=1.-.8*smoothstep(0.,.85,left)
	var width:=lerpf(207.,118.,left)
	c.draw_texture_rect(c.shadow,Rect2(anchor-Vector2(width*.5,26),Vector2(width,38)),false,Color(1,1,1,ink))
	if frame>=26:
		for p in [Vector2(-89,-1),Vector2(-49,-2),Vector2(-4,-9),Vector2(49,-3)]:
			c.draw_texture_rect(c.shadow,Rect2(base+p-Vector2(21,5),Vector2(42,10)),false,Color(1,1,1,.94))
	var rise:=sin(phase*TAU/2.65)*2.4 if mode=="idle" and not reduced else 0.
	var dest:=Rect2(anchor-Vector2(198.*u,266.5*u+rise),Vector2(500.*u,280.*u+rise))
	body=dest
	c.draw_texture_rect_region(PAGES[col/28],dest,Rect2(col%4*500,(col%28)/4*280,500,280),Color.WHITE.lerp(Color(1.32,1.19,1.09),gleam/.16))
	if impact<.59:
		for s in [-1,1]:
			for i in 15:
				var q:=clampf((impact-i%3*.033)/.48,0.,1.)
				if q<=0. or q>=1.:continue
				var a:=sin(PI*sqrt(q))
				var p:=base+Vector2(-16.+s*(54.+sin(i*31.)*12.+(1.-pow(1.-q,2.))*(34.+absf(sin(i*7.))*43.)),-5.-sin(q*PI)*(6.+i*1.38))
				if i%3==0:
					var v:=Vector2.from_angle(i+TAU*q)*5.
					var d:=v.orthogonal()*.39
					c.draw_colored_polygon(PackedVector2Array([p-v,p+d,p+v,p-d]),Color("bbce51" if i%2 else "82612e",a))
				else:
					var r:=Vector2(14.+q*17.,7.+q*9.)
					c.draw_texture_rect(mist,Rect2(p-r,r*2),false,Color("ffe8ab",.53*a))
	if song<3.25:
		var amount:=smoothstep(.33,.95,song)*(1.-smoothstep(2.3,3.25,song))
		for i in 11:
			var t:=fposmod(song*.63+i*.327,1.)
			var p:=base+Vector2(-117.+sin(i*53.)*46.+cos(5.*t+i)*7.,-148.-109.*t)
			var power:=amount*sin(PI*t)
			c.draw_texture_rect(mist,Rect2(p-Vector2(5,5),Vector2(10,10)),false,Color(.63,.94,1.,.36*power))
			c.draw_circle(p,1.35,Color(.86,1.,1.,power),true,-1,true)

func _exit_tree() -> void:
	voice.stop()
	voice.stream=null
