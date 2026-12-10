extends SceneTree
const HUD=preload("res://scripts/duel_skill_hud.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	print('HIT121 ', 'PASS ' if ok else 'FAIL ',label)
	if not ok:failures+=1
func run():
	for id in ['hangyeol','uram','saebom','gahui','bau']:
		var hud=HUD.new();root.add_child(hud);hud.reset(id);hud.enable_portrait_damage_feedback()
		hud.sync(3.,100,100,true,true,0.,true)
		hud.sync(3.,100,100,true,true,.7,true)
		var original=hud.portrait.texture
		hud.sync(3.,90,100,true,true,.01,true)
		check(hud.hit_overlay.visible and hud.portrait.texture==original,id+' normal face remains under shared hit overlay')
		check(hud.ultimate_badge.visible and not hud.portrait_button.disabled and hud.hit_overlay.get_index()>hud.ultimate_badge.get_index(),id+' hit visible above full ultimate without blocking input')
		for i in 6:hud.sync(3.,89-i,100,true,true,.05,true)
		check(not hud.hit_overlay.visible,id+' repeated damage does not latch hit overlay on')
		hud.sync(3.,0,100,false,false,.01,false)
		check(not hud.hit_overlay.visible and not hud.ultimate_badge.visible and hud.portrait_feedback_dead,id+' KO overrides charge and hit')
		hud.queue_free();await process_frame
	print('HIT121 RESULT ',checks,' checks ',failures,' failures')
	quit(int(failures>0))
