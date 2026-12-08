extends RefCounted
## Screen projection and planar pose anchoring for production actors.
func anchor_root(actor)->void:
	# Extract authored planar root motion in this matchup only. Jump height,
	# limbs and weapon remain authored; movement belongs to the target-aware path.
	if actor.key!="hangyeol":return
	var sk:Skeleton3D=actor.preview.skeleton
	var root:int=actor.preview.root_bone
	var pose:=sk.get_bone_pose_position(root)
	var rest:=sk.get_bone_rest(root).origin
	pose.x=rest.x;pose.z=rest.z;sk.set_bone_pose_position(root,pose)
	actor.preview.pivot.position=Vector3.ZERO
	sk.force_update_all_bone_transforms()


func bone_point(actor,name:String)->Vector2:
	if actor.preview.has_method("campaign_bone_point"): return actor.preview.campaign_bone_point(name)
	if actor.preview.has_meta("duel_world"):
		return actor.preview.get_meta("duel_world").bone_screen(int(actor.preview.get_meta("duel_side")),name)
	var p=actor.preview
	var sk:Skeleton3D=p.skeleton
	var world:=sk.global_transform*sk.get_bone_global_pose(sk.find_bone(name)).origin
	return p.position+(p.display.position+p.camera.unproject_position(world)*p.display.scale)*p.scale
