extends RefCounted
var saved=[]
var samples=0
func restore():
 for e in saved:
  if is_instance_valid(e.rig):e.rig.set_bone_pose_rotation(e.index,e.rotation)
 saved.clear()
func apply(b):
 var d=b.campaign_saebom
 if d==null or b.units[2].move!="attack":return
 var rig=d.rig
 for i in rig.get_bone_count():saved.append({"rig":rig,"index":i,"rotation":rig.get_bone_pose_rotation(i)})
 var age=float(b.units[2].age);var duration=maxf(.7,d.span("attack"))
 var wind=smoothstep(0.,.23,age);var cut=smoothstep(.23,13./30.,age);var recover=smoothstep(.61,duration,age)
 var back=smoothstep(13./30.,.60,age)
 var yaw=lerpf(lerpf(-14.*wind,23.,cut),-15.,back)*(1.-recover)
 d.turn_joint("Spine",Vector3.UP,yaw*.6);d.turn_joint("Spine01",Vector3.UP,yaw*.4)
 d.turn_joint("Spine02",Vector3.RIGHT,(-4.*wind+7.*cut)*(1.-recover))
 rig.force_update_all_bone_transforms()
 var side=(rig.get_bone_global_rest(rig.find_bone("LeftArm")).origin-rig.get_bone_global_rest(rig.find_bone("RightArm")).origin).normalized()
 side=side.slide(Vector3.UP).normalized();var front=side.cross(Vector3.UP).normalized()
 for prefix in ["Right","Left"]:
  var a=rig.find_bone(prefix+"Arm");var elbow=rig.find_bone(prefix+"ForeArm");var hand=rig.find_bone(prefix+"Hand")
  var length=d.joint_pos(a).distance_to(d.joint_pos(elbow))+d.joint_pos(elbow).distance_to(d.joint_pos(hand))
  var offset:Vector3
  var pole:Vector3
  if prefix=="Right":
   offset=(-side*.61+front*.30+Vector3.UP*.32).lerp(side*.53+front*.61-Vector3.UP*.21,cut).lerp(-side*.40+front*.72+Vector3.UP*.10,back)
   pole=-side*.55-Vector3.UP*.75+front*.15
  else:
   offset=side*(.48+.12*cut-.13*back)-Vector3.UP*.57+front*.17
   pole=side*.7-Vector3.UP*.6
  var strength=wind*(1.-recover)
  d.reach(a,elbow,hand,d.joint_pos(hand).lerp(d.joint_pos(a)+length*offset,strength),pole)
 rig.force_update_all_bone_transforms()
 var attachment=d.grip.get_parent() as BoneAttachment3D
 if attachment:attachment.on_skeleton_update()
 if d.v3_adapter!=null:
  d.v3_adapter.update_pose(1./30.);d.v3_adapter.blade.visible=true
 d.view.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 samples+=1
