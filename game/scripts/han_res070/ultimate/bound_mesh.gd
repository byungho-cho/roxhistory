extends MeshInstance2D
# The original atlas stays intact. This mesh reshapes the waist and tail before
# stretching only the blade beyond its guard, in the same coordinate system.
const COLS:=65
const ROWS:=59
const WAIST=[Vector2(280,350),Vector2(336,355),Vector2(212,347),Vector2(258,357),Vector2(280,346),Vector2(343,358),Vector2(243,343),Vector2(277,350)]
const TAIL=[Vector2(216,554),Vector2(283,562),Vector2(145,530),Vector2(217,540),Vector2(209,555),Vector2(298,562),Vector2(177,551),Vector2(233,548)]
const HILT=[Vector2(428,239),Vector2(233,126),Vector2(429,267),Vector2(429,386)]
const TIP=[Vector2(507,8),Vector2(27,25),Vector2(653,211),Vector2(645,496)]
var textures:Array[Texture2D]=[]
var source:=PackedVector2Array()
var uv:=PackedVector2Array()
var ix:=PackedInt32Array()
var actual_tip:=Vector2.ZERO
var blade_ratio:=1.

var use_atlas := false
func setup(folder:String,reverse_cut:bool,atlas:=false):
	use_atlas=atlas
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var names:=["../guardian.png"]
	if reverse_cut:names.append("backswing.png")
	for name in names:
		if use_atlas:
			textures.append(load(folder.path_join(name)) as Texture2D)
			continue
		var sheet:=(load(folder.path_join(name)) as Texture2D).get_image()
		var cell:=Vector2i(sheet.get_size()/2)
		for j in 4:
			var im:=sheet.get_region(Rect2i(Vector2i(j%2,j/2)*cell,cell))
			im.generate_mipmaps()
			textures.append(ImageTexture.create_from_image(im))
	for y in ROWS+1:
		for x in COLS+1:
			var st:=Vector2(float(x)/COLS,float(y)/ROWS)
			uv.append(st)
			source.append(st*Vector2(656.,599.))
			if x<COLS and y<ROWS:
				var i:=y*(COLS+1)+x
				ix.append_array(PackedInt32Array([i,i+1,i+COLS+1,i+1,i+COLS+2,i+COLS+1]))

func pose(shot:int,back:Vector2,t:float,blade_vector:Vector2=Vector2.ZERO,thickness:float=1.):
	if use_atlas:
		texture=textures[shot/4]
		material.set_shader_parameter("tile",Vector2(shot%2,(shot/2)%2))
	else:
		texture=textures[shot]
	var waist:Vector2=WAIST[shot]
	var tail:Vector2=TAIL[shot]
	var lock:Vector2=get_parent().transform.affine_inverse()*back
	var verts:=PackedVector3Array()
	var torso_weights:=PackedColorArray()
	var hilt:=Vector2.ZERO
	var axis:=Vector2.RIGHT
	var length:=1.
	if shot<4:
		hilt=HILT[shot]
		var original:Vector2=TIP[shot]-hilt
		length=original.length()
		axis=original.normalized()
		if blade_vector==Vector2.ZERO:blade_vector=original
		actual_tip=get_parent().transform*(hilt-waist+blade_vector)
		blade_ratio=blade_vector.length()/length
	for p in source:
		var v:=p-waist
		var height:=smoothstep(waist.y-137.,tail.y,p.y)
		var mid:=lerpf(waist.x,tail.x,height)
		var dist:=p.x-mid
		var body_mask:=1.-smoothstep(128.,222.,absf(dist))
		var shoulders:=exp(-pow((p.y-(waist.y-161.))/73.,2.))
		v.x+=body_mask*shoulders*dist*.24
		var taper:=smoothstep(waist.y-114.,tail.y-15.,p.y)
		var wave:=sin(PI*height)*sin(t*3.+height*4.)*12.
		var slim:=(mid-waist.x)*(1.-height)+dist*(1.-.72*taper)+wave
		var toward:=smoothstep(waist.y-58.,tail.y,p.y)
		v.x=lerpf(v.x,slim+toward*lock.x,body_mask*height+body_mask*(1.-height)*.28*taper)
		v.y+=body_mask*toward*(lock.y-(tail.y-waist.y))
		if shot<4:
			var rel:=p-hilt
			var along:=rel.dot(axis)
			var side:=rel.dot(axis.orthogonal())
			var mask:=smoothstep(-4.,20.,along)*(1.-smoothstep(83.,129.,absf(side)))
			var new_pos:=hilt-waist+blade_vector*(along/length)+blade_vector.normalized().orthogonal()*side*thickness
			v=v.lerp(new_pos,mask)
		# Mark the skirt and torso separately from each pose's crossing blade.
		var blade_start:Vector2
		var blade_tip:Vector2
		if shot<4:
			blade_start=HILT[shot]
			blade_tip=TIP[shot]
		else:
			blade_start=[Vector2(413,409),Vector2(186,380),Vector2(468,204),Vector2(462,115)][shot-4]
			blade_tip=[Vector2(643,508),Vector2(44,451),Vector2(638,67),Vector2(643,4)][shot-4]
		var d:=p-blade_start
		var dir:=blade_start.direction_to(blade_tip)
		var weapon:=smoothstep(-15.,12.,d.dot(dir))*(1.-smoothstep(62.,88.,absf(d.dot(dir.orthogonal()))))
		var elbows:=[Vector2(313,279),Vector2(333,210),Vector2(294,281),Vector2(317,318),Vector2(343,300),Vector2(296,264),Vector2(321,229),Vector2(315,215)]
		var grip:=blade_start-dir*17.
		var arm_pt:=Geometry2D.get_closest_point_to_segment(p,elbows[shot],grip)
		var hand_mask:=1.-smoothstep(52.,78.,p.distance_to(arm_pt))
		var weapon_pt:=Geometry2D.get_closest_point_to_segment(p,grip,blade_tip)
		weapon=maxf(weapon,1.-smoothstep(58.,84.,p.distance_to(weapon_pt)))
		var cloth:=smoothstep(waist.y-103.,waist.y+16.,p.y)*(1.-maxf(weapon,hand_mask))
		var bind:=smoothstep(waist.y-85.,waist.y+105.,p.y)*cloth
		var centerline:=v.lerp(Vector2(lock.x+(p.x-mid)*.19,v.y),.76*bind)
		verts.append(Vector3(centerline.x,centerline.y,0.))
		torso_weights.append(Color(cloth,1.,1.,1.))
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=verts
	arr[Mesh.ARRAY_COLOR]=torso_weights
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_INDEX]=ix
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	mesh=m
