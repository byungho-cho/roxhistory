extends SceneTree
const Charge=preload("res://scripts/hunt_skill_charge.gd")

const Hud=preload("res://scripts/duel_skill_hud.gd")
var checks:=0
var failures:=0
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func run():
	for hero in ["hangyeol","uram","saebom","gahui","bau"]:
		var sp:=1.0
		var hud=Hud.new();root.add_child(hud);hud.reset(hero)
		check(is_equal_approx(Charge.advance(0,4),1.0),hero+" first orb 4 seconds")
		check(Charge.advance(0,7.99)<2.0 and is_equal_approx(Charge.advance(0,8),2.0),hero+" ordinary skill at 8 not 7.99")
		check(Charge.advance(0,10.99)<3.0 and is_equal_approx(Charge.advance(0,11),3.0),hero+" ultimate at 11 not 10.99")
		for fps in [30,60,120]:
			hud.reset(hero)
			sp=1.0
			for frame in 7*fps:
				sp=Charge.advance(sp,1.0/fps)
				if frame in [4*fps-2,4*fps-1,7*fps-2,7*fps-1]:
					hud.sync(sp,100,100,true,true,0)
					check(hud.normal_ready==(frame+1>=4*fps) and hud.chain_ready==(frame+1>=7*fps),hero+" HUD and skill afford match "+str(frame))
			check(is_equal_approx(sp,3.) and hud.normal_entries==1,hero+" full after seven seconds, one ready event")
		hud.queue_free();await process_frame
	print("SP443 checks ",checks," failures ",failures)
	quit(0 if failures==0 else 1)
