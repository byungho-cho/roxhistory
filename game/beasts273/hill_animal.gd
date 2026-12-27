extends Node
signal sound_played(index:int,db:float)
const DIR:="res://beasts273/"
const CLIPS=[preload("res://beasts273/land3.wav"),preload("res://beasts273/roar3.wav"),preload("res://beasts273/land4.wav"),preload("res://beasts273/roar4.wav"),preload("res://beasts273/down4.wav")]
var pages:Array[Texture2D]=[]
var poses:Array=[]
var bear:=false
var still:=false
var mode:="idle"
var frame:=0
var time:=0.
var repeat_in:=10.
var puff:=8.
var down:=8.
var roar:=8.
var voices:Array[AudioStreamPlayer]=[]
var mist:=GradientTexture2D.new()
var contacts:=[false,false,false]
var body:=Rect2()
var gleam:=0.
func tap(at:Vector2)->bool:
	if not body.has_point(at) or mode=="entry":return false
	var local:Vector2=(at-body.position)/body.size
	if ((local-Vector2(.50,.55))/Vector2(.51,.50)).length_squared()>1.:return false
	gleam=.16
	if mode=="idle":
		repeat_in=0.
		step(.001)
	return true

func _ready():
	for i in 2:
		var p:=AudioStreamPlayer.new()
		p.bus=&"SFX"
		add_child(p)
		voices.append(p)
	var g:=Gradient.new()
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	mist.gradient=g
	mist.width=64
	mist.height=64
	mist.fill=GradientTexture2D.FILL_RADIAL
	mist.fill_from=Vector2(.5,.5)
	mist.fill_to=Vector2(1,.5)

func _exit_tree() -> void:
	clear()

func clear():
	for p in voices:
		p.stop()
		p.stream=null
	pages.clear()
	poses=[]
	mode="idle"

func select(index:int,first:bool,reduced:bool):
	clear()
	bear=index==3
	still=reduced
	var key:="bear" if bear else "tiger"
	var meta=load(DIR+key+"_index.gd")
	poses=meta.POSES
	for i in meta.TOTAL:pages.append(load(DIR+key+str(i)+".webp"))
	settle()
	if first and not still:
		mode="entry"
		contacts=[false,false,false]
		frame=0

func pause(flag:bool):
	for p in voices:p.stream_paused=flag

func settle():
	for p in voices:p.stop()
	mode="idle"
	frame=120 if bear else 132
	time=0.
	body=Rect2()
	gleam=0.
	repeat_in=10.
	puff=9.
	roar=9.
	down=9.
	contacts=[true,true,true]

func sound(k:int,db:float):
	var p:=voices[1 if k in [1,3] else 0]
	p.stream=CLIPS[k]
	p.volume_db=db
	p.play()
	sound_played.emit(k,db)

func step(dt:float):
	gleam=maxf(0.,gleam-dt)
	if still or pages.is_empty():return
	time+=dt
	repeat_in-=dt
	puff+=dt
	down+=dt
	roar+=dt
	if mode=="idle":
		var first:=120 if bear else 132
		frame=first+roundi((168.-first)*(.5-.5*cos(TAU*time/3.45)))
		if repeat_in>0.:return
		mode="special"
		time=0.
		contacts=[true,false,false]
	var t:=floori(time*24.+.0001)
	if mode=="entry":
		frame=t if bear or t<=36 else t+24
	elif bear:
		# A small shoulder dip precedes the stand. Only the original repeat segment is used.
		frame=120-roundi(24.*t/20.) if t<21 else 35+t-21
	else:frame=63+t
	if not contacts[0] and frame>=(16 if bear else 11):
		puff=0.
		contacts[0]=true
		sound(2 if bear else 0,-3.)
	if not contacts[1] and frame>=(49 if bear else 74) and (mode=="entry" or not bear or t>=21):
		contacts[1]=true
		roar=0.
		repeat_in=10.-(35. if bear else 11.)/24.
		sound(3 if bear else 1,-1.)
	if bear and not contacts[2] and frame>=88 and (mode=="entry" or t>=21):
		down=0.
		contacts[2]=true
		sound(4,-4.)
	if frame>=(120 if bear else 132) and (mode=="entry" or t>=21):
		mode="idle"
		time=0.
		frame=120 if bear else 132

func cloud(c:Control,p:Vector2,r:Vector2,color:Color):
	c.draw_texture_rect(mist,Rect2(p-r,2.*r),false,color)

func dust(c:Control,base:Vector2,t:float,power:float):
	if t<0. or t>=.68:return
	var palette:=Color("e8ae79" if bear else "efca87")
	for side in [-1,1]:
		for i in 17:
			var q:=clampf((t-(i%4)*.024-(.03 if side==1 else 0.))/.56,0.,1.)
			if q<=0. or q>=1.:continue
			var weight:=sin(PI*sqrt(q))
			var dist:=power*(22.+fmod(17.*i,55.))
			var alt:=power*(9.+fmod(i*19.,22.))
			var at:=base+Vector2(side*(36.+dist*(2.-q)*q+cos(i*29.)*17.),-3.-alt*q*(1.-q)*4.)
			if i%4==0:
				var a:=Vector2.from_angle(q*6.+i*1.6)*(3.+i*.12)*power
				var b:=a.orthogonal()*.57
				var tint:=Color("96593a" if bear else "88862c",.92*weight)
				c.draw_colored_polygon(PackedVector2Array([at-a,at-b,at+a,at+b]),tint)
				c.draw_line(at-a,at-b,Color("ffe3a2",.76*weight),1.,true)
			else:
				var r:=Vector2(12.+q*17.,6.+q*10.)*power
				cloud(c,at,r,Color(palette,.32*weight))
				cloud(c,at-Vector2(1,2),r*.72,Color("fff0cb",.4*weight))

func paint(c:Control,edge:float):
	if pages.is_empty():return
	var base:=Vector2(minf(404. if bear else 383.,edge-164.),395. if bear else 417.)
	# Uniform art scale relative to the approved foot pivot and aspect correction.
	var zoom:=1.30 if bear else 1.35
	var u:=(.785 if bear else .724)*lerpf(.87,1.,smoothstep(490.,630.,edge))*zoom
	# Allow the stretched tail/rear leg to clear the edge on narrow displays.
	# Ease to full size as the legs tuck in. Do not shift the planted paws.
	if mode=="entry":
		var fit:=minf(u,(edge-base.x-6.)/(200. if bear else 215.))
		u=lerpf(fit,u,smoothstep(16. if bear else 11.,22. if bear else 19.,time*24.))
	var body_scale:=u/(.785 if bear else .724)
	var air:=16 if bear else 11
	var before:=6 if bear else 4
	var dx:=0.
	var q:=1.
	var lift:=0.
	if frame<air and mode=="entry":
		q=float(frame)/air
		var margin:=edge-base.x
		var right:=margin-237.*u
		var start:=margin-132.*u+6.
		var joint:=maxf(right,start*float(air-before)/air)
		dx=lerpf(start,joint,float(frame)/before) if frame<=before else joint*pow(float(air-frame)/(air-before),1.08)
		lift=-sin(PI*q)*(12. if bear else 40.)
	var a:=base+Vector2(dx,0)
	var standing:=smoothstep(42.,55.,frame)*(1.-smoothstep(80.,90.,frame)) if bear else 0.
	var width:=(214. if bear else 184.)*body_scale*lerpf(.44,1.,q)*(1.-.34*standing)
	var foot:=a+Vector2((40.*standing if bear else -14.)-4.,-5.)*body_scale
	c.draw_texture_rect(c.shadow,Rect2(foot-Vector2(width*.5,17),Vector2(width,34)),false,Color(1,1,1,.22+.78*q))
	if q==1.:
		var xs:=[138.,207.,277.,355.] if bear else [118.,174.,229.,288.]
		for j in 4:
			var opacity:=(1.-standing if j<2 else smoothstep(air+1.,air+5.,frame))*.90
			var pad:=a+Vector2((float(xs[j])-240.)*u,-2.-(4. if bear and j%2==0 else 0.))
			c.draw_texture_rect(c.shadow,Rect2(pad-Vector2(19,5)*body_scale,Vector2(38,10)*body_scale),false,Color(1,1,1,opacity))
	if roar<1.65:
		var light:=sin(PI*roar/1.65)
		var pivot:=base+Vector2(6,-128 if bear else -75)*body_scale
		cloud(c,pivot,Vector2(155,149 if bear else 112)*body_scale,Color("ffd780",.32*light))
		for i in 14:
			var t:=fposmod(roar*.68+i*.271,1.)
			var p:=pivot+Vector2(sin(37.*i)*(90.+t*42.),76.-t*209.)*body_scale
			var alpha:=light*sin(PI*t)
			cloud(c,p,Vector2(6,6),Color("ffcd68",.49*alpha))
			c.draw_circle(p,1.5,Color("fff2b9",alpha),true,-1,true)
	var data:Array=poses[frame]
	var rect:=Rect2(data[1],data[2],data[3],data[4])
	var breath:=(2.75 if bear else 2.05)*body_scale*sin(TAU*time/(2.95 if bear else 2.48)) if mode=="idle" and not still else 0.
	var offset:=Vector2(float(data[5])-240.,float(data[6])-387.)*u
	var box:=Rect2(a+offset+Vector2(0,lift-breath),rect.size*u+Vector2(0,breath))
	body=box
	c.draw_texture_rect_region(pages[data[0]],box,rect,Color.WHITE.lerp(Color(1.32,1.19,1.09),gleam/.16))
	dust(c,base+Vector2(-21,-1)*body_scale,puff,(1. if bear else .84)*sqrt(body_scale))
	if bear:dust(c,base+Vector2(-56,-1)*body_scale,down,1.08*sqrt(body_scale))
