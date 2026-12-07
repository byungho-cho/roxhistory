extends SceneTree
const Viewer=preload("res://battlefield_reset/han_motion/han_motion_viewer.gd")
const Materials=preload("res://design_han_v14/han_materials_v14.gd")
var checks:=0
var failures:=0
var world:Node3D
var camera:Camera3D
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1;print("HAN448 ","PASS " if ok else "FAIL ",label)
	if not ok:failures+=1;push_error(label)
func model(enabled:bool):
	var pivot:=Node3D.new();world.add_child(pivot)
	var view:=Viewer.new();view.duel_binding=true;view.tune_duel_attacks=true;view.enable_approved_v14=enabled;root.add_child(view)
	check(view.bind_duel(pivot,null,camera),"bind approved native model")
	return view
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	if DisplayServer.get_name()=="headless":
		print("HAN448 SKIP: native blend-shape fingerprint verification requires a renderer")
		quit(77);return
	world=Node3D.new();root.add_child(world);camera=Camera3D.new();world.add_child(camera)
	camera.position=Vector3(.33,7.05,6.);camera.look_at(Vector3(.33,1.45,0.))
	var original=model(false);var updated=model(true)
	check(Materials.mesh_fingerprint(original.grip_mesh.mesh)==Materials.mesh_fingerprint(updated.grip_mesh.mesh),"vertices UV indices skin and HoldRight geometry unchanged")
	check(updated.grip_mesh.mesh.get_blend_shape_count()==1 and updated.grip_mesh.mesh.get_blend_shape_name(0)==&"HoldRight","native HoldRight name and count preserved")
	check(updated.grip_mesh.get_meta("paint_mask",false),"approved baked mask installed")
	check(updated.grip_mesh.get_active_material(0) is ShaderMaterial and updated.grip_mesh.get_active_material(0).shader.resource_path=="res://design_han_v14/clean_toon.gdshader","body uses approved palette shader")
	check(updated.v14_pivot.scale.is_equal_approx(Vector3(1.232,1.,1.232)),"width and depth 1.232; original height retained")
	var before_revision:int=updated.v14_pose.metrics.samples
	updated.sample_han_clip(&"retouch_guard",.1)
	updated.sample_han_clip(&"retouch_guard",.2)
	await process_frame;await process_frame
	check(updated.v14_pose.metrics.samples==before_revision+1,"multiple pose samples finish once in late tick")
	var samples:int=updated.v14_pose.metrics.samples
	await process_frame;await process_frame
	check(updated.v14_pose.metrics.samples==samples,"unchanged or paused pose does not accumulate correction")
	for spec in [[&"walk_native",24,false],[&"retouch_guard",24,false],[&"retouch_duel_combo",72,true],[&"retouch_guard",24,false]]:
		for frame in int(spec[1]):
			updated.sample_han_clip(spec[0],float(frame)/30.)
			updated.v14_attacking=spec[2]
			await process_frame;await process_frame
	var metrics:Dictionary=updated.v14_pose.metrics
	check(metrics.max_ankle_shift<.00001,"grounded correction preserves ankle position")
	check(metrics.maximum_wrist_error<=.001001 and metrics.shoulder_wrist_error<=.001001,"elbow and shoulder solve preserve wrist within 1mm")
	check(metrics.shoulder_samples>0 and metrics.arm_filtered_samples>0,"approved shoulder and arm correction actually run")
	check(updated.rig.get_bone_pose_scale(updated.rig.find_bone("Spine")).is_equal_approx(Vector3(1.08,1.,1.08)),"spine proportion remains fixed after repeated transitions")
	check(updated.rig.get_bone_pose_scale(updated.rig.find_bone("RightHand")).is_equal_approx(Vector3.ONE*1.07),"hand proportion remains fixed after repeated transitions")
	check(updated.v14_pivot.scale.is_equal_approx(Vector3(1.232,1.,1.232)),"actor proportion does not multiply per frame")
	var pivot:Node3D=updated.v14_pivot
	updated.restore_duel_donor()
	check(pivot.scale.is_equal_approx(Vector3.ONE) and updated.v14_pose.arm_states.is_empty(),"restore clears correction state and original pivot scale")
	await process_frame
	var replacement:=Viewer.new();replacement.duel_binding=true;replacement.tune_duel_attacks=true;root.add_child(replacement)
	check(replacement.bind_duel(pivot,null,camera) and pivot.scale.is_equal_approx(Vector3(1.232,1.,1.232)),"reentry binds once without scale accumulation")
	print("HAN448 metrics ",JSON.stringify(metrics))
	print("HAN448 checks ",checks," failures ",failures)
	original.restore_duel_donor();replacement.restore_duel_donor();original.queue_free();updated.queue_free();replacement.queue_free();world.queue_free()
	await process_frame;await process_frame;quit(int(failures>0))
