extends RefCounted
## Preserve particle order while drawing glow sprites and solid faces together.
## The radial textures used here have an opaque white center.
const CENTER := Vector2(.5,.5)
var points := PackedVector2Array()
var colors := PackedColorArray()
var uv := PackedVector2Array()
var indices := PackedInt32Array()

func quad(a:Vector2,b:Vector2,c:Vector2,d:Vector2,ink:Color,glow:=false)->void:
	var j:=points.size()
	points.append_array(PackedVector2Array([a,b,c,d]))
	colors.append_array(PackedColorArray([ink,ink,ink,ink]))
	if glow:
		uv.append_array(PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]))
	else:
		uv.append_array(PackedVector2Array([CENTER,CENTER,CENTER,CENTER]))
	indices.append_array(PackedInt32Array([j,j+1,j+2,j,j+2,j+3]))

func halo(p:Vector2,r:Vector2,ink:Color)->void:
	if ink.a<=0.:return
	var offset:=Vector2(r.x,-r.y)
	quad(p-r,p+offset,p+r,p-offset,ink,true)

func shard(a:Vector2,b:Vector2,c:Vector2,ink:Color)->void:
	var j:=points.size()
	points.append_array(PackedVector2Array([a,b,c]))
	colors.append_array(PackedColorArray([ink,ink,ink]))
	uv.append_array(PackedVector2Array([CENTER,CENTER,CENTER]))
	indices.append_array(PackedInt32Array([j,j+1,j+2]))

func ray(a:Vector2,b:Vector2,ink:Color,width:float)->void:
	if width<=0. or ink.a<=0. or a==b:return
	var n:=a.direction_to(b).orthogonal()
	var half_width:=width*.5
	var edge:=minf(.5,half_width)
	var outer:=n*(half_width+edge)
	var inner:=n*(half_width-edge)
	var clear:=Color(ink,0.)
	var j:=points.size()
	points.append_array(PackedVector2Array([a-outer,b-outer,a-inner,b-inner,a+inner,b+inner,a+outer,b+outer]))
	colors.append_array(PackedColorArray([clear,clear,ink,ink,ink,ink,clear,clear]))
	for i in 8:uv.append(CENTER)
	for i in 3:
		indices.append_array(PackedInt32Array([j,j+1,j+2,j+2,j+1,j+3]))
		j+=2

func flush(canvas:CanvasItem,texture:Texture2D)->void:
	if indices.is_empty():return
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,points,colors,uv,PackedInt32Array(),PackedFloat32Array(),texture.get_rid())
	points.clear()
	colors.clear()
	uv.clear()
	indices.clear()
