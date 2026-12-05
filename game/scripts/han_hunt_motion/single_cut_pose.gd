extends RefCounted

const ArmIK = preload("res://scripts/hunt_deer_approved_pose.gd")
static func place_hand(rig: Skeleton3D, joint: int, offset: Vector3, pole: Vector3) -> void:
	var elbow := rig.get_bone_parent(joint)
	var shoulder := rig.get_bone_global_pose(rig.get_bone_parent(elbow)).origin
	var mid := rig.get_bone_global_pose(elbow).origin
	var length := shoulder.distance_to(mid) + mid.distance_to(rig.get_bone_global_pose(joint).origin)
	ArmIK._solve_hoof(rig, joint, shoulder + offset.limit_length(.96) * length, pole)
	rig.set_bone_pose_rotation(joint, rig.get_bone_rest(joint).basis.get_rotation_quaternion())

# Sample the approved poses once, then smooth the local shoulder and forearm
# rotations together. The sword remains rigidly attached to the palm.
const RATE := 90.0
const END := .8
const LINKS := ["RightShoulder", "RightArm", "RightForeArm", "LeftShoulder", "LeftArm", "LeftForeArm"]

static func sample(model, camera: Camera3D, age: float, clock: float, facing: float) -> void:
	# Leave the blade on the belt until the hand reaches it. Rejoin the
	# original cut before contact so the hit, sound and crescent keep time.
	const GRASP := .085
	const MERGE := .225
	var phase := age
	if age <= GRASP:
		phase = 0.0
	elif age < MERGE:
		var t := (age-GRASP)/(MERGE-GRASP)
		phase = MERGE*smoothstep(0.0,1.0,t)+(MERGE-GRASP)*t*t*(t-1.0)
	sample_held(model,camera,phase,clock,facing)
	var relaxed := 1.0-smoothstep(0.0,GRASP,age)+smoothstep(.80,1.01,age)
	if relaxed <= 0.0:
		return
	var rig: Skeleton3D = model.rig
	var wrist: int = model.hand_index
	var elbow := rig.get_bone_parent(wrist)
	var shoulder := rig.get_bone_parent(elbow)
	var joints := [shoulder,elbow,wrist]
	var held: Array[Quaternion] = []
	for joint in joints:
		held.append(rig.get_bone_pose_rotation(joint))
	var axes := rig.global_basis.inverse()
	var up := (axes*Vector3.UP).normalized()
	var across := (axes*camera.global_basis.x).normalized()*facing
	var near := (axes*camera.global_basis.z).slide(up).normalized()
	var breath := sin(clock*2.1)
	place_hand(rig,wrist,-up*(.71+.012*breath)-across*.17+near*.32,-up*.7-across*.55-near*.12)
	for i in joints.size():
		var joint: int = joints[i]
		rig.set_bone_pose_rotation(joint,held[i].slerp(rig.get_bone_pose_rotation(joint),relaxed))

static func sample_held(model, camera: Camera3D, age: float, clock: float, facing: float) -> void:
	sample_swing(model,camera,age,clock,facing)
	var hold := 1.0-smoothstep(.025,.18,age)+smoothstep(.51,.795,age)
	if hold <= 0.0: return
	var rig: Skeleton3D = model.rig
	var arm := rig.find_bone("RightArm")
	var forearm := rig.find_bone("RightForeArm")
	var fore := rig.get_bone_global_pose(forearm)
	var upper := rig.get_bone_global_pose(arm)
	var axis := (rig.global_basis.inverse()*camera.global_basis.z).normalized()
	upper.basis = Basis(axis,deg_to_rad(-47.0)*facing*hold)*upper.basis
	rig.set_bone_global_pose(arm,upper)
	# Keep the waist-mounted sword's pitch as the elbow settles below the shoulder.
	var moved := rig.get_bone_global_pose(forearm)
	moved.basis = fore.basis
	rig.set_bone_global_pose(forearm,moved)
	model.approved_weapon.global_transform = model.bone_world(model.hand_index)*model.duel_skill_grip

static func sample_swing(model, camera: Camera3D, age: float, clock: float, facing: float) -> void:
	if age <= 0.0 or age >= END:
		solve_pose(model,camera,age,clock,facing)
		return
	var rig: Skeleton3D = model.rig
	var key := &"left_swing_clip" if facing < 0.0 else &"right_swing_clip"
	if not model.has_meta(key):
		var pose_keys: Array = []
		for i in range(73):
			solve_pose(model,camera,i/RATE,clock,facing)
			var rotations: Array[Quaternion] = []
			for joint in LINKS:
				rotations.append(rig.get_bone_pose_rotation(rig.find_bone(joint)).normalized())
			pose_keys.append(rotations)
		var clip: Array = []
		for i in pose_keys.size():
			var rotations: Array[Quaternion] = []
			for j in LINKS.size():
				var center: Quaternion = pose_keys[i][j]
				var total := Vector4.ZERO
				for d in range(-7,8):
					var rot: Quaternion = pose_keys[clampi(i+d,0,pose_keys.size()-1)][j]
					var weight := exp(-.5*pow(d/3.25,2))
					if center.dot(rot)<0.0: weight = -weight
					total += Vector4(rot.x,rot.y,rot.z,rot.w)*weight
				rotations.append(Quaternion(total.x,total.y,total.z,total.w).normalized())
			clip.append(rotations)
		model.set_meta(key,clip)
	solve_pose(model,camera,age,clock,facing)
	var grip: Transform3D = model.bone_world(model.hand_index).affine_inverse()*model.approved_weapon.global_transform
	var clip: Array = model.get_meta(key)
	var pos := age*RATE
	var idx := mini(floori(pos),clip.size()-2)
	var influence := smoothstep(0.0,.055,age)*(1.0-smoothstep(.70,END,age))
	for j in LINKS.size():
		var bone := rig.find_bone(LINKS[j])
		var first: Quaternion = clip[idx][j]
		var target := first.slerp(clip[idx+1][j],pos-idx)
		rig.set_bone_pose_rotation(bone,rig.get_bone_pose_rotation(bone).slerp(target,influence))
	# Let the elbow open continuously while the blade passes the body.
	var forearm := rig.find_bone("RightForeArm")
	var fore := rig.get_bone_global_pose(forearm)
	var upper := rig.get_bone_global_pose(rig.get_bone_parent(forearm))
	var hand := rig.get_bone_global_pose(model.hand_index)
	var upper_line := fore.origin.direction_to(upper.origin)
	var fore_line := fore.origin.direction_to(hand.origin)
	var bend_side := upper_line.slide(fore_line).normalized()
	var open_angle := deg_to_rad(118.0 + 33.0*smoothstep(.075,.275,age))
	var amount := smoothstep(.015,.11,age)*(1.0-smoothstep(.33,.46,age))
	if amount>0.0 and bend_side.length_squared()>.9:
		var goal := fore_line*cos(open_angle)+bend_side*sin(open_angle)
		var adjustment := Quaternion(upper_line,goal)

		var ratio := amount
		upper.basis = Basis(Quaternion.IDENTITY.slerp(adjustment,ratio))*upper.basis
		rig.set_bone_global_pose(rig.get_bone_parent(forearm),upper)
		var moved := rig.get_bone_global_pose(forearm)
		moved.basis = fore.basis
		rig.set_bone_global_pose(forearm,moved)
	model.approved_weapon.global_transform = model.bone_world(model.hand_index)*grip

static var knee_drop:=.15
static func solve_pose(model, camera: Camera3D, age: float, clock: float, facing: float) -> void:
	model.show_battle_ready(clock)
	var rig: Skeleton3D = model.rig
	var wrist: int = model.hand_index
	var grip: Transform3D = model.bone_world(wrist).affine_inverse() * model.approved_weapon.global_transform
	var axes := rig.global_basis.inverse()
	var x := (axes * camera.global_basis.x).normalized() * facing
	var y := (axes * camera.global_basis.y).normalized()
	var z := (axes * camera.global_basis.z).normalized()
	var up := (axes*Vector3.UP).normalized()
	var near := z.slide(up).normalized()
	var reach := smoothstep(0.0,.068,age)
	var pull := smoothstep(.064,.205,age)
	var cut := smoothstep(.105,.315,age)
	var recover := smoothstep(.475,.795,age)
	var release_hand := smoothstep(.695,.79,age)
	var held := .48+.52*reach*(1.0-release_hand)
	var turn := deg_to_rad(16.0*held-56.0*(cut-recover))
	var lean := deg_to_rad(7.5*held-28.0*(cut-recover))
	shift_weight(rig,x*(-.07*held+.265*(cut-recover))-up*(.095*held+.14*(cut-recover)+knee_drop*(1.-smoothstep(.055,.22,age))))
	var spine := rig.find_bone("Spine")
	var torso := rig.get_bone_global_pose(spine)
	torso.basis = Basis(z,lean*facing)*Basis(up,turn*facing)*torso.basis
	rig.set_bone_global_pose(spine,torso)
	var eased:=1.-smoothstep(.055,.22,age)
	# Drop the shoulder girdle as the elbows settle, preserving humerus and forearm lengths.
	for prefix in ["Right","Left"]:
		var collar:=rig.find_bone(prefix+"Shoulder")
		var arm:=rig.find_bone(prefix+"Arm")
		var base:=rig.get_bone_global_pose(collar)
		var ray:=base.origin.direction_to(rig.get_bone_global_pose(arm).origin)
		var angle:=minf(deg_to_rad(25.),ray.angle_to(-up))
		var axis:=ray.cross(-up)
		if axis.length_squared()>.001:
			base.basis=Basis(axis.normalized(),angle*eased)*base.basis
			rig.set_bone_global_pose(collar,base)
	var left_hip := rig.get_bone_global_pose(rig.find_bone("LeftUpLeg")).origin
	var pelvis := rig.get_bone_global_pose(rig.find_bone("Hips")).origin
	var shoulder := rig.get_bone_global_pose(rig.find_bone("RightArm")).origin
	var elbow := rig.get_bone_parent(wrist)
	var mid := rig.get_bone_global_pose(elbow).origin
	var arm_length := shoulder.distance_to(mid) + mid.distance_to(rig.get_bone_global_pose(wrist).origin)
	var side := (left_hip-pelvis).slide(up).normalized()
	var belt := left_hip + (side*.105+up*.12+x*.11)*arm_length
	# Offset only the holstered pose, blending into the existing draw.
	var carry := 1.0 - smoothstep(.055,.155,age) + smoothstep(.60,.789,age)
	var belt_mouth := belt
	var right_hip := rig.get_bone_global_pose(rig.find_bone("RightUpLeg")).origin
	var left := (left_hip-right_hip).slide(up).normalized()
	var fore := left.cross(up).normalized()
	if fore.dot(x)<0.0: fore = -fore
	var rear := (-x-fore*.24).slide(up).normalized()
	var slope := tan(deg_to_rad(28.0))
	var height := (slope*rear.dot(x)-rear.dot(y))/(up.dot(y)-slope*up.dot(x))
	var stowed_axis := (rear+up*height).normalized()
	var handle_local := Vector3(.81198784,-.00269781,.00090869)
	var carry_length: float = (rig.global_basis.inverse()*model.approved_weapon.global_basis*(model.APPROVED_BLADE_TIP-handle_local)).length()
	# The middle of the weapon lies along the outside of the anatomical left hip.
	var contact := pelvis+left*(left_hip.distance_to(right_hip)*.85)
	var seat := contact-stowed_axis*carry_length*.30
	seat += up*((.23-.365*carry)*arm_length-(seat-pelvis).dot(y))/up.dot(y)
	belt = belt.lerp(seat,carry)
	var opening := (-x*.97-up*.15-near*.12).normalized().slerp(stowed_axis,carry)
	# Draw along the belt, then turn the edge through a shallow, tilted plane.
	var extend := smoothstep(.062,.225,age)

	var finish := smoothstep(.195,.352,age)
	var reset := smoothstep(.472,.789,age)
	var slide := -opening*.34*pull
	var lead := (x*.49+y*.10+near*.24)*extend
	var sweep_hand := (-x*1.58-y*.40+near*.28)*finish
	var palm := belt+(slide+lead+sweep_hand)*arm_length*(1.0-reset)
	var progress := clampf((age-.045)/.343,0.0,1.0)
	var sweep := progress*progress*(3.0-2.0*progress)
	var angle := deg_to_rad(171.0-319.0*sweep)
	var long_axis := (x+y*.13).normalized()
	var depth_axis := (-z*.91+y*.32-x*.04).normalized()
	var arc := (long_axis*cos(angle)+depth_axis*sin(angle)-y*.18*finish).normalized()
	var engage := smoothstep(.055,.143,age)
	var blade := stowed_axis.slerp(arc,engage).slerp(stowed_axis,reset).normalized()
	# Level the edge first; then draw the grip back along the belt in a single short insertion.
	if age>.475:
		var align:=smoothstep(.475,.663,age)
		var insert:=smoothstep(.662,.787,age)
		blade=arc.slerp(stowed_axis,align).normalized()
		var hand_out:=seat-stowed_axis*minf(carry_length*.57,arm_length*.52)
		palm=palm.lerp(hand_out.lerp(seat,insert),align)
	var left_hand := rig.find_bone("LeftHand")
	# The support palm stays on the leather mouth immediately behind the blade grip.
	var clasp:=seat+stowed_axis*(carry_length*.22)
	var elbow_left:=rig.find_bone("LeftForeArm")
	var left_index:=rig.find_bone("LeftHandIndex1")
	var left_middle:=rig.find_bone("LeftHandMiddle1")
	var palm_offset:=Vector3.ZERO
	if left_index>=0 and left_middle>=0:
		palm_offset=(rig.get_bone_rest(left_index).origin+rig.get_bone_rest(left_middle).origin)*.35
	var wrist_target:=clasp
	for fit in 3:
		ArmIK._solve_hoof(rig,left_hand,wrist_target,-up*.98+side*(.38-.21*carry)-near*.13)
		rig.set_bone_pose_rotation(left_hand,rig.get_bone_rest(left_hand).basis.get_rotation_quaternion())
		wrist_target=clasp-rig.get_bone_global_pose(left_hand).basis*palm_offset
	var strap:=rig.get_node_or_null("LeftHipTie")
	if strap and strap.get_child_count():
		var strap_axis:Vector3=(rig.global_basis*stowed_axis).normalized()
		var normal:=Vector3.UP.slide(strap_axis).normalized()
		strap.get_child(0).global_transform=Transform3D(Basis(strap_axis.cross(normal),strap_axis,normal).scaled_local(Vector3(.87,1.,.78)),rig.to_global(clasp))
	var grip_point: Vector3 = grip * Vector3(.81198784,-.00269781,.00090869)
	var target := palm
	for attempt in 3:
		aim_grip(rig,wrist,target,blade,grip,model,up,near,x)
		var joint := rig.get_bone_global_pose(wrist)
		var offset := joint.basis*grip_point
		target = palm-offset
	var weapon: Transform3D = model.bone_world(wrist)*grip
	# The belt controls the pose until the blade clears it. Move the
	# reaching wrist by the same correction so the handle stays in its grasp.
	if carry > .00001:
		var handle := Vector3(.81198784,-.00269781,.00090869)
		var seat_delta := (palm-rig.to_local(weapon*handle))*carry
		weapon.origin += rig.global_basis*seat_delta
		close_hand_on_grip(model,rig,weapon,grip,carry,blade,x,up,near)
		var anchor:=rig.get_bone_global_pose(wrist).origin
		var top:=rig.get_bone_global_pose(rig.get_bone_parent(elbow)).origin
		var elbow_plane:=(rig.get_bone_global_pose(elbow).origin-top).slide(top.direction_to(anchor)).normalized()
		var tucked:=(-up+side*.08).slide(top.direction_to(anchor)).normalized()
		if tucked.length_squared()>.5 and elbow_plane.length_squared()>.5:
			var turn_limit:=minf(1.,deg_to_rad(28.)/maxf(.001,elbow_plane.angle_to(tucked)))
			ArmIK._solve_hoof(rig,wrist,anchor,elbow_plane.slerp(tucked,turn_limit*carry))
	model.approved_weapon.global_transform = model.bone_world(wrist)*grip

# Solve for the centre of the closed palm. Its offset from the wrist is
# included in the second link, so the grip stays closed through the draw.
static func close_hand_on_grip(model,rig: Skeleton3D, weapon: Transform3D, grip: Transform3D, weight: float, blade: Vector3, x: Vector3, up: Vector3, near: Vector3) -> void:
	var hand: int = model.hand_index
	var elbow := rig.get_bone_parent(hand)
	var upper := rig.get_bone_parent(elbow)
	var shoulder := rig.get_bone_global_pose(upper)
	var fore := rig.get_bone_global_pose(elbow)
	var neutral := rig.get_bone_rest(hand)
	var handle := Vector3(.81198784,-.00269781,.00090869)
	var local_palm := neutral*(grip*handle)
	var edge_local: Vector3 = (neutral.basis*grip.basis*(model.APPROVED_BLADE_TIP-model.APPROVED_BLADE_EDGE)).normalized()
	var target := rig.to_local(weapon*handle)
	var axis := shoulder.origin.direction_to(target)
	var length_a := shoulder.origin.distance_to(fore.origin)
	var length_b := local_palm.length()
	var reach := clampf(shoulder.origin.distance_to(target),absf(length_a-length_b)+.0001,length_a+length_b-.0001)
	var axial := (length_a*length_a-length_b*length_b+reach*reach)/(2*reach)
	var radius := sqrt(maxf(.00001,length_a*length_a-axial*axial))
	var across := blade.slide(axis)
	var side := across.normalized()
	if side.is_zero_approx(): side=up.slide(axis).normalized()
	var outward := axis.cross(side)
	if outward.dot(-x*.2-up*.6+near*.84)<0: outward = -outward
	var cosine := clampf(((reach-axial)*axis.dot(blade)-length_b*local_palm.normalized().dot(edge_local))/maxf(.0001,radius*across.length()),-1.0,1.0)
	var mid := shoulder.origin+axis*axial+radius*(side*cosine+outward*sqrt(maxf(0,1-cosine*cosine)))
	# Let the collarbone follow a cross-body grip without bending the wrist.
	var aligned := mid.direction_to(target)
	var transverse := aligned.slide(blade).normalized()
	var along_blade := local_palm.normalized().dot(edge_local)
	var wanted_dir := blade*along_blade+transverse*sqrt(maxf(0,1-along_blade*along_blade))
	var aligned_mid := target-length_b*wanted_dir
	if aligned_mid.distance_to(mid)>.0001:
		var collar := rig.get_bone_global_pose(rig.get_bone_parent(upper)).origin
		ArmIK._solve_hoof(rig,elbow,mid.lerp(aligned_mid,weight),shoulder.origin-collar)
		shoulder=rig.get_bone_global_pose(upper)
		fore=rig.get_bone_global_pose(elbow)
		mid=aligned_mid
	var rotate_upper := Quaternion(shoulder.origin.direction_to(fore.origin),shoulder.origin.direction_to(mid))
	shoulder.basis = Basis(Quaternion.IDENTITY.slerp(rotate_upper,weight))*shoulder.basis
	rig.set_bone_global_pose(upper,shoulder)
	fore=rig.get_bone_global_pose(elbow)
	var direction := fore.origin.direction_to(target)
	var basis_goal := oriented_basis(direction,blade)*oriented_basis(local_palm.normalized(),edge_local).transposed()
	fore.basis=Basis(fore.basis.orthonormalized().get_rotation_quaternion().slerp(basis_goal.get_rotation_quaternion(),weight)).scaled_local(fore.basis.get_scale())
	rig.set_bone_global_pose(elbow,fore)
	rig.set_bone_pose_rotation(hand,neutral.basis.get_rotation_quaternion())

static func aim_grip(rig: Skeleton3D, wrist: int, target: Vector3, blade: Vector3, grip: Transform3D, model, up: Vector3, near: Vector3, x: Vector3) -> void:
	var elbow := rig.get_bone_parent(wrist)
	var shoulder := rig.get_bone_global_pose(rig.get_bone_parent(elbow)).origin
	var old_elbow := rig.get_bone_global_pose(elbow).origin
	var first := shoulder.distance_to(old_elbow)
	var second := old_elbow.distance_to(rig.get_bone_global_pose(wrist).origin)
	var axis := shoulder.direction_to(target)
	var reach := clampf(shoulder.distance_to(target),absf(first-second)+.001,(first+second)*.97)
	var axial := (first*first-second*second+reach*reach)/(2*reach)
	var radius := sqrt(maxf(.00001,first*first-axial*axial))
	var neutral := rig.get_bone_rest(wrist)
	var arm_local := neutral.origin.normalized()
	var edge: Vector3 = model.APPROVED_BLADE_TIP-model.APPROVED_BLADE_EDGE
	var edge_local := (neutral.basis*grip.basis*edge).normalized()
	var cross_blade := blade.slide(axis)
	var normal := cross_blade.normalized()
	if normal.is_zero_approx(): normal = up.slide(axis).normalized()
	var tangent := axis.cross(normal)
	var hint := -x*.35-up*.78+near*.65
	if tangent.dot(hint)<0: tangent = -tangent
	var cosine := clampf(((reach-axial)*axis.dot(blade)-second*arm_local.dot(edge_local))/maxf(.0001,radius*cross_blade.length()),-1.,1.)
	var pole := normal*cosine+tangent*sqrt(maxf(0.,1.-cosine*cosine))
	ArmIK._solve_hoof(rig,wrist,shoulder+axis*reach,pole)
	rig.set_bone_pose_rotation(wrist,neutral.basis.get_rotation_quaternion())
	var fore := rig.get_bone_global_pose(elbow)
	var direction := fore.origin.direction_to(rig.get_bone_global_pose(wrist).origin)
	fore.basis = (oriented_basis(blade,direction)*oriented_basis(edge_local,arm_local).transposed()).scaled_local(fore.basis.get_scale())
	rig.set_bone_global_pose(elbow,fore)

static func oriented_basis(forward: Vector3, secondary: Vector3) -> Basis:
	var side := secondary.slide(forward).normalized()
	return Basis(forward,side,forward.cross(side))
static func shift_weight(rig: Skeleton3D, offset: Vector3) -> void:
	var pelvis := rig.find_bone("Hips")
	var hips := rig.get_bone_global_pose(pelvis)
	var ankles := [rig.find_bone("LeftFoot"),rig.find_bone("RightFoot")]
	var targets: Array[Vector3] = []
	var poles: Array[Vector3] = []
	var length := 0.0
	for foot: int in ankles:
		var ankle := rig.get_bone_global_pose(foot).origin
		var shin := rig.get_bone_parent(foot)
		var knee := rig.get_bone_global_pose(shin).origin
		var thigh := rig.get_bone_global_pose(rig.get_bone_parent(shin)).origin
		targets.append(ankle)
		poles.append((knee-thigh).slide((ankle-thigh).normalized()).normalized())
		length += .5*(ankle.distance_to(knee)+knee.distance_to(thigh))
	hips.origin += offset*length
	rig.set_bone_global_pose(pelvis,hips)
	for i in ankles.size():
		ArmIK._solve_hoof(rig,ankles[i],targets[i],poles[i])
