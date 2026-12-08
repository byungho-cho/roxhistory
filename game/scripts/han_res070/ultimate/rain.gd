extends Node2D

class Spear:
	var at:Vector2
	var when:float
	var fall:float
	var length:float
	var slant:float
	var width:float
	var seed_angle:float

var shafts:Array[Spear]=[]
var field:Rect2
var target:Vector2
var age:=0.
var main_contact:=-1.
var unit:=1.
var halo:=GradientTexture2D.new()

func setup(view:Rect2,end:Vector2):
	field=view
	target=end
	unit=field.size.x/1333.
	var g:=Gradient.new()
	g.offsets=PackedFloat32Array([0.,.18,.52,1.])
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.74),Color(1,1,1,.23),Color(1,1,1,0.)])
	halo.gradient=g
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1,.5)
	var rng:=RandomNumberGenerator.new()
	rng.seed=74861
	# Stratified ground contacts keep the rain legible across near and far ground.
	for row in 5:
		for col in 14:
			var s:=Spear.new()
			var x:float=(col+rng.randf_range(.10,.90))/14.
			var y:float=.27+(row+rng.randf_range(0.,.86))*.137
			s.at=field.position+field.size*Vector2(x,y)
			s.when=2.10+(row%3)*.13+(col%3)*.18+rng.randf_range(0.,.79)
			s.fall=rng.randf_range(.26,.41)
			s.length=lerpf(92.,222.,y)*rng.randf_range(.78,1.23)*unit
			s.width=(6.3+8.2*y)*unit
			s.slant=rng.randf_range(.30,.49)
			s.seed_angle=rng.randf()*TAU
			shafts.append(s)
	var hero:=Spear.new()
	hero.at=end
	hero.when=2.4333
	hero.fall=.42
	hero.length=247.*unit
	hero.width=20.*unit
	hero.slant=.39
	hero.seed_angle=.27
	shafts.append(hero)

func sample(t:float):
	age=t
	visible=t>1.49 and t<5.66
	queue_redraw()

func fall_starts_at() -> float:
	var first := INF
	for shaft in shafts: first = minf(first, shaft.when - shaft.fall)
	return first

func glow(p:Vector2,r:Vector2,c:Color):
	draw_texture_rect(halo,Rect2(p-r,2.*r),false,c)

func shaft(s:Spear,until:float):
	var q:=clampf(1.+until/s.fall,0.,1.)
	var dir:=Vector2(s.slant,1.).normalized()
	var across:=dir.orthogonal()
	var dist:=maxf(s.at.y-field.position.y+75.*unit,290.*unit)
	var tip:=s.at-dir*dist*(1.-pow(q,2.16))
	var bright:=smoothstep(.03,.32,q)
	var neck:=tip-dir*s.length*.48
	var base:=tip-dir*s.length
	var f:=s.width
	var fade:=bright*.91
	draw_line(base-dir*s.length*.68,neck,Color(.075,.49,.97,.18*fade),f*1.18,true)
	draw_line(base,neck,Color(.16,.64,1.,.82*fade),f*.47,true)
	draw_line(base+dir*s.length*.13,neck,Color(.73,.97,1.,.96*fade),f*.19,true)
	var shoulder:=tip-dir*s.length*.33
	var blade:=PackedVector2Array([tip,shoulder+across*f*1.18,neck,shoulder-across*f*1.18])
	draw_polygon(blade,PackedColorArray([Color(.9,1.,1.,fade),Color(.09,.46,.98,fade),Color(.18,.78,1.,fade),Color(.50,.95,1.,fade)]))
	draw_colored_polygon(PackedVector2Array([tip,shoulder+across*f*1.13,neck,shoulder]),Color(.11,.35,.90,fade*.85))
	draw_colored_polygon(PackedVector2Array([tip,shoulder,neck,shoulder-across*f*.68]),Color(.50,.91,1.,fade*.84))
	draw_line(neck,tip,Color(.78,.98,1.,fade),f*.23,true)
	draw_line(base-across*f*.8-dir*5.*unit,base+dir*8.*unit,Color(.27,.73,.98,fade),1.8*unit,true)

func fracture(s:Spear,t:float,major:bool):
	var life:=2.05 if major else 1.63
	var q:=clampf(t/life,0.,1.)
	var strength:=1.65 if major else .88
	var flash:=1.-smoothstep(.025,.24,t)
	if flash>.01:
		glow(s.at,Vector2(49.,17.)*unit*strength*(.64+1.8*q),Color(.15,.73,1.,flash*.80))
		glow(s.at,Vector2(16.,7.)*unit*strength,Color(.85,.99,1.,flash))
	for k in (17 if major else 8):
		var a:=s.seed_angle+k*2.39996
		var heavy:=k%3==0
		var landing:=.37+.07*(k%4)
		var flight:=clampf(t/landing,0.,1.)
		var after:=maxf(0.,t-landing)
		var fade:=1.-smoothstep(.64 if heavy else .31,1. if heavy else .63,q)
		if fade<.012:continue
		var d:=(31.+fmod(k*19.1+s.seed_angle*9.,54.))*strength*unit*(1.-pow(1.-flight,2.))
		var p:=s.at+Vector2(cos(a),.34*sin(a))*d
		p.y-=unit*(18.+fmod(7.3*k,30.))*strength*4.*flight*(1.-flight)
		var bounce:=clampf(after/.18,0.,1.)
		p.y-=unit*(3.+k%5)*strength*4.*bounce*(1.-bounce)
		var spin:=a+flight*(1.65+k*.12)+bounce*.34
		var radius:=(12.+k%5)*(1.36 if heavy else .94)*strength*unit
		var axis:=Vector2.from_angle(spin)*radius
		axis.y*=lerpf(1.,.34,smoothstep(.79,1.,flight))
		var wing:=Vector2(-sin(spin),cos(spin)*lerpf(.96,.37,flight))*radius*.40
		var shard:=PackedVector2Array([p+axis,p+wing,p-axis*.59,p-wing])
		if heavy and flight>.88:
			glow(p,Vector2(18.,5.)*unit*strength,Color(.08,.53,1.,.33*fade))
		draw_colored_polygon(shard,Color(.10,.52,.86,fade*.88))
		draw_colored_polygon(PackedVector2Array([p+axis,p+wing,p-axis*.59]),Color(.39,.82,1.,fade*.95))
		draw_line(p+axis,p+wing,Color(.73,.95,1.,fade*.79),1.3*unit,true)
	var fade:=1.-smoothstep(.14,.71,q)
	if q<.34:
		var dust:=sin(PI*q/.34)*.61
		for j in 4:
			var phi:=j*1.57+s.seed_angle
			var reach:=Vector2(cos(phi)*29.,sin(phi)*9.)*q*strength*unit
			var puff:=Vector2(16.,6.)*(.35+q*1.9)*strength*unit
			glow(s.at+reach,puff,Color(.66,.54,.41,dust))
	if major and q<.45:
		draw_set_transform(s.at,0.,Vector2(1.,.31))
		draw_arc(Vector2.ZERO,(8.+110.*q)*unit,0.,TAU,72,Color(.34,.85,1.,.66*fade),2.7*unit,true)
		draw_set_transform(Vector2.ZERO)

func _draw():
	for i in shafts.size():
		var s:=shafts[i]
		var major:=i==shafts.size()-1
		var since:=age-s.when
		if major:
			since=age-main_contact if main_contact>=0. else minf(since,-.0001)
		if since>=-s.fall and since<0.:
			shaft(s,since)
		elif since>=0. and since<(2.05 if major else 1.63):
			fracture(s,since,major)
