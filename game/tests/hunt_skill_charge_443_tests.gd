extends SceneTree
const Charge=preload("res://scripts/hunt_skill_charge.gd")
const Rules=preload("res://scripts/hunt_duel_rules.gd")
const Hud=preload("res://scripts/duel_skill_hud.gd")
var checks:=0
var failures:=0
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func run():
	for hero in ["hangyeol","uram","saebom","gahui","bau"]:
		var rules=Rules.new();rules.reset(hero,"forest");rules.sp=0.0
		var hud=Hud.new();root.add_child(hud);hud.reset(hero)
		check(is_equal_approx(Charge.advance(0,4),1.0),hero+" first orb 4 seconds")
		check(Charge.advance(0,7.99)<2.0 and is_equal_approx(Charge.advance(0,8),2.0),hero+" ordinary skill at 8 not 7.99")
		check(Charge.advance(0,10.99)<3.0 and is_equal_approx(Charge.advance(0,11),3.0),hero+" ultimate at 11 not 10.99")
		for fps in [30,60,120]:
			rules.sp=0.0
			for frame in 11*fps:
				rules.advance(1.0/fps)
				if frame in [4*fps-2,4*fps-1,8*fps-2,8*fps-1,11*fps-2,11*fps-1]:
					hud.sync(rules.sp,100,100,true,true,0)
					check(hud.normal_ready==rules.afford(2) and hud.chain_ready==rules.afford(3),hero+" HUD and skill afford match "+str(frame))
			check(rules.afford(3),hero+" 11 seconds across frame rates")
		check(rules.spend(2) and is_equal_approx(rules.sp,1.0),hero+" 3SP minus 2SP keeps remaining orb")
		rules.advance(3.99);check(not rules.afford(2),hero+" remaining orb waits full 4 seconds")
		rules.advance(.01);check(rules.afford(2),hero+" remaining orb ready after 4 seconds")
		rules.sp=2.5;check(rules.spend(2) and is_equal_approx(rules.sp,.5),hero+" fractional remainder retained")
		check(is_equal_approx(Charge.advance(0,4*2),2.0) and is_equal_approx(Charge.advance(0,5.5*2),3.0),hero+" existing 2x clock gives 4/5.5 wall seconds")
		check(rules.hp==[100,100],hero+" charge does not alter enemy health")
		hud.queue_free();await process_frame
	print("SP443 checks ",checks," failures ",failures)
	quit(0 if failures==0 else 1)
