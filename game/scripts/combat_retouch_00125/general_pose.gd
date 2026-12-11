extends "res://scripts/combat_retouch_00125/general_base.gd"
var visible_pelvis_drop=0.
var visible_knee_bend=0.
var foot_anchor_error=-1.
var charge_leg_pose={}
var arm_extension_ratio=0.
var thrust_extension=0.
var tilted_model
var tilted_blade
var before_model:Transform3D
var before_blade:Transform3D
func restore():
 super.restore()
 if is_instance_valid(tilted_model):tilted_model.global_transform=before_model
 if is_instance_valid(tilted_blade):tilted_blade.global_transform=before_blade
 tilted_model=null;tilted_blade=null
func update():
 if battle==null:return
 var u=battle.units[2]
 if u.move=="skill" and started<0.:
  started=float(battle.elapsed)-float(u.age);home=u.feet;prey=battle.units[int(u.victim)].feet
 if started<0.:return
 var real_t=float(battle.elapsed)-started
 var t=pose_time(real_t);last_age=real_t
 if t>2.15:return
 if u.move!="skill":return
 var d=battle.campaign_saebom;var view=u.actor.preview
 var axis=home.direction_to(prey);var side2=axis.orthogonal()
 var approach=smoothstep(.15,.70,t)*(1.-smoothstep(1.35,1.80,t))
 var hop=sin(PI*clampf((t-.18)/.50,0.,1.))*12.
 current_ground=home+axis*approach*34.
 var far=prey+axis*85.
 if t>=1.00 and t<1.10:
  var travel=(t-1.00)/.10;current_ground=(home+axis*34.).lerp(far,travel);hop=sin(PI*travel)*10.
 elif t>=1.10 and t<1.30:current_ground=far;hop=0.
 elif t>=1.30 and t<1.40:
  var travel=(t-1.30)/.10;current_ground=far.lerp(home,travel);hop=sin(PI*travel)*9.
 elif t>=1.40:current_ground=home;hop=0.
 view.position=current_ground-Vector2(0.,hop)
 var forward_heading=battle._ground_heading(view.camera,prey-home)
 var reverse_heading=battle._ground_heading(view.camera,home-prey)
 var facing=forward_heading+TAU*smoothstep(.20,.65,t)
 if t>=1.10 and t<1.30:facing=lerp_angle(forward_heading,reverse_heading,smoothstep(1.17,1.27,t))
 elif t>=1.30 and t<1.40:facing=reverse_heading
 elif t>=1.40:facing=lerp_angle(reverse_heading,forward_heading,smoothstep(1.44,1.74,t))
 view.display.visible=true;view.pivot.rotation.y=facing
 view.z_index=int(current_ground.y)
 var rig=d.rig
 for i in rig.get_bone_count():saved.append({"rig":rig,"index":i,"rotation":rig.get_bone_pose_rotation(i),"position":rig.get_bone_pose_position(i)})
 d.player.play("09_CombatReady",0.);d.player.pause();d.player.seek(0.,true)
 var front_charge=real_t>=.90 and real_t<1.60
 var far_charge=real_t>=1.70 and real_t<2.20
 var charge=clampf((real_t-.90)/.70,0.,1.) if front_charge else clampf((real_t-1.70)/.50,0.,1.)
 var spring=smoothstep(0.,1.,charge)
 var launching=(real_t>=1.60 and real_t<1.70) or (real_t>=2.20 and real_t<2.30)
 var launch_age=real_t-(1.60 if real_t<2. else 2.20)
 var extension=1.-pow(1.-clampf(launch_age/.06,0.,1.),3.) if launching else 0.
 thrust_extension=extension
 var pass_power=smoothstep(.96,1.00,t)*(1.-smoothstep(1.40,1.62,t))
 var gather=smoothstep(0.,.18,t)
 var first=smoothstep(.31,.53,t)
 var second=smoothstep(.72,.93,t)
 var finish=smoothstep(1.07,1.30,t)
 var recover=smoothstep(1.40,1.80,t)
 var swing=first-second+finish*.75
 var torso=lerpf(-22.*gather,25.,first)-second*43.+finish*28.
 if front_charge or far_charge:torso=lerpf(-6.,-13.,spring)
 if launching:torso=lerpf(-13.,8.,extension)
 d.turn_joint("Spine",Vector3.UP,torso*.6*(1.-recover));d.turn_joint("Spine01",Vector3.UP,torso*.4*(1.-recover))
 var crouch=(.07*gather*(1.-first)+.035*sin(PI*clampf((t-.60)/.18,0.,1.)))*(1.-recover)+.035*pass_power
 if front_charge or far_charge:crouch=.02+.10*spring
 if launching:crouch=lerpf(.12,.028,extension)
 var hips=rig.find_bone("Hips");var pos=rig.get_bone_pose_position(hips)
 var hips_back=(.015+.025*spring) if front_charge or far_charge else 0.
 if launching:hips_back=lerpf(.04,0.,extension)
 rig.set_bone_pose_position(hips,pos-Vector3(0.,crouch,hips_back))
 var upper_pitch=(4.+3.*spring) if front_charge or far_charge else (-12.*gather+first*18.-second*9.)*(1.-recover)
 if launching:upper_pitch=lerpf(7.,3.,extension)
 if far_charge:upper_pitch+=12.*(1.-smoothstep(1.70,1.77,real_t))
 d.turn_joint("Spine02",Vector3.RIGHT,upper_pitch)
 var tuck=sin(PI*clampf((t-.18)/.50,0.,1.))
 d.turn_joint("LeftUpLeg",Vector3.RIGHT,-18.*tuck);d.turn_joint("RightUpLeg",Vector3.RIGHT,10.*tuck)
 d.turn_joint("LeftLeg",Vector3.RIGHT,20.*tuck);d.turn_joint("RightLeg",Vector3.RIGHT,15.*tuck)
 if front_charge or far_charge:
  d.turn_joint("LeftUpLeg",Vector3.RIGHT,-12.-13.*spring);d.turn_joint("RightUpLeg",Vector3.RIGHT,10.+11.*spring)
  d.turn_joint("LeftLeg",Vector3.RIGHT,18.+17.*spring);d.turn_joint("RightLeg",Vector3.RIGHT,20.+18.*spring)
 else:
  d.turn_joint("LeftUpLeg",Vector3.RIGHT,-16.*pass_power);d.turn_joint("RightUpLeg",Vector3.RIGHT,13.*pass_power)
  d.turn_joint("LeftLeg",Vector3.RIGHT,31.*pass_power);d.turn_joint("RightLeg",Vector3.RIGHT,47.*pass_power)
 rig.force_update_all_bone_transforms()
 var side=(rig.get_bone_global_rest(rig.find_bone("LeftArm")).origin-rig.get_bone_global_rest(rig.find_bone("RightArm")).origin).slide(Vector3.UP).normalized()
 var front=side.cross(Vector3.UP).normalized()
 for prefix in ["Right","Left"]:
  var a=rig.find_bone(prefix+"Arm");var e=rig.find_bone(prefix+"ForeArm");var hand=rig.find_bone(prefix+"Hand")
  var length=d.joint_pos(a).distance_to(d.joint_pos(e))+d.joint_pos(e).distance_to(d.joint_pos(hand))
  var offset:Vector3;var pole:Vector3
  if prefix=="Right":
   var wind=-side*.52+front*.29+Vector3.UP*.48
   var cut_end=side*.59+front*.63-Vector3.UP*.22
   offset=wind.lerp(cut_end,clampf(swing,0.,1.))
   if t>1.07:offset=offset.lerp(front*.88-side*.07+Vector3.UP*.06,finish)
   if t>=.97:offset=offset.lerp(front*.72-side*.06+Vector3.UP*.56,pass_power)
   var loaded=front*.12-side*.22-Vector3.UP*.49
   if front_charge or far_charge:offset=loaded
   if launching:offset=loaded.lerp(front*.76-side*.04+Vector3.UP*.60,extension)
   pole=(-side*.32-Vector3.UP*.90) if front_charge or far_charge else -side*.6-Vector3.UP*.65
  else:
   offset=side*.26+front*.03-Vector3.UP*.45 if front_charge or far_charge else side*.6-Vector3.UP*.53-front*.05
   pole=side*.7-Vector3.UP*.6
  d.reach(a,e,hand,d.joint_pos(hand).lerp(d.joint_pos(a)+length*offset,gather*(1.-recover)),pole)
 rig.force_update_all_bone_transforms()
 var attach=d.grip.get_parent() as BoneAttachment3D
 if attach:attach.on_skeleton_update()
 d.v3_adapter.update_pose(1./30.);d.v3_adapter.blade.visible=true
 visible_pelvis_drop=0.;visible_knee_bend=0.
 if front_charge or far_charge or launching:
  var nr=d.v3_adapter.rig
  var actual_hip=nr.find_bone("Hips")
  var before_hand=nr.to_global(nr.get_bone_global_pose(nr.find_bone("RightHand")).origin)
  var drop=.025+.145*spring if front_charge or far_charge else lerpf(.17,.035,extension)
  var back=.012+.028*spring if front_charge or far_charge else lerpf(.04,0.,extension)
  nr.set_bone_pose_position(actual_hip,nr.get_bone_rest(actual_hip).origin-Vector3(0.,drop,back))
  nr.force_update_all_bone_transforms()
  var after_hand=nr.to_global(nr.get_bone_global_pose(nr.find_bone("RightHand")).origin)
  d.v3_adapter.blade.global_position+=after_hand-before_hand
  visible_pelvis_drop=drop
 foot_anchor_error=-1.
 if front_charge or far_charge:
  var plant=1.0
  if plant>.001:plant_visible_feet(d.v3_adapter.rig,plant)
  for name in ["LeftUpLeg","LeftLeg","LeftFoot","LeftToeBase","RightUpLeg","RightLeg","RightFoot","RightToeBase"]:
   var index=d.v3_adapter.rig.find_bone(name);charge_leg_pose[index]=d.v3_adapter.rig.get_bone_pose_rotation(index)
 elif launching and not charge_leg_pose.is_empty():
  var nr=d.v3_adapter.rig
  for index in charge_leg_pose:nr.set_bone_pose_rotation(index,(charge_leg_pose[index] as Quaternion).slerp(nr.get_bone_pose_rotation(index),extension).normalized())
  nr.force_update_all_bone_transforms()
 for mesh in d.v3_adapter.visible_meshes:
  if mesh.mesh.get_blend_shape_count()>0:mesh.set_blend_shape_value(0,1.)
 var tilt=38.*smoothstep(.97,1.00,t)*(1.-smoothstep(1.40,1.58,t))
 if t>=1.10 and t<1.27:tilt=lerpf(38.,14.,smoothstep(1.10,1.16,t))
 elif t>=1.27 and t<1.30:tilt=lerpf(14.,38.,smoothstep(1.27,1.30,t))
 if front_charge:tilt=0.
 elif far_charge:tilt=0.
 if launching:tilt=38.*extension
 if tilt>.05:
  tilted_model=d.v3_adapter.model;tilted_blade=d.v3_adapter.blade
  before_model=tilted_model.global_transform;before_blade=tilted_blade.global_transform
  var nr=d.v3_adapter.rig
  var pivot=nr.to_global(nr.get_bone_global_pose(nr.find_bone("Hips")).origin)
  var rotate=Basis(before_model.basis.x.normalized(),deg_to_rad(tilt))
  var transform=Transform3D(Basis.IDENTITY,pivot)*Transform3D(rotate,Vector3.ZERO)*Transform3D(Basis.IDENTITY,-pivot)
  tilted_model.global_transform=transform*before_model;tilted_blade.global_transform=transform*before_blade
 if front_charge or far_charge:
  var nr=d.v3_adapter.rig
  var hip_pos=nr.get_bone_global_pose(nr.find_bone("RightUpLeg")).origin
  var knee_pos=nr.get_bone_global_pose(nr.find_bone("RightLeg")).origin
  var foot_pos=nr.get_bone_global_pose(nr.find_bone("RightFoot")).origin
  visible_knee_bend=180.-rad_to_deg((hip_pos-knee_pos).angle_to(foot_pos-knee_pos))
 d.view.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 if real_t>=.90 and not (real_t>=1.60 and real_t<1.70) and not (real_t>=2.20 and real_t<2.30):
  ground_charge(d,real_t)
 var armrig=d.v3_adapter.rig
 var a=armrig.get_bone_global_pose(armrig.find_bone("RightArm")).origin
 var elbow=armrig.get_bone_global_pose(armrig.find_bone("RightForeArm")).origin
 var hand=armrig.get_bone_global_pose(armrig.find_bone("RightHand")).origin
 arm_extension_ratio=a.distance_to(hand)/maxf(.001,a.distance_to(elbow)+elbow.distance_to(hand))
 battle.paint.queue_redraw()
func motion():pass

func pose_time(t:float)->float:
 if t<.90:return t/.90*.97
 if t<1.60:return lerpf(.97,1.,(t-.90)/.70)
 if t<1.70:return lerpf(1.,1.10,(t-1.60)/.10)
 if t<2.20:return lerpf(1.10,1.30,(t-1.70)/.50)
 if t<2.30:return lerpf(1.30,1.40,(t-2.20)/.10)
 if t<2.85:return lerpf(1.40,1.80,(t-2.30)/.55)
 return 1.80+(t-2.85)*.3

func ground_charge(d,time:float):
 var model=d.v3_adapter.model;var blade=d.v3_adapter.blade;var nr=d.v3_adapter.rig
 var original=before_model if is_instance_valid(tilted_model) else model.global_transform
 var relative=model.global_transform.affine_inverse()*nr.global_transform
 var floor_y=1000.;var foot_y=1000.
 for name in ["LeftToeBase","RightToeBase"]:
  var index=nr.find_bone(name)
  floor_y=minf(floor_y,(original*relative*nr.get_bone_global_rest(index).origin).y)
  foot_y=minf(foot_y,nr.to_global(nr.get_bone_global_pose(index).origin).y)
 var delta=floor_y-foot_y
 var weight=smoothstep(2.30,2.40,time) if time>=2.30 else 1.
 if not is_instance_valid(tilted_model):
  tilted_model=model;before_model=model.global_transform
  tilted_blade=blade;before_blade=blade.global_transform
 model.global_position.y+=delta*weight;blade.global_position.y+=delta*weight

func contact_shadow(layer:Node2D):
 if battle==null:return
 var ground=current_ground
 layer.draw_texture_rect(soft_tex,Rect2(ground-Vector2(24.,6.),Vector2(48.,12.)),false,Color(.10,.07,.035,.20))

func point_leg(rig:Skeleton3D,joint:int,child:int,target:Vector3):
 var pose=rig.get_bone_global_pose(joint)
 var from=(rig.get_bone_global_pose(child).origin-pose.origin).normalized()
 var to=(target-pose.origin).normalized()
 if from.length_squared()<.5 or to.length_squared()<.5:return
 var desired=Basis(Quaternion(from,to))*pose.basis.orthonormalized()
 var parent=rig.get_bone_parent(joint)
 var local=rig.get_bone_global_pose(parent).basis.orthonormalized().inverse()*desired if parent>=0 else desired
 rig.set_bone_pose_rotation(joint,local.get_rotation_quaternion().normalized());rig.force_update_all_bone_transforms()
func plant_visible_feet(rig:Skeleton3D,weight:float):
 var before={}
 var targets={}
 for side in ["Left","Right"]:
  for name in [side+"UpLeg",side+"Leg",side+"Foot",side+"ToeBase"]:
   var index=rig.find_bone(name);before[index]=rig.get_bone_pose_rotation(index)
  var upper=rig.find_bone(side+"UpLeg");var knee=rig.find_bone(side+"Leg");var ankle=rig.find_bone(side+"Foot")
  var a=rig.get_bone_global_pose(upper).origin;var b=rig.get_bone_global_pose(knee).origin;var c=rig.get_bone_global_pose(ankle).origin
  var target=rig.get_bone_global_rest(ankle).origin;targets[ankle]=target
  var l1=a.distance_to(b);var l2=b.distance_to(c)
  var dir=a.direction_to(target);var distance=clampf(a.distance_to(target),absf(l1-l2)+.001,l1+l2-.001)
  var along=(l1*l1-l2*l2+distance*distance)/(2.*distance)
  # Knees bend forward over planted feet, rather than folding the shins backward in space.
  var pole=Vector3(0.,0.,1.).slide(dir).normalized()
  var elbow=a+dir*along+pole*sqrt(maxf(0.,l1*l1-along*along))
  point_leg(rig,upper,knee,elbow);point_leg(rig,knee,ankle,a+dir*distance)
  var desired=rig.get_bone_global_rest(ankle).basis.orthonormalized()
  var local=rig.get_bone_global_pose(knee).basis.orthonormalized().inverse()*desired
  rig.set_bone_pose_rotation(ankle,local.get_rotation_quaternion().normalized())
  var toe=rig.find_bone(side+"ToeBase");rig.set_bone_pose_rotation(toe,rig.get_bone_rest(toe).basis.orthonormalized().get_rotation_quaternion())
  rig.force_update_all_bone_transforms()
 for index in before:
  rig.set_bone_pose_rotation(index,(before[index] as Quaternion).slerp(rig.get_bone_pose_rotation(index),weight).normalized())
 rig.force_update_all_bone_transforms()
 if weight>.999:
  foot_anchor_error=0.
  for ankle in targets:foot_anchor_error=maxf(foot_anchor_error,rig.get_bone_global_pose(ankle).origin.distance_to(targets[ankle]))
