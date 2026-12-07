extends RefCounted
# Z90000 owns its clock and presentation; no hunt rules or saved state are created.
const Catalog = preload("res://scripts/lab_motion_catalog.gd")
const Guest = preload("res://scripts/hunt_guest_actor.gd")
const Residents = preload("res://scripts/res011_lab_preview.gd")
const SaebomResident = preload("res://scripts/saebom_motion_resident.gd")
const Uram = preload("res://scripts/uram_lab_rig.gd")
const Wildlife = preload("res://scripts/wildlife_lab.gd")
const Animal = preload("res://scripts/wildlife_lab_preview.gd")
const Hunt = preload("res://scripts/deer_hunt_screen.gd")
const Poly = preload("res://scripts/model_test_poly_catalog.gd")
const RunPreview=preload("res://scripts/run_comparison_preview.gd")
const Profile=preload("res://scripts/model_motion_profile.gd")
const DeathEffect=preload("res://scripts/model_death_effect.gd")
const ALLY_ORDER=["idle","walk","run","attack","hit","guard","counter","skill","chain","death"]
# Approved Uram reference: two steps in .6 preview seconds, 1.02 local units.
const WALK_PERIOD := .6
const WALK_STRIDE := 1.02
var campaign_dormant := false
var key:String
var preview:HybridCharacter
var motion := "idle"
var segments:Array = []
var duration := 0.0
var restart_animal_sample := false
var stride:=Vector3.ZERO
var root_start:=Vector3.ZERO
var support_yaw:=0.0
var death_effect:Node2D
var sampled_motion:="idle"
var sampled_time:=0.0

func resident_root()->Vector3:
	return preview.skeleton.get_bone_pose_position(preview.root_bone)

func resident_sample(id:String,clock:float)->void:
	if preview is Guest:
		preview.sample_action(id,clock)
		return
	if id=="walk" and preview is Residents and chosen_gait_period(id)<=0.:
		var clip:=clip_for(id)
		var old_period:=Residents.Timing.duration(key,clip,preview.animation.get_animation(clip).length)
		clock*=old_period/span("walk")
	if preview is Uram:preview.show_pose(clip_for(id),clock)
	elif preview is RunPreview and id=="run":preview.sample_motion(id,clock)
	else:preview.sample_clip(clip_for(id),clock)

func create(parent:Node, id:String,comparison_b:=false,run_variant:="")->void:
	key=id
	if key in ["gahui","bau"]:
		preview=Guest.new()
		preview.character=key
		preview.dormant=campaign_dormant
	elif Wildlife.ANIMALS.has(key):
		preview=Animal.new()
		preview.model_path=Profile.ANIMAL_MODELS[key]
		preview.profile_key=key
	elif key=="uram":
		preview=Uram.new();preview.use_retouch=true;preview.extra_motions=true
	else:
		preview=(SaebomResident.new() if key=="saebom" else Residents.new()) if run_variant.is_empty() else RunPreview.new()
		preview.character=key;preview.shared_motion_view=true;preview.extra_motions=run_variant.is_empty()
		if not run_variant.is_empty():preview.variant=run_variant
		if key=="hangyeol":preview.excluded_playlist_clips=PackedStringArray(["stone_spear_thrust"])
	preview.render_size_factor=.75
	parent.add_child(preview)
	death_effect=DeathEffect.new(not Wildlife.ANIMALS.has(key));parent.add_child(death_effect)
	preview.tree_exiting.connect(func():
		if is_instance_valid(death_effect):death_effect.clear();death_effect.queue_free())
	preview.set_enabled(true)
	preview.viewport.size=Vector2i(1536,960)
	preview.camera.size=7.0*960.0/720.0
	configure(false)
	if key=="saebom" and run_variant.is_empty():
		resident_sample("chain",2.72)
		var skeleton=preview.skeleton
		var chest=skeleton.get_bone_global_pose(skeleton.find_bone("spine")).origin
		var hands=(skeleton.get_bone_global_pose(skeleton.find_bone("hand.R")).origin+skeleton.get_bone_global_pose(skeleton.find_bone("hand.L")).origin)*.5
		var gesture=preview.pivot.global_basis.inverse()*skeleton.global_basis*(hands-chest)
		support_yaw=atan2(gesture.x,gesture.z)
		resident_sample("idle",0.0)

func screen_anchor()->Vector2:
	if preview.has_meta("duel_world"):
		return preview.get_meta("duel_world").bone_screen(int(preview.get_meta("duel_side")),"spine" if key=="hangyeol" else "head")
	var skeleton=preview.skeleton
	var bone=skeleton.find_bone("spine")
	if bone<0:bone=preview.root_bone
	var point=skeleton.global_transform*skeleton.get_bone_global_pose(bone).origin
	return preview.position+(preview.display.position+preview.camera.unproject_position(point)*preview.display.scale)*preview.scale

func face_support(target:Vector2)->void:
	# Calibrate the authored palm gesture, then invert the current camera's
	# ground projection. Actor ground markers are not always at chest centers.
	var origin=preview.camera.unproject_position(Vector3.ZERO)
	var x=preview.camera.unproject_position(Vector3.RIGHT)-origin
	var z=preview.camera.unproject_position(Vector3.BACK)-origin
	for i in 2:
		var delta=target-screen_anchor()
		var world=Vector2(delta.cross(z),x.cross(delta))/x.cross(z)
		preview.pivot.rotation.y=atan2(world.x,world.y)-support_yaw

func configure(battle:bool, angles := Hunt.BattlefieldCamera.DEFAULT_ANGLES)->void:
	if preview is SaebomResident:preview.saebom_combat_view=battle
	var animal := Wildlife.ANIMALS.has(key)
	if battle:
		var aim := Vector3(0,1.0 if animal else 1.45,0)
		Hunt.BattlefieldCamera.orbit(preview.camera, aim, Vector3(0,5.65 if animal else 5.6,6).length(), angles)
	else:
		preview.camera.position=Residents.GAME_CAMERA
		preview.camera.look_at(Residents.GAME_AIM)
	var direction:Vector2=Hunt.DEER_SLOT-Hunt.HUNTER_BATTLE_CENTER
	preview.pivot.rotation.y=Hunt.battlefield_ground_heading(preview.camera, -direction if animal else direction) if battle else Residents.MOTION_HEADING
	preview.display.position=-preview.camera.unproject_position(Vector3.ZERO)*preview.display.scale

func clip_for(id:String)->String:
	if preview is Guest: return id
	if Wildlife.ANIMALS.has(key):
		return Profile.animal_clip(key,id)
	if Profile.ALLY_CLIPS.get(key,{}).has(id):return Profile.ALLY_CLIPS[key][id]
	return Catalog.CLIPS[key].get(id,"")

func supported(id:String)->bool:
	return id=="full" or not clip_for(id).is_empty()

func chosen_gait_period(id:String)->float:
	if preview is SaebomResident:return preview.saebom_gait_period(id)
	return preview.production_han_gait_period(id) if preview is Residents else 0.0

func span(id:String)->float:
	if preview is Guest: return preview.clip_duration(id)
	if preview is Residents and preview.production_han_gait_period(id)>0.:
		return preview.production_han_gait_period(id)
	if id=="walk" and not preview is Animal:return WALK_PERIOD*(2.0/3.0 if key=="saebom" else 1.0)
	if preview is Animal:
		return preview.action_length(id)
	if preview is Uram:return preview.clip_length(clip_for(id))
	if preview is RunPreview and id=="run":return preview.motion_duration(id)
	var clip:=clip_for(id)
	return Residents.Timing.duration(key,clip,preview.animation.get_animation(clip).length)

func play(id:String)->void:
	if preview is Guest:
		motion=id
		duration=span(id)
		preview.start_action(id)
		return
	death_effect.clear();preview.modulate.a=1.0
	motion=id if supported(id) else "idle"
	restart_animal_sample=true
	segments.clear()
	duration=0
	if motion=="full":
		var included:Array=[]
		for item in (Profile.ANIMAL_TEST_MOTIONS.keys() if preview is Animal else ALLY_ORDER):
			if supported(item):
				var clip: String = item if item=="backstep" else clip_for(item)
				if clip in included:continue
				included.append(clip)
				var length:=span(item)*(2 if item in ["walk","backstep","run"] else 1)
				if item=="walk" and not preview is Animal:length=WALK_PERIOD*2
				segments.append({"key":item,"start":duration,"end":duration+length})
				duration+=length
	else:duration=span(motion)
	stride=Vector3.ZERO
	if motion in ["walk","run"] and not preview is Animal:
		resident_sample(motion,0)
		root_start=resident_root()
		resident_sample(motion,duration-.00001)
		stride=resident_root()-root_start;stride.y=0
		resident_sample(motion,0)

func sample(age:float, route:bool, animal_backstep := false)->void:
	if preview is Guest:
		preview.sample_action(motion,age)
		return
	var id := "backstep" if animal_backstep else motion
	var at:=age
	if not segments.is_empty():
		var last:Dictionary=segments[-1]
		id=last.key;at=maxf(0,age-float(last.start))
		for segment in segments:
			if age<float(segment.end):id=segment.key;at=age-float(segment.start);break
	elif id!="death" and id!="backstep" and id not in Catalog.REPEATS and age>=duration:id="idle";at=maxf(0,age-duration)
	var period:=span(id)
	var moving:=id in ["walk","backstep","run"]
	var shared_walk:=id=="walk" and not preview is Animal
	var travel_period:=period
	if moving and preview is Residents and preview.production_han_gait_period(id)<=0.:travel_period*=Residents.Timing.rate(key,clip_for(id))
	if shared_walk:travel_period=WALK_PERIOD
	if route and moving:at=minf(at,travel_period*2)
	var visual_period:=chosen_gait_period(id) if preview is SaebomResident and chosen_gait_period(id)>0. else period
	var clock:=fposmod(at,visual_period) if id in Catalog.REPEATS else at
	if route and moving and at>=travel_period*2:clock=visual_period-.00001
	sampled_motion=id;sampled_time=clock
	# The animal adapter preserves native root travel and stops after two cycles.
	if preview is Animal:
		preview.sample_action(id, at, route, restart_animal_sample)
		restart_animal_sample=false
		if route and motion=="full" and id=="backstep":
			preview.pivot.position += preview.planar_stride() * 2.0
	else:
		resident_sample(id,clock)
		if route and moving and not shared_walk and stride.length()>.02:
			if preview is Residents:
				# Visual cadence changes never multiply the preview's path velocity.
				preview.pivot.position+=preview.skeleton.global_basis*stride*(at/travel_period)
			else:
				var cycles:=mini(1,floori(at/period))
				var anchor:=resident_root()-root_start;anchor.y=0
				preview.pivot.position+=preview.skeleton.global_basis*(anchor+stride*cycles)
	# Resident locomotion is authored in-place in the deployed lab. Move only
	# the 2D ground anchor for its fixed path, never the camera or skill roots.
	preview.set_meta("route_fraction",clampf(at/(travel_period*2),0,1) if route and moving and not preview is Animal and stride.length()<=.02 else 0.0)
	preview.set_meta("walk_offset",walk_offset(at) if route and shared_walk else Vector2.ZERO)
	if id=="death":
		preview.modulate.a=DeathEffect.model_alpha(at)
		death_effect.sample(at)
	else:
		preview.modulate.a=1.0
		death_effect.clear()
	preview.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func walk_offset(seconds:float)->Vector2:
	# Use Uram's projected ground travel for every ally, including individual
	# views. Model size and authored root stride must not change path velocity.
	var vector:=preview.pivot.basis*Vector3(0,0,WALK_STRIDE)
	var projected:=preview.camera.unproject_position(vector)-preview.camera.unproject_position(Vector3.ZERO)
	var reference_scale:=preview.scale*(1.3/1.05 if preview is Residents else 1.0)
	return projected*preview.display.scale*reference_scale*clampf(seconds/WALK_PERIOD,0,2)

func place_effect()->void:
	death_effect.position=preview.position
	death_effect.scale=preview.scale
