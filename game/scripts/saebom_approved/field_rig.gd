extends RefCounted
## Plays the signed-off GLB directly. The simulation retains its own feet and target.

const MODEL := preload("res://assets/runtime/combat470/saebom-motion.res")
const CLIPS := {"rest":"01_Idle","walk":"Walk","run":"Run","stop":"08_Stop","draw":"09a_DrawFromHip","idle":"09_CombatReady","attack":"10a_RangedBasic","skill":"11a_Ranged2SP","chain":"12_Support3SP","hit":"13_Hit","heavy":"14_HeavyHit","death":"17_Death"}
var v3_adapter
var pose_revision:=0
var rim:=DirectionalLight3D.new()
var projection:Callable
var view: HybridCharacter
var model: Node3D
var rig: Skeleton3D
var player: AnimationPlayer
var grip: Node3D
var travel: Node3D
var mount := Node3D.new()

func _init(actor: HybridCharacter, multiplier := 1.0) -> void:
	view = actor
	for mesh: MeshInstance3D in view.pivot.find_children("*","MeshInstance3D",true,false):
		mesh.layers = 0
	view.pivot.add_child(mount)
	view.camera.get_parent().add_child(rim)
	rim.rotation_degrees=Vector3(-18.,154.,0.)
	rim.light_color=Color("ffce79")
	rim.light_energy=0.
	if not preload("res://scripts/hunt_model_selection.gd").legacy:
		v3_adapter=preload("res://scripts/saebom_v3/adapter.gd").new()
		v3_adapter.donor=self
		mount.add_child(v3_adapter)
		v3_adapter.create()
		preload("res://scripts/combat_retouch_00125/quality.gd").configure(view)
		model=v3_adapter.model
		rig=v3_adapter.rig
		player=v3_adapter.player
		grip=v3_adapter.blade
		model.scale=Vector3.ONE*_height(view.skeleton,"head","foot.L")*multiplier*1.23/1.9031790495/mount.global_basis.y.length()
		sync("rest",0.)
		return
	model = MODEL.instantiate()
	mount.add_child(model)
	for node:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if node.mesh==null:continue
		for slot in node.mesh.get_surface_count():
			var original:=node.get_active_material(slot) as StandardMaterial3D
			if original==null:continue
			var toon:=original.duplicate() as StandardMaterial3D
			toon.diffuse_mode=BaseMaterial3D.DIFFUSE_TOON
			toon.specular_mode=BaseMaterial3D.SPECULAR_TOON
			toon.rim_enabled=true
			toon.rim=.27
			toon.rim_tint=.38
			node.set_surface_override_material(slot,toon)
	player = model.find_children("*","AnimationPlayer",true,false)[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	rig = model.find_children("*","Skeleton3D",true,false)[0]
	grip = model.find_child("GoldDaggerGrip",true,false)
	travel = model.find_child("ReviewTravel",true,false)
	var scale_factor := _height(view.skeleton,"head","foot.L") / _height(rig,"Head","LeftFoot")
	mount.scale = Vector3.ONE * scale_factor * multiplier
	sync("rest",0.0)

func _height(skeleton:Skeleton3D,head:String,foot:String)->float:
	var delta := skeleton.get_bone_global_rest(skeleton.find_bone(head)).origin - skeleton.get_bone_global_rest(skeleton.find_bone(foot)).origin
	return absf((skeleton.global_basis * delta).y)

func span(move:String)->float:
	if uses_v3():
		# Preserve the existing simulation window independently of the art clips.
		if move=="chain":return 4.1
		if move=="draw":return 0.
		if move=="attack":return player.get_animation(v3_adapter.BASIC[0]).length
		return player.get_animation(v3_adapter.CLIPS[move]).length
	return player.get_animation(CLIPS[move]).length

func sync(move:String,age:float)->void:
	if uses_v3():
		pose_revision+=1
		v3_adapter.sample(move,age)
		rim.light_energy=0.
		if move=="skill":rim.light_energy=1.15*smoothstep(0.,8.,age*30.)*(1.-smoothstep(78.,90.,age*30.))
		if move=="chain":rim.light_energy=.92*smoothstep(38.,61.,age*30.)*(1.-smoothstep(96.,114.,age*30.))
		return
	var clip:StringName = CLIPS.get(move,"09_CombatReady")
	if player.assigned_animation != clip:
		player.play(clip,0.0)
		player.pause()
	var duration := player.get_animation(clip).length
	var t := fposmod(age,duration) if move in ["rest","idle","walk","run"] else clampf(age,0.,duration)
	player.seek(t,true)
	rim.light_energy=0.0
	if move=="skill":
		rim.light_energy=1.15*smoothstep(0.,8.,t*30.)*(1.-smoothstep(78.,90.,t*30.))
	elif move=="chain":
		rim.light_energy=.92*smoothstep(38.,61.,t*30.)*(1.-smoothstep(96.,114.,t*30.))
	if move == "chain":
		open_rally_arms(t*30.)
	if move == "skill":
		star_pose(t * 30.)
	rig.force_update_all_bone_transforms()
	var offset := Vector3.ZERO
	if move in ["walk","run","stop"]:
		offset = mount.to_local(rig.to_global(rig.get_bone_global_pose(rig.find_bone("Hips")).origin)) - model.position
	elif travel and travel!=model:
		offset = travel.position
	model.position = Vector3(-offset.x,.0354 if move=="idle" else .0161 if move=="rest" else 0.,-offset.z)
	if move=="skill" and t*30.>=52.:
		var absorbed:=smoothstep(52.,58.,t*30.)*(1.-smoothstep(58.,68.,t*30.))
		model.position.y-=.026*absorbed
	var attachment:=grip.get_parent() as BoneAttachment3D
	if attachment: attachment.on_skeleton_update()
	pose_revision+=1
	view.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func point(bone:String)->Vector2:
	if uses_v3():return _project(v3_adapter.rig.to_global(v3_adapter.rig.get_bone_global_pose(v3_adapter.rig.find_bone(bone)).origin))
	return _project(rig.to_global(rig.get_bone_global_pose(rig.find_bone(bone)).origin))

func palm()->Vector2:
	return _project(v3_adapter.blade.global_position if uses_v3() else grip.global_position)

func _project(pos:Vector3)->Vector2:
	if projection.is_valid():return projection.call(view,pos)
	return view.position+(view.display.position+view.camera.unproject_position(pos)*view.display.scale)*view.scale

func shape_throw(frame:float) -> void:
	var volley:=smoothstep(0.,5.,frame)*(1.-smoothstep(31.,45.,frame))
	var coil:=smoothstep(27.,41.,frame)*(1.-smoothstep(41.,53.,frame))
	var gather:=smoothstep(48.,60.,frame)*(1.-smoothstep(63.,70.,frame))
	var follow:=smoothstep(63.,69.,frame)*(1.-smoothstep(70.,83.,frame))
	var absorb:=smoothstep(68.,74.,frame)*(1.-smoothstep(75.,85.,frame))
	var phase:=(frame-8.)*TAU/8.
	# Lead with the chest, let the free arm follow the turn through a wider arc.
	turn_joint("Spine",Vector3.UP,volley*(2.+5.*cos(phase+.70))-12.*coil-9.*gather+15.*follow)
	turn_joint("Spine01",Vector3.RIGHT,3.*coil-5.*gather+6.*follow+4.*absorb)
	turn_joint("Spine02",Vector3.FORWARD,volley*2.4*sin(phase+.35)+7.*coil-9.*follow)
	turn_joint("LeftShoulder",Vector3.FORWARD,-3.*gather+5.*follow)
	turn_joint("LeftArm",Vector3.UP,12.*coil-8.*gather+10.*follow)
	turn_joint("LeftForeArm",Vector3.RIGHT,-6.*coil+7.*follow)
	turn_joint("RightShoulder",Vector3.UP,-6.*gather+10.*follow)
	turn_joint("RightArm",Vector3.UP,-8.*gather+6.*follow)
	if volley<.001:return
	var side:=(rig.get_bone_global_rest(rig.find_bone("LeftArm")).origin-rig.get_bone_global_rest(rig.find_bone("RightArm")).origin).normalized()
	var up:=Vector3.UP
	side=side.slide(up).normalized()
	var front:=side.cross(up).normalized()
	var open:=(1.+cos(phase))*.5
	var sweep:=sin(phase)
	var four:=smoothstep(21.,34.,frame)
	for i in 2:
		var throwing:=i==0
		var prefix:="Right" if throwing else "Left"
		var arm:=rig.find_bone(prefix+"Arm")
		var elbow:=rig.find_bone(prefix+"ForeArm")
		var hand:=rig.find_bone(prefix+"Hand")
		var length:=joint_pos(arm).distance_to(joint_pos(elbow))+joint_pos(hand).distance_to(joint_pos(elbow))
		var offset:Vector3
		var pole:Vector3
		if throwing:
			# The outward and return paths form an oval, meeting without a hard stop.
			offset=front*(.31+.54*open)+side*(-.27+.28*open+.17*sweep)+up*(-.27+.35*open-.13*sweep+.12*four)
			pole=-side*.87-up*.52+front*.08*sweep
		else:
			var counter:=sin(phase-.72)
			offset=side*(.35+.13*open+.10*four)+up*(-.44+.14*counter+.11*four)+front*(.23-.15*counter)
			pole=side*.83-up*.63
		var goal:=joint_pos(arm)+length*offset
		reach(arm,elbow,hand,joint_pos(hand).lerp(goal,volley*(.95 if throwing else .70)),pole)

func turn_joint(bone:String,axis:Vector3,degrees:float) -> void:
	var i:=rig.find_bone(bone)
	if i>=0:
		rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i)*Quaternion(axis,deg_to_rad(degrees)))

func joint_pos(id:int) -> Vector3:
	return rig.get_bone_global_pose(id).origin

func point_joint(id:int, child:int, towards:Vector3) -> void:
	var pose:=rig.get_bone_global_pose(id)
	var from_dir:=(joint_pos(child)-pose.origin).normalized()
	var to_dir:=(towards-pose.origin).normalized()
	if from_dir.length_squared()<.95 or to_dir.length_squared()<.95:return
	var change:=Quaternion(from_dir,to_dir)
	var parent:=rig.get_bone_parent(id)
	var parent_q:=rig.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion()
	var rotation:=pose.basis.orthonormalized().get_rotation_quaternion()
	rig.set_bone_pose_rotation(id,(parent_q.inverse()*change*rotation).normalized())

func reach(a:int,b:int,c:int,goal:Vector3,pole:Vector3) -> void:
	var root:=joint_pos(a)
	var l1:=root.distance_to(joint_pos(b))
	var l2:=joint_pos(b).distance_to(joint_pos(c))
	var dir:=root.direction_to(goal)
	var depth:=clampf(root.distance_to(goal),absf(l1-l2)+.001,(l1+l2)*.992)
	var along:=(l1*l1-l2*l2+depth*depth)/(2.*depth)
	var normal:=pole.slide(dir).normalized()
	if normal.length_squared()<.5:return
	var elbow:=root+dir*along+normal*sqrt(maxf(0.,l1*l1-along*along))
	point_joint(a,b,elbow)
	point_joint(b,c,root+dir*depth)


func rotate_about(id:int,axis:Vector3,degrees:float)->void:
	var q:=rig.get_bone_global_pose(id).basis.orthonormalized().get_rotation_quaternion()
	var p:=rig.get_bone_parent(id)
	var parent_q:=Quaternion.IDENTITY if p<0 else rig.get_bone_global_pose(p).basis.orthonormalized().get_rotation_quaternion()
	rig.set_bone_pose_rotation(id,(parent_q.inverse()*Quaternion(axis,deg_to_rad(degrees))*q).normalized())


func return_pose(f:float)->void:
	player.play(CLIPS.idle,0.)
	player.pause()
	player.seek(maxf(0.,(f-56.)/30.),true)
	var land:=smoothstep(52.,58.,f)*(1.-smoothstep(58.,70.,f))
	var settle:=smoothstep(56.,67.,f)*(1.-smoothstep(76.,89.,f))
	var look:=smoothstep(62.,72.,f)*(1.-smoothstep(77.,89.,f))
	turn_joint("RightUpLeg",Vector3.RIGHT,-16.*land)
	turn_joint("RightLeg",Vector3.RIGHT,27.*land)
	turn_joint("LeftUpLeg",Vector3.RIGHT,-8.*land)
	turn_joint("LeftLeg",Vector3.RIGHT,14.*land)
	turn_joint("Spine",Vector3.RIGHT,6.*land)
	turn_joint("Spine01",Vector3.FORWARD,4.*settle)
	turn_joint("Spine02",Vector3.UP,-13.*settle)
	turn_joint("Head",Vector3.UP,-29.*look)
	turn_joint("Head",Vector3.RIGHT,-6.*look)
	turn_joint("RightArm",Vector3.FORWARD,8.*settle)
	turn_joint("LeftArm",Vector3.FORWARD,-5.*settle)
	turn_joint("RightForeArm",Vector3.RIGHT,-9.*settle)

func star_pose(f:float)->void:
	if f>=52.:
		return_pose(f)
		return
	var path_data:=preload("res://scripts/saebom_approved/arc_review.gd")
	var i:int=path_data.tick(f)
	var beat:=clampf((f-float(path_data.START[i])+1.)/6.,0.,1.)
	var cut:=smoothstep(0.,.83,beat)
	var weight:=smoothstep(0.,8.,f)*(1.-smoothstep(78.,90.,f))
	var hand_arc:=cos((i+cut)*PI)
	var source:=34.+4.*smoothstep(0.,8.,f)+5.*sin(beat*PI)
	if f>=52.:source=lerpf(41.,34.,smoothstep(54.,64.,f))+3.*sin(PI*smoothstep(56.,65.,f))
	if f>=80.:source=lerpf(34.,88.,smoothstep(80.,90.,f))
	if f>=80.:
		player.play(CLIPS.idle,0.)
		player.pause()
		player.seek((f-80.)/30.,true)
	else:player.seek(source/30.,true)
	var finish:=smoothstep(54.,62.,f)*(1.-smoothstep(79.,89.,f))
	var glance:=smoothstep(58.,66.,f)*(1.-smoothstep(82.,90.,f))
	turn_joint("Spine",Vector3.UP,(-13.*hand_arc-19.*finish)*weight)
	turn_joint("Spine01",Vector3.RIGHT,(9.+11.*sin(PI*beat)-10.*finish)*weight)
	turn_joint("Spine02",Vector3.UP,-13.*glance)
	turn_joint("Head",Vector3.UP,-35.*glance)
	var leap:=sin(PI*beat)*weight
	turn_joint("Spine01",Vector3.RIGHT,13.*leap)
	turn_joint("RightUpLeg",Vector3.RIGHT,-23.*leap*hand_arc)
	turn_joint("LeftUpLeg",Vector3.RIGHT,25.*leap*hand_arc)
	turn_joint("RightLeg",Vector3.RIGHT,14.*leap)
	turn_joint("LeftLeg",Vector3.RIGHT,18.*leap)

	var up:=Vector3.UP
	var side:=(rig.get_bone_global_rest(rig.find_bone("LeftArm")).origin-rig.get_bone_global_rest(rig.find_bone("RightArm")).origin).slide(up).normalized()
	var front:=side.cross(up).normalized()
	for label in ["Right","Left"]:
		var a:=rig.find_bone(str(label)+"Arm")
		var b:=rig.find_bone(str(label)+"ForeArm")
		var c:=rig.find_bone(str(label)+"Hand")
		var length:=joint_pos(a).distance_to(joint_pos(b))+joint_pos(b).distance_to(joint_pos(c))
		var aim:=front*(.44+.28*sin(PI*beat))+side*(hand_arc*.78)-up*(.16+.17*hand_arc) if label=="Right" else -front*.35+side*.57-up*.38
		aim=aim.lerp(-front*.18+side*(-.27 if label=="Right" else .32)-up*.79,finish)
		reach(a,b,c,joint_pos(c).lerp(joint_pos(a)+aim*length,weight*.88),side*(-1. if label=="Right" else 1.)-up*.52)

func open_rally_arms(frame:float)->void:
	var weight:=smoothstep(60.,66.,frame)*(1.-smoothstep(96.,113.,frame))
	if weight<=.001:return
	var into_rig:=rig.global_transform.basis.inverse()
	var across:=(into_rig*view.camera.global_transform.basis.x).normalized()
	var up:=(into_rig*view.camera.global_transform.basis.y).normalized()
	var aim_sign:=signf(point("RightArm").x-point("LeftArm").x)
	for side in ["Right","Left"]:
		var a:=rig.find_bone(str(side)+"Arm")
		var b:=rig.find_bone(str(side)+"ForeArm")
		var c:=rig.find_bone(str(side)+"Hand")
		var root:=joint_pos(a)
		var old:=joint_pos(c)-root
		var length:=root.distance_to(joint_pos(b))+joint_pos(b).distance_to(joint_pos(c))
		var outward:=across*(aim_sign if side=="Right" else -aim_sign)
		var depth:=old-outward*old.dot(outward)-up*old.dot(up)
		var diagonal:=(outward*.60+up*.84+depth/length*.5).normalized()
		var direction:=old.normalized().slerp(diagonal,.87*weight)
		var reach_length:=lerpf(old.length(),length*.991,weight*.85)
		reach(a,b,c,root+direction*reach_length,joint_pos(b)-root)

func uses_v3()->bool:
	return v3_adapter!=null and is_instance_valid(v3_adapter.model) and v3_adapter.enabled

func dispose()->void:
	if is_instance_valid(mount):mount.hide();mount.queue_free()
	if is_instance_valid(rim):rim.queue_free()
