extends RefCounted
const HILT := Vector3(.81198784,-.00269781,.00090869)
static var data = null
static var bind: Dictionary = {}

static func coord(row: Array) -> Vector3:
	return Vector3(row[4],row[5],row[6])
static func rotation(row: Array) -> Basis:
	return Basis(Quaternion(row[0],row[1],row[2],row[3]).normalized())
static func frame_axes(right_to_left: Vector3, vertical: Vector3) -> Basis:
	var a := right_to_left.normalized()
	var b := vertical.slide(a).normalized()
	return Basis(a,b,a.cross(b)).orthonormalized()
static func setup(rig: Skeleton3D) -> Dictionary:
	var bones:Array=data.bones
	var rest:Array=data.rest
	var alignment:=frame_axes(rig.get_bone_global_rest(rig.find_bone("LeftArm")).origin-rig.get_bone_global_rest(rig.find_bone("RightArm")).origin,rig.get_bone_global_rest(rig.find_bone("Head")).origin-rig.get_bone_global_rest(rig.find_bone("Hips")).origin)*frame_axes(coord(rest[bones.find("LeftArm")])-coord(rest[bones.find("RightArm")]),coord(rest[bones.find("Head")])-coord(rest[bones.find("Hips")])).inverse()
	var entries: Array = []
	var names={"Spine01":"Spine1","Spine02":"Spine2"}
	for bone in rig.get_bone_count():
		var name=rig.get_bone_name(bone)
		var source=bones.find(names.get(str(name),name))
		if source<0 or str(name).contains("Hand") and not str(name).ends_with("Hand"): continue
		var dst:=rig.get_bone_global_rest(bone)
		var offset:=alignment.inverse()*dst.basis.orthonormalized()
		var child_names={"Arm":"ForeArm","ForeArm":"Hand","UpLeg":"Leg","Leg":"Foot"}
		for side in ["Left","Right"]:
			for part in child_names:
				if str(name)==side+part:
					var child:String=side+str(child_names[part])
					var direction:=rig.get_bone_global_rest(rig.find_bone(child)).origin-dst.origin
					var source_dir:=coord(rest[bones.find(child)])-coord(rest[source])
					offset=Basis(Quaternion((alignment.inverse()*direction).normalized(),source_dir.normalized()))*offset
		entries.append([bone,source,rotation(rest[source]).inverse()*offset])
	# Calibrate the neutral wrist on Han's forearm. The source and target
	# have different roll conventions even when the knuckles face the same way.
	for entry in entries:
		if not str(rig.get_bone_name(entry[0])).ends_with("Hand"): continue
		var parent:=rig.get_bone_parent(entry[0])
		for fore in entries:
			if fore[0]!=parent: continue
			var w0:Basis=rotation(data.frames[0][entry[1]])*entry[2]
			var f0:Basis=rotation(data.frames[0][fore[1]])*fore[2]
			entry[2]=entry[2]*w0.inverse()*f0*rig.get_bone_rest(entry[0]).basis.orthonormalized()
	var h:int=bones.find("Hips")
	var ankle:int=bones.find("RightFoot")
	var ratio:float=rig.get_bone_global_rest(rig.find_bone("Hips")).origin.distance_to(rig.get_bone_global_rest(rig.find_bone("RightFoot")).origin)/coord(rest[h]).distance_to(coord(rest[ankle]))
	return {"map":alignment,"entries":entries,"ratio":ratio,"hip":h}
static func sample(m, _camera: Camera3D, age:float, clock:float, _facing:float) -> void:
	if data==null: data=JSON.parse_string(FileAccess.get_file_as_string("res://scripts/han_hunt_motion/pose.json"))
	m.show_battle_ready(clock)
	var rig:Skeleton3D=m.rig
	if not bind.has(rig.get_instance_id()): bind[rig.get_instance_id()]=setup(rig)
	var cfg:Dictionary=bind[rig.get_instance_id()]
	var a:Basis=cfg.map
	var phase:=minf(age*30.,88.)
	var i:=floori(phase)
	var k:=mini(i+1,88)
	var u:=phase-i
	var relax:=smoothstep(83./30.,3.51,age)
	var h:int=cfg.hip
	var root0:Transform3D=rig.get_bone_global_pose(rig.find_bone("Hips"))
	for item in cfg.entries:
		var b:int=item[0]
		var j:int=item[1]
		var p:=rig.get_bone_global_pose(b)
		var start:=rotation(data.frames[i][j]).slerp(rotation(data.frames[k][j]),u)
		var idle:=rotation(data.frames[0][j])
		p.basis=(a*start.slerp(idle,relax)*item[2]).scaled_local(p.basis.get_scale().abs())
		if j==h:
			var shift:=coord(data.frames[i][h]).lerp(coord(data.frames[k][h]),u)-coord(data.frames[0][h])
			p.origin=root0.origin+a*shift*float(cfg.ratio)*(1.-relax)
		rig.set_bone_global_pose(b,p)
	# Fit the stone blade once to the resting grip, then carry it rigidly with the hand.
	var quiet:=1.-smoothstep(0.,.14,age)+smoothstep(2.96,3.51,age)
	if quiet>.0001:
		var rib:=rig.find_bone("Spine")
		var joint:=rig.get_bone_pose_rotation(rib)
		var breath:=deg_to_rad(1.6)*sin(clock*TAU/2.8)*quiet
		rig.set_bone_pose_rotation(rib,joint*Quaternion(Vector3.RIGHT,breath))
	var hand:Transform3D=m.bone_world(m.hand_index)
	var held:Transform3D=m.duel_skill_grip
	if not cfg.has("blade"):
		var hand_entry:Array=[]
		for item in cfg.entries:
			if item[0]==m.hand_index: hand_entry=item
		var ref_basis:Basis=a*rotation(data.frames[0][hand_entry[1]])*hand_entry[2]
		var idx:int=data.bones.find("RightHandIndex1")
		var pink:int=data.bones.find("RightHandPinky1")
		var blade_dir:=ref_basis.inverse()*a*Vector3(.261,.392,.882).normalized()
		var axis:Vector3=(held.basis*(m.APPROVED_BLADE_TIP-HILT)).normalized()
		var pivot:=held*HILT
		held.basis=Basis(Quaternion(axis,blade_dir.normalized()))*held.basis
		held.origin=pivot-held.basis*HILT
		cfg.blade=held
	m.approved_weapon.global_transform=hand*cfg.blade
