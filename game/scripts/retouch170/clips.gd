extends RefCounted
# Keep the shipped skin, rest pose, sockets and all non-combat tracks.
static func bind(player:AnimationPlayer, sk:Skeleton3D, clips:AnimationLibrary, flow:=false)->void:
	var lib=player.get_animation_library("").duplicate(false)
	player.remove_animation_library("")
	var path=player.get_node(player.root_node).get_path_to(sk)
	for key in clips.get_animation_list():
		var src=clips.get_animation(key)
		var clip=lib.get_animation(key).duplicate() if flow else src.duplicate()
		for i in clip.get_track_count():
			var bone=clip.track_get_path(i).get_concatenated_subnames()
			if bone.is_empty():continue
			if not flow:
				clip.track_set_path(i, NodePath(str(path)+":"+bone))
				continue
			var kind=clip.track_get_type(i)
			if kind!=Animation.TYPE_ROTATION_3D and not (bone=="Hips" and kind==Animation.TYPE_POSITION_3D):continue
			for j in src.get_track_count():
				if src.track_get_type(j)!=kind or src.track_get_path(j).get_concatenated_subnames()!=bone:continue
				for k in range(clip.track_get_key_count(i)-1,-1,-1):clip.track_remove_key(i,k)
				for k in src.track_get_key_count(j):clip.track_insert_key(i,src.track_get_key_time(j,k),src.track_get_key_value(j,k))
				break
		if lib.has_animation(key):lib.remove_animation(key)
		lib.add_animation(key,clip)
	player.add_animation_library("",lib)

