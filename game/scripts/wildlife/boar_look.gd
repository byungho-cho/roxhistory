extends RefCounted
## Bake Blender neck, head and tail offsets once per species. Shared source
## libraries stay untouched, including all action tracks and foot placement.
static var libraries := {}
const COAT = preload("res://scripts/wildlife/boar_coat.gdshader")

static func apply(model:Node3D, player:AnimationPlayer, species:String)->void:
	for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not "boar coat" in mesh.name:continue
		var mat:=ShaderMaterial.new()
		mat.shader=COAT
		mat.set_shader_parameter("young",species=="juvenile")
		mat.set_shader_parameter("coat",mesh.get_active_material(0).albedo_texture)
		mesh.material_override=mat
	if not libraries.has(species):
		var lib:AnimationLibrary=player.get_animation_library("").duplicate()
		var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/boar-"+species+".json"))
		for clip in data:
			var src:=lib.get_animation(clip)
			var anim:Animation=src.duplicate()
			for j in anim.get_track_count():
				if anim.track_get_type(j)!=Animation.TYPE_ROTATION_3D:continue
				var bone:=str(anim.track_get_path(j)).get_slice(":",1)
				if not data[clip].has(bone):continue
				for k in range(anim.track_get_key_count(j)-1,-1,-1):anim.track_remove_key(j,k)
				var keys:Array=data[clip][bone]
				for k in keys.size():
					var t:=anim.length*k/(keys.size()-1)
					var q:Array=keys[k]
					anim.rotation_track_insert_key(j,t,(src.rotation_track_interpolate(j,t)*Quaternion(q[0],q[1],q[2],q[3])).normalized())
			lib.remove_animation(clip)
			lib.add_animation(clip,anim)
		libraries[species]=lib
	player.remove_animation_library("")
	player.add_animation_library("",libraries[species])
