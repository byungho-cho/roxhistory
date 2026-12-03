extends Node2D
## Age zero is the turn out of the rear arc into the forward charge.
const FLIGHT:=.98
const LAUNCH:=.47
const WINDUP := 2.52
const LOCK_AT := 1.85
const RELEASE_AT := 2.35
const IMPACT_AT := 2.69
const END_AT := 3.44

var rear_wisp:=MeshInstance2D.new()
var rear_field:=ShaderMaterial.new()
const SPIRIT_OPACITY:=.70
const SCARLET:=Color("#d93923")
const COPPER:=Color("#fe7430")
const ASH:=Color("#8c302a")
const HOT:=Color("#ffdd9b")
var caster:=Vector2.ZERO
var gem:=Vector2.ZERO
var hit:=Vector2.ZERO
var floor_point:=Vector2.ZERO
var age:=-2.
var k:=1.
var muzzle_fire:=Polygon2D.new()
var fire_mat:=ShaderMaterial.new()
var head:=MeshInstance2D.new()
var field:=ShaderMaterial.new()
# Parent the tint to the field artwork so models, ground markers and HUD retain their colour.
var field_tint: ColorRect

func bind_background(plate: Control) -> void:
 if is_instance_valid(field_tint):
  field_tint.queue_free()
 field_tint = ColorRect.new()
 field_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
 field_tint.color = Color(0.043, 0.049, 0.078, 0.0)
 plate.add_child(field_tint)
 field_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func update_background(t: float) -> void:
 if not is_instance_valid(field_tint): return
 # Settle at the gem flash peak and hold the field steady through contact.
 var entrance := smoothstep(-1.18, -0.93, t+1.50)
 var recovery := smoothstep(FLIGHT + 0.85, FLIGHT + 1.60, t)
 field_tint.color.a = 0.50 * entrance * (1.0 - recovery)

func bind_depth(floor_layer:Node) -> void:
 floor_layer.add_child(rear_wisp)
 rear_wisp.mesh=head.mesh
 rear_wisp.texture=head.texture
 rear_wisp.texture_filter=head.texture_filter
 rear_field.shader=field.shader
 rear_field.set_shader_parameter("rear_pass",true)
 rear_wisp.material=rear_field
 rear_wisp.visible=false

func _exit_tree() -> void:
 if is_instance_valid(rear_wisp): rear_wisp.queue_free()
 if is_instance_valid(field_tint):
  field_tint.queue_free()

func _ready():
 var folder:String=get_script().resource_path.get_base_dir()
 var png_path:=folder.path_join("Crimson-Qi.png")
 if ResourceLoader.exists(png_path,"Texture2D"):
  head.texture=ResourceLoader.load(png_path) as Texture2D
 else:
  var image:=Image.load_from_file(ProjectSettings.globalize_path(png_path))
  assert(image!=null and not image.is_empty())
  image.generate_mipmaps()
  head.texture=ImageTexture.create_from_image(image)
 head.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 var shader := load(folder.path_join("Crimson-Qi.gdshader")) as Shader
 field.shader=shader
 head.material=field
 build_spirit_strip()
 head.visible=false
 add_child(head)
 var flare := load(folder.path_join("Engulf.gdshader")) as Shader
 fire_mat.shader=flare
 muzzle_fire.material=fire_mat
 muzzle_fire.polygon=PackedVector2Array([Vector2(-62,-100),Vector2(62,-100),Vector2(62,5),Vector2(-62,5)])
 muzzle_fire.visible=false
 add_child(muzzle_fire)
func present(origin:Vector2,target:Vector2,elapsed:float,ground:Vector2,caster_feet:Vector2,size_ratio:float=1.):
 caster=caster_feet
 gem=origin
 hit=target
 floor_point=ground
 # Match the incoming speed at the lower-left bend, then ease to rest.
 const BRAKE_AT:=1.12
 const ORIGINAL_LOCK:=1.52
 if elapsed<=BRAKE_AT:age=lerpf(-2.78,0.,elapsed/ORIGINAL_LOCK)
 elif elapsed<=LOCK_AT:
  var f:=inverse_lerp(BRAKE_AT,LOCK_AT,elapsed)
  var ease_in:=cubic_interpolate_velocity(f,(LOCK_AT-BRAKE_AT)/(ORIGINAL_LOCK-BRAKE_AT))
  age=lerpf(lerpf(-2.78,0.,BRAKE_AT/ORIGINAL_LOCK),0.,ease_in)
 elif elapsed<=RELEASE_AT:age=lerpf(0.,LAUNCH,inverse_lerp(LOCK_AT,RELEASE_AT,elapsed))
 elif elapsed<=IMPACT_AT:age=lerpf(LAUNCH,FLIGHT,inverse_lerp(RELEASE_AT,IMPACT_AT,elapsed))
 else:age=FLIGHT+1.64*(elapsed-IMPACT_AT)/(END_AT-IMPACT_AT)
 update_background(age)
 k=maxf(.01,size_ratio)
 var since:=age-FLIGHT
 update_totem()
 muzzle_fire.visible=since>=.0 and since<.48
 if muzzle_fire.visible:
  muzzle_fire.position=ground
  muzzle_fire.scale=Vector2.ONE*k
  fire_mat.set_shader_parameter("sec",since)
 head.visible=age>=-WINDUP and since<1.37
 rear_wisp.visible=head.visible and age<-.40
 if head.visible:
  var facing:=signf(hit.x-gem.x)
  var pos:=ember_at(age)
  var width:=spirit_width(age)
  # As the face forms, its throat grows around the moving ember.
  var roar:=smoothstep(-.05,.16,age)*(1.-smoothstep(.30,LAUNCH,age))
  var decay:=smoothstep(.32,1.36,since)
  var shut:=smoothstep(FLIGHT-.02,FLIGHT+.28,age)
  # The trailing end travels with the apparition, independent of the prop.
  var root_px:=pos+Vector2(-facing*width*.91, width*.01)
  var aim_vector:=hit-turn_point()
  var target_slope:=aim_vector.y/maxf(absf(aim_vector.x),1.)
  var lock_on:=smoothstep(.17,.33,age)
  var form:=smoothstep(-.52,-.045,age)
  var trail:=PackedVector3Array()
  if form<1.:
   var span:=minf(.28,maxf(0.,age+WINDUP))
   for i in 17:
    var past:=age-span*(1.-i/16.)
    var sample_point:=ember_at(past)
    trail.append(Vector3(sample_point.x,sample_point.y,depth_at(past)))
  for mat:ShaderMaterial in [field,rear_field]:
   if mat==rear_field and not rear_wisp.visible:continue
   mat.set_shader_parameter("form",form)
   if form<1.:mat.set_shader_parameter("trail",trail)
   mat.set_shader_parameter("source_px",root_px)
   mat.set_shader_parameter("bite_px",pos)
   mat.set_shader_parameter("facing",facing)
   mat.set_shader_parameter("head_lift",roar)
   mat.set_shader_parameter("sight_slope",lerpf(-.085,target_slope,lock_on)*(1.-smoothstep(FLIGHT-.17,FLIGHT+.20,age))-.085*smoothstep(FLIGHT-.17,FLIGHT+.20,age))
   mat.set_shader_parameter("width_px",width)
   mat.set_shader_parameter("pixel_scale",k)
   mat.set_shader_parameter("time_s",age)
   mat.set_shader_parameter("assemble",smoothstep(-.52,-.23,age))
   mat.set_shader_parameter("dissipate",decay)
   mat.set_shader_parameter("grip",-.82*roar-.25*smoothstep(LAUNCH,FLIGHT-.08,age)+1.32*shut)
   mat.set_shader_parameter("fire_flash",.42*smoothstep(-.12,.03,since)*(1.-smoothstep(.05,.31,since)))
   mat.set_shader_parameter("opacity",SPIRIT_OPACITY*smoothstep(-WINDUP,-WINDUP+.075,age)*(1.-.55*decay))
 queue_redraw()
func cubic_interpolate_velocity(u:float,initial:float)->float:
 return u*(initial+u*((3.-2.*initial)+u*(initial-2.)))

func spirit_width(t:float)->float:
 var small:=lerpf(26.,146.,smoothstep(-.52,-.04,t))
 var breath:=1.+.075*smoothstep(.01,.17,t)*(1.-smoothstep(.29,LAUNCH,t))
 return lerpf(small*breath,515.,smoothstep(LAUNCH,FLIGHT-.01,t))*k

# Artist sketch is 711 x 355. Its marked positions are relative to the enemy
# head so the loop follows the target and mirrors on the opposite facing.
func sketch(x:float,y:float)->Vector2:
 return hit+Vector2((x-406.)*signf(hit.x-gem.x),y-165.)*(1.345*k)

func turn_point()->Vector2:
 return sketch(88.,104.)

func muzzle_at(t:float,_ground:Vector2)->Vector2:
 var start:=turn_point()
 if t<=LAUNCH:
  var roar:=smoothstep(0.,.16,t)*(1.-smoothstep(.26,LAUNCH,t))
  return start+Vector2(-2.*signf(hit.x-gem.x),-4.)*roar*k
 if t<=FLIGHT:
  var u:=clampf(inverse_lerp(LAUNCH,FLIGHT,t),0.,1.)
  return start.lerp(hit,u*u*(2.-u))
 # Carry momentum out through the enemy and then ease into the last embers.
 var f:=1.-exp(-2.52*(t-FLIGHT))
 return hit.lerp(sketch(690.,199.),f)

func ember_at(t:float)->Vector2:
 if t>=0.:return muzzle_at(t,floor_point)
 var u:=clampf(1.+t/WINDUP,0.,1.)
 if u<.14:
  return gem.bezier_interpolate(gem+Vector2(20.*signf(hit.x-gem.x),8.)*k,sketch(361.,183.),sketch(379.,158.),u/.14)
 if u<.32:
  return sketch(379.,158.).bezier_interpolate(sketch(409.,109.),sketch(492.,104.),sketch(517.,147.),(u-.14)/.18)
 if u<.48:
  return sketch(517.,147.).bezier_interpolate(sketch(535.,177.),sketch(532.,221.),sketch(496.,247.),(u-.32)/.16)
 if u<.65:
  return sketch(496.,247.).bezier_interpolate(sketch(449.,283.),sketch(388.,297.),sketch(313.,301.),(u-.48)/.17)
 if u<.80:
  return sketch(313.,301.).bezier_interpolate(sketch(238.,305.),sketch(146.,307.),sketch(99.,284.),(u-.65)/.15)
 if u<.91:
  return sketch(99.,284.).bezier_interpolate(sketch(67.,269.),sketch(46.,234.),sketch(51.,198.),(u-.80)/.11)
 var v:=clampf((u-.91)/.09,0.,1.)
 return sketch(51.,198.).bezier_interpolate(sketch(54.,160.),sketch(62.,102.),turn_point(),1.-pow(1.-v,1.45))

func depth_at(t:float)->float:
 var u:=clampf(1.+t/WINDUP,0.,1.)
 return -1. if u>.13 and u<.39 else 1.

func glow(at:Vector2,radius:float,color:Color,strength:float):
 for j in range(7,0,-1):
  draw_circle(at,radius*j/7.,Color(color,.063*strength),true,-1.,true)
func stroke(points:PackedVector2Array,width:float,color:Color,life:float):
 for j in range(1,points.size()):
  var f:=(j-.5)/(points.size()-1.)
  var pressure:=pow(maxf(0.,sin(PI*f)),.72)
  if pressure*life>.015:
   draw_line(points[j-1],points[j],Color(color,life*pressure),maxf(.45,width*pressure),true)
func _draw():
 if age< -2.78 or age>FLIGHT+1.61:return
 var facing:=signf(hit.x-gem.x)

 var since:=age-FLIGHT
 if age<.13:
  var gather:=smoothstep(-1.19,-.94,age+1.50)*(1.-smoothstep(-.90,-.66,age+1.50))
  var tighten:=smoothstep(-1.27,-.94,age+1.50)
  glow(gem,23.*k,COPPER,gather)
  glow(gem,6.*k,HOT,gather*2.1)
  for j in 4:
   var pts:=PackedVector2Array()
   for i in 24:
    var f:=i/23.
    var a:=f*2.0+j*TAU/4.+1.7*tighten
    var radius:=k*(24.*(1.-.72*tighten)*(1.-.5*f)+2.)
    pts.append(gem+Vector2(cos(a)*radius,sin(a)*radius*.57-3.*f))
   stroke(pts,k*(1.3+j*.2),HOT if j==1 else COPPER,gather*.8)

 if age<0.:return


 # Last incandescent flakes detach from the moving brow and cool separately.
 for j in 19:
  var start:=.34+.72*fmod(j*.618,1.)
  var elapsed:=since-start
  if elapsed<=0. or elapsed>=.50:continue
  var f:=elapsed/.50
  var face:=signf(hit.x-gem.x)
  var seedx:=sin(j*4.93)*22.*k
  var seedy:=cos(j*2.13)*25.*k
  var p:=muzzle_at(FLIGHT+start,floor_point)+Vector2(seedx-face*spirit_width(FLIGHT+start)*.17,seedy-18.*k)
  p+=Vector2(face*k*(12.+4.*sin(j))*f,-k*(14.+8.*sin(j*1.7))*f)
  var heat:=sin(PI*pow(f,.64))
  draw_circle(p,k*(.55+1.10*heat),Color(COPPER.lerp(ASH,f),.79*heat),true,-1.,true)
 if since<0.:return
 var t:=clampf(since/.56,0.,1.)
 var opening:=1.-pow(1.-t,2.4)
 var echo:=pow(1.-t,1.4)
 glow(hit,(10.+14.*opening)*k,COPPER,echo)
 if echo>.003:
  for j in 15:
   var a:=j*TAU/15.+.19*sin(3.*j)
   var v:=Vector2(cos(a)*1.14,sin(a)*.91)
   var p:=hit+v*k*(1.+opening*(14.+fmod(11.*j,21.)))+Vector2.UP*5.*t*k
   draw_line(p-v*k*echo*(2.+fmod(j,4.)),p,Color(HOT if j%3==0 else COPPER,echo),maxf(.37,1.65*k*echo),true)
# Cylinder follows the actual totem joint. Depth testing keeps Bau's hand in front.
var shell:=MeshInstance3D.new()
var totem_fire:=ShaderMaterial.new()
var carrier:Node3D
var rig:Skeleton3D
var joint:=-1
func bind_totem(actor:Node3D,skeleton:Skeleton3D):
 carrier=actor
 rig=skeleton
 joint=rig.find_bone("Totem")
 var cyl:=CylinderMesh.new()
 cyl.height=1.43; cyl.top_radius=.22; cyl.bottom_radius=.174
 cyl.radial_segments=48; cyl.rings=10; cyl.cap_top=false; cyl.cap_bottom=false
 shell.mesh=cyl
 var sh := load(get_script().resource_path.get_base_dir().path_join("Totem-Ignition.gdshader")) as Shader
 totem_fire.shader=sh
 shell.material_override=totem_fire
 shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 actor.add_child(shell)
 shell.visible=false
func update_totem():
 if not is_instance_valid(rig) or joint<0:return
 var ignition:=smoothstep(-1.25,-.94,age+1.50)
 var power:=smoothstep(-1.19,-.94,age+1.50)*(1.-smoothstep(-.90,-.66,age+1.50))
 shell.visible=power>.002
 if not shell.visible:return
 shell.position=carrier.to_local(rig.to_global(rig.get_bone_global_pose(joint).origin))+Vector3.UP*.17
 totem_fire.set_shader_parameter("clock",age)
 totem_fire.set_shader_parameter("spread",ignition)
 totem_fire.set_shader_parameter("power",power)


func build_spirit_strip():
 # Tessellate along the flight axis so the shader can shape the silhouette
 # without scaling the rear of the image around the target.
 var verts:=PackedVector2Array()
 var uv:=PackedVector2Array()
 var idx:=PackedInt32Array()
 for i in 97:
  var f:=i/96.
  verts.append(Vector2(f,0.)); verts.append(Vector2(f,1.))
  uv.append(Vector2(f,0.)); uv.append(Vector2(f,1.))
  if i<96:
   var a:=2*i
   idx.append_array(PackedInt32Array([a,a+1,a+2,a+2,a+1,a+3]))
 var arrays:=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=verts
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_INDEX]=idx
 var strip:=ArrayMesh.new()
 strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 strip.custom_aabb=AABB(Vector3(-2048,-2048,-1),Vector3(4096,4096,2))
 head.mesh=strip
