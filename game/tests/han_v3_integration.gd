extends SceneTree
const Selection=preload("res://scripts/hunt_model_selection.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const Picker=preload("res://scripts/hunt_party_picker.gd")
const Quickdraw=preload("res://scripts/han_hunt_motion/quickdraw.gd")
var app
var checks:=0
var failures:=0
var results:Array=[]
const OUT="E:/RoxHistory/Renders/HanV3"
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1
	print("HANV3 ","PASS " if ok else "FAIL ",label)
func shot(name:String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+"/"+name+".png")
func settle():
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
func coat(view):
	for mesh in view.pivot.find_children("*","MeshInstance3D",true,false):
		if String(mesh.name)=="forest-deer coat":return mesh.get_active_material(0)
	return null
func screen_height(view, rig:Skeleton3D=null)->float:
	var result:float=preload("res://scripts/deer_hunt_screen.gd").projected_body_height(view,rig)
	result*=view.get_parent().get_global_transform().get_scale().y
	for parameter in ["visual_scale","ally_presentation_scale","focus_scale"]:
		var factor=view.display.material.get_shader_parameter(parameter)
		if factor!=null:result*=float(factor)
	return result
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	DirAccess.make_dir_recursive_absolute(OUT)
	check(FileAccess.get_sha256("res://design_han_v3/Han-V3-LOD-10000.glb").to_upper()=="FB44FAEBB4B2CCBFBEC68A38D4F7D44F6F3610A5D84BA06C6A1BD1B202FE0032","approved GLB exact SHA256")
	var packed=load(Selection.NEW_MODELS.han).instantiate()
	var triangles:=0
	for mesh in packed.find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var arrays=mesh.mesh.surface_get_arrays(surface)
			triangles+=arrays[Mesh.ARRAY_INDEX].size()/3
	check(triangles==10000,"exactly 10000 triangles")
	var rig=packed.find_children("*","Skeleton3D",true,false)[0]
	check(rig.get_bone_count()==24,"24 approved bones")
	packed.free()
	check(is_equal_approx(Quickdraw.CUTS[3]/30.,1.7+.3/.7),"fourth cut matches approved delayed contact")
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app)
	await settle()
	app.application_active=true
	app.model.start_new({},true)
	app.model.state[Catalog.INTRO_SEEN_KEY]=true
	await app.enter_game()
	await settle()
	Selection.set_legacy(app,false)
	app.show_screen("hunt_select");await settle()
	var selection=app.stage.get_node("HuntStageSelection")
	selection.finish_entry(true)
	check(selection.legacy_model_label.text=="구모델 OFF","selection defaults to new model")
	selection.legacy_model_button.pressed.emit()
	check(Selection.legacy and selection.legacy_model_label.text=="구모델 ON","legacy button enables old set")
	selection.legacy_model_button.pressed.emit()
	check(not Selection.legacy,"legacy button restores new set")
	await shot("model-toggle")
	for legacy in [false,true]:
		check(Selection.set_legacy(app,legacy),"persist local model set "+str(legacy))
		for stage in [1,2,5]:
			app.model.state[Catalog.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true}
			app.model.state[Picker.SAVE_KEY]=["han"]
			app.hunt_stage=Catalog.route_id(stage)
			app.show_screen("hunt")
			await settle()
			var h=app.hunt
			h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
			h.set_prep_center_orbit(35.,25.);h.update_actors(0.)
			await settle()
			check((h.prep_han_view.v3_adapter!=null)==not legacy,"stage %d preparation selects model set %s"%[stage,legacy])
			var before=h.projected_body_height(h.hunters[0])
			var rendered_before=screen_height(h.hunters[0])
			var deer_before=screen_height(h.deer)
			print("HANV3 prep density ",h.battlefield.scale," neutral ",h._resting_battlefield_zoom()," actor ",h.hunters[0].scale," sprite ",h.hunters[0].display.scale," correction ",h.hunters[0].display.material.get_shader_parameter("ally_presentation_scale")," visual ",h.hunters[0].display.material.get_shader_parameter("visual_scale"))
			var header=h.power_header.get_global_transform()
			var ground=h.battlefield.get_global_transform()
			if stage==1:await shot("legacy" if legacy else "new-preparation")
			h.start_combat()
			await settle()
			check(h.running and not h.formation_vs.visible,"stage %d enters directly without central VS"%stage)
			check(h.power_header.get_global_transform().is_equal_approx(header),"stage %d header transform continuous"%stage)
			check(h.battlefield.get_global_transform().is_equal_approx(ground),"stage %d ground transform continuous"%stage)
			var b=h.chapter_story_battle
			check(is_instance_valid(b),"stage %d actual campaign backend"%stage)
			if is_instance_valid(b):
				b.set_process(false)
				check(b.get_global_transform().is_equal_approx(ground),"stage %d live actors share preparation canvas transform"%stage)
				check((b.story_han_view.v3_adapter!=null)==not legacy,"stage %d combat selects model set %s"%[stage,legacy])
				var after=h.projected_body_height(b.units[0].actor.preview)
				print("HANV3 battle density ",b.scale," neutral ",b.neutral_actor_frame," actor ",b.units[0].actor.preview.scale," sprite ",b.units[0].actor.preview.display.scale," correction ",b.units[0].actor.preview.display.material.get_shader_parameter("ally_presentation_scale")," visual ",b.units[0].actor.preview.display.material.get_shader_parameter("visual_scale"))
				check(absf(after-before)<.02,"stage %d neutral height continuous %.3f -> %.3f"%[stage,before,after])
				check(absf(screen_height(b.units[0].actor.preview)-rendered_before)<.02,"stage %d rendered neutral height including shader and canvas is continuous"%stage)
				if stage==1:check(absf(screen_height(b.units[b.ally_slots].actor.preview)-deer_before)<.02,"deer rendered scale remains continuous")
				if not legacy:
					var adapter=b.story_han_view.v3_adapter
					check(adapter.mismatch.is_empty(),"stage %d all donor bones mapped"%stage)
					for frame in 25:
						h._process(1./30.)
						await settle()
					check(adapter.polish_metrics.maximum_wrist_degrees<24.01,"stage %d wrist limit maintained"%stage)
					print("HANV3 adapter ",adapter.polish_metrics)
				if stage==1:
					var material=coat(b.units[b.ally_slots].actor.preview)
					check((material is ShaderMaterial)==not legacy,"deer coat switches without geometry replacement")
					await shot("legacy-battle" if legacy else "new-battle")
			await settle()
	check(Selection.set_legacy(app,false),"restore new default")
	app.model.state[Picker.SAVE_KEY]=["han","uram","saebom"]
	app.hunt_stage=Catalog.route_id(1);app.show_screen("hunt");await settle()
	var party=app.hunt
	party.set_process(false);party.advance_arrival(party.arrival_duration);party.settle_age=.3
	party.set_prep_center_orbit(35.,25.);party.update_actors(0.);await settle()
	var heights:Array=[]
	for i in 3:heights.append(screen_height(party.hunters[i],party.prep_saebom_view.rig if i==2 else null))
	party.start_combat();await settle()
	var squad=party.chapter_story_battle
	squad.set_process(false)
	for i in 3:
		var height=screen_height(squad.units[i].actor.preview,squad.campaign_saebom.rig if i==2 else null)
		check(absf(height-heights[i])<.02,"three-hero rendered height continuous slot %d %.3f -> %.3f"%[i,heights[i],height])
	app.model.state[Catalog.CLEARS_KEY]={}
	app.hunt_stage=Catalog.route_id(1);app.show_screen("hunt");await settle()
	var first=app.hunt
	first.set_process(false);first.advance_arrival(first.arrival_duration);first.settle_age=.3
	check(first.prep_ally_indices==[0] and not first._free_formation(),"first hunt retains Han-only fixed party")
	first.start_combat();await settle()
	check(first.running and is_instance_valid(first.battle_han_view.v3_adapter),"first hunt independent battle also uses new model")
	check(not first._can_submit_manual_chain(0),"first hunt ultimate remains locked")
	for frame in 60:
		first._process(1./30.)
		await process_frame
	app.screen="play";app.start_motion_lab();await settle();app.select_motion_lab("hangyeol");await settle()
	var lab=app.parry_lab
	for frame in 4:await process_frame
	check(is_instance_valid(lab.battle.story_han_view.v3_adapter) if "battle" in lab else false,"existing 1v1 laboratory shares new model")
	print("HANV3 checks ",checks," failures ",failures)
	quit(int(failures>0))
