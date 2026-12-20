extends Node2D

# Local translucent quads. Rendered only while the variant is gathering.
var rig:Skeleton3D
var bear:bool
var bones:Array[int]=[]
var sparks:Array[ColorRect]=[]
var veil:ColorRect
var amplitude:=0.

func setup(scene:Node,is_bear:bool)->void:
	hide()
	bear=is_bear
	rig=scene.find_children("*","Skeleton3D",true,false)[0]
	for key in (["mitt.L","mitt.R"] if bear else ["Axe"]):
		var idx:=rig.find_bone(key)
		if idx>=0:bones.append(idx)

func make_quad(shader:Shader,extent:Vector2)->ColorRect:
	var quad:=ColorRect.new()
	quad.mouse_filter=Control.MOUSE_FILTER_IGNORE
	quad.z_as_relative=false
	quad.material=ShaderMaterial.new()
	quad.material.shader=shader
	quad.size=extent
	add_child(quad)
	return quad

func sync(b,actor,marked:bool,age:float,contact:float)->void:
	amplitude=0.
	if not marked or b==null:
		hide()
		return
	var gate:float=b.URAM_GUARD_EARLIEST
	amplitude=smoothstep(.015,.24,age)*smoothstep(gate,gate+.16,contact-age)
	if amplitude<=.001:
		hide()
		return
	if veil==null:
		veil=make_quad(preload("charged_halo.gdshader"),Vector2(258,172) if bear else Vector2(129,134))
		for i in bones.size():
			sparks.append(make_quad(preload("weapon_glow.gdshader"),Vector2.ONE*(50. if bear else 74.)))
	show()
	veil.z_index=actor.z_index-1
	veil.position=actor.position-veil.size*Vector2(.51,.83 if bear else .87)
	veil.material.set_shader_parameter("gain",amplitude*(.8+.2*smoothstep(.15,1.3,age)))
	veil.material.set_shader_parameter("phase",age)
	for i in bones.size():
		var pose:Transform3D=rig.global_transform*rig.get_bone_global_pose(bones[i])
		var at:Vector2=b._project_actor_point(actor,pose*(Vector3.ZERO if bear else Vector3(0,.64,0)))
		var spark:=sparks[i]
		spark.z_index=580
		spark.position=at-spark.size*.5
		spark.material.set_shader_parameter("gain",amplitude*(.70 if bear else .96))
		spark.material.set_shader_parameter("phase",age)
