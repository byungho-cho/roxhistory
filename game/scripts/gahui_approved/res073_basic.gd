extends Node2D
var elapsed := 0.
var tip := Vector2.ZERO
var target := Vector2.ZERO
var launch := Vector2.INF
const BLUE := Color("#238edf")
const AQUA := Color("#68e8ff")
const FOAM := Color("#e8ffff")

func ink(c:Color, opacity:float)->Color:
	return Color(c,clampf(opacity,0.,1.))

func draw_drop(p:Vector2, v:Vector2, size:float, opacity:float):
	var d:=v.normalized()
	var n:=d.orthogonal()
	draw_colored_polygon(PackedVector2Array([p-d*size*2.2,p+n*size,p+d*size*.7,p-n*size]),ink(AQUA,opacity))
	draw_circle(p,size*.45,ink(FOAM,opacity),true,-1,true)

var contact:=Vector2.INF

func strand(head:Vector2,d:Vector2,length:float,width:float,phase:float,tint:Color,opacity:float,bend:float):
	var n:=d.orthogonal()
	var pts:=PackedVector2Array()
	var colors:=PackedColorArray()
	for side in [1,-1]:
		for j in 23:
			var f:=float(j if side==1 else 22-j)/22.
			var centre:=head-d*length*f+n*(bend*sin(f*6.0+phase)*sin(PI*f))
			var half_width:=width*pow(1.-f,.75)+.08
			pts.append(centre+n*half_width*float(side))
			colors.append(ink(tint,opacity*(1.-f*.98)))
	draw_polygon(pts,colors)

func shot(origin:Vector2,age:float):
	var flight:=.10
	if age>=flight and not contact.is_finite():contact=target
	var end:=contact if contact.is_finite() else target
	var d:=origin.direction_to(end)
	var head:=origin.lerp(end,minf(1.,age/flight))
	var after:=maxf(0.,age-flight)
	var fade:=1.-smoothstep(0.,.18,after)
	var length:=minf(origin.distance_to(head),97.)*fade
	if length>1.:
		strand(head,d,length,7.1,age*12.,BLUE,fade*.54,3.4)
		strand(head,d,length*.99,3.5,age*12.,AQUA,fade*.96,3.4)
		strand(head,d,length*.85,1.6,age*12.+.2,FOAM,fade*.86,2.6)
	if age<flight:return
	var u:=after/.43
	if u>=1.:return
	var flash:=1.-smoothstep(0.,.17,after)
	if flash>.01:
		for j in range(5,0,-1):
			draw_circle(end,(4.+2.6*j)*(1.+after*4.),ink(AQUA,flash*.10),true,-1,true)
		draw_circle(end,4.8*flash,ink(FOAM,flash),true,-1,true)
	var radius:=4.+22.*(1.-pow(1.-u,3.))
	for j in 4:
		var a:=float(j)*PI*.5+.21
		draw_arc(end,radius,a+.12*u,a+.86-.35*u,14,ink(AQUA,.80*pow(1.-u,1.35)),2.3*(1.-u)+.4,true)
	for j in 13:
		var angle:=TAU*float(j)/13.+.16*sin(j*8.)
		var ray:=Vector2.from_angle(angle)
		var reach:=18.+16.*(.5+.5*sin(j*4.2))
		var pos:=end+ray*(3.+reach*(1.-pow(1.-u,2.7)))+Vector2.DOWN*(13.*u*u)
		var velocity:=ray+Vector2.DOWN*u*.9
		draw_drop(pos,velocity,(2.6+.65*cos(j*2.9))*(1.-.67*u),1.-u*u)


func _draw() -> void:
	var age := elapsed - .50
	if age >= 0.0 and launch.is_finite():
		shot(launch, age)
	elif age >= -.50:
		var u:=clampf(elapsed/.50,0.,1.)
		var gain:=smoothstep(0.,.14,u)
		for k in 4:
			var pts:=PackedVector2Array()
			for j in 15:
				var v:=float(j)/14.
				var angle:=float(k)*TAU/4.+u*5.4+v*1.7
				var radius:=(17.-u*8.)*(1.-v*.79)
				pts.append(tip+Vector2(cos(angle)*radius,sin(angle)*radius*.72))
			draw_polyline(pts,ink(AQUA,gain*(.18+.27*u)),1.1+.9*u,true)
		for shell in range(4,0,-1):draw_circle(tip,(2.+3.0*u)*float(shell)*.52,ink(AQUA,gain*.09),true,-1,true)
		draw_circle(tip,1.+2.3*u,ink(FOAM,gain*(.35+.45*u)),true,-1,true)
