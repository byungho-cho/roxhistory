extends Control
## Shared feedback above both the face and the enlarged ultimate, never an input owner.
var amount:=0.0
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
func sample(seconds:float,living:bool)->void:
	amount=clampf(seconds/.24,0.,1.) if living else 0.
	visible=amount>0.
	if visible:queue_redraw()
func _draw()->void:
	var strength:=sin(PI*amount)
	draw_circle(Vector2(176,87),71.,Color(1.,.75,.61,.12*strength),true,-1.,true)
	draw_arc(Vector2(176,87),71.,0.,TAU,96,Color(1.,.30,.16,.8*strength),3.,true)
