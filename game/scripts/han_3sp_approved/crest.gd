extends Node2D

var phase:=0.
var tip:=Vector2.ZERO
var power:=0.
var since:=-1.
var floor_at:=Vector2.ZERO
var dive:=0.
var soft:=GradientTexture2D.new()
const BLUE:=Color("#3287ff")
const CYAN:=Color("#65e8ff")
const ICE:=Color("#e0ffff")

func _init()->void:
	var g:=Gradient.new()
	g.offsets=PackedFloat32Array([0.,.13,.37,.70,1.])
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.87),Color(1,1,1,.43),Color(1,1,1,.09),Color(1,1,1,0)])
	soft.gradient=g
	soft.fill=GradientTexture2D.FILL_RADIAL
	soft.fill_from=Vector2(.5,.5)
	soft.fill_to=Vector2(1.,.5)
	soft.width=128
	soft.height=128

func glint(at:Vector2,r:float,alpha:float)->void:
	if r<.85 or alpha<.035:return
	var ext:=Vector2.ONE*r*4.
	draw_texture_rect(soft,Rect2(at-ext*.5,ext),false,Color(CYAN,alpha*.55))
	var verts:=PackedVector2Array()
	for i in 8:
		var a:=i*PI*.25-.32
		verts.append(at+Vector2.from_angle(a)*r*(.23 if i%2 else (1. if i%4==0 else .71)))
	draw_colored_polygon(verts,Color(ICE,alpha))

func ground_ring(r:float,a:float,span:float,alpha:float,width:float)->void:
	var line:=PackedVector2Array()
	for i in 35:
		var x:=a+span*float(i)/34.
		line.append(floor_at+Vector2(cos(x),sin(x)*.50)*r)
	draw_polyline(line,Color(BLUE,alpha*.40),width*2.5,true)
	draw_polyline(line,Color(CYAN,alpha*.9),width,true)
	draw_polyline(line,Color(ICE,alpha*.93),maxf(.6,width*.33),true)

func _draw()->void:
	if power>.001:
		var glow:=Vector2.ONE*(21.+12.*power)
		draw_texture_rect(soft,Rect2(tip-glow*.5,glow),false,Color(CYAN,.84*power))
		glint(tip,(3.+1.15*sin(phase*9.))*power,power)
		for j in 9:
			var u:=fmod(phase*.92+j*.381966,1.)
			var a:=j*2.4+u*.36
			var end:=tip+Vector2(cos(a),sin(a)*.75)*lerpf(33.,3.,u)
			var spark:=sin(u*PI)*power
			draw_line(end+Vector2.from_angle(a)*(3.+2.*spark),end,Color(CYAN,.8*spark),1.25,true)
	if dive>.005 and since<0.:
		var dir:=Vector2(.68,.74).normalized()
		var n:=dir.orthogonal()
		var length:=27.*dive
		var back:=tip-dir*length
		var streak:=PackedVector2Array([back,tip-dir*6.+n*2.3,tip+dir*2.,tip-dir*6.-n*2.3])
		if length>7.:
			draw_colored_polygon(streak,Color(CYAN,.76*dive))
			draw_line(back.lerp(tip,.25),tip,Color(ICE,.95*dive),1.4,true)
	if since<0. or since>1.15:return
	var u:=clampf(since/1.15,0.,1.)
	var open:=1.-pow(1.-u,3.)
	var fade:=1.-smoothstep(.19,1.,u)
	var glow:=Vector2(142.,69.)*(.40+1.06*open)
	draw_texture_rect(soft,Rect2(floor_at-glow*.5,glow),false,Color(.20,.73,1.,fade*.80))
	for j in 4:
		ground_ring(8.+114.*open,j*TAU/4.+.13+.09*open,1.34-.29*u,fade,lerpf(3.4,1.,u))
	if u>.09 and u<.75:
		var v:float=(u-.09)/.66
		ground_ring(10.+67.*(1.-pow(1.-v,2.)),0.,TAU,sin(v*PI)*.65,1.6)
	for j in 19:
		var a:=j*2.4+.1*sin(j*2.)
		var dir:=Vector2(cos(a),sin(a)*.50)
		var reach:=49.+43.*fmod(j*.618,1.)
		var hop:=sin(minf(1.,u*1.42)*PI)*(7.+19.*fmod(j*.382,1.))
		var pos:=floor_at+dir*(5.+open*reach)-Vector2(0.,hop)
		var last:=pos-dir*(3.+(1.-u)*10.)+Vector2(0.,(1.-u)*5.)
		draw_line(last,pos,Color(CYAN,.72*fade),2.*fade+.28,true)
		if j%3==0 and u<.72:glint(pos,1.7*fade,fade*.9)
	if since<.24:glint(floor_at-Vector2(0,6),18.*(1.-since/.24)+1.,1.-since/.24)
