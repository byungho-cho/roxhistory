extends Node2D
var start:=Vector2.ZERO
var end:=Vector2.ZERO
var fraction:=-1.
var trail_age:=1.
var marks:Array=[]
func sweep(a:Vector2,b:Vector2,t:float)->void:
	start=a
	end=b
	fraction=t
	trail_age=0.
	queue_redraw()
func mark(at:Vector2,ally:bool)->void:
	marks.append([at,ally,0.])
	queue_redraw()
func clear() -> void:
	fraction = -1.0
	marks.clear()
	queue_redraw()

func _process(delta:float)->void:
	trail_age+=delta
	for m in marks:m[2]+=delta
	while marks.size() and marks[0][2]>.16:marks.pop_front()
	queue_redraw()
func _draw()->void:
	if fraction>=0. and trail_age<.09 and start.distance_to(end)>1.:
		var head:=start.lerp(end,fraction)
		var tail:=start.lerp(end,maxf(0.,fraction-.46))
		var n:=start.direction_to(end).orthogonal()
		var mid:=head.lerp(tail,.58)
		if head.distance_to(tail)>1.:
			draw_colored_polygon(PackedVector2Array([tail,mid+n*2.5,head,mid-n*1.2]),Color(.61,.91,1.,.82*(1.-trail_age/.09)))
	for m in marks:
		var age:float=m[2]/.16
		var color:=Color(.96,.80,.64) if m[1] else Color(.78,.94,1.)
		color.a=(1.-age)*.85
		for v in [Vector2(.87,-.49),Vector2(-.66,-.72),Vector2(.07,1.)]:
			draw_line(m[0]+v*(1.+age*6.),m[0]+v*(6.+age*9.),color,1.6,true)
