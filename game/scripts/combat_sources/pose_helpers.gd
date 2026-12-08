extends RefCounted
## Pose/contact helpers shared by production combat. No models or projectile renderer.
const FOREST_STANDOFF_PX := 160.0
const FOREST_REVIEW_SCALE := 1280.0 / 960.0
const URAM_FLOOR_CONTACT := .85
const URAM_FLOOR_HOLD := .70

static func uram_floor_visible_age(age:float,contact:float,duration:float)->float:
	if contact<0. or age<=contact:return age
	var since:=age-contact
	if since<=URAM_FLOOR_HOLD:return contact
	var rest:=maxf(.001,duration-contact)
	var resume:=smoothstep(0.,1.,clampf((since-URAM_FLOOR_HOLD)/rest,0.,1.))
	return contact+rest*resume

static func uram_ground_screen_mark(cam:Camera3D,tip:Vector3,ground_y:float)->Vector3:
	# Orthographic stage: cast through a point just underneath the apparent
	# club tip, not directly down from the raised club at its physical x/z.
	var p:=cam.unproject_position(tip)+Vector2(0.,8.)
	var origin:=cam.project_ray_origin(p)
	var ray:=cam.project_ray_normal(p)
	if absf(ray.y)<.001:return Vector3(tip.x,ground_y,tip.z)
	return origin+ray*((ground_y-origin.y)/ray.y)

static func weight_uram_floor_pose(p,age:float)->void:
	# A small shoulder and upper-body compression: no root movement or foot offsets.
	var lead:=smoothstep(.58,.80,age)*(1.-smoothstep(.85,1.14,age))
	var press:=smoothstep(.74,URAM_FLOOR_CONTACT,age)*(1.-smoothstep(.89,1.19,age))
	var sk:Skeleton3D=p.skeleton
	var torso:=sk.find_bone("spine")
	if torso>=0:
		sk.set_bone_pose_rotation(torso,sk.get_bone_pose_rotation(torso)*Quaternion(Vector3.RIGHT,.095*lead+.035*press))
		sk.set_bone_pose_position(torso,sk.get_bone_pose_position(torso)+Vector3(0.,-.023,0.)*press)
	var shoulder:=sk.find_bone("upper.R")
	if shoulder>=0:
		sk.set_bone_pose_rotation(shoulder,sk.get_bone_pose_rotation(shoulder)*Quaternion(Vector3.RIGHT,.07*press))
	sk.force_update_all_bone_transforms()

static func aim_uram_floor_club(p,axis:Vector3,age:float,ground_y:=0.0)->void:
	var amount:=smoothstep(URAM_FLOOR_CONTACT-.10,URAM_FLOOR_CONTACT,age)*(1.-smoothstep(URAM_FLOOR_CONTACT+.085,URAM_FLOOR_CONTACT+.43,age))
	if amount<=.001 or axis.length_squared()<.1:return
	var sk:Skeleton3D=p.skeleton
	var hand:=sk.global_transform*sk.get_bone_global_pose(p.hand_bone)
	var grip:Vector3=hand*p.grip_in_hand
	var rel:Vector3=hand*p.tip_in_hand-grip
	if rel.length_squared()<.005:return
	var length:=.99
	var down:=minf(maxf(.0,grip.y-ground_y-.015)*.50,length*.62)
	var target:Vector3=axis*sqrt(maxf(.002,length*length-down*down))-Vector3.UP*down
	var rotate:=Basis(Quaternion.IDENTITY.slerp(Quaternion(rel.normalized(),target.normalized()),amount))
	# Pose the hand around the measured wrapped handle before attaching the prop.
	# A single grip transform controls both the knuckles and the club every frame.
	var basis:=rotate*hand.basis
	var posed:=Transform3D(basis,grip-basis*p.grip_in_hand)
	sk.set_bone_global_pose(p.hand_bone,sk.global_transform.affine_inverse()*posed)
	sk.force_update_all_bone_transforms()
	p.update_equipment()

static func saebom_hop_envelope(p:float)->float:
	return smoothstep(0.,.26,p)*(1.-smoothstep(.79,1.,p))

static func saebom_hop_pose(actor,p:float,strength:float)->void:
	var rig=actor.preview
	var preload_lift:=smoothstep(0.,.08,p)*(1.-smoothstep(.08,.14,p))
	var landing:=smoothstep(.26,.32,p)*(1.-smoothstep(.33,.43,p))
	var launch:=sin(PI*clampf((p-.08)/.24,0.,1.))
	var return_lift:=sin(PI*clampf((p-.80)/.19,0.,1.))
	rig.pivot.position.y+=strength*(.16*launch+.085*return_lift-.038*(preload_lift+landing))

static func saebom_shove_pose(actor,p:float,target:Vector3=Vector3.INF)->void:
	actor.resident_sample("guard",clampf(p,0.,.99)*actor.span("guard")*.74)
	var sk:Skeleton3D=actor.preview.skeleton
	var pulse:=smoothstep(.15,.43,p)*(1.-smoothstep(.57,.92,p))
	for pair in [["upper.R",-.58],["forearm.R",.72]]:
		var j:=sk.find_bone(pair[0])
		if j>=0:sk.set_bone_pose_rotation(j,sk.get_bone_pose_rotation(j)*Quaternion(Vector3.RIGHT,float(pair[1])*pulse))
	sk.force_update_all_bone_transforms()
	if target!=Vector3.INF:_aim_saebom_palm(sk,target,pulse)

static func _aim_saebom_palm(sk:Skeleton3D,target:Vector3,pulse:float)->void:
	if pulse<=.01:return
	var palm:=sk.find_bone("hand.R")
	if palm<0:return
	var destination:=sk.to_local(target+Vector3.UP*.05)
	var elbow:=sk.get_bone_parent(palm)
	var upper:=sk.find_bone("upper.R")
	for pass_index in 4:
		for joint in [elbow,upper,elbow]:
			if joint<0:continue
			var pivot:=sk.get_bone_global_pose(joint)
			var current:=sk.get_bone_global_pose(palm).origin-pivot.origin
			var desired:=destination-pivot.origin
			if current.length_squared()<.00001 or desired.length_squared()<.00001:continue
			var align:=Quaternion(current.normalized(),desired.normalized())
			var turn:=Quaternion.IDENTITY.slerp(align,pulse*.65)
			pivot.basis=Basis(turn)*pivot.basis
			sk.set_bone_global_pose(joint,pivot)
			sk.force_update_all_bone_transforms()
