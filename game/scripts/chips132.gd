extends Node2D
const DUST=preload("res://assets/ui/d0019/ground-dust-soft.png")
var age:=1.
var dir:=1.
var tap:=0
func emit_at(point:Vector2,side:float,n:int)->void:
	visibility_layer=2
	z_index=2
	age=0.
	position=point
	dir=side
	tap=n
	set_process(true)
	queue_redraw()
func _process(dt:float)->void:
	age+=dt
	if age>=.55:set_process(false)
	queue_redraw()
func _draw()->void:
	var t:=minf(age/.55,1.)
	if t>=1.:return
	for i in 3:
		var p:=Vector2(dir*t*(i-1)*28.,-t*(i+1)*7.)
		var sz:=Vector2(1.,.62)*(16.+42.*sqrt(t))
		draw_texture_rect(DUST,Rect2(p-sz*.5,sz),false,Color(1.,.88,.67,.52*(1.-t)*(1.-t)))
	if tap==0:return
	for i in 5:
		var p:=Vector2(dir*(i-1)*12.*t,85.*t*t-(40.+13.*((i+tap)%4))*t)
		var d:=Vector2.from_angle(i*2.1+dir*t*6.)*2.6
		draw_line(p-d,p+d,Color(1.,.81,.41,1.-smoothstep(.25,.88,t)),2.,true)
