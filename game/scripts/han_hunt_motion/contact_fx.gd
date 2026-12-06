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
	# The travelling needle is removed; weapon arcs and contact marks remain.
	for m in marks:
		var age:float=m[2]/.16
		var color:=Color(.96,.80,.64) if m[1] else Color(.78,.94,1.)
		color.a=(1.-age)*.85
		for v in [Vector2(.87,-.49),Vector2(-.66,-.72),Vector2(.07,1.)]:
			draw_line(m[0]+v*(1.+age*6.),m[0]+v*(6.+age*9.),color,1.6,true)
