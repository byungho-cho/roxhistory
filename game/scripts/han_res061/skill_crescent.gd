extends Node2D
var born:=Vector2.ZERO
var target:=Vector2.ZERO
var pos:=Vector2.ZERO
var travel:=-1.0
var impact:=-1.0
var soft:GradientTexture2D
var wave:ImageTexture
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


# The current single-cut path never draws the legacy projectile.
func _build_wave() -> void:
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

func arc(center:Vector2,radius:float,start:float,span:float,flatten:float)->PackedVector2Array:
	var pts:=PackedVector2Array()
	for i in 28:
		var a:=start+span*i/27.
		pts.append(center+Vector2(cos(a),sin(a)*flatten)*radius)
	return pts

func _draw():
	if travel>=0. and impact<0.:
		if wave==null:_build_wave()
		var p:=travel
		var size:=Vector2(71.,97.)*lerpf(1.12,.65,smoothstep(.05,1.,p))
		var angle:=lerpf(-.80,-.58,p)
		for j in [3,2,1,0]:
			var lag:=float(j)*minf(6.8,p*19.)
			draw_set_transform(pos-normal*lag,angle-.025*j)
			var extent:Vector2=size*(1.-.068*float(j))
			draw_texture_rect(wave,Rect2(-extent*Vector2(.625,.50),extent),false,Color(.50,.83,1.,.26/float(j)) if j>0 else Color.WHITE)
		draw_set_transform(Vector2.ZERO)
	if impact<0. or impact>=.48:return
	var age:=impact/.48
	var remain:=1.-smoothstep(.13,1.,age)
	var expansion:=1.-pow(1.-age,2.7)
	var r:=4.+42.*expansion
	var extent:=Vector2(1.,.83)*(64.+58.*sin(PI*age))
	draw_texture_rect(soft,Rect2(target-extent*.5,extent),false,Color(.12,.66,1.,.93*remain))
	# A bright core opens into three curved fragments of the arriving crescent.
	for j in 3:
		var a:=normal.angle()+j*TAU/3.+age*.22
		var span:=lerpf(1.78,.56,age)
		var rim:=arc(target,r*(1.+.035*j),a,span,.80)
		draw_polyline(rim,Color(.09,.43,.98,remain*.42),6.7*remain+.15,true)
		draw_polyline(rim,Color(.20,.88,1.,remain*.92),3.1*remain+.15,true)
		draw_polyline(rim,Color(.85,1.,1.,remain*.96),1.20*remain+.12,true)
	for k in 12:
		var a:=normal.angle()+TAU*k/12.+.16*sin(k*5.)
		var v:=Vector2(cos(a),.82*sin(a))
		var n:=v.orthogonal().normalized()
		var reach:=lerpf(29.,59.,fmod(k*.618,1.))
		var p:=target+v*(5.+reach*expansion)
		var length:=lerpf(12.,4.,age)*(1.+.22*cos(3.*k))
		var width:=(1.65+.65*float(k%3))*remain
		draw_colored_polygon(PackedVector2Array([p-v*length,p+n*width,p+v*2.,p-n*width]),Color(.23,.79,1.,remain))
		draw_line(p-v*length*.46,p+v,Color(.86,1.,1.,remain),maxf(.35,1.45*remain),true)
	var flash:=1.-smoothstep(.0,.39,age)
	if flash>.01:
		for k in 4:
			var v:=Vector2.from_angle(-.43+k*PI*.5)
			var n:=v.orthogonal()
			draw_colored_polygon(PackedVector2Array([target+n*3.*flash,target+v*(23.+10.*float(k%2))*flash,target-n*3.*flash]),Color(.89,1.,1.,flash))
