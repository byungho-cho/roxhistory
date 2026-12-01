extends RefCounted

const IK := preload("res://scripts/hunt_deer_approved_pose.gd")

static func recoil(m, cam: Camera3D, t: float) -> void:
	var rig:Skeleton3D=m.rig
	var back:Vector3=(rig.global_basis.inverse()*(-cam.global_basis.x)).normalized()
	var up:Vector3=(rig.global_basis.inverse()*Vector3.UP).normalized()
	var axis:=up.cross(back).normalized()
	var hand:int=m.hand_index
	var palm_at:=rig.get_bone_global_pose(hand)
	var mount:Transform3D=m.bone_world(hand).affine_inverse()*m.approved_weapon.global_transform
	var weight:=smoothstep(-.028,.105,t)*(1.-smoothstep(.13,.45,t))
	var counter:=.10*exp(-pow((t-.345)/.075,2.))
	var hip:=rig.find_bone("Hips")
	var pelvis:=rig.get_bone_global_pose(hip)
	var feet:Array[Transform3D]=[]
	for n in ["LeftFoot","RightFoot"]:feet.append(rig.get_bone_global_pose(rig.find_bone(n)))
	var torso:=pelvis.origin.distance_to(rig.get_bone_global_pose(rig.find_bone("RightShoulder")).origin)
	pelvis.origin+=(back*.29-up*.095)*torso*weight
	pelvis.basis=Basis(axis,.115*weight)*pelvis.basis
	rig.set_bone_global_pose(hip,pelvis)
	for j in range(2):
		var side: String=["Left","Right"][j]
		var ankle:=rig.find_bone(side+"Foot")
		var thigh:=rig.get_bone_global_pose(rig.find_bone(side+"UpLeg")).origin
		var knee:=rig.get_bone_global_pose(rig.find_bone(side+"Leg")).origin
		IK._solve_hoof(rig,ankle,feet[j].origin,knee-thigh)
		var corrected:=rig.get_bone_global_pose(ankle)
		corrected.basis=feet[j].basis
		rig.set_bone_global_pose(ankle,corrected)
	for item in [["Spine",.34],["Spine1",.12],["RightShoulder",.105]]:
		var b:=rig.find_bone(item[0])
		if b<0:continue
		var pose:=rig.get_bone_global_pose(b)
		pose.basis=Basis(axis,float(item[1])*(weight-counter))*pose.basis
		rig.set_bone_global_pose(b,pose)
	rig.force_update_all_bone_transforms()
	var wrist:=rig.get_bone_global_pose(hand)
	var arm:=rig.find_bone("RightArm")
	var elbow:=rig.find_bone("RightForeArm")
	var upper:=rig.get_bone_global_pose(arm).origin
	var mid:=rig.get_bone_global_pose(elbow).origin
	var reach:=upper.distance_to(mid)+mid.distance_to(wrist.origin)
	var lag:=smoothstep(-.02,.04,t)*(1.-smoothstep(.055,.14,t))
	var follow:=smoothstep(.045,.175,t)*(1.-smoothstep(.19,.41,t))
	var goal:=wrist.origin.lerp(palm_at.origin,.83*lag)+(back*.12-up*.12)*reach*follow
	IK._solve_hoof(rig,hand,goal,mid-upper)
	var pose:=rig.get_bone_global_pose(hand)
	pose.basis=Basis(axis,.14*follow)*pose.basis.slerp(palm_at.basis,lag*.6)
	rig.set_bone_global_pose(hand,pose)
	rig.force_update_all_bone_transforms()
	m.approved_weapon.global_transform=m.bone_world(hand)*mount


static func land(m, cam: Camera3D, project: Callable, target: Vector2, age: float) -> void:
	var weight := smoothstep(1.47, 1.79, age) * (1.0 - smoothstep(2.03, 2.31, age))
	if weight <= 0.0 or not target.is_finite():
		return
	var sink := smoothstep(1.79, 1.91, age) * (1.0 - smoothstep(1.96, 2.23, age))
	var sk:Skeleton3D=m.rig
	var mount:Transform3D=m.bone_world(m.hand_index).affine_inverse()*m.approved_weapon.global_transform
	var hip:=sk.find_bone("Hips")
	var boots:Array[Transform3D]=[]
	for side in ["Left","Right"]:
		boots.append(m.bone_world(sk.find_bone(side+"Foot")))
	var height:float=m.bone_world(hip).origin.distance_to(boots[0].origin)
	if sink>0.:
		var pelvis:Transform3D=m.bone_world(hip)
		pelvis.origin+=Vector3.DOWN*height*.10*sink
		sk.set_bone_global_pose(hip,sk.global_transform.affine_inverse()*pelvis)
		for n in 2:
			var side:String=["Left","Right"][n]
			m._plant_duel_boot(side,boots[n])
	var arm:=sk.find_bone("RightArm")
	var fore:=sk.find_bone("RightForeArm")
	var hand:int=m.hand_index
	var shoulder:Vector3=m.bone_world(arm).origin
	var elbow:Vector3=m.bone_world(fore).origin
	var wrist:Transform3D=m.bone_world(hand)
	var span:=shoulder.distance_to(elbow)+elbow.distance_to(wrist.origin)
	var goal:=shoulder+(cam.global_basis.x*.64-cam.global_basis.y*.25+cam.global_basis.z*.12)*span
	var local:=sk.global_transform.affine_inverse()
	var pole:Vector3=local.basis*(elbow-shoulder)
	IK._solve_hoof(sk,hand,local*wrist.origin.lerp(goal,weight),pole)
	var corrected:Transform3D=m.bone_world(hand)
	# Derive the blade angle at the hand, using the original grip throughout.
	var blade:Transform3D=corrected*mount
	var axis:=corrected.origin.direction_to(blade*m.APPROVED_BLADE_TIP)
	var screen_wrist:Vector2=project.call(corrected.origin)
	var dx:Vector2=project.call(corrected.origin+cam.global_basis.x)-screen_wrist
	var dy:Vector2=project.call(corrected.origin+cam.global_basis.y)-screen_wrist
	var screen_map:=Transform2D(dx,dy,Vector2.ZERO)
	if absf(screen_map.determinant()) < .00001:
		return
	var to_head: Vector2 = screen_map.affine_inverse() * (target - screen_wrist)
	var length_world:=corrected.origin.distance_to(blade*m.APPROVED_BLADE_TIP)
	var depth:=sqrt(maxf(.001,length_world*length_world-to_head.length_squared()))
	var desired:Vector3=(cam.global_basis.x*to_head.x+cam.global_basis.y*to_head.y-cam.global_basis.z*depth).normalized()
	var rot:=Quaternion.IDENTITY.slerp(Quaternion(axis,desired),weight)
	corrected.basis=Basis(rot)*corrected.basis
	sk.set_bone_global_pose(hand,local*corrected)
	sk.force_update_all_bone_transforms()
	m.approved_weapon.global_transform=m.bone_world(hand)*mount
