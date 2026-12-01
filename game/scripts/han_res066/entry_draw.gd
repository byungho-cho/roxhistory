extends RefCounted

const IK := preload("res://scripts/hunt_deer_approved_pose.gd")
const HANDLE := Vector3(.81198784, -.00269781, .00090869)
const REACH_END := .50
const PICKUP := .60
const SOURCE_GRAB := 26.0 / 30.0
const DURATION := 2.10
const READY_PERIOD := 2.65

var m
var camera: Camera3D
var stance: Array[Transform3D] = []
var sampled_blades: Array[Transform3D] = []
var reference_grips: Array[Transform3D] = []
var start_blade: Transform3D
var ready_tip: Vector3
var pickup_local: Transform3D
var picked_up := false
var guard: Array[Transform3D] = []
var lower: Array[int] = []

func _init(model, view: Camera3D) -> void:
	m = model
	camera = view
	stance = pose()
	var pivot: Transform3D = m.field.han.global_transform.affine_inverse()
	for frame in range(ceili(DURATION * 30.0) + 1):
		present(frame / 30.0)
		var wrist: Transform3D = m.bone_world(m.hand_index)
		var blade: Transform3D = m.approved_weapon.global_transform
		sampled_blades.append(pivot * blade)
		reference_grips.append(wrist.affine_inverse() * blade)
	start_blade = sampled_blades[roundi(PICKUP * 30.0)]
	picked_up = false

func sample(age: float) -> void:
	present(age)
	if age >= PICKUP and age < DURATION:
		refine_draw(age, m.rig)

func draw_clock(t:float)->float:
	if t<=REACH_END:
		return SOURCE_GRAB*smoothstep(0.,REACH_END,t)
	if t<=PICKUP:return SOURCE_GRAB
	# Give the hand time to clear the shoulder before settling the blade.
	return SOURCE_GRAB+(74./30.-SOURCE_GRAB)*smoothstep(PICKUP,1.91,t)

func soften_lift(t:float,held:Transform3D):
	var wrist:Transform3D=m.bone_world(m.hand_index)
	var blade:Transform3D=wrist*held
	var edge:Vector3=(blade*m.APPROVED_BLADE_TIP-blade*HANDLE).normalized()
	var sky:=edge.dot(camera.global_basis.y)
	var amount:=smoothstep(.60,.98,sky)*smoothstep(PICKUP,PICKUP+.26,t)*(1.-smoothstep(1.62,1.90,t))
	if amount<=0.:return
	var diagonal:Vector3=(camera.global_basis.x*.70+camera.global_basis.y*.59-camera.global_basis.z*.12).normalized()
	var turn:=Quaternion.IDENTITY.slerp(Quaternion(edge,diagonal),amount*.67)
	wrist.basis=Basis(turn)*wrist.basis
	m.rig.set_bone_global_pose(m.hand_index,m.rig.global_transform.affine_inverse()*wrist)
	m.rig.force_update_all_bone_transforms()

func pose()->Array[Transform3D]:
	var result:Array[Transform3D]=[]
	for j in m.rig.get_bone_count():result.append(m.rig.get_bone_pose(j))
	return result

func stowed()->Transform3D:
	return m.bone_world(m.approved_back_bone).orthonormalized()*m.APPROVED_BACK_SOCKET.scaled(Vector3.ONE*(m.duel_model.scale.x/m.AUTHOR_MODEL_SCALE))

func smooth_track(track:Array[Transform3D],index:int)->Transform3D:
	# Center the filter on the authored frame to keep pickup and settle on time.
	var value:=track[maxi(0,index-4)]
	var total:=0.
	for offset in range(-4,5):
		var weight:=exp(-float(offset*offset)/9.)
		total+=weight
		value=value.interpolate_with(track[clampi(index+offset,0,track.size()-1)],weight/total)
	return value

func refine_draw(t:float,sk:Skeleton3D):
	# Fractional sampling prevents repeated frames during the small time shift.
	var source_frame:float=(t-.08*sin(PI*clampf((t-.70)/1.05,0.,1.)))*30.
	var lo:=clampi(floori(source_frame),0,sampled_blades.size()-1)
	var hi:=mini(lo+1,sampled_blades.size()-1)
	var part:=clampf(source_frame-lo,0.,1.)
	var pivot: Transform3D = m.field.han.global_transform
	var blade := pivot * smooth_track(sampled_blades, lo).interpolate_with(smooth_track(sampled_blades, hi), part)
	var held:=reference_grips[lo].interpolate_with(reference_grips[hi],part)
	var edge: Vector3 = m.APPROVED_BLADE_TIP - HANDLE
	var view_basis: Basis = camera.global_basis
	var early := pivot * start_blade
	var direction := (early.basis * edge).normalized()
	var pull := smoothstep(PICKUP, PICKUP + .30, t)
	early.origin+=(-direction*.19+view_basis.z*.07)*pull
	var follow:=smoothstep(PICKUP+.09,PICKUP+.45,t)
	blade=early.interpolate_with(blade,follow)
	var seat:=blade*HANDLE
	var target_tip:=blade*(m.APPROVED_BLADE_TIP as Vector3)
	var above:=maxf(0.,(target_tip-pivot*ready_tip).dot(view_basis.y)-.14)
	if above>0.:
		var aimed:Vector3=(target_tip-view_basis.y*above+view_basis.x*above*.38-seat).normalized()
		blade.basis=Basis(Quaternion((blade.basis*edge).normalized(),aimed))*blade.basis
		blade.origin=seat-blade.basis*HANDLE
	# Fix the palm contact even as the original grip angle settles.
	var palm:Vector3=m.duel_skill_grip*HANDLE
	held.origin=palm-held.basis*HANDLE
	var desired:=blade*held.affine_inverse()
	var upper:=sk.find_bone("RightArm")
	var elbow:=sk.find_bone("RightForeArm")
	var pole:=sk.get_bone_global_pose(elbow).origin-sk.get_bone_global_pose(upper).origin
	IK._solve_hoof(sk,m.hand_index,sk.to_local(desired.origin),pole)
	var solved:Transform3D=m.bone_world(m.hand_index)
	solved.basis=desired.basis
	sk.set_bone_global_pose(m.hand_index,sk.global_transform.affine_inverse()*solved)
	sk.force_update_all_bone_transforms()
	m.approved_weapon.global_transform=m.bone_world(m.hand_index)*held

func present(t: float) -> void:
	var grip:Transform3D=m.duel_skill_grip
	var palm:=grip*HANDLE
	var sk:Skeleton3D=m.rig
	if guard.is_empty():
		m.show_battle_ready(.43)
		guard=pose()
		ready_tip = m.field.han.to_local(m.bone_world(m.hand_index) * grip * m.APPROVED_BLADE_TIP)
		for b in sk.get_bone_count():
			var name:=String(sk.get_bone_name(b))
			if name in ["root","Hips"] or ("Leg" in name or "Foot" in name or "Toe" in name):
				lower.append(b)
	if t < DURATION:
		m.sample_han_clip("retouch_ready",draw_clock(t),stance,smoothstep(0.,.27,t))
		var wrist:Transform3D=m.bone_world(m.hand_index)
		var authored:=wrist.affine_inverse()*(m.approved_weapon.global_transform as Transform3D)
		for b in lower:
			sk.set_bone_pose(b,stance[b].interpolate_with(guard[b],smoothstep(0.,.42,t)))
		sk.force_update_all_bone_transforms()
		wrist=m.bone_world(m.hand_index)
		var back:=stowed()
		var guide:=smoothstep(.11,REACH_END,t)*(1.-smoothstep(PICKUP,PICKUP+.29,t))
		if guide>.00001:
			var elbow:=sk.find_bone("RightForeArm")
			var upper:=sk.find_bone("RightArm")
			var pole:=sk.get_bone_global_pose(elbow).origin-sk.get_bone_global_pose(upper).origin
			var target:=wrist.origin.lerp(back*HANDLE-wrist.basis*palm,guide)
			IK._solve_hoof(sk,m.hand_index,sk.to_local(target),pole)
			var adjusted:Transform3D=m.bone_world(m.hand_index)
			adjusted.basis=wrist.basis
			sk.set_bone_global_pose(m.hand_index,sk.global_transform.affine_inverse()*adjusted)
			sk.force_update_all_bone_transforms()
			wrist=m.bone_world(m.hand_index)
		if t<PICKUP:
			m.approved_weapon.global_transform=back
		else:
			if not picked_up:
				pickup_local=wrist.affine_inverse()*back
				picked_up = true
			var held:=pickup_local.interpolate_with(authored,smoothstep(PICKUP,PICKUP+.31,t))
			held=held.interpolate_with(grip,smoothstep(1.53,1.94,t))
			held.origin=palm-held.basis*HANDLE
			soften_lift(t,held)
			var settle:=smoothstep(1.62,DURATION,t)
			if settle>0.:
				for b in sk.get_bone_count():
					sk.set_bone_pose(b,sk.get_bone_pose(b).interpolate_with(guard[b],settle))
				sk.force_update_all_bone_transforms()
			m.approved_weapon.global_transform=m.bone_world(m.hand_index)*held
	else:
		var phase:=TAU*(t-DURATION)/READY_PERIOD
		var breath:=.5-.5*cos(phase)
		m.show_battle_ready(.43+.49*breath)
		for b in sk.get_bone_count():
			var weight:=0. if b in lower else .72
			sk.set_bone_pose(b,guard[b].interpolate_with(sk.get_bone_pose(b),weight))
		for item in [["Spine",.032],["Spine01",.035],["Spine02",.025],["RightForeArm",.065],["LeftForeArm",-.065]]:
			var b:=sk.find_bone(item[0])
			if b>=0:
				var p:=sk.get_bone_pose(b)
				p.basis=p.basis*Basis(Vector3.RIGHT,float(item[1])*breath)
				sk.set_bone_pose(b,p)
		sk.force_update_all_bone_transforms()
		var feet:Array[Transform3D]=[]
		for side in ["Left","Right"]:
			feet.append(m.bone_world(sk.find_bone(side+"Foot")))
		var hips:=sk.find_bone("Hips")
		if hips>=0:
			var pelvis:Transform3D=m.bone_world(hips)
			var forward:Vector3=camera.global_basis.x
			pelvis.origin+=(forward*.034-Vector3.UP*.040)*breath
			sk.set_bone_global_pose(hips,sk.global_transform.affine_inverse()*pelvis)
			sk.force_update_all_bone_transforms()
			for n in 2:
				var side:String=["Left","Right"][n]
				var foot:=sk.find_bone(side+"Foot")
				var knee:=sk.get_bone_parent(foot)
				var thigh:=sk.get_bone_parent(knee)
				var bend:=sk.get_bone_global_pose(knee).origin-sk.get_bone_global_pose(thigh).origin
				IK._solve_hoof(sk,foot,sk.to_local(feet[n].origin),bend)
		m.approved_weapon.global_transform=m.bone_world(m.hand_index)*grip
