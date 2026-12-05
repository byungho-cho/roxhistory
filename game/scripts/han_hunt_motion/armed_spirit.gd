extends Node2D
# Pose-space deformation keeps both forearms attached as they pull the hilt away from the hip.
const N=38
const M=35
const SIZE=Vector2(656,599)
const WAIST=Vector2(212,347)
const HAND=Vector2(416,263)
const HIP_HILT=Vector2(270,352)
var image:Texture2D
var blade:Texture2D
var mesh_body=MeshInstance2D.new()
var steel=Sprite2D.new()
var uv=PackedVector2Array()
var grid=PackedVector2Array()
var idx=PackedInt32Array()
var pull:=0.
var sweep:=0.
var sheen:=0.
var mouth:=Vector2.ZERO
func setup(sheet:Image):
	var size=Vector2i(sheet.get_size()/2)
	var cell=sheet.get_region(Rect2i(Vector2i(0,size.y),size))
	cell.resize(656,599,Image.INTERPOLATE_LANCZOS)
	var edge=cell.duplicate()
	# Separate the exposed blade and guard from the gauntlets, preserving the source painting.
	for y in cell.get_height():
		for x in cell.get_width():
			var boundary=418.-8.*sin(clampf((y-245.)/79.,0.,1.)*PI)
			var mask=smoothstep(boundary-1.,boundary+1.,x)*smoothstep(175.,210.,y)*(1.-smoothstep(321.,350.,y))
			var c=cell.get_pixel(x,y)
			edge.set_pixel(x,y,Color(c,c.a*mask))
			cell.set_pixel(x,y,Color(c,c.a*(1.-mask)))
	cell.generate_mipmaps()
	edge.generate_mipmaps()
	image=ImageTexture.create_from_image(cell)
	blade=ImageTexture.create_from_image(edge)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	steel.texture=blade
	steel.centered=false
	steel.offset=-HAND
	add_child(steel)
	add_child(mesh_body)
	mesh_body.texture=image
	for y in M+1:
		for x in N+1:
			var st=Vector2(x/float(N),y/float(M))
			uv.append(st)
			grid.append(st*SIZE)
			if x<N and y<M:
				var i=y*(N+1)+x
				idx.append_array(PackedInt32Array([i,i+1,i+N+1,i+1,i+N+2,i+N+1]))
func sample(frame:int):
	pull=smoothstep(25.,31.,frame)
	sweep=smoothstep(29.,36.,frame)
	var lead=smoothstep(26.,33.,frame)*(1.-smoothstep(37.,49.,frame))
	var drag=smoothstep(31.,38.,frame)*(1.-smoothstep(40.,53.,frame))
	var settle=smoothstep(46.,53.,frame)*(1.-smoothstep(53.,63.,frame))
	var relax=smoothstep(53.,69.,frame)
	var rest=HIP_HILT-WAIST
	var axis=Vector2(-.92,.39).normalized()
	var hand=rest-axis*(78.*pull)+Vector2(48.,-77.)*sweep+Vector2(-20.,18.)*relax
	mouth=rest+axis*10
	var delta=hand-(HAND-WAIST)
	var verts=PackedVector3Array()
	var colors=PackedColorArray()
	var tail_fade=smoothstep(37.,49.,frame)
	for p in grid:
		# Shoulders and chest stay solid while the forearms pivot back toward the belt.
		var across=smoothstep(115.,403.,p.x)
		var arm_band=smoothstep(145.,212.,p.y)*(1.-smoothstep(298.,353.,p.y))
		var weight=across*arm_band
		var flex=sin(PI*weight)*Vector2(-13.,17.)*(1.-sweep)
		var shoulder=1.-smoothstep(195.,330.,p.y)
		var tail=smoothstep(355.,550.,p.y)
		var v=p-WAIST+delta*weight+flex
		v+=Vector2(18.,-6.)*shoulder*lead*(1.-weight)
		v+=Vector2(-54.,-16.)*tail*drag+Vector2(12.,3.)*tail*settle
		verts.append(Vector3(v.x,v.y,0.))
		colors.append(Color(1.,1.,1.,1.-tail_fade*smoothstep(338.,510.,p.y)))
	var a=[];a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=verts;a[Mesh.ARRAY_COLOR]=colors;a[Mesh.ARRAY_TEX_UV]=uv;a[Mesh.ARRAY_INDEX]=idx
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh_body.mesh=mesh
	steel.position=hand
	var blade_angle=lerpf(2.73,-.19,smoothstep(29.,36.,frame))+.11*smoothstep(40.,49.,frame)+.17*relax
	steel.rotation=blade_angle+.10
	steel.scale=Vector2(lerpf(.025,1.,pull),lerpf(.57,1.,pull))
	steel.visible=pull>.01
	sheen=.4+.6*sweep
	queue_redraw()
func _draw():
	var axis=Vector2(-.92,.39).normalized()
	var n=axis.orthogonal()
	var tip=mouth+axis*192.
	draw_colored_polygon(PackedVector2Array([mouth-n*11.,mouth+n*11.,tip+n*5.,tip+axis*5.,tip-n*6.]),Color("#1c4473"))
	draw_line(mouth-n*8.,tip-n*5.,Color("#72cbec"),4.,true)
	draw_line(mouth+n*9.,tip+n*5.,Color("#427ea8"),3.,true)
	for t in [.025,.11,.84,.965]:
		var p=mouth.lerp(tip,t)
		var r=lerpf(11.,6.,t)
		draw_line(p-n*r,p+n*r,Color("#a0deec"),5.,true)
