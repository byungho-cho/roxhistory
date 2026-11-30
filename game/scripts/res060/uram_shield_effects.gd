extends RefCounted

# Single impact. A bright compact core gives way to short pieces of the orange rim.
static func draw_contact_pop(bursts: Node2D, socket_glow: Texture2D, p: Vector2, axis: Vector2, age: float) -> void:
	if age < 0.0 or age >= .30: return
	var t=clampf(age/.30,0.,1.)
	var fast=1.-pow(1.-t,2.6)
	var body=1.-smoothstep(.05,.94,t)
	if body < .005: return
	var flash=1.-smoothstep(.0,.37,t)
	var hot=Color("ffebaf")
	var amber=Color("ffb658")
	var ember=Color("f06e2b")
	var extent=Vector2(45.,38.)*lerpf(.72,1.18,fast)
	bursts.draw_texture_rect(socket_glow,Rect2(p-extent*.5,extent),false,Color(ember,.83*body))
	extent=Vector2(26.,23.)*(.62+fast*.65)
	bursts.draw_texture_rect(socket_glow,Rect2(p-extent*.5,extent),false,Color(hot,flash))
	var radius=lerpf(7.,39.,fast)
	for j in 8:
		var angle=axis.angle()+float(j)*TAU/8.+.15*sin(j*2.3)
		var d=Vector2.from_angle(angle)
		var reach=radius*(.71+.23*sin(.9+j*4.3))
		var tip=p+d*reach
		var tail=tip-d*(2.+6.*body)
		var middle=tail.lerp(tip,.55)
		var border=d.orthogonal()*(2.7*body)
		bursts.draw_colored_polygon(PackedVector2Array([tail-d*2.,middle+border,tip+d*1.3,middle-border]),Color("c24f24",body*.9))
		bursts.draw_colored_polygon(PackedVector2Array([tail,middle+d.orthogonal()*1.9*body,tip,middle-d.orthogonal()*1.9*body]),Color(amber,body*.94))
		bursts.draw_texture_rect(socket_glow,Rect2(tip-Vector2(3.,3.),Vector2(6.,6.)),false,Color(ember,body*.78))
		if j%2==0:
			var arc_alpha=sin(PI*minf(1.,t*1.6))*.72
			bursts.draw_arc(p,radius*.86,angle-.24,angle+.39,10,Color("c55526",arc_alpha),3.4,true)
			bursts.draw_arc(p,radius*.86,angle-.19,angle+.31,10,Color(amber,arc_alpha),1.6,true)
	bursts.draw_circle(p,2.+2.*flash,Color(hot,flash),true,-1.,true)
