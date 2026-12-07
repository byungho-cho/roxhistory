extends Node3D
# Attached after the enemy has been instantiated. Flame roots follow its skinned trunk.
var skin_heat:=ShaderMaterial.new()
var shells:Array[MeshInstance3D]=[]
var previous:Array[Material]=[]
var tongues:Array=[]
var rig:Skeleton3D
var trunk:int
var rest:Transform3D
var lit:=false
var enemy:Node3D
func bind(target:Node3D,seed_value:float):
 enemy=target
 rig=target.find_children("*","Skeleton3D",true,false)[0]
 trunk=rig.find_bone("trunk")
 rest=rig.get_bone_global_rest(trunk)
 var folder:String=get_script().resource_path.get_base_dir()
 var coat := load(folder.path_join("Boar-Heat.gdshader")) as Shader
 skin_heat.shader=coat
 skin_heat.set_shader_parameter("seed",seed_value)
 for m:MeshInstance3D in target.find_children("*","MeshInstance3D",true,false):
  shells.append(m)
  previous.append(m.material_overlay)
 var fire := load(folder.path_join("Coat-Flame.gdshader")) as Shader
 for i in 11:
  var a:=TAU*(i+.24)/11.
  var anchor:=Vector3(.255*cos(a),.40+.09*sin(a*3.),.45*sin(a)-.06)
  var w:=.27+.13*(.5+.5*cos(a*3.))
  var height:=.45+.22*(.5+.5*sin(a*4.))
  var m:=MeshInstance3D.new()
  var quad:=QuadMesh.new()
  quad.size=Vector2(w,height)
  m.mesh=quad
  m.custom_aabb=AABB(Vector3(-.75,-.8,-.75),Vector3(1.5,1.7,1.5))
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var mat:=ShaderMaterial.new()
  mat.shader=fire
  mat.set_shader_parameter("seed_v",seed_value+i*1.72)
  m.material_override=mat
  m.visible=false
  add_child(m)
  tongues.append([m,anchor,height,.025+.12*(.5+.5*sin(a)),mat])
func present(t:float):
 var active:=t>=0. and t<1.
 if active!=lit:
  for i in shells.size():shells[i].material_overlay=skin_heat if active else previous[i]
  lit=active
 if lit:
  skin_heat.set_shader_parameter("age",t)
  skin_heat.set_shader_parameter("base",enemy.global_position)
 var delta:=rig.get_bone_global_pose(trunk)*rest.affine_inverse() if lit else Transform3D.IDENTITY
 for entry in tongues:
  var m:MeshInstance3D=entry[0]
  var u:float=t-entry[3]
  m.visible=lit and u>0. and u<.85
  if m.visible:
   var rise:=smoothstep(0.,.15,u)
   var fade:=1.-smoothstep(.22,.85,u)
   var anchor:Vector3=entry[1]
   var base:=enemy.to_global(anchor)
   var moved:=rig.to_global(delta*rig.to_local(base))
   m.global_position=moved+Vector3.UP*(float(entry[2])*.43*rise)
   entry[4].set_shader_parameter("time_s",u)
   entry[4].set_shader_parameter("power",rise*fade*.93)
func _exit_tree():
 if lit:
  for i in shells.size():
   if is_instance_valid(shells[i]):shells[i].material_overlay=previous[i]
