extends RefCounted
# Sample the original cross-section at texel centers. Keep a center vertex
# so a taper cannot shift the bright ridge away from the missile path.
static var profiles := {}

static func prepare(bands:int)->Texture2D:
	if not profiles.has(bands):
		var image:=Image.create(bands+1,1,false,Image.FORMAT_RGBA8)
		for k in bands+1:
			var weight:=pow(maxf(0.,1.-absf(2.*k/bands-1.)),1.45)
			image.set_pixel(k,0,Color(1.,1.,1.,weight))
		profiles[bands]=ImageTexture.create_from_image(image)
	return profiles[bands]

static func draw(canvas:Node2D,points:PackedVector2Array,widths:PackedFloat32Array,alphas:PackedFloat32Array,color:Color,bands:int)->void:
	if points.size()<2 or bands<=0 or color.a<=0.:return
	var texture:=prepare(bands)
	var half_span:=.5*bands/(bands+1)
	var uv:=PackedVector2Array()
	var vertices:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var capacity:=(points.size()-1)*6
	vertices.resize(capacity)
	colors.resize(capacity)
	uv.resize(capacity)
	indices.resize((points.size()-1)*12)
	var v:=0
	var j:=0
	var step:=2./bands
	for i in points.size()-1:
		if alphas[i]<=0. and alphas[i+1]<=0.:continue
		var a:=points[i]
		var b:=points[i+1]
		var length:=a.distance_to(b)
		if length<.01:continue
		# Cross products of the two triangles reduce to length * end width.
		var left:=length*absf(widths[i])*step>=.0001
		var right:=length*absf(widths[i+1])*step>=.0001
		if not left and not right:continue
		var normal:=(b-a).orthogonal()/length
		var wa:=normal*widths[i]
		var wb:=normal*widths[i+1]
		var ca:=color.a*alphas[i]
		var cb:=color.a*alphas[i+1]
		for k in 3:
			var offset:=k-1.
			uv[v]=Vector2(.5+offset*half_span,.5)
			uv[v+1]=uv[v]
			vertices[v]=a+wa*offset
			vertices[v+1]=b+wb*offset
			colors[v]=Color(color,ca)
			colors[v+1]=Color(color,cb)
			if k<2:
				if right:
					indices[j]=v
					indices[j+1]=v+1
					indices[j+2]=v+3
					j+=3
				if left:
					indices[j]=v
					indices[j+1]=v+3
					indices[j+2]=v+2
					j+=3
			v+=2
	if j==0:return
	vertices.resize(v)
	colors.resize(v)
	indices.resize(j)
	uv.resize(v)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,vertices,colors,uv,PackedInt32Array(),PackedFloat32Array(),texture.get_rid())
