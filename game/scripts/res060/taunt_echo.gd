extends RefCounted
var burst:=MeshInstance3D.new()
var burst_material:=ShaderMaterial.new()
var echo:Node3D
var core_material:=ShaderMaterial.new()
var echo_materials:Array[StandardMaterial3D]=[]
var opacity_base:Array[float]=[]
func attach(shield:Node3D, stage:Node3D):
	echo=shield.duplicate(0) as Node3D
	echo.name="BashShieldEcho"
	stage.add_child(echo)
	echo.hide()
	for part in echo.find_children("*","MeshInstance3D",true,false):
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in part.mesh.get_surface_count():
			var source=part.get_active_material(i) as StandardMaterial3D
			assert(source!=null)
			var mat=source.duplicate() as StandardMaterial3D
			mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.cull_mode=BaseMaterial3D.CULL_BACK
			part.set_surface_override_material(i,mat)
			echo_materials.append(mat)
			opacity_base.append(mat.albedo_color.a)
	assert(not echo_materials.is_empty())
	# Front of the domed hide. Keep the lacing and bone in their original materials.
	var glow=MeshInstance3D.new()
	glow.name="Center_Ember"
	var patch=QuadMesh.new()
	patch.size=Vector2(.49,.72)
	glow.mesh=patch
	glow.position=Vector3(0.,0.,.040)
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader=Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
uniform vec4 ember : source_color;
uniform float power;
uniform float flash;
void fragment(){
	float weight=1.0-smoothstep(0.04,0.98,length((UV-vec2(0.5))*2.0));
	ALBEDO=mix(ember.rgb,vec3(1.0,.54,.16),flash*.8);
	ALPHA=power*weight*weight;
}"""
	core_material.shader=shader
	core_material.set_shader_parameter("ember",Color8(214,58,6,255))
	core_material.render_priority=1
	glow.material_override=core_material
	echo.add_child(glow)
	var area:=QuadMesh.new()
	area.size=Vector2.ONE*2.15
	burst.mesh=area
	burst_material.shader=preload("res://scripts/res060/shield_burst.gdshader")
	burst_material.render_priority=3
	burst.material_override=burst_material
	burst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(burst)
	burst.hide()

func sample(lane:int, age:float, origin:Vector3, enemy:Vector3, camera:Camera3D, gear_scale:Vector3):
	var side=absf(lane)/3.
	var t=preload("res://scripts/res060/fan.gd").progress(lane,age)
	var onset=.735+.026*absf(lane)+.010*(lane+3)
	var phase=(t-onset)/.30
	burst.visible=phase>=0. and phase<1.
	if burst.visible:
		var path_t=clampf(t,0.,1.)
		var pos=preload("res://scripts/res060/fan.gd").shield_ground(lane,path_t,origin,enemy)
		pos.y+=.62+.09*sin(path_t*PI)
		burst.global_transform=Transform3D(camera.global_basis.orthonormalized()*Basis.from_scale(Vector3.ONE*(1.-side*.14)),pos)
		burst_material.set_shader_parameter("phase",phase)
		burst_material.set_shader_parameter("seed",float(lane+4)*1.754)
	if t<0. or t>=onset+.105:
		echo.hide()
		return
	echo.show()
	var center=preload("res://scripts/res060/fan.gd").shield_ground(lane,t,origin,enemy)
	center.y+=.16+.46*sin(minf(t*2.35,1.)*PI*.5)+.09*sin(t*PI)
	var swell=lerpf(.52,1.23,smoothstep(0.,.34,t)) if t<.34 else lerpf(1.23,.81,smoothstep(.34,1.,t))
	swell*=1.+.40*smoothstep(onset-.12,onset+.012,t)
	var basis=camera.global_basis.orthonormalized()*Basis(Vector3.UP,deg_to_rad(48.+lane*2.))
	echo.global_transform=Transform3D(basis*Basis.from_scale(gear_scale*swell*(1.-side*.22)),center)
	var fade=(1.-smoothstep(onset,onset+.105,t))*smoothstep(-.035,.095,t)
	var pulse=maxf(sin(PI*clampf(t/.65,0.,1.)),smoothstep(onset-.12,onset,t))
	core_material.set_shader_parameter("flash",pulse)
	core_material.set_shader_parameter("power",fade*(.36+.5*pulse))
	for i in echo_materials.size():
		var mat=echo_materials[i]
		var c=mat.albedo_color
		c.a=opacity_base[i]*(.60+.15*pulse)*fade*(1.-side*.16)
		mat.albedo_color=c
