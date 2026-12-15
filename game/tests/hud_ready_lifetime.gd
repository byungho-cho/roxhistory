extends SceneTree
# Ready cues must coalesce across siblings, never across battles.
const Hud = preload("res://scripts/duel_skill_hud.gd")
var failures := 0

func _initialize():
	run.call_deferred()

func check(ok:bool, message:String):
	if not ok:
		failures+=1
		push_error(message)

func update(hud, sp:float):
	hud.sync(sp,100,100,true,true,.016,true,{"sound_enabled":true})

func run():
	for pass_index in 2:
		var panel:=Control.new()
		root.add_child(panel)
		var first=Hud.new()
		var second=Hud.new()
		panel.add_child(first)
		panel.add_child(second)
		first.reset("hangyeol")
		second.reset("uram")
		update(first,1.)
		update(second,1.)
		check(not panel.has_node("HUDReadyAudio"),"entry should be silent")
		update(first,2.)
		update(second,3.)
		await process_frame
		var cue=panel.get_node_or_null("HUDReadyAudio")
		check(cue!=null and cue.played==[3],"one 3SP cue must win")
		check(not root.has_node("HUDReadyAudio"),"cue escaped battle")
		if cue!=null:
			var player=weakref(cue.player)
			update(second,1.)
			update(second,2.)
			if pass_index==0:
				await process_frame
				check(cue.played==[3,2],"next frame 2SP cue missing")
			panel.free()
			await process_frame
			check(player.get_ref()==null,"audio player survived battle")
		else:
			panel.free()
	for i in 6:await process_frame
	print("HUD_READY_LIFETIME failures ",failures)
	quit(int(failures>0))
