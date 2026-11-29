extends RefCounted

# The first part of the neck bone sits inside the torso. Keep the visible
# base of the neck seated at the shoulder as the original strike rotates it.
static func seat_neck(rig: Skeleton3D) -> void:
	var neck := rig.find_bone("neck")
	var head := rig.find_bone("head")
	var chest := rig.get_bone_parent(neck)
	var neck_rest := rig.get_bone_global_rest(neck)
	var skull_rest := rig.get_bone_global_rest(head).origin
	var collar := neck_rest.origin.lerp(skull_rest, .44)
	var chest_pose := rig.get_bone_global_pose(chest)
	var shoulder_point := chest_pose * (rig.get_bone_global_rest(chest).affine_inverse() * collar)
	var neck_point := rig.get_bone_global_pose(neck) * (neck_rest.affine_inverse() * collar)
	var correction := chest_pose.basis.inverse() * (shoulder_point - neck_point)
	rig.set_bone_pose_position(neck, rig.get_bone_pose_position(neck) + correction)
	rig.force_update_all_bone_transforms()
