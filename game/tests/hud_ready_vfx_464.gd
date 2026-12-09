extends SceneTree
const HUD=preload("res://scripts/duel_skill_hud.gd")
const Charge=preload("res://scripts/hunt_skill_charge.gd")
var checks:=0
var failures:=0
var actions:Array[String]=[]
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	print("HUD464 ","PASS " if ok else "FAIL ",label)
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
	var expected=[["ffbe4e","54d0ff"],["e18743","ff9a37"],["4ae5db","94d3ff"],["63ddff","46e8e0"],["ffa937","ffb63b"]]
	var huds:Array=[]
	for i in ids.size():
		var h=HUD.new();root.add_child(h);h.reset(ids[i]);h.position=Vector2(110+i*240,110);huds.append(h)
		h.requested.connect(func(action):actions.append(action))
		check(h.normal_border_arc.tint==Color(expected[i][0]) and h.linked_outer_glow.tint==Color(expected[i][1]),ids[i]+" exact approved colours")
		h.sync(1.,100,100,true,true,0.)
		check(not h.normal_countdown.visible and not h.ultimate_countdown.visible,ids[i]+" no extra timer numbers")
		check(h.badge_art.material.get_shader_parameter("reveal")==.5 and is_equal_approx(h.chain_art.material.get_shader_parameter("reveal"),1./3.),ids[i]+" aperture uses real fractional SP")
		var before=actions.size();tap(h.portrait_button);tap(h.badge_button);tap(h.chain_button)
		check(actions.size()==before,ids[i]+" charging taps cannot emit a skill")
		h.sync(2.,100,100,true,true,0.)
		check(h.normal_entries==1 and h.normal_pulse.visible and h.badge.scale==Vector2.ONE,ids[i]+" one interior burst without icon resizing")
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
		for pair in [[h.portrait_button,h.badge_button],[h.portrait_button,h.chain_button],[h.badge_button,h.chain_button]]:
			var between=(pair[0].position+pair[0].circle_center+pair[1].position+pair[1].circle_center)*.5
			# Test the closest actual gap, independently of unequal radii.
			var a=pair[0].position+pair[0].circle_center;var b=pair[1].position+pair[1].circle_center
			between=a+(b-a).normalized()*(pair[0].circle_radius+2.)
			check(not pair[0]._has_point(between-pair[0].position) and not pair[1]._has_point(between-pair[1].position),ids[i]+" gap remains untappable")
	check(is_equal_approx(Charge.advance(0.,8.),2.) and is_equal_approx(Charge.advance(0.,11.),3.),"unchanged 4/4/3 charge rules")
	check(is_equal_approx(huds[0].normal_border_arc.ROTATION_SPEED,4.6),"approved 4.6 rad/s rotation")
	for h in huds:h.sync(3.,100,100,true,true,.7)
	await frame();await frame()
	root.get_texture().get_image().save_png("E:/RoxHistory/Scratch/Hud-Vfx-464/five-ready.png")
	# Record actual shared HUD state signals, with unchanged hit areas at two sizes.
	for f in 330:
		var t:=float(f)/30.
		var sp:=Charge.advance(1.,t) if t<8.5 else 0.
		for h in huds:h.sync(sp,100,100,true,true,1./30.)
		await frame()
		if f==45:root.get_texture().get_image().save_png("E:/RoxHistory/Scratch/Hud-Vfx-464/charging.png")
	root.size=Vector2i(1280,720) if "--movie-preview" in OS.get_cmdline_user_args() else Vector2i(1280,966)
	for h in huds:h.sync(3.,100,100,true,true,.7)
	await frame();await frame()
	root.get_texture().get_image().save_png("E:/RoxHistory/Scratch/Hud-Vfx-464/unfolded.png")
	for h in huds:h.queue_free()
	bg.queue_free();await process_frame;await process_frame
	print("HUD464 RESULT ",checks," checks ",failures," failures")
	quit(int(failures>0))
