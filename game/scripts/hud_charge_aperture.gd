extends Control
## The reference's thin aperture outline, not a button border or input target.
var radius:=30.0
var progress:=0.0
func _ready()->void:
	mouse_filter=MOUSE_FILTER_IGNORE
func sample(value:float,enabled:bool)->void:
	progress=clampf(value,0.,1.)
	visible=enabled and progress>0. and progress<1.
	if visible:queue_redraw()
func _draw()->void:
	draw_arc(Vector2.ZERO,radius*progress,0.,TAU,96,Color(1.,1.,1.,.4),.85,true)
