extends Node2D
var born:=Vector2.ZERO
var target:=Vector2.ZERO
var pos:=Vector2.ZERO
var travel:=-1.0
var impact:=-1.0
var soft:GradientTexture2D
var wave:ImageTexture
var normal:=Vector2.RIGHT
var tilt:=0.0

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
	var img=Image.create_empty(144,174,false,Image.FORMAT_RGBA8)
	for y in 174:
		var v=(y-86.5)/74.
		for x in 144:
			var u=(x-76.)/48.
			var profile=.57-1.03*v*v+.12*v
			var d=u-profile
			var taper=pow(maxf(0.,1.-v*v),.68)
			var width=.024+.112*taper
			var core=exp(-pow(d/width,2.))*taper
			var glow=exp(-absf(d)/(.08+.16*taper))*taper
			var silk=exp(-pow((d+.43*taper+.03*sin(v*8.))/(.032+.034*taper),2.))*taper
			var alpha=clampf(core*.97+glow*.88+silk*.58,0.,1.)
			var color=Color("#246dc9").lerp(Color("#43d9ff"),clampf(glow*.96+silk*.5,0.,1.)).lerp(Color("#e0ffff"),core*.97)
			img.set_pixel(x,y,Color(color,alpha))
	img.generate_mipmaps()
	wave=ImageTexture.create_from_image(img)

func _draw():
	if travel>=0. and impact<0.:
		var t=travel
		# Use the approved arriving crescent as the unit; complete the taper
		# before the contact frame replaces the projectile with the burst.
		var scale_fx=1.05*.82*lerpf(2.,1.,smoothstep(.04,.89,t))
		var extent=Vector2(49.,65.)*1.15*scale_fx
		draw_set_transform(pos,normal.angle()-.18+tilt)
		for i in [2,1,0]:
			var offset=Vector2(-i*(2.7+2.1*t),i*.5)
			draw_texture_rect(wave,Rect2(offset-extent*Vector2(.63,.5),extent),false,Color(1,1,1,1. if i==0 else (.30 if i==1 else .13)))
		draw_set_transform(Vector2.ZERO)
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
