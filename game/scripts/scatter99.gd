extends Node2D
var batch=MeshInstance2D.new()
var sites=[]
var tracks=[]
var road_bounds=Rect2()
var occupied=[]
var water
var area
var anchors=[]
var cells=[]
var signature=[]

var count_by_type=[0,0,0]
var elapsed=0
var revision=0
var grade=0
func _ready():
 z_index=-17
 visibility_layer=2
 name="Nature91"
 batch.texture=preload("res://shaders/sprigs99.res")
 batch.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 batch.visibility_layer=2
 batch.material=ShaderMaterial.new()
 batch.material.shader=preload("res://shaders/sprig91.gdshader")
 add_child(batch)
func clear_site(p,r):
 if not area.grow(-r).has_point(p):return false
 if not VillageLayout.ground_ok(p) or Geometry2D.is_point_in_polygon(p,water):return false
 for q in sites:
  var d=(p-q.at).abs()
  if d.x+2.*d.y<32.*q.span+r*1.53:return false
 var pt=p*Vector2(1.,1.7)
 for q in occupied:
  if pt.distance_squared_to(q)<(r+63.)*(r+63.):return false
 if road_bounds.has_point(pt):
  for line in tracks:
   if not line[3].has_point(pt):continue
   if Geometry2D.get_closest_point_to_segment(pt,line[0],line[1]).distance_squared_to(pt)<(r+line[2])*(r+line[2]):return false
 for q in cells:
  var delta=(p-q).abs()
  if delta.x+2.*delta.y<32.+r*1.53:return false
 return true
static func decoration_plots(model:GameState)->Array:
 var plots:=VillageLayout.reservations(model)
 var keys:=OwnedBuildingUpgrades.keys(model)
 if model.chief_level()>0:keys.append("chief")
 for key in keys:
  var building:=model.lookup_building(key)
  if building.is_empty():continue
  var kind:String=building.kind
  plots.append({"at":building.position+VillageLayout.offset_for(kind),"span":VillageLayout.lot_span(kind)})
 return plots

func rebuild(trail=null,extra=[]):
 var w=get_parent()
 var m=w.model
 var level=m.chief_level()
 var seed_value=int(m.state.get("resource_seed",88))
 var terrain=decoration_plots(m)
 var serial=trail.get_instance_id() if is_instance_valid(trail) else 0
 var layer_id=extra
 var resources=[]
 for q in w.resource_layout_view():resources.append(DemoConfig.point(q.position)*Vector2(1.,1.7))
 for prop in w.environment_props:
  if is_instance_valid(prop) and prop.visible and prop.has_node("Footprint") and not w.homes.has(prop) and prop.name!="ExistingHut":resources.append(prop.position*Vector2(1.,1.7))
 var sig=[level,terrain,serial,layer_id.duplicate(true),resources,seed_value]
 if sig==signature:return
 signature=sig
 var started=Time.get_ticks_usec()
 revision+=1
 sites=terrain.duplicate(true)
 area=w.playable_rect()
 water=w.water.polygon
 occupied=resources
 tracks.clear()
 road_bounds=Rect2()
 cells.clear()
 anchors.clear()
 grade=level
 for q in extra:
  if q.id=="granary":sites.append(q)
 if is_instance_valid(trail) and trail.has_method("crosses"):
  for line in trail.paint_paths:
   for j in range(1,line.size()):
    var a=line[j-1]
    var b=line[j]
    var start=Vector2(a.x,a.y*1.7)
    var finish=Vector2(b.x,b.y*1.7)
    var radius=maxf(a.z,b.z)+11.
    var rect=Rect2(start,Vector2.ZERO).expand(finish).grow(radius+56.)
    road_bounds=rect if tracks.is_empty() else road_bounds.merge(rect)
    tracks.append([start,finish,radius,rect])
 count_by_type=[0,0,0]
 var rng=RandomNumberGenerator.new()
 var choices=[0,5,10,0,5,1,6,11,4,9,14,4,6,11,2,7,12,3,8,13]
 var clusters=[]
 var grove=RandomNumberGenerator.new()
 for i in 253:
  rng.seed=hash(Vector3i(i,3517,seed_value))&0x7fffffff
  var p=VillageBounds.WORLD_RECT.position+Vector2(rng.randf(),rng.randf())*VillageBounds.WORLD_SIZE
  var size=rng.randf_range(.78,1.52)
  var crowded=false
  # Reject against the fixed seed stream, independent of plots and road updates.
  for other in clusters:
   if ((p-other)*Vector2(1.,1.62)).length_squared()<23716.:crowded=true;break
  if crowded:continue
  clusters.append(p)
  var id=choices[rng.randi_range(0,choices.size()-1)]
  var angle=rng.randf_range(-.6,.6)+(PI if rng.randf()<.5 else 0.)
  grove.seed=hash(Vector3i(i,753,seed_value))&0x7fffffff
  var lush=sin(p.x*.009+p.y*.007)*cos(p.y*.015-p.x*.003)
  if lush<-.42 and grove.randf()<.46:continue
  var wings=grove.randi_range(1,3) if grove.randf()<.48+.32*lush else 0
  for j in range(wings+1):
   var q=p
   var sz=size
   var kind=id
   if j>0:
    q+=Vector2.from_angle(angle+(j-1)*2.28+grove.randf_range(-.53,.53))*Vector2(1.,.62)*grove.randf_range(31.,59.)*size
    sz*=grove.randf_range(.43,.77)
    kind=[1,4,6,9,11,14,0,5,10][grove.randi_range(0,8)]
   var flip=1. if rng.randf()<.5 else -1.
   if not clear_site(q,sz*35.):continue
   anchors.append([q,sz*35.,kind,flip])
   count_by_type[0 if kind%5 in [1,4] else (1 if kind%5 in [2,3] else 2)]+=1
 if is_instance_valid(trail) and trail.has_method("crosses"):
  preload("res://scripts/verge116.gd").plant(self,m)
 else:set_meta("verge_count",0)
 var points=PackedVector2Array()
 var uv=PackedVector2Array()
 var shades=PackedColorArray()
 var indices=PackedInt32Array()
 for spot in anchors:
  var i=points.size()
  var xy=Vector2(spot[2]%5,floori(spot[2]/5.))
  var hue=sin(spot[0].dot(Vector2(.074,.086)))
  var tint=Color(.985+.063*hue,1.0-.044*hue,.97-.044*hue,1.)
  for st in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
   # The alpha attribute is an authored wind weight, never a visibility mask.
   tint.a=0. if st.y>0. or spot[2]%5 in [2,3] else clampf(spot[1]/59.,.22,1.)
   shades.append(tint)
   points.append(spot[0]+(st*Vector2(72.,64.)-Vector2(36.,39.))*spot[1]/35.)
   var t=Vector2(1.-st.x,st.y) if spot[3]<0 else st
   uv.append((xy+t)/Vector2(5.,3.))
  indices.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))
 batch.mesh=null
 if not points.is_empty():
  var arrays=[]
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=points
  arrays[Mesh.ARRAY_COLOR]=shades
  arrays[Mesh.ARRAY_TEX_UV]=uv
  arrays[Mesh.ARRAY_INDEX]=indices
  batch.mesh=ArrayMesh.new()
  batch.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 elapsed=Time.get_ticks_usec()-started
