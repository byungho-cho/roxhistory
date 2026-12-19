extends Node2D
# Project the three stone footing corners onto the two axes of VillageLayout.
# Keep the crown and walls upright; the height correction is at the plinth.
const EXTENT=Vector2(1330.,1182.)
const RISE=312.5
const SCALE=.285
func project(px,py):
 var d=px-628.
 var span=590. if d<=0 else 661.
 var x=d*625./span
 var z=py-868.
 var adjust=RISE-240.
 var y=z-absf(x)*adjust/625.*smoothstep(100.,740.,py)
 return Vector2(x,y)*SCALE
func setup(image):
 var mesh=ArrayMesh.new()
 var vs=PackedVector3Array()
 var uv=PackedVector2Array()
 var idx=PackedInt32Array()
 var xs=[0.,38.,200.,428.,628.,830.,1088.,1289.,1330.]
 var ys=[0.,100.,260.,420.,580.,730.,868.,1108.,1182.]
 for j in ys.size():
  for i in xs.size():
   var p=project(xs[i],ys[j])
   vs.append(Vector3(p.x,p.y,0))
   uv.append(Vector2(xs[i],ys[j])/EXTENT)
   var k=j*xs.size()+i
   var b=k+xs.size()
   if i<xs.size()-1 and j<ys.size()-1:idx.append_array(PackedInt32Array([k,k+1,b,b,k+1,b+1]))
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vs
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_INDEX]=idx
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var hall=MeshInstance2D.new()
 hall.mesh=mesh;hall.texture=image;hall.visibility_layer=2
 hall.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 hall.modulate=Color(.976,.958,.94,1.)
 add_child(hall)
 var l=project(38.,868.)
 var m=project(628.,1108.)
 var r=project(1289.,868.)
 assert(is_equal_approx(m.x-l.x,r.x-m.x) and is_equal_approx(m.y-l.y,(m.x-l.x)/2.))

func _draw():
 for k in 9:
  var rad=(9.-k)*1.21
  var c=Vector2(-2,-18.5)
  var shadow=PackedVector2Array([c+Vector2(0,-90-rad*.5),c+Vector2(178+rad,0),c+Vector2(0,90+rad*.5),c+Vector2(-178-rad,0)])
  draw_colored_polygon(shadow,Color(.24,.115,.029,.057))
  var toe=PackedVector2Array([Vector2(32,43),Vector2(143,-14),Vector2(166.+rad*.6,8.),Vector2(55.,57.+rad*.42)])
  draw_colored_polygon(toe,Color(.22,.105,.025,.053))
