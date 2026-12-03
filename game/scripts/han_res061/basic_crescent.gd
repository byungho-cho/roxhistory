extends Node2D
var born:=Vector2.ZERO
var target:=Vector2.ZERO
var pos:=Vector2.ZERO
var travel:=-1.0
var impact:=-1.0
var soft:GradientTexture2D
var normal:=Vector2.RIGHT

func _init():
	var g=Gradient.new()
	g.offsets=PackedFloat32Array([0.,.18,.55,1.])
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.78),Color(1,1,1,.28),Color(1,1,1,0.)])
	soft=GradientTexture2D.new()
	soft.gradient=g
	soft.fill=GradientTexture2D.FILL_RADIAL
	soft.fill_from=Vector2(.5,.5)
	soft.fill_to=Vector2(1.,.5)
	soft.width=64
	soft.height=64

func _draw():
	if impact<0. or impact>.40:return
	var t=impact/.40
	var env=1.-smoothstep(.12,1.,t)
	var s=Vector2(76.,60.)*(.75+.48*sin(t*PI))
	draw_texture_rect(soft,Rect2(target-s*.5,s),false,Color(.15,.70,1.,env*.91))
	var halo=PackedVector2Array()
	for k in 47:
		var a=TAU*k/46.
		var r=(5.+31.*(1.-pow(1.-t,2.)))*(1.+.08*cos(5.*a))
		halo.append(target+Vector2.from_angle(a)*Vector2(r,r*.80))
	draw_polyline(halo,Color(.23,.86,1.,env*.76),1.9,true)
	var open=1.-pow(1.-t,2.6)
	for sector in 3:
		var arc:=PackedVector2Array()
		var start=normal.angle()+sector*TAU/3.+.12
		for k in 10:
			var a=start+.88*k/9.
			var direction=Vector2.from_angle(a)
			arc.append(target+direction*Vector2(1.,.80)*(7.+(33.+sector*3.)*open))
		draw_polyline(arc,Color(.15,.53,.99,env*.78),4.*env+.15,true)
		draw_polyline(arc,Color(.70,.98,1.,env),1.6*env+.12,true)
	for j in 11:
		var a=TAU*j/11.+.24*sin(j*7.)
		var v=Vector2.from_angle(a)
		var dist=(22.+fmod(j*15.17,22.))*(1.-pow(1.-t,2.))
		var p=target+v*dist
		var n=v.orthogonal()
		var width=(1.-t)*(1.8+float(j%3)*.66)
		if width<.14:continue
		var shard=PackedVector2Array([p-v*(5.+7.*(1.-t)),p+n*width,p+v*3.,p-n*width])
		draw_colored_polygon(shard,Color(.40,.88,1.,env))
		draw_line(p-v*3.,p+v*2.,Color(.92,1.,1.,env),1.,true)
	var star=1.-smoothstep(0.,.42,t)
	if star>.02:
		for j in 4:
			var v=Vector2.from_angle(PI*.5*j-.28)
			draw_colored_polygon(PackedVector2Array([target-v.orthogonal()*1.8*star,target+v*(19.+7.*float(j%2))*star,target+v.orthogonal()*1.8*star]),Color(.91,1.,1.,star))
