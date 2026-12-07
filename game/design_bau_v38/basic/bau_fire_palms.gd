extends RefCounted
static var blend:=1.
static func aim_bone(rig:Skeleton3D,bone:int,child:int,point:Vector3)->void:
	var pose:=rig.get_bone_global_pose(bone)
	var from:Vector3=rig.get_bone_global_pose(child).origin-pose.origin
	var to:=point-pose.origin
	pose.basis=Basis(Quaternion(from.normalized(),to.normalized()))*pose.basis
	rig.set_bone_global_pose(bone,rig.get_bone_global_pose(bone).interpolate_with(pose,blend))
	rig.force_update_all_bone_transforms()
static func arm(rig:Skeleton3D,side:String,target:Vector3)->void:
	var upper:=rig.find_bone("UpperArm."+side)
	var fore:=rig.find_bone("Forearm."+side)
	var hand:=rig.find_bone("Hand."+side)
	var a:=rig.get_bone_global_pose(upper).origin
	var b:=rig.get_bone_global_pose(fore).origin
	var c:=rig.get_bone_global_pose(hand).origin
	var l1:=a.distance_to(b);var l2:=b.distance_to(c)
	var delta:=target-a
	var d:=clampf(delta.length(),absf(l1-l2)+.001,(l1+l2)*.997)
	var axis:=delta.normalized()
	var pole:=Vector3(.65 if side=="L" else -.65,-1.,-.10)
	var bend:=(pole-axis*pole.dot(axis)).normalized()
	var x:=(l1*l1-l2*l2+d*d)/(2.*d)
	var elbow:=a+axis*x+bend*sqrt(maxf(0.,l1*l1-x*x))
	aim_bone(rig,upper,fore,elbow)
	aim_bone(rig,fore,hand,a+axis*d)
static func hand_path(side:String,t:float,style:int,shoulder:Vector3)->Vector3:
	var sx:=1. if side=="L" else -1.
	var rest:=Vector3(sx*.26,.06,.06)
	var drawing:=Vector3(sx*.23,.26,.04)
	var shot:=shoulder+Vector3(-sx*.045,-.035,.75)
	if style==0:
		if side=="L":return rest+Vector3(.01,.035,0.)*sin(PI*clampf(t/1.6,0.,1.))
		return rest.lerp(drawing,smoothstep(.06,.30,t)).lerp(shot,smoothstep(.60,.72,t)).lerp(rest,smoothstep(.95,1.65,t))
	var shift:=0. if side=="R" else .54
	var q:=t-shift
	var reach:=Vector3(-.16,.49,-.26) if side=="R" else Vector3(.14,.48,-.18)
	return rest.lerp(reach,smoothstep(.04,.20,q)).lerp(drawing,smoothstep(.20,.32,q)).lerp(shot,smoothstep(.43,.48,q)).lerp(rest,smoothstep(.63,1.0,q))
static func pose(rig:Skeleton3D,t:float,style:int=0)->void:
	blend=smoothstep(0.,.13,t)*(1.-smoothstep(1.48,1.78,t))
	var right_wind:=sin(PI*clampf((t-.03)/.45,0.,1.))
	var right_push:=smoothstep(.43,.48,t)*(1.-smoothstep(.61,.89,t))
	var left_wind:=sin(PI*clampf((t-.57)/.45,0.,1.)) if style==1 else 0.
	var left_push:=smoothstep(.97,1.02,t)*(1.-smoothstep(1.15,1.43,t)) if style==1 else 0.
	var spine:=rig.find_bone("Spine")
	var p:=rig.get_bone_global_pose(spine)
	p.basis=Basis(Vector3.RIGHT,-.025*(right_wind+left_wind)+.085*(right_push+left_push))*p.basis
	# Keep the authored spine joint position; translation must never accumulate.
	rig.set_bone_global_pose(spine,p);rig.force_update_all_bone_transforms()
	var chest:=rig.find_bone("Chest");p=rig.get_bone_global_pose(chest)
	p.basis=Basis(Vector3.UP,-.09*right_wind+.115*right_push+.09*left_wind-.115*left_push)*p.basis
	rig.set_bone_global_pose(chest,p);rig.force_update_all_bone_transforms()
	var totem:=rig.find_bone("Totem")
	rig.set_bone_global_pose(totem,rig.get_bone_global_pose(chest)*rig.get_bone_global_rest(chest).affine_inverse()*rig.get_bone_global_rest(totem))
	for side in ["R","L"]:
		var shoulder:=rig.get_bone_global_pose(rig.find_bone("UpperArm."+side)).origin
		arm(rig,side,hand_path(side,t,style,shoulder))
