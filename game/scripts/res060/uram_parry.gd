extends RefCounted
const BARRIER = preload("parry.gdshader")
var face: ColorRect

func install(canvas:CanvasItem) -> void:
	face = ColorRect.new()
	face.material=ShaderMaterial.new()
	face.material.shader=BARRIER
	face.mouse_filter=Control.MOUSE_FILTER_IGNORE
	face.size=Vector2(600,400)
	face.hide()
	canvas.add_child(face)

func set_impact(at:Vector2, forward:Vector2, age:float) -> void:
	face.visible=age>=0. and age<1.14
	if face.visible:
		face.position=at-face.size*Vector2(.43,.5)
		face.material.set_shader_parameter("age",age)
		face.material.set_shader_parameter("tilt",forward.angle())

func glint(layer:Node2D, point:Vector2, radius:float, rotation:float, ink:Color) -> void:
	if radius<0.65 or ink.a<.005:return
	var points:=PackedVector2Array()
	for j in 8:
		var v=Vector2.from_angle(rotation+TAU*j/8.)*(radius if j%2==0 else radius*.30)
		points.append(point+v*Vector2(.82,1.))
	layer.draw_colored_polygon(points,ink)

func orbit_star(layer:Node2D, point:Vector2, radius:float, rotation:float, ink:Color) -> void:
	var points:=PackedVector2Array()
	for k in 10:
		var a=rotation-PI*.5+k*TAU/10.
		points.append(point+Vector2.from_angle(a)*radius*(1. if k%2==0 else .48))
	layer.draw_colored_polygon(points,ink)

func draw_flash(layer:Node2D,soft:Texture2D,at:Vector2,forward:Vector2,age:float) -> void:
	if age<0. or age>1.:return
	var onset=1.-smoothstep(.015,.23,age)
	var extent=Vector2(97.,81.)*(1.+age*1.6)
	layer.draw_texture_rect(soft,Rect2(at-extent*.5,extent),false,Color(1.,.57,.15,onset*.92))
	glint(layer,at,35.*onset+.01,-.19,Color(1.,.97,.78,onset))
	for j in 24:
		var v=Vector2.from_angle(forward.angle()+sin(j*24.381)*1.54)
		var t=age-float(j%4)*.014
		var dur=.28+.047*float(j%7)
		if t<=0. or t>=dur:continue
		var u=t/dur
		var dist=(42.+fmod(j*42.23,116.))*(1.-pow(1.-u,2.))
		var p=at+v*dist+Vector2.DOWN*(35.*u*u)
		var tip=p-v*(2.+13.*(1.-u))
		var alpha=sin(PI*pow(u,.63))
		layer.draw_line(tip,p,Color(.85,.30,.045,alpha*.78),3.2,true)
		layer.draw_line(tip.lerp(p,.28),p,Color(1.,.91,.55,alpha),1.5,true)

func draw_stars(layer:Node2D,soft:Texture2D,head:Vector2,age:float,duration := 1.40) -> void:
	var campaign := duration > 1.40
	if age < (0.0 if campaign else .09) or age >= duration: return
	var onset := 1.0 if campaign else smoothstep(.09,.22,age)
	var fade := onset * (1.0 - smoothstep(duration - .32, duration, age))
	var center=head+Vector2(4.,-37.-2.*sin(age*8.))
	for j in 3:
		var angle=TAU*(age*1.38+j/3.)
		var pts:=PackedVector2Array()
		for k in 14:
			var a=angle-.98+.98*k/13.
			pts.append(center+Vector2(27.*cos(a),7.2*sin(a)-2.*cos(a)))
		layer.draw_polyline(pts,Color(.48,.23,.05,fade*.83),2.7,true)
		layer.draw_polyline(pts,Color(1.,.87,.37,fade*.98),1.4,true)
		var p=pts[-1]
		var r=7.1+1.7*sin(angle)
		layer.draw_texture_rect(soft,Rect2(p-Vector2(8,8),Vector2(16,16)),false,Color(1.,.68,.12,fade*.82))
		orbit_star(layer,p,r+1.4,.18*sin(age*5.+j),Color(.50,.24,.065,fade*.97))
		orbit_star(layer,p,r,.18*sin(age*5.+j),Color(1.,.90,.44,fade))
		glint(layer,p,r*.46,0.,Color(1.,.99,.83,fade))
