extends RefCounted
## Untextured, feathered strokes in painter order. One submission per canvas transform.
var points := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()

func stroke(path:PackedVector2Array, width:float, ink:Color) -> void:
	if ink.a <= 0.0 or path.size() < 2:return
	var half_width := width * .5
	var edge := minf(.55,half_width)
	var clear := Color(ink,0.)
	for i in path.size():
		var tangent := path[mini(i+1,path.size()-1)] - path[maxi(i-1,0)]
		var normal := tangent.normalized().orthogonal()
		var outer := normal * (half_width+edge)
		var inner := normal * (half_width-edge)
		var p := path[i]
		var base := points.size()
		points.append_array(PackedVector2Array([p-outer,p-inner,p+inner,p+outer]))
		colors.append_array(PackedColorArray([clear,ink,ink,clear]))
		if i == 0:continue
		for k in 3:
			var j := base+k
			indices.append_array(PackedInt32Array([j-4,j-3,j,j,j-3,j+1]))

func star(center:Vector2, radius:Vector2, angle:float, count:int, ratio:float, ink:Color) -> void:
	var base := points.size()
	points.append(center)
	colors.append(ink)
	for i in count:
		var offset := Vector2.from_angle(angle+TAU*i/count)*radius
		points.append(center+offset*(1. if i%2==0 else ratio))
		colors.append(ink)
		indices.append_array(PackedInt32Array([base,base+i+1,base+(i+1)%count+1]))

func submit(layer:CanvasItem) -> void:
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(layer.get_canvas_item(), indices, points, colors)
