extends SceneTree
const C=preload("res://scripts/hunt_chapter_one_catalog.gd")
const PICKER=preload("res://scripts/hunt_party_picker.gd")
const OUT="D:/workspace/roxhistory/build/qa-combat-retouch493"
var app
var checks=0
var failures=0
var trace=[]
var movie="--movie" in OS.get_cmdline_user_args()
var step=1./30. if "--movie" in OS.get_cmdline_user_args() else 1./60.
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1;print("RETOUCH493 ","PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func frames(n:=2):
	for i in n:
		if is_instance_valid(app):app.application_active=true
		await process_frame
		if not movie:await physics_frame
		await RenderingServer.frame_post_draw
func shot(id):
	await frames(1);root.get_texture().get_image().save_png(OUT+"/"+id+".png")
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	create_timer(240.).timeout.connect(func():quit(99))
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await frames()
	app.hunt_background_suppressed=true
	app.model=GameState.new(SaveStore.new("user://retouch493_%d"%Time.get_ticks_usec()));app.model.start_new({},true)
	app.model.state[C.INTRO_SEEN_KEY]=true
	app.model.state[C.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true}
	await app.enter_game();await frames()
	for hero in ["han","saebom"]:
		if movie and ("--hero="+hero) not in OS.get_cmdline_user_args():continue
		app.model.state[PICKER.SAVE_KEY]=[hero];app.hunt_stage=C.route_id(1);app.show_screen("hunt");await frames()
		var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3;h._process(0.)
		if movie:
			print("MOVIE493 ",hero," preparation_frame=",Engine.get_process_frames())
			for idle in 45:h._process(step);await frames(1)
		await shot(hero+"-preparation")
		h.start_combat()
		for i in 500:
			h._process(step)
			if is_instance_valid(h.chapter_story_battle) and not h.chapter_story_battle.story_controls_locked():break
			if i%8==0:await frames(1)
		var b=h.chapter_story_battle;var slot=0 if hero=="han" else 2
		h.battle_speed=2. if "--2x" in OS.get_cmdline_user_args() else 1.
		var view=b.units[slot].actor.preview
		ck(view.viewport.size.y>=720 and view.viewport.msaa_3d==Viewport.MSAA_4X,"720/4x internal render "+hero)
		var view_size=Vector2(view.viewport.size)*view.display.scale
		print("QUALITY493 BEFORE ",hero," dims=",view.viewport.size," scale=",view.display.scale," extent=",view.get_meta("render_canvas_extent",null))
		view.set_render_zoom(1.0)
		print("QUALITY493 AFTER ",hero," dims=",view.viewport.size," scale=",view.display.scale)
		ck((Vector2(view.viewport.size)*view.display.scale).distance_to(view_size)<.1,"render density keeps visible size "+hero)
		ck(is_instance_valid(b) and b.units[slot].hp>0,"actual solo "+hero)
		ck(b.units.filter(func(u):return u.hp>0 and u.id=="forest").size()<=1,"one flower deer only")
		if "--quick" in OS.get_cmdline_user_args():
			app.show_screen("play");await frames();continue
		b.auto_skills=false
		# QA-only endurance fixture allows every authored action to finish. No product stat edits.
		for unit in b.units:
			if unit.hp>0:unit.hp=100000;unit.max_hp=100000
		var u=b.units[slot]
		var skill_start=-1.;var chain_start=-1.;var skill_done=false;var shots={};var skill_loss=[];var previous_hp:int=b.units[b.ally_slots].hp
		var last_move="";var age_before=0.
		for frame in 2100:
			var basics=b.hits.filter(func(e):return e.get("from",-1)==slot and e.get("type","")=="attack" and e.get("result","")=="hit").size()
			if skill_start<0. and basics>=3 and u.sp>=2. and b._free_to_cast(slot):
				var charge:float=u.sp
				b.huds[slot].requested.emit("skill");skill_start=b.elapsed;ck(u.move=="skill","manual2SP "+hero)
				ck(is_equal_approx(charge-u.sp,2.),"existing2SP cost "+hero)
			if skill_start>=0. and u.move!="skill" and b.elapsed>skill_start+.1:skill_done=true
			if skill_done and chain_start<0. and u.sp>=3. and b._free_to_cast(slot):
				var charge:float=u.sp
				b.huds[slot].requested.emit("chain");chain_start=b.elapsed;ck(u.move=="chain","manual3SP "+hero)
				ck(is_equal_approx(charge-u.sp,3.),"existing3SP cost "+hero)
			h._process(step)
			var hp:int=b.units[b.ally_slots].hp
			if hp!=previous_hp:
				trace.append({"hero":hero,"t":b.elapsed,"loss":previous_hp-hp,"move":u.move})
				if u.move=="skill":skill_loss.append({"age":u.age,"loss":previous_hp-hp})
			previous_hp=hp
			if hero=="saebom" and u.move=="skill":
				var key=int(float(u.age)*10.)
				if key in [9,12,13,15,16,18,24] and not shots.has(key):
					if not shots.has(999):
						shots[999]=true
						var before=var_to_bytes([b.elapsed,u.hp,u.sp,u.feet,u.rally,b.units[b.ally_slots].hp])
						b._draw_pose(0.)
						ck(before==var_to_bytes([b.elapsed,u.hp,u.sp,u.feet,u.rally,b.units[b.ally_slots].hp]),"presentation never edits combat clock/stats/feet")
						var center:Vector2=u.ring.position
						if u.ring is Line2D:
							for point in u.ring.points:center+=point/u.ring.points.size()
						ck(center.distance_to(b.approved_saebom.general.current_ground)<20.,"projected foot ring follows visual dash without double translation")
					shots[key]=true;await shot("saebom-skill-"+str(key))
			if hero=="saebom" and chain_start>=0. and frame%10==0:
				var shell=b.rally_veil._shells[slot]
				if shell.visible and not shots.has(100):
					shots[100]=true;await shot("saebom-ultimate-spheres")
					ck(shell.scale.x==shell.scale.y,"spherical veil")
					ck(b.elapsed>=b.approved_saebom.landing_clock+.5,"veil starts after actual landing+.5")
					var clock=float(b.elapsed);var shimmer=shell.material.get_shader_parameter("flow_clock")
					h.pause_battle()
					for paused in 12:h._process(1./30.)
					ck(is_equal_approx(clock,b.elapsed) and shimmer==shell.material.get_shader_parameter("flow_clock"),"pause freezes delay and shimmer")
					h.resume_battle()
			if movie or frame%5==0:await frames(1)
			if chain_start>=0. and b.elapsed-chain_start>7.:break
		ck(skill_done and chain_start>=0.,"full sequence finished "+hero)
		if hero=="saebom":
			ck(skill_loss.size()==1,"general commits exactly one HP change")
			if not skill_loss.is_empty():ck(absf(float(skill_loss[0].age)-1.8333333)<.04,"general damage at approved1.8333 contact")
			ck(b.campaign_saebom.v3_adapter.bad_transforms==0,"V3 rig transforms stay finite")
			ck(shots.has(100),"actual landing generated delayed sphere")
			ck(not b.rally_veil._group.visible,"outer PartyRallyWave removed")
			ck(b.rally_veil._shells.all(func(shell):return not shell.visible),"no stale veil after buff expires")
		await shot(hero+"-return")
		app.show_screen("play");await frames(3)
	var log:=FileAccess.open(OUT+"/damage.json",FileAccess.WRITE);log.store_string(JSON.stringify(trace));log.close()
	print("RETOUCH493 RESULT ",checks," checks ",failures," failures")
	app.show_screen("title");await frames();app.queue_free();await frames();quit(int(failures>0))
