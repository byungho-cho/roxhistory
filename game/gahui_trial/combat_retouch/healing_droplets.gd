extends Node2D

var rear:=false
var time0:=-1.
var feet:=PackedVector2Array()
var heads:=PackedVector2Array()
var source:=Vector2.ZERO
var launch_from:=Vector2.ZERO
var mist:Texture2D
const SEA:=Color("#1686aa")
const WATER:=Color("#49dfee")
const FOAM:=Color("#dcfff7")
func _ready():
	var g:=Gradient.new()
	g.offsets=PackedFloat32Array([0.,.22,.60,1.])
	g.colors=PackedColorArray([Color(1,1,1,1),Color(1,1,1,.69),Color(1,1,1,.19),Color(1,1,1,0)])
	var tex:=GradientTexture2D.new();tex.gradient=g;tex.width=96;tex.height=96;tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5);tex.fill_to=Vector2(1.,.5);mist=tex
func glow(p:Vector2,r:Vector2,c:Color,a:float):
	draw_texture_rect(mist,Rect2(p-r,r*2.),false,Color(c,clampf(a,0.,1.)))
func arc(p:Vector2,r:float,y:float,a:float,b:float,c:Color,width:float):
	var line:=PackedVector2Array()
	for j in 57:
		var th:=lerpf(a,b,j/56.)
		line.append(p+Vector2(r*cos(th),r*y*sin(th)))
	draw_polyline(line,c,width,true)

func cross(p:Vector2,r:float,a:float):
	var ps:=PackedVector2Array([Vector2(-.30,-1),Vector2(.30,-1),Vector2(.30,-.30),Vector2(1,-.30),Vector2(1,.30),Vector2(.30,.30),Vector2(.30,1),Vector2(-.30,1),Vector2(-.30,.30),Vector2(-1,.30),Vector2(-1,-.30),Vector2(-.30,-.30)])
	for i in ps.size():ps[i]=p+ps[i]*r
	glow(p,Vector2.ONE*r*2.5,Color("#75f7c7"),a*.68)
	draw_colored_polygon(ps,Color(FOAM,a))

const RELEASE := 0.94
const ARRIVAL := 1.72
const DEEP := Color("#1388b1")
const AQUA := Color("#53e8f4")
const PEARL := Color("#e9fffa")
const MINT := Color("#9bffd9")

func glint(p: Vector2, r: float, opacity: float) -> void:
	if r < 0.2 or opacity <= 0.01: return
	var outline := PackedVector2Array()
	for i in 8:
		var angle := i * PI / 4.0
		var length := r if i % 2 == 0 else r * 0.20
		outline.append(p + Vector2(cos(angle) * 0.75, sin(angle)) * length)
	draw_colored_polygon(outline, Color(PEARL, opacity))

func pearl(p: Vector2, r: float, opacity: float) -> void:
	if opacity <= 0.01: return
	glow(p, Vector2.ONE * r * 2.8, AQUA, opacity * 0.55)
	draw_circle(p, r, Color(DEEP, opacity * 0.72), true, -1, true)
	glow(p + Vector2(0.22, 0.36) * r, Vector2(0.80, 0.60) * r, AQUA, opacity)
	draw_arc(p, r, -2.7, 2.55, 28, Color(AQUA, opacity), 1.4, true)
	draw_arc(p + Vector2.UP * r * 0.09, r * 0.70, -2.64, -1.18, 14, Color(PEARL, opacity), maxf(1.0, r * 0.19), true)

func stream_path(target: Vector2, u: float, i: int) -> Vector2:
	var side := -1.0 if target.x < launch_from.x else 1.0
	if i == 0: side = 1.0
	return launch_from.bezier_interpolate(launch_from + Vector2(side * (32.0 + 7.0 * i), -87.0), target + Vector2(-side * 12.0, -48.0), target, u)

func stream(target: Vector2, u: float, i: int, fade: float) -> void:
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	var shine := PackedVector2Array()
	for j in 27:
		var v := j / 26.0
		var along := lerpf(maxf(0.0, u - 0.52), u, v)
		var p := stream_path(target, along, i)
		var tangent := p.direction_to(stream_path(target, along + 0.005, i))
		var normal := tangent.orthogonal()
		var width := (0.24 + 3.65 * pow(v, 0.82)) * smoothstep(0.0, 0.13, u)
		var wave := 0.24 * sin(v * TAU * 1.6 - 8.0 * u)
		top.append(p + normal * width * (1.0 + wave))
		bottom.append(p - normal * width * (1.0 - wave))
		shine.append(p + normal * width * (0.4 + wave))
	for j in 26:
		var opacity := (j + 1.0) / 26.0 * fade
		var fill := Color(AQUA, 0.83 * opacity)
		if absf((top[j+1]-top[j]).cross(bottom[j]-top[j])) > 0.02:
			draw_colored_polygon(PackedVector2Array([top[j],top[j+1],bottom[j]]),fill)
		if absf((bottom[j]-bottom[j+1]).cross(top[j+1]-bottom[j+1])) > 0.02:
			draw_colored_polygon(PackedVector2Array([bottom[j],bottom[j+1],top[j+1]]),fill)
		draw_line(shine[j], shine[j+1], Color(PEARL, opacity), 1.45, true)
	for j in 4:
		var along := u - 0.10 - j * 0.087
		if along <= 0.0: continue
		var p := stream_path(target, along, i) + Vector2(sin(j*2.3+i)*4.0, 5.0+j*1.3)
		pearl(p, 1.9-j*0.25, fade * (0.8-j*0.14))
	var nose := stream_path(target, u, i)
	pearl(nose, 6.3, fade)
	glint(nose + Vector2(-3,-4), 3.4, fade * 0.8)

func charging(t: float) -> void:
	var power := smoothstep(0.0, 0.86, t)
	var opacity := power * (1.0 - smoothstep(RELEASE, RELEASE+0.15, t))
	if opacity <= 0.01: return
	var radius := lerpf(32.0, 9.0, power)
	for i in 5:
		var angle := TAU * i / 5.0 + t * 4.9
		var p := source + Vector2(cos(angle)*radius, sin(angle)*radius*0.70)
		pearl(p, 2.3, opacity)
		arc(source, radius, 0.70, angle-0.50, angle-0.12, Color(AQUA, opacity*0.58), 1.4)
	pearl(source, 4.0+7.0*power, opacity)
	glint(source + Vector2(-4,-5), 7.0 * power, opacity)
	var pulse := sin(PI * clampf((t-0.79)/0.30,0.0,1.0))
	if pulse > 0:
		glow(source,Vector2(34,19)*pulse,PEARL,pulse*.38)

func ground_pool(p: Vector2, age: float) -> void:
	if age < -0.12 or age > 1.63: return
	var bloom := smoothstep(-0.12,0.14,age) * (1.-smoothstep(0.58,1.58,age))
	glow(p,Vector2(49,26),AQUA,bloom*.77)
	for k in 2:
		var u := (age-float(k)*0.18)/0.95
		if u<=0. or u>=1.: continue
		var r := lerpf(6.,47.,1.-pow(1.-u,1.55))
		var a := sin(PI*pow(u,.72))
		arc(p,r,.49,0.,TAU,Color(DEEP,a*.67),4.0)
		arc(p,r,.49,0.,TAU,Color(MINT,a*.86),1.8)

func spray(p: Vector2, age: float, i: int) -> void:
	# The crest breaks outward, then its droplets settle back into the pool.
	for k in 10:
		var phase := k*TAU/10.0+i*0.69
		var u := (age-0.06*fmod(k*0.41,1.0))/(0.79+0.20*sin(k*2.0))
		if u <= 0.0 or u >= 1.0: continue
		var extent := Vector2(28.0*cos(phase),12.0*sin(phase))
		var height := 20.0 + 22.0 * (0.5 + 0.5*sin(k*2.2+i))
		var previous := maxf(0.0,u-0.16)
		var q := p + extent*u + Vector2.UP * (4.0*u*(1.0-u)*height)
		var tail := p + extent*previous + Vector2.UP*(4.0*previous*(1.0-previous)*height)
		var a := sin(PI*pow(u,0.8))
		draw_line(tail,q,Color(AQUA,a*.64),2.3,true)
		pearl(q, 2.4, a)
	for k in 5:
		var u := (age-0.16-0.06*k)/1.12
		if u <= 0.0 or u >= 1.0: continue
		var phase := i*1.23+k*2.40+u*2.5
		var q := p + Vector2(cos(phase)*(13.0+9.0*u),-8.0-u*(40.0+4.0*k)+sin(phase)*5.0)
		pearl(q, 2.4 + (k%2)*0.9,sin(PI*u)*0.94)
		if k%2==0: glint(q+Vector2(-2,-2),3.5,sin(PI*u))

func impact_splash(chest: Vector2, ground: Vector2, age: float, i: int) -> void:
	# An opening fan of water carries the flash down to the ground ripple.
	for k in 7:
		var u := (age - 0.015 * (k % 3)) / 0.60
		if u <= 0. or u >= 1.: continue
		var theta := TAU * k / 7. + i * 0.48
		var radius := (21. + 5. * sin(k * 2.7)) * (1.-pow(1.-u, 2.))
		var shift := Vector2(cos(theta)*radius, sin(theta)*radius*.35-16.*sin(PI*u))
		var p := chest.lerp(ground, u*u) + shift
		var tangent := (Vector2(cos(theta)*18., sin(theta)*7.-28.*cos(PI*u)) + (ground-chest)*u*1.5).normalized()
		var a := sin(PI*pow(u,.64))
		draw_line(p-tangent*(4.+3.*a),p,Color(DEEP,.66*a),3.4,true)
		draw_line(p-tangent*(3.+3.*a),p,Color(PEARL,.92*a),1.6,true)
		pearl(p,2.6,a)
		if k%3==0: glint(p,3.8,a)

func heal_marks(head: Vector2, age: float) -> void:
	const INTERVAL := 0.24
	const LIFETIME := 0.96
	const SIDE_OFFSETS := [0.0, -4.5, 4.5, 0.0]
	for mark in 4:
		var elapsed := age - mark * INTERVAL
		if elapsed <= 0.0 or elapsed >= LIFETIME: continue
		var u := elapsed / LIFETIME
		var opacity := smoothstep(0.0, 0.09, elapsed) * (1.0 - smoothstep(0.49, LIFETIME, elapsed))
		var rise := 35.0 * u
		var center := head + Vector2(SIDE_OFFSETS[mark] * smoothstep(0.0, 0.22, u), -19.0 - rise)
		var size_px := lerpf(6.8, 5.2, u) * lerpf(0.78, 1.0, smoothstep(0.0, 0.10, elapsed))
		cross(center, size_px, opacity)

func _draw() -> void:
	if feet.size()!=4 or heads.size()!=4: return
	var t := time0
	var age := t-ARRIVAL
	if rear:
		if t>0.0 and t<1.33:
			var alpha := smoothstep(0.0,0.65,t)*(1.-smoothstep(RELEASE,1.33,t))
			glow(feet[0],Vector2(39,19),AQUA,alpha*.64)
			for i in 3:
				var angle := i*TAU/3.+t*3.3
				arc(feet[0],31.-8.*smoothstep(.25,RELEASE,t),.48,angle,angle+1.52,Color(MINT,alpha*.8),2.)
		for p in feet: ground_pool(p,age)
		return
	if t>=0.:
		charging(t)
		var u := clampf((t-RELEASE)/(ARRIVAL-RELEASE),0.0,1.0)
		for i in 4:
			var target := heads[i]+Vector2.DOWN*28.
			if u>0. and age<0.09:
				stream(target,u,i,1.-smoothstep(-.045,.09,age))
			if age>=0. and age<1.6:
				var catch := (1.-smoothstep(.02,.32,age))
				glow(target,Vector2(23,25),MINT,catch*.76)
				glint(target,9.0*catch,catch)
				impact_splash(target,feet[i],age,i)
				spray(feet[i],age,i)
			heal_marks(heads[i],age)
