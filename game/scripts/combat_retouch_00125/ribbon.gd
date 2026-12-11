extends RefCounted
## Same approved cross-ribbon gradient, one indexed draw per ribbon instead of
## hundreds of tiny CanvasItem commands. Explicit triangles reject zero-area tips.
static func draw(canvas:Node2D,points:PackedVector2Array,widths:PackedFloat32Array,alphas:PackedFloat32Array,color:Color,bands:int)->void:
	var vertices:=PackedVector2Array();var colors:=PackedColorArray();var indices:=PackedInt32Array()
	for i in points.size()-1:
		if points[i].distance_squared_to(points[i+1])<.0001:continue
		var side:=points[i].direction_to(points[i+1]).orthogonal()
		for band in bands:
			var l:float=-1.+float(band)*2./bands;var r:float=l+2./bands
			var quad:=PackedVector2Array([points[i]+side*widths[i]*l,points[i+1]+side*widths[i+1]*l,points[i+1]+side*widths[i+1]*r,points[i]+side*widths[i]*r])
			var start:=vertices.size();vertices.append_array(quad)
			for v in [Vector2(l,alphas[i]),Vector2(l,alphas[i+1]),Vector2(r,alphas[i+1]),Vector2(r,alphas[i])]:
				var c:=color;c.a*=pow(maxf(0.,1.-absf(v.x)),1.45)*v.y;colors.append(c)
			for triangle in [[0,1,2],[0,2,3]]:
				if absf((quad[triangle[1]]-quad[triangle[0]]).cross(quad[triangle[2]]-quad[triangle[0]]))<.0001:continue
				for index in triangle:indices.append(start+index)
	if not indices.is_empty():RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,vertices,colors)
