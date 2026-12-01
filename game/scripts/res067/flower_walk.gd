extends RefCounted
const Pose = preload("res://scripts/hunt_deer_approved_pose.gd")

static func sample(rig:Skeleton3D, phase:float):
	Pose.forest_walk(rig,phase,false,1.)
	var goals:Array[Transform3D]=[]
	for key in Pose.FEET:
		goals.append(rig.get_bone_global_pose(rig.find_bone(key)))
	# The shoulders settle alternately over the supporting foreleg.
	var shoulder := sin(TAU*(phase-.22))
	var body := rig.find_bone("trunk")
	var chest := rig.get_bone_global_pose(body)
	chest.origin += Vector3(.014*shoulder, .007*cos(2.*TAU*(phase-.12)), 0.)
	chest.basis = Basis(Vector3.BACK,.030*shoulder)*chest.basis
	rig.set_bone_global_pose(body,chest)
	Pose._pitch(rig,"neck",.034*sin(2.*TAU*(phase-.08)))
	Pose._pitch(rig,"head",-.020*sin(2.*TAU*(phase-.10)))
	for i in Pose.FEET.size():
		var hoof := rig.find_bone(Pose.FEET[i])
		var local_phase := fposmod(phase-float(Pose.FOREST_WALK_LIFTOFF[i]),1.)
		var swing := clampf(local_phase/(1.-Pose.FOREST_STANCE),0.,1.)
		var lift := pow(sin(PI*swing),2)
		var goal := goals[i].origin
		goal.y += (.035 if i<2 else .016)*lift
		var sole := rig.get_bone_global_rest(hoof)
		Pose._set_hoof(rig,hoof,sole,goal)
		var posed := rig.get_bone_global_pose(hoof)
		posed.basis=Basis(Vector3.RIGHT,(-.15 if i<2 else -.085)*sin(TAU*swing)*lift)*sole.basis
		rig.set_bone_global_pose(hoof,posed)
	rig.force_update_all_bone_transforms()
