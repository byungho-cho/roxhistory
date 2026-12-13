extends SceneTree

const Hud = preload("res://scripts/duel_skill_hud.gd")
var taps: Array[String] = []
var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("run")


func ck(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)


func click(screen_point: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = screen_point
		event.global_position = screen_point
		event.pressed = down
		root.push_input(event, true)
		await process_frame

func run() -> void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	for hero in ["hangyeol","uram","saebom","gahui","bau"]:
		var h := Hud.new()
		root.add_child(h)
		h.position=Vector2(160,140)
		h.reset(hero)
		h.requested.connect(func(action:String): taps.append(action))
		await process_frame
		for state in [[3,true,true,true], [2,true,true,true], [3,false,true,true], [3,true,false,true], [3,true,true,false]]:
			h.sync(state[0],100 if state[3] else 0,100,state[3],state[1],.01,state[2])
			await process_frame
			ck(not h.chain_button.visible,hero+" falling badge is visual only")
			taps.clear()
			for button in [h.badge_button,h.chain_button,h.portrait_button]:
				await click(button.get_global_rect().get_center())
			var expected:Array[String]=[]
			if state[1] and state[3]: expected.append("skill")
			if state[0]==3 and state[2] and state[3]: expected.append("chain")
			ck(taps==expected,hero+" "+str(state)+" taps "+str(taps))
		h.queue_free()
		await process_frame
	print("HUD ",checks," failures ",failures)
	quit(int(failures>0))
