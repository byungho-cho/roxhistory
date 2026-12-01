extends RefCounted
const Pose = preload("res://scripts/hunt_deer_approved_pose.gd")

const STRIDE_GAIN := 1.40

static func orient(rig:Skeleton3D, key:String, rotation:Basis):
	var id:=rig.find_bone(key)
	var joint:=rig.get_bone_global_pose(id)
	joint.basis=rotation*rig.get_bone_global_rest(id).basis
	rig.set_bone_global_pose(id,joint)

static func sample(sk:Skeleton3D,phase:float):
	var feet:Array[Transform3D]=[]
	var poles:Array[Vector3]=[]
	for key in Pose.FEET:
		var foot:=sk.find_bone(key)
		var shin:=sk.get_bone_parent(foot)
		feet.append(sk.get_bone_global_pose(foot))
		poles.append(sk.get_bone_global_pose(shin).origin-sk.get_bone_global_pose(sk.get_bone_parent(shin)).origin)
	var trunk:=sk.find_bone("trunk")
	var body:=sk.get_bone_global_pose(trunk)
	var beat:=TAU*phase
	# One low arc per stride, cresting after the hind legs push off.
	body.origin.y=.637+.026*cos(beat-TAU*.81)
	var tilt:=Vector3(.035+.043*cos(beat),.008*sin(beat),-.009*sin(beat))
	body.basis=Basis.from_euler(tilt)*sk.get_bone_global_rest(trunk).basis
	sk.set_bone_global_pose(trunk,body)
	orient(sk,"neck",Basis(Vector3.RIGHT,.12+.024*cos(beat-.4)))
	orient(sk,"head",Basis(Vector3.RIGHT,.045+.017*cos(beat-.58)))
	for i in feet.size():
		var foot:=sk.find_bone(Pose.FEET[i])
		var target:=feet[i].origin
		# Scale the fore/aft excursion about each hoof's neutral lane, in
		# root-relative space. World advance uses the same gain during stance.
		var root_id:=sk.find_bone("root")
		var root_z:=sk.get_bone_global_pose(root_id).origin.z-sk.get_bone_global_rest(root_id).origin.z
		var neutral_z:=sk.get_bone_global_rest(foot).origin.z
		target.z+=(target.z-root_z-neutral_z)*(STRIDE_GAIN-1.)
		target.z+=.046 if i<2 else -.046
		var airborne:=smoothstep(.097,.28,target.y)
		target.y-=airborne*(.035 if i<2 else .05)
		Pose._solve_hoof(sk,foot,target,poles[i])
		var end:=sk.get_bone_global_pose(foot)
		end.basis=feet[i].basis
		sk.set_bone_global_pose(foot,end)
	sk.force_update_all_bone_transforms()
