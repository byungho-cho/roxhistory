extends Node3D
var membrane:=MeshInstance3D.new()
var film:=ShaderMaterial.new()
var drops:Array[MeshInstance3D]=[]
var directions:Array[Vector3]=[]
var wet:=StandardMaterial3D.new()
const CONTACT := Vector3(0,.035,.225)
const RIM := [Vector2(0.0000000,0.8399271),
 Vector2(0.0546626,0.8339897),
 Vector2(0.1082147,0.8219720),
 Vector2(0.1595748,0.8022366),
 Vector2(0.2065981,0.7710344),
 Vector2(0.2503946,0.7376387),
 Vector2(0.2891755,0.6981315),
 Vector2(0.3256462,0.6603451),
 Vector2(0.3597946,0.6231825),
 Vector2(0.3916016,0.5860732),
 Vector2(0.4181492,0.5449426),
 Vector2(0.4434819,0.5056942),
 Vector2(0.4629721,0.4629721),
 Vector2(0.4807082,0.4215698),
 Vector2(0.4965947,0.3810505),
 Vector2(0.5065625,0.3384742),
 Vector2(0.5160516,0.2979425),
 Vector2(0.5248772,0.2588408),
 Vector2(0.5308709,0.2198939),
 Vector2(0.5366754,0.1821768),
 Vector2(0.5423473,0.1453215),
 Vector2(0.5446169,0.1083310),
 Vector2(0.5452887,0.0717886),
 Vector2(0.5459506,0.0357835),
 Vector2(0.5465201,0.0000000),
 Vector2(0.5443291,-0.0356772),
 Vector2(0.5421370,-0.0713737),
 Vector2(0.5399247,-0.1073977),
 Vector2(0.5360309,-0.1436290),
 Vector2(0.5293952,-0.1797055),
 Vector2(0.5226310,-0.2164809),
 Vector2(0.5156744,-0.2543025),
 Vector2(0.5053329,-0.2917541),
 Vector2(0.4944675,-0.3303926),
 Vector2(0.4831280,-0.3707172),
 Vector2(0.4682896,-0.4106789),
 Vector2(0.4522682,-0.4522682),
 Vector2(0.4343890,-0.4953257),
 Vector2(0.4112352,-0.5359322),
 Vector2(0.3867689,-0.5788406),
 Vector2(0.3576668,-0.6194970),
 Vector2(0.3262062,-0.6614807),
 Vector2(0.2901614,-0.7005116),
 Vector2(0.2511927,-0.7399900),
 Vector2(0.2065364,-0.7708042),
 Vector2(0.1590180,-0.7994375),
 Vector2(0.1078466,-0.8191762),
 Vector2(0.0545440,-0.8321799),
 Vector2(0.0000000,-0.8399109),
 Vector2(-0.0545800,-0.8327296),
 Vector2(-0.1079608,-0.8200435),
 Vector2(-0.1592859,-0.8007841),
 Vector2(-0.2067477,-0.7715930),
 Vector2(-0.2512617,-0.7401931),
 Vector2(-0.2903404,-0.7009438),
 Vector2(-0.3263245,-0.6617207),
 Vector2(-0.3575038,-0.6192147),
 Vector2(-0.3862107,-0.5780052),
 Vector2(-0.4103956,-0.5348380),
 Vector2(-0.4332564,-0.4940343),
 Vector2(-0.4509883,-0.4509883),
 Vector2(-0.4670343,-0.4095781),
 Vector2(-0.4818020,-0.3696997),
 Vector2(-0.4929763,-0.3293962),
 Vector2(-0.5036777,-0.2907984),
 Vector2(-0.5138130,-0.2533845),
 Vector2(-0.5207625,-0.2157069),
 Vector2(-0.5275202,-0.1790690),
 Vector2(-0.5341500,-0.1431251),
 Vector2(-0.5383340,-0.1070813),
 Vector2(-0.5410690,-0.0712331),
 Vector2(-0.5437844,-0.0356415),
 Vector2(-0.5465036,-0.0000000),
 Vector2(-0.5459420,0.0357829),
 Vector2(-0.5452712,0.0717863),
 Vector2(-0.5445904,0.1083258),
 Vector2(-0.5424326,0.1453444),
 Vector2(-0.5370004,0.1822871),
 Vector2(-0.5314362,0.2201281),
 Vector2(-0.5256852,0.2592392),
 Vector2(-0.5168206,0.2983865),
 Vector2(-0.5072023,0.3389018),
 Vector2(-0.4971036,0.3814410),
 Vector2(-0.4813460,0.4221291),
 Vector2(-0.4636377,0.4636377),
 Vector2(-0.4443234,0.5066538),
 Vector2(-0.4191883,0.5462968),
 Vector2(-0.3928161,0.5878909),
 Vector2(-0.3606427,0.6246515),
 Vector2(-0.3258975,0.6608547),
 Vector2(-0.2890117,0.6977360),
 Vector2(-0.2499093,0.7362091),
 Vector2(-0.2061391,0.7693216),
 Vector2(-0.1592611,0.8006597),
 Vector2(-0.1081310,0.8213367),
 Vector2(-0.0546661,0.8340435)]
var glints:Array[MeshInstance3D]=[]
var glint_materials:Array[ShaderMaterial]=[]
func outline(u:float)->Vector2:
 var k:=fposmod(u,1.)*RIM.size()
 var i:=floori(k)
 return RIM[i].lerp(RIM[(i+1)%RIM.size()],k-i)
func _ready():
 var mesh:=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var loops:=18
 var slices:=96
 for j in loops:
  for i in slices:
   for corner in [[j,i],[j+1,i],[j+1,i+1],[j,i],[j+1,i+1],[j,i+1]]:
    var r:=float(corner[0])/loops
    var f:=float(corner[1])/slices
    var pt:=outline(f)*r
    mesh.set_uv(Vector2(sin(TAU*f),cos(TAU*f))*r*.5+Vector2.ONE*.5)
    mesh.set_uv2(pt)
    mesh.add_vertex(Vector3(pt.x,pt.y,.134*(1.-r*r)+.091*exp(-42.*r*r)))
 membrane.mesh=mesh.commit()
 film.shader=preload("res://gahui_trial/combat_retouch/guard_film.gdshader");membrane.material_override=film
 membrane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(membrane)
 for i in 4:
  var light:=MeshInstance3D.new()
  var quad:=QuadMesh.new()
  quad.size=Vector2.ONE*.51
  var shimmer:=ShaderMaterial.new()
  shimmer.shader=preload("res://gahui_trial/combat_retouch/guard_spark.gdshader")
  shimmer.render_priority=3
  light.mesh=quad;light.material_override=shimmer
  light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  membrane.add_child(light)
  var point:=outline(float(i)/4.)*.958
  light.position=Vector3(point.x,point.y,.02)
  glints.append(light);glint_materials.append(shimmer)
 wet.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 wet.albedo_color=Color(.58,.96,1.,.91);wet.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 var droplet:=SphereMesh.new();droplet.radial_segments=8;droplet.rings=4
 var rng:=RandomNumberGenerator.new();rng.seed=276
 for i in 13:
  var drop:=MeshInstance3D.new();drop.mesh=droplet;drop.material_override=wet
  drop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(drop);drops.append(drop)
  var a:=TAU*(i+rng.randf_range(-.23,.23))/13.
  directions.append(Vector3(cos(a)*rng.randf_range(1.,1.7),sin(a)*1.37+.37,rng.randf_range(.50,1.18)))
 visible=false
func sample_guard(t:float, ground:Vector3, tip:Vector3, facing:Vector3, camera:Camera3D):
 visible=t>=0. and t<1.70
 if not visible:return
 var dir:=facing.slide(Vector3.UP).normalized()
 basis=Basis.looking_at(dir.rotated(Vector3.UP,deg_to_rad(12.)),Vector3.UP,true)
 var open:=smoothstep(.0,.32,t)
 var close:=smoothstep(1.02,1.68,t)
 var since:=maxf(0.,t-.4)
 var impulse:=sin(since*20.)*exp(-since*7.5)
 var center:=ground+Vector3.UP*(.96-.09*exp(-pow((t-.78)/.32,2.)))+dir*(.78-.095*impulse)
 # Fixed spacing change in review pixels along the attack line, before the blow.
 var px_per_meter:=camera.unproject_position(center+dir).distance_to(camera.unproject_position(center))
 var near_center:=center-dir*(10.0/px_per_meter)
 position=tip.lerp(near_center,open)
 membrane.scale=Vector3(.05+.95*open, (.12+.88*open)*(1.-.07*close),(.22+.78*open)*(1.-.29*impulse))
 film.set_shader_parameter("age",t);film.set_shader_parameter("opacity",smoothstep(.0,.12,t)*(1.-close))
 for i in glints.size():
  var delay:float=.034*(i%2)+.019*(i/2)
  var gather:=.75*exp(-pow((t-.29-delay)/.09,2.))
  var flash:=exp(-pow((t-.54-delay)/.10,2.))
  var echo:=.59*exp(-pow((t-.86-delay*2.)/.14,2.))
  glint_materials[i].set_shader_parameter("power",(gather+flash+echo)*(1.-close))
 for i in drops.size():
  var s:=t-.4-float(i%3)*.021
  var drop:=drops[i]
  drop.visible=s>0. and s<.58
  if drop.visible:
   var speed:=directions[i]
   drop.position=CONTACT+speed*s+Vector3.DOWN*1.63*s*s
   var vel:=speed+Vector3.DOWN*3.26*s
   drop.basis=Basis(Quaternion(Vector3.UP,vel.normalized()))
   var width:float=(.022+.006*(i%3))*(1.-smoothstep(.30,.58,s))
   drop.scale=Vector3(width,width*(2.0+.6*(i%2)),width)
