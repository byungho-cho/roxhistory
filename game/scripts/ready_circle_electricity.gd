extends Control
## Original ready electricity, following a circular boundary. No input interception.
var radius := 30.0
var age := 0.0
var tint := Color("ffbc43")
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
func update_ready(active: bool, seconds: float) -> void:
	visible=active;age=seconds
	if active:queue_redraw()
func _draw() -> void:
	_draw_ready_arc(self,Rect2(-Vector2.ONE*radius,Vector2.ONE*radius*2.),radius,age)
func _arc_point(_box:Rect2,r:float,d:float)->Vector2:
	return Vector2.from_angle(d/r-PI*.5)*r
func _ready_arc_heads(seconds:float,perimeter:float)->Array:
	var base:=seconds*1.5/1.72+.05
	return [perimeter*base,perimeter*(base+1./3.),perimeter*(base+2./3.)]
func _draw_ready_arc(layer:Control, box:Rect2, radius:float, age:float)->void:
	var perimeter:=2.0*(box.size.x+box.size.y-4.0*radius)+TAU*radius
	var path:=_closed_ready_arc(box,radius,perimeter,age)
	layer.draw_polyline(path,Color(Color("147fff") if tint==Color("67cfff") else Color("ffab38"),.20),5.2,true)
	layer.draw_polyline(path,Color(Color("67cfff") if tint==Color("67cfff") else Color("ffd66d"),.54),2.1,true)
	layer.draw_polyline(path,Color(Color("d6f6ff") if tint==Color("67cfff") else Color("ffe5a7"),.49),1.0,true)
	for head in _ready_arc_heads(age,perimeter):
		_draw_arc_streak(layer,box,radius,perimeter,head,age+head/perimeter)

func _closed_ready_arc(box:Rect2, radius:float, perimeter:float, age:float)->PackedVector2Array:
	var path:=PackedVector2Array()
	for i in 80:
		var u:=float(i)/80.0
		var d:=perimeter*u
		var tangent:=_arc_point(box,radius,d+.6)-_arc_point(box,radius,d-.6)
		var ripple:=sin(TAU*(u*19.0-age*3.4))*.45+sin(TAU*(u*33.0-age*2.1))*.28
		path.append(_arc_point(box,radius,d)+tangent.normalized().orthogonal()*ripple)
	path.append(path[0])
	return path

func _draw_arc_streak(layer:Control, box:Rect2, radius:float, perimeter:float, head:float, age:float)->void:
	var tip:=Color("e5fcff") if tint==Color("67cfff") else Color("fff2bd")
	var span:=perimeter*.30
	var previous:=_arc_point(box,radius,head-span)
	for j in range(1,19):
		var f:=float(j)/18.0
		var d:=head-span*(1.0-f)
		var point:=_arc_point(box,radius,d)
		var tangent:=_arc_point(box,radius,d+.6)-_arc_point(box,radius,d-.6)
		var jag:=sin(float(j)*7.5+age*13.0)*lerpf(1.7,.45,f)*sin(f*PI)
		point+=tangent.normalized().orthogonal()*jag
		var power:=smoothstep(0.0,.75,f)
		layer.draw_line(previous,point,Color(tint,.12*power),7.5,true)
		layer.draw_line(previous,point,Color(tint,.55*power),3.6,true)
		layer.draw_line(previous,point,Color(tip,power),1.65,true)
		previous=point
	var tip_normal:=(_arc_point(box,radius,head+.6)-_arc_point(box,radius,head-.6)).normalized().orthogonal()
	var fork:=previous+tip_normal*4.1
	layer.draw_line(previous,fork,Color(tint,.72),2.4,true)
	layer.draw_circle(previous,3.2,Color(tint,.28),true,-1,true)
	layer.draw_circle(previous,1.55,tip,true,-1,true)
