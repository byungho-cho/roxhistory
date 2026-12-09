extends SceneTree
const HUD=preload("res://scripts/duel_skill_hud.gd")
const Charge=preload("res://scripts/hunt_skill_charge.gd")
var checks:=0
var failures:=0
var actions:Array[String]=[]
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	print("HUD465 ","PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func frame():
	await process_frame
	await RenderingServer.frame_post_draw
func tap(button):
	var down:=InputEventScreenTouch.new();down.index=0;down.position=button.circle_center;down.pressed=true
	button._gui_input(down)
	var up:=InputEventScreenTouch.new();up.index=0;up.position=button.circle_center
	button._gui_input(up)
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	root.size=Vector2i(1280,720)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var bg:=ColorRect.new();bg.color=Color("0b101c");bg.size=Vector2(1280,966);root.add_child(bg)
	var ids=["hangyeol","uram","saebom","gahui","bau"]
	var expected=[["54d0ff","54d0ff"],["e18743","ff9a37"],["4ae5db","94d3ff"],["63ddff","46e8e0"],["ffa937","ffb63b"]]
	var huds:Array=[]
	for i in ids.size():
		var h=HUD.new();root.add_child(h);h.reset(ids[i]);h.position=Vector2(110+i*240,110);huds.append(h)
		h.requested.connect(func(action):actions.append(action))
		check(h.normal_border_arc.tint==Color(expected[i][0]) and h.linked_outer_glow.tint==Color(expected[i][1]),ids[i]+" exact approved colours")
		h.sync(1.,100,100,true,true,0.)
		check(not h.normal_countdown.visible and not h.ultimate_countdown.visible,ids[i]+" no extra timer numbers")
		check(is_zero_approx(h.badge_art.material.get_shader_parameter("reveal")) and is_zero_approx(h.chain_art.material.get_shader_parameter("reveal")),ids[i]+" initial reserved SP stays internal with fully inactive icons")
		var before=actions.size();tap(h.portrait_button);tap(h.badge_button);tap(h.chain_button)
		check(actions.size()==before,ids[i]+" charging taps cannot emit a skill")
		h.sync(2.,100,100,true,true,0.)
		check(h.normal_entries==1 and h.normal_inner.visible and h.badge.scale==Vector2.ONE,ids[i]+" one interior burst without icon resizing")
		tap(h.portrait_button);tap(h.badge_button);tap(h.chain_button)
		check(actions.size()==before+2 and actions[-1]=="skill",ids[i]+" portrait and small circle only emit normal skill")
		h.sync(2.,100,100,true,true,.55)
		check(not h.normal_pulse.visible and h.normal_border_arc.strength==1.,ids[i]+" burst stops while two rim streams remain")
		h.sync(3.,100,100,true,true,0.)
		check(h.normal_entries==1 and h.chain_entries==1 and not h.normal_pulse.visible,ids[i]+" 3SP never restarts the 2SP burst")
		tap(h.chain_button);check(actions[-1]=="chain" and actions.size()==before+3,ids[i]+" ultimate emits once through its own circle")
		h.sync(3.,100,100,true,true,.3)
		var age=h.chain_age;var pop=h.ultimate_pop_age
		h.sync(3.,100,100,true,false,1.,false,{"paused":true})
		check(h.chain_age==age and h.ultimate_pop_age==pop and h.linked_outer_glow.visible,ids[i]+" pause freezes readiness clock")
		tap(h.chain_button);check(actions.size()==before+3,ids[i]+" pause blocks skill input")
		h.sync(1.,100,100,true,true,0.)
		check(not h.normal_border_arc.visible and not h.linked_outer_glow.visible and not h.normal_pulse.visible,ids[i]+" spending removes all ready light immediately")
		h.sync(1.,100,100,true,false,0.,false,{"paused":true})
		check(not h.normal_border_arc.visible and not h.linked_outer_glow.visible,ids[i]+" pause below readiness cannot invent light")
		for state in [{"ended":true},{"incapacitated":true}]:
			h.sync(3.,100,100,true,false,0.,false,state)
			check(not h.normal_border_arc.visible and not h.linked_outer_glow.visible and not h.normal_pulse.visible,ids[i]+" no stale glow "+str(state))
		h.sync(3.,0,100,false,false,0.)
		check(not h.badge_border_arc.visible and not h.linked_outer_glow.visible,ids[i]+" KO clears light")
		h.reset(ids[i]);h.sync(3.,100,100,true,true,0.)
		check(h.normal_entries==0 and h.chain_entries==0 and not h.normal_pulse.visible,ids[i]+" reopening ready HUD does not replay burst")
		check(h.normal_border_arc.mouse_filter==Control.MOUSE_FILTER_IGNORE and h.normal_pulse.mouse_filter==Control.MOUSE_FILTER_IGNORE,ids[i]+" VFX never intercept input")
		check(h.orbs.all(func(orb):return not orb.visible),ids[i]+" no visible 1SP or previous three-orb decoration")
		check(h.badge.size==Vector2(58,58) and h.chain_frame.size==Vector2(86,86),ids[i]+" exact Figma 58/86 artwork circles")
		check(h.badge_button.size==Vector2(70.5,70.5) and h.chain_button.size==Vector2(106.05,106.05),ids[i]+" enlarged touch targets were not globally shrunk")
		check(h.ultimate_inner.material.get_shader_parameter("shield_wave")==bool(ids[i]=="uram") and not h.normal_inner.material.get_shader_parameter("shield_wave"),ids[i]+" only Uram ultimate uses the shield wave")
		check(is_equal_approx(h.chain_art.size.x,67.147 if ids[i]=="uram" else 81.),ids[i]+" shield artwork uses reference 83 percent scale without changing button")
		check(h.ultimate_off.size==h.chain_art.size and h.ultimate_off.position==h.chain_foreground.position+h.chain_art.position,ids[i]+" inactive silhouette and active artwork retain exactly the same rectangle")
		var overlaps:=0
		for y in range(-30,145,2):
			for x in range(-85,145,2):
				var point:=Vector2(x,y)
				var n:=0
				for button in [h.portrait_button,h.badge_button,h.chain_button]:
					if button._has_point(point-button.position):n+=1
				if n>1:overlaps+=1
		check(overlaps==0,ids[i]+" complete enlarged-hit-area sweep has no shared normal/ultimate point")
		h.sync(1.,100,100,true,true,0.);h.sync(1.5,100,100,true,true,.1)
		check(is_equal_approx(h.badge_art.material.get_shader_parameter("reveal"),.5) and is_equal_approx(h.chain_art.material.get_shader_parameter("reveal"),.25),ids[i]+" remaining real SP opens the radial aperture")
		check(h.normal_aperture.visible and h.ultimate_aperture.visible and h.normal_aperture.mouse_filter==Control.MOUSE_FILTER_IGNORE,ids[i]+" charge aperture outline is visual only")
		if ids[i]=="saebom":
			var near=preload("res://assets/ui/saebom-melee/stone-knife-2sp.png")
			h.set_saebom_distance_icon(true,near)
			check(h.badge_art.texture==near and h.normal_off.texture==near,"Saebom close-range state keeps its own active and inactive artwork")
		if ids[i]=="hangyeol":
			h.hunt_han_portraits=true;h.enable_portrait_damage_feedback();h.reset(ids[i])
			h.sync(1.,100,100,true,true,0.);h.sync(1.,80,100,true,true,0.)
			check(h.portrait_feedback_material.get_shader_parameter("has_hurt_art") and h.portrait_feedback_material.get_shader_parameter("hurt_art")==HUD.HUNT_HAN_HIT,"Han authored hit portrait retained")
			h.sync(1.,0,100,false,false,0.)
			check(h.portrait_feedback_material.get_shader_parameter("defeated_art")==HUD.HUNT_HAN_DEFEATED,"Han authored defeat portrait retained")

	check(is_equal_approx(Charge.advance(0.,8.),2.) and is_equal_approx(Charge.advance(0.,11.),3.),"unchanged 4/4/3 charge rules")
	check(is_equal_approx(huds[0].normal_border_arc.ROTATION_SPEED,4.19),"approved 4.19 rad/s rotation")
	for h in huds:
		h.sync(3.,100,100,true,true,0.)
		h.sync(3.,100,100,true,true,.7)
	await frame();await frame()
	root.get_texture().get_image().save_png("E:/RoxHistory/Scratch/Hud-Final-465/five-ready.png")
	# Record actual shared HUD state signals, with unchanged hit areas at two sizes.
	for f in 330:
		var t:=float(f)/30.
		var sp:=Charge.advance(1.,t) if t<8.5 else 0.
		for h in huds:h.sync(sp,100,100,true,true,1./30.)
		await frame()
		if f==45:root.get_texture().get_image().save_png("E:/RoxHistory/Scratch/Hud-Final-465/charging.png")
	root.size=Vector2i(1280,720) if "--movie-preview" in OS.get_cmdline_user_args() else Vector2i(1280,966)
	for h in huds:
		h.sync(3.,100,100,true,true,0.)
		h.sync(3.,100,100,true,true,.7)
	await frame();await frame()
	root.get_texture().get_image().save_png("E:/RoxHistory/Scratch/Hud-Final-465/unfolded.png")
	for h in huds:h.queue_free()
	bg.queue_free();await process_frame;await process_frame
	print("HUD465 RESULT ",checks," checks ",failures," failures")
	quit(int(failures>0))
