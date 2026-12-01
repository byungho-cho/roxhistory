extends RefCounted

const IK := preload("res://scripts/hunt_deer_approved_pose.gd")

var rest: Array[Transform3D] = []
var rest_hip: Vector3
var ground_y: float

func sample(m, camera: Camera3D, age: float, duration: float) -> void:
	if rest.is_empty():
		m.show_battle_ready(.43)
		for i in m.rig.get_bone_count():
			rest.append(m.rig.get_bone_pose(i))
		rest_hip = m.bone_world(m.rig.find_bone("Hips")).origin
		ground_y = minf(m.bone_world(m.rig.find_bone("LeftToeBase")).origin.y,
			m.bone_world(m.rig.find_bone("RightToeBase")).origin.y) - .028
	# Preserve the live death clip's completion and the tombstone timing.
	age = minf(age, duration) * maxf(duration, 2.52) / maxf(.001, duration)
	var span:float=m.ap.get_animation("retouch_death").length
	var settle_tail:=smoothstep(1.98,2.52,age)
	var clock:=lerpf(minf(age,span-.001),span-.001,settle_tail)
	m.sample_han_clip("retouch_death",clock,rest,smoothstep(0.,.14,age))
	# Keep the authored blade rotation and seat its handle in the right palm.
	var handle:=Vector3(.81198784,-.00269781,.00090869)
	var wrist:Transform3D=m.bone_world(m.hand_index)
	var grip:Transform3D=m.duel_skill_grip
	var held:=wrist.affine_inverse()*(m.approved_weapon.global_transform as Transform3D)
	held=grip.interpolate_with(held,smoothstep(0.,.14,age))
	held.origin=grip*handle-held.basis*handle
	var settle:=smoothstep(1.74,2.47,age)
	var lock_weight:=smoothstep(1.38,2.04,age)
	if lock_weight>0.:
		settle_on_ground(m, camera, settle, lock_weight)
		wrist=m.bone_world(m.hand_index)
		var blade:=wrist*held
		var contact:=blade*handle
		var edge:Vector3=(blade*m.APPROVED_BLADE_TIP-contact).normalized()
		var flat:=edge.slide(Vector3.UP).normalized()
		flat.y=-.04
		var turn:=Quaternion.IDENTITY.slerp(Quaternion(edge,flat.normalized()),settle)
		wrist.basis=Basis(turn)*wrist.basis
		wrist.origin=contact-wrist.basis*(grip*handle)
		var id:int=m.hand_index
		var sk:Skeleton3D=m.rig
		var fore:=sk.get_bone_parent(id)
		var pole:=sk.get_bone_global_pose(fore).origin-sk.get_bone_global_pose(sk.get_bone_parent(fore)).origin
		IK._solve_hoof(sk,id,sk.to_local(wrist.origin),pole)
		wrist.origin=m.bone_world(id).origin
		sk.set_bone_global_pose(id,sk.global_transform.affine_inverse()*wrist)
		sk.force_update_all_bone_transforms()
	m.approved_weapon.global_transform=wrist*held

func settle_on_ground(m, camera: Camera3D, weight: float, lock_weight: float) -> void:
	var sk:Skeleton3D=m.rig
	var hips:=sk.find_bone("Hips")
	var body:Transform3D=m.bone_world(hips)
	var offset:Vector3=-(body.origin-rest_hip).slide(Vector3.UP)*lock_weight
	var side:Vector3=camera.global_basis.z.slide(Vector3.UP).normalized()
	var targets:Dictionary={}
	for name in ["LeftHand","RightHand","LeftFoot","RightFoot"]:
		var p:Vector3=m.bone_world(sk.find_bone(name)).origin
		var spread:float=(.17 if "Hand" in name else .06)*weight
		p+=offset+side*spread*(1. if "Right" in name else -1.)
		p.y=lerpf(p.y,ground_y+(.086 if "Foot" in name else .060),weight)
		targets[name]=p
	body.origin+=offset
	body.origin.y=lerpf(body.origin.y,ground_y+.145,weight)
	var head:Vector3=m.bone_world(sk.find_bone("Head")).origin
	var long_axis:Vector3=(head-m.bone_world(hips).origin).slide(Vector3.UP).normalized()
	body.basis=Basis(long_axis,.32*weight)*Basis(Vector3.UP.cross(long_axis),.17*weight)*body.basis
	sk.set_bone_global_pose(hips,sk.global_transform.affine_inverse()*body)
	sk.force_update_all_bone_transforms()
	for name in targets:
		var end:=sk.find_bone(name)
		var mid:=sk.get_bone_parent(end)
		var pole:=sk.get_bone_global_pose(mid).origin-sk.get_bone_global_pose(sk.get_bone_parent(mid)).origin
		IK._solve_hoof(sk,end,sk.to_local(targets[name]),pole)