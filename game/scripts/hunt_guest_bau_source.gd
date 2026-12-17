extends Control
## Approved Bau battle presentation. No laboratory opponents, controls or duplicate legacy set.
const Camera=preload("res://scripts/battlefield_camera.gd")
const HuntArt=preload("res://scripts/hunt_match_art.gd")
const Context=preload("res://scripts/combat_presentation_context.gd")
const Targets=preload("res://scripts/combat_effect_targets.gd")
const ApprovedV38=preload("res://scripts/retouch170/pres59.gd")
const BODY=preload("res://scripts/bau18/Bau-Battle14.glb")
const GEAR=preload("res://scripts/bau18/Gear.tscn")
const VIEW=Vector2(960,540)
const CAMERA_AIM=Vector3(.53,.48,-.26)
const ACTOR_SCALE=.79
var app:Node
var view:=Context.new()
var field:=Control.new()
var actor:=Node3D.new()
var camera:=Camera3D.new()
var render_viewport:SubViewport
var shadow:=Node2D.new()
var animator:AnimationPlayer
var rig:Skeleton3D
var gear:Node3D
var spine:int
var spine_offset:Transform3D
var rest_totem:Transform3D
var hands:Array[int]=[]
var last_age:=0.
var model:Node3D
var effects:Targets
var approved:ApprovedV38
var motion:=""


func _setup_actor() -> void:
	var viewport := SubViewport.new()
	render_viewport = viewport
	effects = Targets.new()
	viewport.size = Vector2i(VIEW)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(viewport)
	field.add_child(shadow)
	field.add_child(effects.under)
	shadow.scale = Vector2(1.0, .4)
	shadow.draw.connect(func(): shadow.draw_circle(Vector2.ZERO, 28.0, Color(.19, .13, .07, .25), true, -1.0, true))
	HuntArt.picture(field, viewport.get_texture(), Rect2(Vector2.ZERO, VIEW))
	field.add_child(effects)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("fffaf2")
	environment.environment.ambient_light_energy = .60
	viewport.add_child(environment)
	for spec: Array in [[Vector3(-48, -35, 0), .64], [Vector3(-32, 135, 0), .33]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = spec[0]
		light.light_energy = spec[1]
		viewport.add_child(light)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 9.5
	viewport.add_child(camera)
	Camera.orbit(camera,CAMERA_AIM,10.0)
	camera.current = true
	viewport.add_child(actor)
	actor.rotation.y = deg_to_rad(126.6)
	actor.scale = Vector3.ONE * ACTOR_SCALE
	model=BODY.instantiate()
	actor.add_child(model)
	rig=model.find_children("*","Skeleton3D",true,false)[0]
	animator=model.find_children("*","AnimationPlayer",true,false)[0]
	preload("res://scripts/retouch170/clips.gd").bind(animator,rig,preload("res://scripts/retouch170/bau.res"),false)
	animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for m:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var original=m.mesh.surface_get_material(0)
		if m.name=="Smile":
			var smile=original.duplicate()
			smile.cull_mode=BaseMaterial3D.CULL_DISABLED
			smile.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			m.material_override=smile
		else:
			var ink:=ShaderMaterial.new()
			if str(m.name).ends_with("Palm"):
				ink.shader=preload("res://scripts/bau18/Bau-Palm.gdshader")
			else:
				ink.shader=preload("res://scripts/bau18/Bau-Body.gdshader")
				ink.set_shader_parameter("cloth",original.albedo_texture)
			m.material_override=ink
	prep28()
	gear=GEAR.instantiate()
	model.add_child(gear)
	rest_totem=gear.get_meta("rest")
	spine=rig.find_bone("Spine")
	hands=[rig.find_bone("RightHand"),rig.find_bone("LeftHand")]
	# The old carry meshes were authored relative to the hips, not the floor.
	spine_offset=rig.get_bone_global_rest(spine).affine_inverse()*Transform3D(Basis.IDENTITY,Vector3(.047,.95248,0))

func palm(index:int,offset:=.09)->Vector3:
	return rig.to_global(rig.get_bone_global_pose(hands[index])*Vector3(0,offset,0))

func _set_pose(clip:String,phase:float)->void:
	if animator.assigned_animation!=clip:
		animator.play(clip,.10 if animator.is_playing() else 0.)
		last_age=0.
	var length:=animator.current_animation_length
	var at:=maxf(0.,phase)
	if clip in ["Ready","01_Idle","06_Walk","07_Run"]:at=fposmod(at,length)
	animator.advance(maxf(0.,phase-last_age))
	animator.seek(minf(at,length),true)
	last_age=phase
	apply28(clip,at)
	rig.force_update_all_bone_transforms()
	gear.global_transform=rig.global_transform*rig.get_bone_global_pose(spine)*spine_offset

var palms28={}
var clips28={}
func prep28():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/retouch170/palms28.json"))
	clips28=data
	for node in model.find_children("*","MeshInstance3D",true,false):
		var k=String(node.name)
		if not data.has(k):continue
		var arrays=node.mesh.surface_get_arrays(0)
		var rest=arrays[Mesh.ARRAY_VERTEX]
		var points=[]
		for v in data[k][0]:points.append(Vector3(v[0],v[1],v[2]))
		var order=[]
		var err=0.
		for x in rest:
			var at=0
			var dist=INF
			for j in points.size():
				var d=x.distance_squared_to(points[j])
				if d<dist:
					dist=d
					at=j
			order.append(at)
			err=maxf(err,sqrt(dist))
		print("PALM ",k," ",err)
		assert(err<.001)
		var mesh=ArrayMesh.new()
		mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
		var morphs=[]
		for i in [1,2]:
			mesh.add_blend_shape("Spread" if i==1 else "Cup")
			var target=[]
			target.resize(Mesh.ARRAY_MAX)
			var pos=PackedVector3Array()
			for n in order:
				var u=data[k][i][n]
				pos.append(Vector3(u[0],u[1],u[2]))
			target[Mesh.ARRAY_VERTEX]=pos
			var normals=PackedVector3Array()
			normals.resize(pos.size())
			var ix=arrays[Mesh.ARRAY_INDEX]
			for q in range(0,ix.size(),3):
				var a=ix[q];var b=ix[q+1];var c=ix[q+2]
				var nn=(pos[c]-pos[a]).cross(pos[b]-pos[a])
				for j in [a,b,c]:normals[j]+=nn
			for n in normals.size():
				normals[n]=normals[n].normalized()
				if normals[n].dot(arrays[1][n])<0:normals[n]=-normals[n]
			target[Mesh.ARRAY_NORMAL]=normals
			target[Mesh.ARRAY_TANGENT]=arrays[Mesh.ARRAY_TANGENT]
			morphs.append(target)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,morphs)
		node.mesh=mesh
		palms28[k]=node
func apply28(clip,t):
	for k in palms28:
		var v=Vector2.ZERO
		if clips28.has(clip):
			var ar=clips28[clip][k]
			var a=clampf(t*60.,0.,ar.size()-1)
			var n=int(a)
			var st=ar[n];var en=ar[mini(n+1,ar.size()-1)]
			v=Vector2(st[0],st[1]).lerp(Vector2(en[0],en[1]),a-n)
		palms28[k].set_blend_shape_value(0,v.x)
		palms28[k].set_blend_shape_value(1,v.y)