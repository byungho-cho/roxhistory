extends Node2D
# One verdict for the current footprint. Distance only changes opacity.
const RINGS:=2
const TILE:=[Vector2(0,-30.5),Vector2(61,0),Vector2(0,30.5),Vector2(-61,0)]
var tile:=PackedVector2Array(TILE)
var edge:=PackedVector2Array([TILE[0],TILE[1],TILE[2],TILE[3],TILE[0]])
var span:=0
var allowed:=false

func reset()->void:
	hide()

func show_result(kind:String,at:Vector2,valid:bool)->void:
	position=at+VillageLayout.offset_for(kind)
	var side:=VillageLayout.lot_span(kind)
	if span!=side or allowed!=valid:
		span=side
		allowed=valid
		queue_redraw()
	show()

func _draw()->void:
	if span==0:return
	var fill:=Color("1477db") if allowed else Color("d53430")
	var border:=Color("095ba1") if allowed else Color("b53324")
	for layer in RINGS:
		var radius:=span/2+1+layer*2
		fill.a=.21 if layer==0 else .09
		border.a=.41 if layer==0 else .18
		for x in range(-radius,radius+1,2):
			for y in range(-radius,radius+1,2):
				if maxi(absi(x),absi(y))!=radius:continue
				draw_set_transform(VillageLayout.AXIS_X*x+VillageLayout.AXIS_Y*y)
				draw_colored_polygon(tile,fill)
				draw_polyline(edge,border,1.55 if layer==0 else 1.15,true)
	draw_set_transform(Vector2.ZERO)
