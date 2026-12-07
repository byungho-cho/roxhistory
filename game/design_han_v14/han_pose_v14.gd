extends RefCounted
var arm_states={}
var grip_states={}
var shoulder_states={}
var step_delta:=1.0/60.0
var attacking:=false
var metrics={"samples":0,"max_ankle_shift":0.0,"grounded_foot_corrections":0,"spine_scale":1.08,"hand_scale":1.07,"arm_filtered_samples":0,"arm_fallbacks":0,"maximum_wrist_error":0.0,"maximum_pole_adjust_degrees":0.0,"shoulder_samples":0,"maximum_shoulder_drop_m":0.0,"shoulder_wrist_error":0.0}
func apply_model(model,delta:=1.0/60.0,swinging:=false):
 step_delta=clampf(delta,1.0/240.,1.0/15.);attacking=swinging
 if not is_instance_valid(model.rig):return
 var rig:Skeleton3D=model.rig
 var grip_mesh=model.grip_mesh
 if is_instance_valid(grip_mesh) and grip_mesh.mesh.get_blend_shape_count()>0:
  var held=String(model.duel_active_key).begins_with("retouch_") and not String(model.duel_active_key).begins_with("retouch_travel_")
  var id=model.get_instance_id()
  var target=.90 if held else 0.
  var previous:float=grip_states.get(id,target)
  var value=lerpf(previous,target,1.-exp(-step_delta/.075))
  grip_states[id]=value
  grip_mesh.set_blend_shape_value(0,value)
 var hand=rig.find_bone("RightHand")
 var before_hand:Transform3D=model.bone_world(hand)
 var before_weapon:Transform3D=model.approved_weapon.global_transform
 var spine=rig.find_bone("Spine")
 rig.set_bone_pose_scale(spine,Vector3(1.08,1.,1.08))
 for key in ["LeftHand","RightHand"]:
  var idx=rig.find_bone(key)
  if idx>=0:rig.set_bone_pose_scale(idx,Vector3.ONE*1.07)
 rig.force_update_all_bone_transforms()
 for side in ["Right","Left"]:correct_foot(rig,side)
 model.approved_weapon.global_transform=model.bone_world(hand)*before_hand.affine_inverse()*before_weapon
 lower_shoulder(model)
 for side in ["Right","Left"]:soften_arm(model,side)
 metrics.samples+=1
func correct_foot(rig:Skeleton3D,side:String):
 var foot=rig.find_bone(side+"Foot");var toe=rig.find_bone(side+"ToeBase")
 if foot<0 or toe<0:return
 var before=rig.get_bone_global_pose(foot)
 var rest=rig.get_bone_global_rest(foot)
 var current_world=rig.to_global(before.origin)
 var rest_world=rig.to_global(rest.origin)
 var lift=current_world.y-rest_world.y
 var weight=1.-smoothstep(.045,.105,lift)
 if weight<.001:return
 var rest_forward=(rig.get_bone_global_rest(toe).origin-rest.origin).slide(Vector3.UP).normalized()
 var current_forward=(rig.get_bone_global_pose(toe).origin-before.origin).slide(Vector3.UP).normalized()
 if current_forward.length_squared()<.01:return
 var yaw=rest_forward.signed_angle_to(current_forward,Vector3.UP)
 var desired=Basis(Vector3.UP,yaw)*rest.basis.orthonormalized()
 var parent=rig.get_bone_global_pose(rig.get_bone_parent(foot)).basis.orthonormalized()
 var rotation=(parent.inverse()*desired).get_rotation_quaternion().normalized()
 rig.set_bone_pose_rotation(foot,rig.get_bone_pose_rotation(foot).slerp(rotation,weight))
 rig.set_bone_pose(toe,rig.get_bone_pose(toe).interpolate_with(rig.get_bone_rest(toe),weight))
 rig.force_update_all_bone_transforms()
 metrics.max_ankle_shift=maxf(metrics.max_ankle_shift,before.origin.distance_to(rig.get_bone_global_pose(foot).origin))
 metrics.grounded_foot_corrections+=1

func soften_arm(model,side:String):
 var rig:Skeleton3D=model.rig
 var upper=rig.find_bone(side+"Arm");var fore=rig.find_bone(side+"ForeArm");var hand=rig.find_bone(side+"Hand")
 if upper<0 or fore<0 or hand<0:return
 var up_pose=rig.get_bone_global_pose(upper)
 var fore_pose=rig.get_bone_global_pose(fore)
 var hand_pose=rig.get_bone_global_pose(hand)
 var shoulder:Vector3=up_pose.origin;var elbow:Vector3=fore_pose.origin;var wrist:Vector3=hand_pose.origin
 var axis=shoulder.direction_to(wrist)
 var pole=(elbow-shoulder).slide(axis)
 var key=str(model.get_instance_id())+side
 if pole.length()<.65:return
 pole=pole.normalized()
 if not arm_states.has(key):arm_states[key]=pole
 var previous:Vector3=arm_states.get(key,pole)
 previous=previous.slide(axis).normalized()
 if previous.length_squared()<.5:previous=pole
 var angle=previous.angle_to(pole)
 var alpha=1.-exp(-step_delta/(.045 if side=="Right" else .060))
 var filtered=previous.slerp(pole,alpha).normalized()
 # Limit the visual elbow change while the hand and blade keep their authored timing.
 var adjust=pole.angle_to(filtered)
 if adjust>deg_to_rad(9.):filtered=pole.slerp(filtered,deg_to_rad(9.)/adjust).normalized()
 if pole.angle_to(filtered)<deg_to_rad(.2):
  arm_states[key]=filtered;return
 var distance=shoulder.distance_to(wrist)
 var length1=shoulder.distance_to(elbow);var length2=elbow.distance_to(wrist)
 if distance<.01:return
 var along=(length1*length1-length2*length2+distance*distance)/(2.*distance)
 var height=sqrt(maxf(0.,length1*length1-along*along))
 if height<.65:return
 var before=[rig.get_bone_pose(upper),rig.get_bone_pose(fore),rig.get_bone_pose(hand)]
 var weapon:Transform3D=model.approved_weapon.global_transform
 var old_world:Vector3=model.bone_world(hand).origin
 var accepted=false
 for attempt in 4:
  for i in 3:rig.set_bone_pose([upper,fore,hand][i],before[i])
  rig.force_update_all_bone_transforms()
  var used_pole=pole.slerp(filtered,pow(.5,attempt)).normalized()
  var goal=shoulder+axis*along+used_pole*height
  var up=up_pose
  var q=Quaternion(shoulder.direction_to(elbow),shoulder.direction_to(goal))
  up.basis=Basis(q)*up.basis
  rig.set_bone_global_pose(upper,up)
  rig.set_bone_pose_position(upper,before[0].origin);rig.set_bone_pose_scale(upper,before[0].basis.get_scale())
  rig.force_update_all_bone_transforms()
  var moved=rig.get_bone_global_pose(fore)
  var moved_hand=rig.get_bone_global_pose(hand).origin
  var rotate=Quaternion(moved.origin.direction_to(moved_hand),moved.origin.direction_to(wrist))
  moved.basis=Basis(rotate)*moved.basis
  rig.set_bone_global_pose(fore,moved)
  rig.set_bone_pose_position(fore,before[1].origin);rig.set_bone_pose_scale(fore,before[1].basis.get_scale())
  rig.force_update_all_bone_transforms()
  var at=rig.get_bone_global_pose(hand);at.basis=hand_pose.basis
  rig.set_bone_global_pose(hand,at)
  rig.set_bone_pose_position(hand,before[2].origin);rig.set_bone_pose_scale(hand,before[2].basis.get_scale())
  rig.force_update_all_bone_transforms()
  var error=old_world.distance_to(model.bone_world(hand).origin)
  if error<=.001:
   metrics.arm_filtered_samples+=1
   metrics.maximum_wrist_error=maxf(metrics.maximum_wrist_error,error)
   metrics.maximum_pole_adjust_degrees=maxf(metrics.maximum_pole_adjust_degrees,rad_to_deg(pole.angle_to(used_pole)))
   arm_states[key]=used_pole;accepted=true;break
 if not accepted:
  for i in 3:rig.set_bone_pose([upper,fore,hand][i],before[i])
  rig.force_update_all_bone_transforms();metrics.arm_fallbacks+=1;arm_states[key]=pole
 model.approved_weapon.global_transform=weapon

func lower_shoulder(model):
 var rig:Skeleton3D=model.rig
 var key=model.get_instance_id()
 var active=attacking
 var amount:float=move_toward(shoulder_states.get(key,0.),1. if active else 0.,step_delta/.10)
 shoulder_states[key]=amount
 if amount<.001:return
 var collar=rig.find_bone("RightShoulder");var upper=rig.find_bone("RightArm");var fore=rig.find_bone("RightForeArm");var hand=rig.find_bone("RightHand")
 if collar<0:return
 var ids=[collar,upper,fore,hand];var before=[]
 for bone in ids:before.append(rig.get_bone_pose(bone))
 var original_upper=rig.get_bone_global_pose(upper).origin
 var original_elbow=rig.get_bone_global_pose(fore).origin
 var target_hand=rig.get_bone_global_pose(hand)
 var wrist_world:Vector3=model.bone_world(hand).origin
 var shoulder_world:Vector3=model.bone_world(upper).origin
 var weapon:Transform3D=model.approved_weapon.global_transform
 var length1=original_upper.distance_to(original_elbow)
 var length2=original_elbow.distance_to(target_hand.origin)
 var collar_pose=rig.get_bone_global_pose(collar)
 var ray=collar_pose.origin.direction_to(original_upper)
 var up=(rig.global_basis.inverse()*Vector3.UP).normalized()
 var axis=ray.cross(-up)
 if axis.length_squared()<.001:return
 var accepted=false
 for attempt in 4:
  for i in 4:rig.set_bone_pose(ids[i],before[i])
  rig.force_update_all_bone_transforms()
  var tilt=deg_to_rad(4.5)*amount*pow(.5,attempt)
  var collar_at=collar_pose;collar_at.basis=Basis(axis.normalized(),tilt)*collar_at.basis
  rig.set_bone_global_pose(collar,collar_at)
  rig.set_bone_pose_position(collar,before[0].origin);rig.set_bone_pose_scale(collar,before[0].basis.get_scale())
  rig.force_update_all_bone_transforms()
  var shoulder=rig.get_bone_global_pose(upper).origin
  var d=shoulder.distance_to(target_hand.origin)
  if d>=length1+length2-.001:continue
  var direction=shoulder.direction_to(target_hand.origin)
  var along=(length1*length1-length2*length2+d*d)/(2.*d)
  var height=sqrt(maxf(0.,length1*length1-along*along))
  var pole=(original_elbow-shoulder).slide(direction).normalized()
  if pole.length_squared()<.5:continue
  var elbow=shoulder+direction*along+pole*height
  var arm_at=rig.get_bone_global_pose(upper)
  var current_elbow=rig.get_bone_global_pose(fore).origin
  arm_at.basis=Basis(Quaternion(shoulder.direction_to(current_elbow),shoulder.direction_to(elbow)))*arm_at.basis
  rig.set_bone_global_pose(upper,arm_at)
  rig.set_bone_pose_position(upper,before[1].origin);rig.set_bone_pose_scale(upper,before[1].basis.get_scale())
  rig.force_update_all_bone_transforms()
  var fore_at=rig.get_bone_global_pose(fore)
  var current_hand=rig.get_bone_global_pose(hand).origin
  fore_at.basis=Basis(Quaternion(fore_at.origin.direction_to(current_hand),fore_at.origin.direction_to(target_hand.origin)))*fore_at.basis
  rig.set_bone_global_pose(fore,fore_at)
  rig.set_bone_pose_position(fore,before[2].origin);rig.set_bone_pose_scale(fore,before[2].basis.get_scale())
  rig.force_update_all_bone_transforms()
  var hand_at=rig.get_bone_global_pose(hand);hand_at.basis=target_hand.basis
  rig.set_bone_global_pose(hand,hand_at)
  rig.set_bone_pose_position(hand,before[3].origin);rig.set_bone_pose_scale(hand,before[3].basis.get_scale())
  rig.force_update_all_bone_transforms()
  var error=wrist_world.distance_to(model.bone_world(hand).origin)
  var drop=shoulder_world.y-model.bone_world(upper).origin.y
  if error<=.001 and drop>=0.:
   metrics.shoulder_samples+=1;metrics.maximum_shoulder_drop_m=maxf(metrics.maximum_shoulder_drop_m,drop);metrics.shoulder_wrist_error=maxf(metrics.shoulder_wrist_error,error)
   accepted=true;break
 if not accepted:
  for i in 4:rig.set_bone_pose(ids[i],before[i])
  rig.force_update_all_bone_transforms()
 model.approved_weapon.global_transform=weapon

func reset():
 arm_states.clear();grip_states.clear();shoulder_states.clear()
