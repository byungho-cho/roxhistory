extends SceneTree
const HUD=preload("res://scripts/duel_skill_hud.gd")
var checks:=0
var failures:=0
var calls:Array=[]
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1;print("HUD_TOUCH465 FAIL ",label," actual=",calls)
func tap(at:Vector2,mouse:=false):
	for pressed in [true,false]:
		if mouse:
			var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=at;e.global_position=at;e.pressed=pressed;root.push_input(e,true)
		else:
			var e:=InputEventScreenTouch.new();e.index=0;e.position=at;e.pressed=pressed;root.push_input(e,true)
		await process_frame
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.content_scale_size=Vector2i.ZERO
	for viewport in [Vector2i(1280,720),Vector2i(1280,966)]:
		root.size=viewport
		for id in ["hangyeol","uram","saebom","gahui","bau"]:
			var cards:Array=[]
			for i in 3:
				var h=HUD.new();root.add_child(h);h.position=Vector2(1100,100+i*HUD.RIGHT_ROW_PITCH);h.scale=Vector2.ONE*HUD.RIGHT_HUD_SCALE
				h.reset(id);h.sync(3.,100,100,true,true,0.);h.sync(3.,100,100,true,true,.4)
				h.requested.connect(func(action):calls.append([i,action]));cards.append(h)
			await process_frame
			var h=cards[1]
			for key in ["portrait_button","badge_button","chain_button"]:
				var button=h.get(key)
				var points=[button.circle_center]
				for angle in 12:points.append(button.circle_center+Vector2.from_angle(angle*TAU/12.)*(button.circle_radius-.35))
				for point in points:
					var in_hud=button.position+point
					var expected:Array=[]
					for pair in [[h.portrait_button,"skill"],[h.badge_button,"skill"],[h.chain_button,"chain"]]:
						if pair[0]._has_point(in_hud-pair[0].position):expected.append([1,pair[1]])
					check(expected.size()<=1,id+" disjoint touch ownership")
					calls.clear();await tap(button.get_global_transform_with_canvas()*point)
					check(calls==expected,str(viewport.y)+" "+id+" "+key+" centre/edge/expanded halo")
				calls.clear();await tap(button.get_global_transform_with_canvas()*button.circle_center,true)
				check(calls==[[1,"chain" if key=="chain_button" else "skill"]],id+" mouse routes once")
			# Between adjacent rows there must be no accidental cast of either row.
			calls.clear();await tap(Vector2(1140,100+HUD.RIGHT_ROW_PITCH-10.))
			check(calls.is_empty(),id+" row separator does not cast")
			h.sync(1.,100,100,true,true,0.);calls.clear();await tap(h.badge_button.get_global_transform_with_canvas()*h.badge_button.circle_center)
			check(calls.is_empty(),id+" premature normal input is gated")
			h.sync(3.,100,100,true,false,0.,false,{"paused":true});calls.clear();await tap(h.chain_button.get_global_transform_with_canvas()*h.chain_button.circle_center)
			check(calls.is_empty(),id+" pause blocks enlarged ultimate target")
			for card in cards:card.queue_free()
			await process_frame
	print("HUD_TOUCH465 RESULT ",checks," checks ",failures," failures")
	quit(int(failures>0))
