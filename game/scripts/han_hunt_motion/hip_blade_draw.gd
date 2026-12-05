extends RefCounted
const HANDLE := Vector3(.81198784,-.00269781,.00090869)
const DURATION := 2.10
var model
var camera: Camera3D
var stance: Array[Transform3D]=[]
var start_local: Transform3D

static func mount(m) -> Transform3D:
	var hip: Vector3 = m.bone_world(m.rig.find_bone("Hips")).origin
	var left: Vector3 = m.bone_world(m.rig.find_bone("LeftUpLeg")).origin
	var right: Vector3 = m.bone_world(m.rig.find_bone("RightUpLeg")).origin
	var up: Vector3 = hip.direction_to(m.bone_world(m.rig.find_bone("Head")).origin)
	var side := (left-right).slide(up).normalized()
	var lateral := (m.rig.global_basis * (m.rig.get_bone_global_rest(m.rig.find_bone("LeftUpLeg")).origin - m.rig.get_bone_global_rest(m.rig.find_bone("RightUpLeg")).origin)) as Vector3
	var upright := (m.rig.global_basis * (m.rig.get_bone_global_rest(m.rig.find_bone("Head")).origin - m.rig.get_bone_global_rest(m.rig.find_bone("Hips")).origin)) as Vector3
	var rest_toes := (m.rig.global_basis * (m.rig.get_bone_global_rest(m.rig.find_bone("LeftToeBase")).origin - m.rig.get_bone_global_rest(m.rig.find_bone("LeftFoot")).origin)) as Vector3
	var fore := side.cross(up).normalized() * signf(lateral.cross(upright).dot(rest_toes))
	var torso: float = hip.distance_to(m.bone_world(m.rig.find_bone("Head")).origin)
	var dir := (-.65*fore-.80*up+.14*side).normalized()
	var x := -dir
	var normal := side.slide(x).normalized()
	var basis := Basis(x,normal.cross(x),normal)
	var native_scale: Vector3 = m.APPROVED_BACK_SOCKET.basis.get_scale() * (m.duel_model.scale.x / m.AUTHOR_MODEL_SCALE)
	basis=basis.scaled_local(native_scale.abs())
	var grip := hip + torso*(side*.32+fore*.15+up*.14)
	return Transform3D(basis,grip-basis*HANDLE)

static func carry(m) -> void:
	var at := mount(m)
	m.approved_weapon.global_transform = at
	if not m.rig.has_node("LeftHipTie"):
		var socket := BoneAttachment3D.new()
		socket.name = "LeftHipTie"
		m.rig.add_child(socket)
		socket.bone_name = "Hips"
		var loop := MeshInstance3D.new()
		var leather := StandardMaterial3D.new()
		leather.albedo_color = Color("#674125")
		leather.roughness = .96
		var mesh := TorusMesh.new()
		mesh.inner_radius=.040
		mesh.outer_radius=.064
		mesh.rings=18
		mesh.ring_segments=7
		loop.mesh=mesh
		loop.material_override=leather
		socket.add_child(loop)
	# The strap encircles the grip, leaving the stone blade fully visible.
	var strap := m.rig.get_node("LeftHipTie").get_child(0) as MeshInstance3D
	var axis := -at.basis.x.normalized()
	var z := at.basis.z.normalized()
	var spin := Basis(axis.cross(z),axis,z)
	strap.global_transform=Transform3D(spin.scaled_local(Vector3(.95,1.,.77)),at*HANDLE.lerp(m.APPROVED_BLADE_TIP,.21))

static func ordinary_idle(m,clock:float)->void:
	var clip:Animation=m.ap.get_animation(&"idle_02_11")
	m.sample_han_clip(&"idle_02_11",fposmod(clock,clip.length))
	var left:Vector3=m.bone_world(m.rig.find_bone("LeftUpLeg")).origin
	var right:Vector3=m.bone_world(m.rig.find_bone("RightUpLeg")).origin
	var side:=right.direction_to(left).slide(Vector3.UP).normalized()
	var toe:Vector3=m.bone_world(m.rig.find_bone("LeftToeBase")).origin
	var foot:Vector3=m.bone_world(m.rig.find_bone("LeftFoot")).origin
	var forward:=foot.direction_to(toe).slide(Vector3.UP).normalized()
	for arm_side in ["Right","Left"]:
		var arm:int=m.rig.find_bone(arm_side+"Arm")
		var elbow:int=m.rig.find_bone(arm_side+"ForeArm")
		var hand:int=m.rig.find_bone(arm_side+"Hand")
		var shoulder:Vector3=m.bone_world(arm).origin
		var joint:Vector3=m.bone_world(elbow).origin
		var wrist:Vector3=m.bone_world(hand).origin
		var outward:=side*(1. if arm_side=="Left" else -1.)
		var breath:=sin(clock*2.0+(.35 if arm_side=="Left" else 0.))
		var upper_axis:=(Vector3.DOWN+outward*.22-forward*.09).normalized()
		var lower_axis:=(Vector3.DOWN+forward*(.28+.025*breath)-outward*.04).normalized()
		m.aim_bone(arm,elbow,shoulder+upper_axis*shoulder.distance_to(joint))
		var new_joint:Vector3=m.bone_world(elbow).origin
		m.aim_bone(elbow,hand,new_joint+lower_axis*joint.distance_to(wrist))
		m.rig.set_bone_pose_rotation(hand,m.rig.get_bone_rest(hand).basis.get_rotation_quaternion())
	m.rig.force_update_all_bone_transforms()
	carry(m)


const Slash := preload("res://scripts/han_hunt_motion/shoulder_slash.gd")

var left_arm:int
var left_elbow:int
var left_hand:int
var left_hip:int
var right_hip:int
var last_walk_clock:=0.


func _init(m, lens:Camera3D):
	model=m
	camera=lens
	var sk:Skeleton3D=m.rig
	left_arm=sk.find_bone("LeftArm")
	left_elbow=sk.find_bone("LeftForeArm")
	left_hand=sk.find_bone("LeftHand")
	left_hip=sk.find_bone("LeftUpLeg")
	right_hip=sk.find_bone("RightUpLeg")

func body_side()->Vector3:
	return model.bone_world(right_hip).origin.direction_to(model.bone_world(left_hip).origin)

func body_forward()->Vector3:
	var toe:Vector3=model.bone_world(model.rig.find_bone("LeftToeBase")).origin
	var heel:Vector3=model.bone_world(model.rig.find_bone("LeftFoot")).origin
	return (toe-heel).slide(Vector3.UP).normalized()

func relax_left(phase:float, walk:float, weight:float)->void:
	var m=model
	var a:Vector3=m.bone_world(left_arm).origin
	var b:Vector3=m.bone_world(left_elbow).origin
	var c:Vector3=m.bone_world(left_hand).origin
	var side:=body_side()
	var fore:=body_forward()
	var u:=a.distance_to(b)
	var v:=b.distance_to(c)
	var swing:=sin(phase)*walk
	var elbow:=a+(Vector3.DOWN*.92+side*.25+fore*(-.18+swing*.22)).normalized()*u
	m.aim_bone(left_arm,left_elbow,b.lerp(elbow,weight))
	b=m.bone_world(left_elbow).origin
	c=m.bone_world(left_hand).origin
	var hand:=b+(Vector3.DOWN*.75+fore*(.62+swing*.40)-side*.14).normalized()*v
	m.aim_bone(left_elbow,left_hand,c.lerp(hand,weight))

func walk_pose(phase:float,clock:float)->void:
	var m=model
	last_walk_clock=clock
	relax_left(phase*TAU,1.,.81)
	carry(m)

	stance.clear()
	for i in m.rig.get_bone_count(): stance.append(m.rig.get_bone_pose(i))


func point_blade(blade:Transform3D, direction:Vector3)->Transform3D:
	var point:=blade*HANDLE
	var old_direction:Vector3=(blade.basis*(model.APPROVED_BLADE_TIP-HANDLE)).normalized()
	blade.basis=Basis(Quaternion(old_direction,direction.normalized()))*blade.basis
	blade.origin=point-blade.basis*HANDLE
	return blade

# Draw is zero with the hand at the belt. At one the captured cut takes over.
func sample_quickdraw_skill(sec:float, clock:float, draw:=0., cut_clock:=0., coil:=0., recover:=0.)->void:
	var m=model
	var sk:Skeleton3D=m.rig
	Slash.sample(m,camera,cut_clock,clock,1.)
	var recorded:Transform3D=m.approved_weapon.global_transform
	var grip:Transform3D=m.bone_world(m.hand_index).affine_inverse()*recorded
	if recover>0.:
		var follow_pose:Array[Transform3D]=[]
		for bone in sk.get_bone_count(): follow_pose.append(sk.get_bone_pose(bone))
		Slash.sample(m,camera,0.,clock,1.)
		for bone in sk.get_bone_count():
			sk.set_bone_pose(bone,follow_pose[bone].interpolate_with(sk.get_bone_pose(bone),recover))
		sk.force_update_all_bone_transforms()
		recorded=m.bone_world(m.hand_index)*grip
	if draw>=.9999: return
	var still:=1.-draw
	var breath:=sin(clock*TAU/2.8)
	var spine:=sk.find_bone("Spine")
	var pose:Transform3D=m.bone_world(spine)
	var lean_axis:=body_side()
	pose.basis=Basis(Vector3.UP,-.15*(still+coil))*Basis(lean_axis,.072*(still+coil)+.019*breath*still)*pose.basis
	sk.set_bone_global_pose(spine,sk.global_transform.affine_inverse()*pose)
	sk.force_update_all_bone_transforms()
	relax_left(clock,0.,.72*still)
	var settle:=smoothstep(0.,.53,sec)
	if settle<1. and not stance.is_empty():
		for i in sk.get_bone_count():
			sk.set_bone_pose(i,stance[i].interpolate_with(sk.get_bone_pose(i),settle))
		sk.force_update_all_bone_transforms()
	var hip:=mount(m)
	var mid:=point_blade(hip,camera.global_basis.z.slide(Vector3.UP).normalized()+Vector3.DOWN*.13)
	var blade:=hip.interpolate_with(mid,smoothstep(0.,.48,draw)) if draw<.48 else mid.interpolate_with(recorded,smoothstep(.48,1.,draw))
	var hilt:Vector3=(hip*HANDLE).lerp(recorded*HANDLE,draw)
	hilt+=camera.global_basis.z*.055*m.model_display_scale*sin(PI*draw)
	blade.origin=hilt-blade.basis*HANDLE
	var goal:=blade*grip.affine_inverse()
	var hand:Transform3D=m.bone_world(m.hand_index)
	var elbow:int=sk.find_bone("RightForeArm")
	var shoulder:int=sk.find_bone("RightArm")
	var pole:Vector3=(m.bone_world(elbow).origin-m.bone_world(shoulder).origin).normalized()
	var reach:=smoothstep(.02,.42,sec)
	if reach>0.:
		m.guide_hand(hand.origin.lerp(goal.origin,reach),pole,body_forward())
		var wrist:Transform3D=m.bone_world(m.hand_index)
		wrist.basis=hand.basis.orthonormalized().slerp(goal.basis.orthonormalized(),reach).scaled_local(hand.basis.get_scale().abs())
		sk.set_bone_global_pose(m.hand_index,sk.global_transform.affine_inverse()*wrist)
		sk.force_update_all_bone_transforms()
	m.approved_weapon.global_transform=hip if draw<=0. else m.bone_world(m.hand_index)*grip


func skill_follow_through(frame:int)->void:
	var sweep:=smoothstep(29.,37.,frame)*(1.-smoothstep(45.,68.,frame))
	if sweep<=0.: return
	var m=model
	var sk:Skeleton3D=m.rig
	var arm:int=sk.find_bone("RightArm")
	var elbow:int=sk.find_bone("RightForeArm")
	var start:Vector3=m.bone_world(arm).origin
	var joint:Vector3=m.bone_world(elbow).origin
	var hand:Transform3D=m.bone_world(m.hand_index)
	var grip:Transform3D=hand.affine_inverse()*m.approved_weapon.global_transform
	var side:=camera.global_basis.x.slide(Vector3.UP).normalized()
	var near:=camera.global_basis.z.slide(Vector3.UP).normalized()
	var length:=start.distance_to(joint)+joint.distance_to(hand.origin)
	var line:=(side*.87+near*.31+Vector3.DOWN*.34).normalized()
	var goal:=start+line*length*.90
	m.guide_hand(hand.origin.lerp(goal,sweep),(joint-start).normalized(),body_forward())
	var blade:Transform3D=m.bone_world(m.hand_index)*grip
	var turned:=point_blade(blade,side+Vector3.UP*.12-near*.16)
	var wrist:Transform3D=m.bone_world(m.hand_index)
	wrist.basis=wrist.basis.orthonormalized().slerp((turned*grip.affine_inverse()).basis.orthonormalized(),sweep).scaled_local(wrist.basis.get_scale().abs())
	sk.set_bone_global_pose(m.hand_index,sk.global_transform.affine_inverse()*wrist)
	sk.force_update_all_bone_transforms()
	m.approved_weapon.global_transform=m.bone_world(m.hand_index)*grip

var screen_point:Callable
const Poised := preload("res://scripts/han_hunt_motion/poised_reference.gd")
func sample(sec:float,clock:float,_draw:=0.,cut_clock:=0.)->void:
	var m=model
	var sk:Skeleton3D=m.rig
	var frame:=cut_clock*30.
	# Let the opening sweep arrive on the recorded first release, then join cuts two and three.
	var iaido:=.055*smoothstep(0.,8.,frame)+.265*smoothstep(8.,23.,frame)+.14*smoothstep(23.,34.,frame)
	if frame>=86.: iaido=0.
	Poised.knee_drop=.30046497478333
	Poised.solve_pose(m,camera,iaido,clock,1.)
	var reference_grip:Transform3D=m.bone_world(m.hand_index).affine_inverse()*m.approved_weapon.global_transform
	var blend:=smoothstep(25.,38.,frame)*(1.-smoothstep(85.,109.,frame))
	if blend>.0:
		var source:Array[Transform3D]=[]
		for i in sk.get_bone_count():source.append(sk.get_bone_pose(i))
		Slash.sample(m,camera,cut_clock,clock,1.)
		var combo_grip:Transform3D=m.bone_world(m.hand_index).affine_inverse()*m.approved_weapon.global_transform
		for i in sk.get_bone_count():sk.set_bone_pose(i,source[i].interpolate_with(sk.get_bone_pose(i),blend))
		sk.force_update_all_bone_transforms()
		m.approved_weapon.global_transform=m.bone_world(m.hand_index)*reference_grip.interpolate_with(combo_grip,blend)
	if sec<.58 and not stance.is_empty():
		var settle:=smoothstep(0.,.58,sec)
		for i in sk.get_bone_count():sk.set_bone_pose(i,stance[i].interpolate_with(sk.get_bone_pose(i),settle))
		sk.force_update_all_bone_transforms()
		var ready:Transform3D=m.bone_world(m.hand_index)*reference_grip
		m.approved_weapon.global_transform=mount(m).interpolate_with(ready,settle)
	# The foot placement belongs to the approved stance. Turn the upper skeleton around its waist.
	var ready_weight:=smoothstep(0.,.58,sec)*(1.-smoothstep(6.,24.,frame)+smoothstep(86.,108.,frame))
	if ready_weight>.0001:
		face_upfield(ready_weight)

func face_upfield(weight:float)->void:
	var sk:Skeleton3D=model.rig
	var spine:=sk.find_bone("Spine")
	var torso:Transform3D=model.bone_world(spine)
	var toward:Vector3=camera.global_basis.x.slide(Vector3.UP).normalized()
	var amount:=deg_to_rad(10.)*weight
	var raised:=toward.rotated(Vector3.UP,amount)
	if camera.unproject_position(torso.origin+raised).y>camera.unproject_position(torso.origin+toward).y: amount=-amount
	var turn:=Basis(Vector3.UP,amount)
	var delta:=Transform3D(turn,torso.origin-turn*torso.origin)
	var blade:Transform3D=model.approved_weapon.global_transform
	var strap:=sk.get_node_or_null("LeftHipTie")
	var left_foot:Vector3=model.bone_world(sk.find_bone("LeftFoot")).origin
	var right_foot:Vector3=model.bone_world(sk.find_bone("RightFoot")).origin
	var grip:Transform3D=model.bone_world(model.hand_index).affine_inverse()*blade
	sk.set_bone_global_pose(spine,sk.global_transform.affine_inverse()*delta*torso)
	sk.force_update_all_bone_transforms()
	model.approved_weapon.global_transform=delta*blade
	if strap and strap.get_child_count():
		var tie:=strap.get_child(0) as Node3D
		tie.global_transform=delta*tie.global_transform
	if weight>.999 and not model.has_meta("turn_checked"):
		var chest:Transform3D=model.bone_world(spine)
		var angle:=torso.basis.orthonormalized().get_rotation_quaternion().angle_to(chest.basis.orthonormalized().get_rotation_quaternion())
		var foot_error:=maxf(left_foot.distance_to(model.bone_world(sk.find_bone("LeftFoot")).origin),right_foot.distance_to(model.bone_world(sk.find_bone("RightFoot")).origin))
		var wrist_error:float=(model.bone_world(model.hand_index)*grip*HANDLE).distance_to(model.approved_weapon.global_transform*HANDLE)
		print("READY yaw=",rad_to_deg(angle)," feet=",foot_error," grip=",wrist_error)
		model.set_meta("turn_checked",true)

const BasicPose=preload("res://scripts/han_hunt_motion/single_cut_pose.gd")
const DashPose=preload("res://scripts/han_hunt_motion/dash_pose.gd")
func show_single_cut(age:float,clock:float)->void:
	var m=model
	var sk:Skeleton3D=m.rig
	if age<=0. or age>=1.56:
		sample(2.,clock)
		return
	var phase:=.071*smoothstep(0.,.22,age)+.285*smoothstep(.22,.48,age)
	phase+=.107*smoothstep(.48,.67,age)+.196*smoothstep(.67,1.09,age)+.136*smoothstep(1.09,1.47,age)
	BasicPose.knee_drop=.30046497478333
	BasicPose.solve_pose(m,camera,phase,clock,1.)
	var grip:Transform3D=m.bone_world(m.hand_index).affine_inverse()*m.approved_weapon.global_transform
	var down:Vector3=(sk.global_basis.inverse()*Vector3.DOWN).normalized()
	var fore:Vector3=(sk.global_basis.inverse()*camera.global_basis.x).normalized()
	var gather:=smoothstep(0.,.2,age)*(1.-smoothstep(.22,.35,age))
	var finish:=smoothstep(.30,.46,age)*(1.-smoothstep(.64,1.08,age))
	BasicPose.shift_weight(sk,down*(.11*gather+.08*finish)+fore*(.10*finish-.035*gather))
	sk.force_update_all_bone_transforms()
	m.approved_weapon.global_transform=m.bone_world(m.hand_index)*grip
	var align:=1.-smoothstep(0.,.25,age)+smoothstep(1.16,1.49,age)
	if align>.0001: face_upfield(align)
	var rest:=smoothstep(1.30,1.56,age)
	if rest<=0.:return
	var slash:Array[Transform3D]=[]
	for idx in sk.get_bone_count():slash.append(sk.get_bone_pose(idx))
	var at_hand:Transform3D=m.bone_world(m.hand_index).affine_inverse()*m.approved_weapon.global_transform
	sample(2.,clock)
	var ready:Transform3D=m.bone_world(m.hand_index).affine_inverse()*m.approved_weapon.global_transform
	for idx in sk.get_bone_count():
		sk.set_bone_pose(idx,slash[idx].interpolate_with(sk.get_bone_pose(idx),rest))
	sk.force_update_all_bone_transforms()
	m.approved_weapon.global_transform=m.bone_world(m.hand_index)*at_hand.interpolate_with(ready,rest)
func sample_dash_return(t:float, clock:float)->void:
	var m=model
	var sk:Skeleton3D=m.rig
	var up:Vector3=(sk.global_basis.inverse()*Vector3.UP).normalized()
	var fore:Vector3=(sk.global_basis.inverse()*camera.global_basis.x).normalized()
	if t<=0. or t>=1.40:
		sample(2.,clock)
		return
	# The warp fully conceals the transition. The first return frame is the belt pose.
	var landing:=smoothstep(.945,1.085,t)*(1.-smoothstep(1.085,1.39,t))
	if t>=.896:
		sample(2.,clock)
		var old_hip:=m.bone_world(sk.find_bone("Hips")) as Transform3D
		var grip:Transform3D=m.bone_world(m.hand_index).affine_inverse()*m.approved_weapon.global_transform
		DashPose.shift_weight(sk,(-up*.185+fore*.042)*landing)
		sk.force_update_all_bone_transforms()
		m.approved_weapon.global_transform=m.bone_world(m.hand_index)*grip
		var new_hip:=m.bone_world(sk.find_bone("Hips")) as Transform3D
		if landing>.015 and not m.has_meta("stow_checked"):
			print("LAND belt / pelvis delta ",new_hip.origin.distance_to(old_hip.origin)," t ",t)
			m.set_meta("stow_checked",true)
		return
	var gather:=smoothstep(0.,.16,t)*(1.-smoothstep(.17,.31,t))
	var follow:=smoothstep(.25,.445,t)*(1.-.28*smoothstep(.46,.82,t))
	var phase:=.073*smoothstep(0.,.174,t)+.318*smoothstep(.163,.404,t)+.064*smoothstep(.39,.815,t)
	DashPose.knee_drop=.30046497478333
	DashPose.solve_pose(m,camera,phase,clock,1.)
	var grip:Transform3D=m.bone_world(m.hand_index).affine_inverse()*m.approved_weapon.global_transform
	DashPose.shift_weight(sk,-up*(.082*gather+.062*follow)+fore*(.086*follow-.045*gather))
	sk.force_update_all_bone_transforms()
	m.approved_weapon.global_transform=m.bone_world(m.hand_index)*grip
	face_upfield(1.-smoothstep(.04,.22,t))
