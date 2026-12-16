extends RefCounted
const OUT="res://scripts/combat_retouch_00125"
# Staging and combat instantiate the same meshes. Reuse only the geometry
# while a live actor holds it. Materials and poses stay on each instance.
static var _last_mask:Dictionary={}
static func _cached_mask(kind:String,source:Mesh,bindings:PackedByteArray)->Mesh:
 var item:Dictionary=_last_mask.get(kind,{})
 if not item.is_empty() and item.source.get_ref()==source and item.bindings==bindings:
  return item.output.get_ref()
 return null

static func _remember_mask(kind:String,source:Mesh,bindings:PackedByteArray,output:Mesh)->void:
 _last_mask[kind]={"source":weakref(source),"bindings":bindings,"output":weakref(output)}

static func tag_rest_height(mesh):
 # The dummy renderer cannot read blend-shape arrays. Keep the original
 # mesh for simulation-only runs instead of building an empty surface.
 if DisplayServer.get_name()=="headless" and mesh.mesh.get_blend_shape_count()>0:return
 if mesh.has_meta("flat_rest_height"):return
 var original=mesh.mesh
 var cached=_cached_mask("height",original,PackedByteArray())
 if cached!=null:
  mesh.mesh=cached;mesh.set_meta("flat_rest_height",true);return
 var result=ArrayMesh.new()
 result.blend_shape_mode=original.blend_shape_mode
 for n in original.get_blend_shape_count():result.add_blend_shape(original.get_blend_shape_name(n))
 var bbox=original.get_aabb()
 for si in original.get_surface_count():
  var arrays=original.surface_get_arrays(si)
  var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var custom=PackedFloat32Array();custom.resize(vertices.size()*4)
  for i in vertices.size():custom[i*4]=(vertices[i].y-bbox.position.y)/maxf(bbox.size.y,.001)
  arrays[Mesh.ARRAY_CUSTOM0]=custom
  var flags=Mesh.ARRAY_FORMAT_CUSTOM0 | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
  result.add_surface_from_arrays(original.surface_get_primitive_type(si),arrays,original.surface_get_blend_shape_arrays(si),{},flags)
  result.surface_set_material(si,original.surface_get_material(si))
 _remember_mask("height",original,PackedByteArray(),result)
 mesh.mesh=result;mesh.set_meta("flat_rest_height",true)

static func tag_deer(mesh,rig):
 if mesh.has_meta("simple_deer_regions"):return
 var old=mesh.mesh
 var bindings=PackedByteArray()
 var count=rig.get_bone_count()
 for bind in maxi(count,mesh.skin.get_bind_count() if mesh.skin!=null else 0):
  var idx=bind
  if mesh.skin!=null and idx<mesh.skin.get_bind_count():
   var mapped=mesh.skin.get_bind_bone(idx)
   if mapped>=0:idx=mapped
  bindings.append(1 if idx<count and String(rig.get_bone_name(idx)) in ["trunk","spine","spine.001"] else 0)
 var cached=_cached_mask("deer",old,bindings)
 if cached!=null:
  mesh.mesh=cached;mesh.set_meta("simple_deer_regions",true);return
 var fresh=ArrayMesh.new();fresh.blend_shape_mode=old.blend_shape_mode
 for i in old.get_blend_shape_count():fresh.add_blend_shape(old.get_blend_shape_name(i))
 var bound=old.get_aabb()
 var horn_lookup={}
 for p in JSON.parse_string(FileAccess.get_file_as_string(OUT.path_join("horn-positions.json"))):
  var pos=Vector3i(floori(p[0]*1000.),floori(p[1]*1000.),floori(p[2]*1000.))
  for dx in range(-1,2):
   for dy in range(-1,2):
    for dz in range(-1,2):horn_lookup[pos+Vector3i(dx,dy,dz)]=true
 var tagged=0
 for si in old.get_surface_count():
  var arrays=old.surface_get_arrays(si);var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var bone_indices:PackedInt32Array=arrays[Mesh.ARRAY_BONES];var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
  var stride=bone_indices.size()/vertices.size();var region=PackedFloat32Array();region.resize(vertices.size()*4)
  for i in vertices.size():
   var trunk=0.
   for j in stride:
    var idx=bone_indices[i*stride+j]
    if idx<bindings.size() and bindings[idx]:trunk+=weights[i*stride+j]
   region[i*4]=trunk;region[i*4+1]=(vertices[i].y-bound.position.y)/maxf(.001,bound.size.y);region[i*4+2]=absf(vertices[i].x)/maxf(.001,bound.size.x)
   var key=Vector3i(floori(vertices[i].x*1000.),floori(vertices[i].y*1000.),floori(vertices[i].z*1000.))
   var mirror=Vector3i(key.x,key.y,floori(-vertices[i].z*1000.))
   var selected=horn_lookup.has(key) or horn_lookup.has(mirror)
   region[i*4+3]=1. if selected else 0.
   if selected:tagged+=1
  arrays[Mesh.ARRAY_CUSTOM0]=region
  var flags=Mesh.ARRAY_FORMAT_CUSTOM0 | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
  fresh.add_surface_from_arrays(old.surface_get_primitive_type(si),arrays,old.surface_get_blend_shape_arrays(si),{},flags)
  assert(fresh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]==vertices)
  fresh.surface_set_material(si,old.surface_get_material(si))
 assert(tagged>800)
 print("HORN_ONLY_VERTICES ",tagged)
 _remember_mask("deer",old,bindings,fresh)
 mesh.mesh=fresh;mesh.set_meta("simple_deer_regions",true)






static func mark_body(mesh:MeshInstance3D,rig:Skeleton3D):
 var old=mesh.mesh
 var bindings=PackedByteArray()
 for bind in mesh.skin.get_bind_count():
  var bone=mesh.skin.get_bind_bone(bind)
  if bone<0:bone=rig.find_bone(mesh.skin.get_bind_name(bind))
  var name=rig.get_bone_name(bone)
  bindings.append(1 if "Hand" not in name and "Arm" not in name and "Shoulder" not in name else 0)
 var cached=_cached_mask("body",old,bindings)
 if cached!=null:
  mesh.mesh=cached;return
 var a=old.surface_get_arrays(0)
 var verts=a[Mesh.ARRAY_VERTEX];var bones=a[Mesh.ARRAY_BONES];var weights=a[Mesh.ARRAY_WEIGHTS]
 var colors=PackedColorArray()
 var count=bones.size()/verts.size()
 for i in verts.size():
  var bw=0.
  for k in count:
   if bindings[bones[i*count+k]]:bw+=weights[i*count+k]
  colors.append(Color(bw,0.,0.,1.))
 a[Mesh.ARRAY_COLOR]=colors
 var new=ArrayMesh.new()
 for i in old.get_blend_shape_count():new.add_blend_shape(old.get_blend_shape_name(i))
 new.blend_shape_mode=old.blend_shape_mode
 new.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,old.surface_get_blend_shape_arrays(0))
 new.surface_set_material(0,old.surface_get_material(0))
 _remember_mask("body",old,bindings,new)
 mesh.mesh=new

