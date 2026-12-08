extends Node
## Approved full-motion v5 retarget. The guest owns sampling and lifetime.
const MODEL=preload("res://assets/characters/gahui_v3/Gahui-V3-Full-Motion-12000.glb")
const ATLAS=preload("res://scripts/gahui_v3/atlas.gdshader")
var meshes=[]
var hidden_meshes=[]
var view
var donor
var model:Node3D
var rig:Skeleton3D
var old:Skeleton3D
var enabled=true
var samples=0
var bad=0
var missing=[]
var base_y=0.
var staff_base=Vector3.ZERO
var grip_offset=Vector3.ZERO
var max_grip_error=0.
var max_hand_ik_error=0.
var max_wrist_degrees=0.
var action="idle"
var action_age=0.
var poles={}
var phase=0.
var old_wand_hand=Vector3.ZERO
func create():
 donor=view.source.rig;old=donor.sk
 assert(model==null and is_instance_valid(donor.sk))
 model=MODEL.instantiate();donor.add_child(model);rig=model.find_children("*","Skeleton3D",true,false)[0]
 meshes=model.find_children("*","MeshInstance3D",true,false)
 hidden_meshes=donor.models[0].find_children("*","MeshInstance3D",true,false)
 for mesh in meshes:
  var source=mesh.get_active_material(0);var mat=ShaderMaterial.new();mat.shader=ATLAS;mat.set_shader_parameter("color_map",source.albedo_texture);mesh.material_override=mat
 var head=donor.to_local(old.to_global(old.get_bone_global_rest(old_index("Head")).origin))
 var foot=donor.to_local(old.to_global(old.get_bone_global_rest(old_index("LeftFoot")).origin))
 var size=absf(head.y-foot.y)*1.35
 model.scale=Vector3.ONE*size/1.9010117054;base_y=foot.y-.140*model.scale.y;model.position.y=base_y
 for i in rig.get_bone_count():
  if old_index(rig.get_bone_name(i))<0:missing.append(rig.get_bone_name(i))
 print("GAHUI_V3 ",size," scale=",model.scale," missing=",missing)
func old_index(name):
 var i=old.find_bone(name)
 if i<0 and name=="neck":i=old.find_bone("Neck")
 return i
func sample(key:String,age:float,delta:float):
 action=key;action_age=age
 assert(model!=null)
 old_wand_hand=old.to_global(old.get_bone_global_pose(old_index("RightHand")).origin)
 add_release_weight(key,age)
 model.visible=enabled
 for m in hidden_meshes:m.visible=not enabled
 if not enabled:return
 model.position.y=base_y
 var ng=rig.global_basis.orthonormalized();var og=old.global_basis.orthonormalized();var target=[]
 for i in rig.get_bone_count():
  var oi=old_index(rig.get_bone_name(i));var nb=rig.get_bone_global_rest(i).basis.orthonormalized()
  if oi<0:target.append(nb);continue
  var rb=old.get_bone_global_rest(oi).basis.orthonormalized();var ab=old.get_bone_global_pose(oi).basis.orthonormalized()
  target.append((ng.inverse()*(og*ab)*(og*rb).inverse()*(ng*nb)).orthonormalized())
 for i in rig.get_bone_count():
  var parent=rig.get_bone_parent(i);var basis=target[parent].inverse()*target[i] if parent>=0 else target[i]
  rig.set_bone_pose_position(i,rig.get_bone_rest(i).origin);rig.set_bone_pose_rotation(i,basis.get_rotation_quaternion().normalized());rig.set_bone_pose_scale(i,Vector3.ONE)
  if rig.get_bone_name(i)=="Hips":
   var oi=old_index("Hips");var shift=old.global_basis*(old.get_bone_global_pose(oi).origin-old.get_bone_global_rest(oi).origin)
   rig.set_bone_pose_position(i,rig.get_bone_rest(i).origin+rig.global_basis.inverse()*shift)
 rig.force_update_all_bone_transforms()
 # Keep the original body rhythm. Solve limbs against the new body proportions.
 for side in ["Left","Right"]:
  for pair in [[side+"UpLeg",side+"Leg"],[side+"Leg",side+"Foot"]]:align_direction(pair[0],pair[1])
  for part in ["Foot","ToeBase"]:
   var i=rig.find_bone(side+part)
   var wanted=(rig.global_basis*target[i]).orthonormalized().get_rotation_quaternion()
   var current=(rig.global_basis*rig.get_bone_global_pose(i).basis).orthonormalized().get_rotation_quaternion()
   rotate_world(i,wanted*current.inverse())
 for side in ["Left","Right"]:solve_arm(side,delta)
 # Correct penetration only; do not flatten the original vertical weight shift.
 var lowest=INF
 for side in ["Left","Right"]:
  var heel=rig.to_global(rig.get_bone_global_pose(rig.find_bone(side+"Foot")).origin)
  lowest=minf(lowest,heel.y-.10*model.scale.y)
 if lowest<-.005:model.position.y+=minf(.06,-.005-lowest)/donor.global_basis.y.length()
 var hand=rig.to_global(rig.get_bone_global_pose(rig.find_bone("RightHand")).origin)
 var oldhand=old_wand_hand
 var finger=(rig.global_basis*rig.get_bone_global_pose(rig.find_bone("RightHand")).basis.y).normalized()
 grip_offset=hand-oldhand+finger*.018*model.scale.y
 donor.wand.global_position+=grip_offset
 # Existing wand orientation and animated ornament are retained; translate its socket to V3 hand.
 for mesh in meshes:
  if mesh.mesh.get_blend_shape_count()>0:mesh.set_blend_shape_value(0,0. if action=="chain" else .85)
 for i in rig.get_bone_count():
  if not rig.get_bone_global_pose(i).is_finite():bad+=1
 samples+=1
func rotate_world(index:int,q:Quaternion):
 var target=rig.global_basis.inverse()*Basis(q)*rig.global_basis*rig.get_bone_global_pose(index).basis
 var parent=rig.get_bone_parent(index);var local=rig.get_bone_global_pose(parent).basis.inverse()*target if parent>=0 else target
 rig.set_bone_pose_rotation(index,local.orthonormalized().get_rotation_quaternion());rig.force_update_all_bone_transforms()
func align_direction(joint:String,tip:String):
 var j=rig.find_bone(joint);var t=rig.find_bone(tip);var oj=old_index(joint);var ot=old_index(tip)
 if min(j,t,oj,ot)<0:return
 var a=(rig.to_global(rig.get_bone_global_pose(t).origin)-rig.to_global(rig.get_bone_global_pose(j).origin)).normalized();var b=(old.to_global(old.get_bone_global_pose(ot).origin)-old.to_global(old.get_bone_global_pose(oj).origin)).normalized()
 if a.length_squared()>.5 and b.length_squared()>.5:rotate_world(j,Quaternion(a,b))

func add_release_weight(key:String,t:float):
 if donor==null:return
 if key=="idle":
  var breath=sin(view.clock*TAU/3.6)
  donor._rotate_joint("Spine",Vector3.RIGHT,.45*breath)
  donor._rotate_joint("Spine01",Vector3.RIGHT,.30*breath)
 elif key=="attack":
  var load=smoothstep(0.,.30,t)*(1.-smoothstep(.43,.52,t))
  var burst=smoothstep(.43,.50,t)*(1.-smoothstep(.53,.73,t))
  donor._rotate_joint("Spine",Vector3.RIGHT,-.9*load+2.0*burst)
  donor._rotate_joint("RightForeArm",Vector3.RIGHT,2.0*burst)
 elif key=="skill":
  var power=0.
  for beat:float in [.60,1.,1.4,74./30.]:power+=(1.7 if beat>2 else .65)*smoothstep(beat-.09,beat,t)*(1.-smoothstep(beat+.025,beat+.23,t))
  donor._rotate_joint("Spine",Vector3.RIGHT,1.6*power)
  donor._rotate_joint("RightForeArm",Vector3.RIGHT,1.5*power)
 elif key=="chain":
  var open=smoothstep(.58,1.03,t)*(1.-smoothstep(2.08,2.86,t))
  donor._rotate_joint("neck",Vector3.RIGHT,-6.0*open)
 old.force_update_all_bone_transforms()
func solve_arm(side:String,delta:float):
 var arm=rig.find_bone(side+"Arm");var elbow=rig.find_bone(side+"ForeArm");var hand=rig.find_bone(side+"Hand")
 var oa=old_index(side+"Arm");var oe=old_index(side+"ForeArm");var oh=old_index(side+"Hand")
 var a=rig.to_global(rig.get_bone_global_pose(arm).origin);var b=rig.to_global(rig.get_bone_global_pose(elbow).origin);var c=rig.to_global(rig.get_bone_global_pose(hand).origin)
 var ax=old.to_global(old.get_bone_global_pose(oa).origin);var bx=old.to_global(old.get_bone_global_pose(oe).origin);var cx=old.to_global(old.get_bone_global_pose(oh).origin)
 var upper=a.distance_to(b);var lower=b.distance_to(c);var ratio=(upper+lower)/maxf(.001,ax.distance_to(bx)+bx.distance_to(cx))
 var goal=a+(cx-ax)*ratio
 var outward=model.global_basis.x.normalized()*(1. if side=="Left" else -1.)
 var chest=rig.to_global(rig.get_bone_global_pose(rig.find_bone("Spine")).origin)
 var clearance=.245 if action in ["idle","walk"] else .18
 var lateral=(goal-chest).dot(outward)
 var low_arm=1.-smoothstep(a.y+.03,a.y+.25,goal.y)
 goal+=outward*maxf(0.,clearance-lateral)*low_arm
 var direction=(goal-a).normalized();var distance=clampf(a.distance_to(goal),absf(upper-lower)+.002,(upper+lower)*.975)
 goal=a+direction*distance
 var pole=(bx-ax)*ratio+outward*(upper+lower)*.28-Vector3.UP*(upper+lower)*.035
 pole-=direction*pole.dot(direction)
 if pole.length_squared()<.00001:pole=outward-direction*outward.dot(direction)
 pole=pole.normalized()
 if poles.has(side):pole=Vector3(poles[side]).slerp(pole,1.-exp(-clampf(delta,1./120.,1./15.)/.035)).normalized()
 pole=(pole-direction*pole.dot(direction)).normalized()
 poles[side]=pole
 var along=(upper*upper-lower*lower+distance*distance)/(2.*distance)
 var height=sqrt(maxf(0.,upper*upper-along*along));var elbow_goal=a+direction*along+pole*height
 rotate_world(arm,Quaternion((b-a).normalized(),(elbow_goal-a).normalized()))
 b=rig.to_global(rig.get_bone_global_pose(elbow).origin);c=rig.to_global(rig.get_bone_global_pose(hand).origin)
 rotate_world(elbow,Quaternion((c-b).normalized(),(goal-b).normalized()))
 c=rig.to_global(rig.get_bone_global_pose(hand).origin);max_hand_ik_error=maxf(max_hand_ik_error,c.distance_to(goal))
 # Transfer wrist motion relative to the forearm, instead of accumulating arm-axis corrections.
 var relative=old.get_bone_global_pose(oe).basis.orthonormalized().inverse()*old.get_bone_global_pose(oh).basis.orthonormalized()
 var bind=old.get_bone_global_rest(oe).basis.orthonormalized().inverse()*old.get_bone_global_rest(oh).basis.orthonormalized()
 var q=(relative*bind.inverse()).orthonormalized().get_rotation_quaternion().normalized()
 var angle=Quaternion.IDENTITY.angle_to(q)
 if angle>deg_to_rad(24.):q=Quaternion.IDENTITY.slerp(q,deg_to_rad(24.)/angle)
 max_wrist_degrees=maxf(max_wrist_degrees,rad_to_deg(Quaternion.IDENTITY.angle_to(q)))
 var new_bind=rig.get_bone_global_rest(elbow).basis.orthonormalized().inverse()*rig.get_bone_global_rest(hand).basis.orthonormalized()
 var wanted=(rig.global_basis*rig.get_bone_global_pose(elbow).basis*Basis(q)*new_bind).orthonormalized().get_rotation_quaternion()
 var now=(rig.global_basis*rig.get_bone_global_pose(hand).basis).orthonormalized().get_rotation_quaternion();rotate_world(hand,wanted*now.inverse())

func _exit_tree():
 view=null;donor=null;old=null;rig=null
 meshes.clear();hidden_meshes.clear();poles.clear()
