extends RefCounted

const DeerPose := preload("res://scripts/hunt_deer_approved_pose.gd")

const BONES: Array[String] = ["Spine", "Spine1", "Spine2", "RightShoulder", "RightArm", "RightForeArm", "RightHand", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand"]
var fist_pose: Dictionary[int, Transform3D] = {}
var cached_grip: Transform3D

func follow(m, cam: Camera3D, sec: float) -> void:
	var rig:Skeleton3D=m.rig
	if fist_pose.is_empty():
		for n in BONES:
			var idx:=rig.find_bone(n)
			if idx>=0:fist_pose[idx]=rig.get_bone_pose(idx)
		cached_grip=m.bone_world(m.hand_index).affine_inverse()*m.approved_weapon.global_transform
	var k:=smoothstep(0.,.068,sec)*(1.-smoothstep(.29,.465,sec))
	if k<.00001:return
	var initial_grip:Transform3D=m.bone_world(m.hand_index).affine_inverse()*m.approved_weapon.global_transform
	for idx in fist_pose:
		rig.set_bone_pose(idx,rig.get_bone_pose(idx).interpolate_with(fist_pose[idx],k))
	rig.force_update_all_bone_transforms()
	var hand:int=m.hand_index
	var arm:int=rig.find_bone("RightArm")
	var elbow:int=rig.find_bone("RightForeArm")
	if arm>=0 and elbow>=0:
		var shoulder:=rig.get_bone_global_pose(arm).origin
		var wrist:=rig.get_bone_global_pose(hand).origin
		var mid:=rig.get_bone_global_pose(elbow).origin
		var reach:=shoulder.distance_to(mid)+mid.distance_to(wrist)
		var aim:Vector3=rig.global_basis.inverse()*(cam.global_basis.x*.91-cam.global_basis.y*.36)
		var goal:Vector3=shoulder+aim.normalized()*reach*.87
		DeerPose._solve_hoof(rig,hand,wrist.lerp(goal,k),mid-shoulder)
		rig.force_update_all_bone_transforms()
	var grip:Transform3D=initial_grip.interpolate_with(cached_grip,k)
	m.approved_weapon.global_transform=m.bone_world(hand)*grip


static func receive(rig: Skeleton3D, camera: Camera3D, sec: float) -> void:
	if sec < 0.0 or sec >= .43:
		return
	var ids=DeerPose.FEET
	var planted:Array[Transform3D]=[]
	for n in ids:planted.append(rig.get_bone_global_pose(rig.find_bone(n)))
	var body:=rig.find_bone("trunk")
	var chest:=rig.get_bone_global_pose(body)
	var leg := rig.get_bone_global_pose(rig.find_bone("front_upper.L")).origin.distance_to(
		rig.get_bone_global_pose(rig.find_bone("front_foot.L")).origin)
	var k:=smoothstep(-.028,.098,sec)*(1.-smoothstep(.12,.43,sec))
	if k<=0:return
	var fore:Vector3=(planted[0].origin+planted[1].origin)*.5
	var rear:Vector3=(planted[2].origin+planted[3].origin)*.5
	var fwd:Vector3=(fore-rear).slide(Vector3.UP).normalized()
	var side:=Vector3.UP.cross(fwd).normalized()
	var lean:Vector3=rig.global_basis.inverse()*camera.global_basis.z
	var near_side:=side*signf(side.dot(lean))
	var pitch:=Basis(side,.245*k)
	var roll:=Basis(fwd,-.055*k*signf(side.dot(lean)))
	var new_origin:=chest.origin+(Vector3.DOWN*.145-fwd*.042+near_side*.045)*leg*k
	rig.set_bone_global_pose(body,Transform3D(roll*pitch*chest.basis,new_origin))
	DeerPose._light_hit(rig,.65*k)
	for i in ids.size():
		var b:=rig.find_bone(ids[i])
		DeerPose._set_hoof(rig,b,planted[i],planted[i].origin)
	rig.force_update_all_bone_transforms()
