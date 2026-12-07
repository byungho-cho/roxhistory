extends SceneTree
const Tempo=preload("res://scripts/combat_action_tempo.gd")
const Lab=preload("res://scripts/campaign_motion_lab.gd")
class Quiet extends RefCounted:
	func enabled(_settings):return false
class AppStub extends Node:
	var application_active:=true
	var settings:=ConfigFile.new()
	var performance_diagnostics:=Quiet.new()
	func select_motion_lab(_hero):pass
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1;push_error(label)
	print("TEMPO445 ","PASS " if ok else "FAIL ",label)
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	var app=AppStub.new();root.add_child(app)
	for hero in ["hangyeol","uram","saebom"]:
		var lab=Lab.new();lab.hero=hero;lab.app=app;root.add_child(lab);lab.set_process(false)
		await process_frame
		for speed in [1.0,2.0]:
			for action in ["attack","skill","chain"]:
				lab.view.speed=speed;lab._play(action)
				var b=lab.battle;var u:Dictionary=b.units[lab.slot]
				if action=="attack":b._begin(lab.slot,action,3)
				var before:int=b.units[3].hp
				var started:float=b.elapsed
				var rate:float=Tempo.rate(hero,action)
				check(is_equal_approx(b._action_rate(u),rate),"%s %s %.0fX action rate"%[hero,action,speed])
				var duration:float=u.actor.duration
				var authored_contact:float=u.contact
				if hero=="uram" and action=="chain":authored_contact=1.62
				if hero=="saebom" and action=="skill":authored_contact=64./48.
				var rest:float=.4 if hero in ["uram","saebom"] and action=="attack" else 0.
				if action=="attack":check(absf(float(u.next)-started-duration/rate-rest)<.001,"%s %.0fX retains basic rest"%[hero,speed])
				if action!="attack":check(is_equal_approx(u.sp,1.0 if action=="skill" else 0.0),"%s %s SP cost unchanged"%[hero,action])
				u.next=INF # Lab intentionally suppresses repeats; recurrence asserted above.
				var contacts:Array=[];var last_hp:=before
				var seconds:=0.0
				while seconds<(duration/rate+.5)/speed:
					lab._process(1./60.);seconds+=1./60.
					var hp:int=b.units[3].hp
					if hp!=last_hp:contacts.append({"wall":seconds,"game":b.elapsed-started,"damage":last_hp-hp});last_hp=hp
				print("TEMPO445_TRACE ",hero," ",action," speed=",speed," ",contacts)
				if hero=="saebom" and action=="chain":
					var start:float=b.rally_silver_cast_at+preload("res://scripts/saebom_approved/res071_fx.gd").RALLY_CONTACT/rate
					check(absf(float(u.rally)-start-5.)<.001,"support duration remains five game seconds")
				elif hero=="uram" and action=="skill":
					var enemy:Dictionary=b.units[3]
					check(absf(float(enemy.get("uram_taunted_until",0.))-float(enemy.get("uram_spirit_taunt_start",0.))-20.)<.001,"taunt remains twenty game seconds")
				else:
					check(not contacts.is_empty(),"%s %s %.0fX still commits damage"%[hero,action,speed])
					var flight:=.1 if hero=="saebom" and action=="attack" else 0.
					if not contacts.is_empty():check(absf(float(contacts[0].game)-(authored_contact+flight)/rate)<.035,"%s %s %.0fX contact moved with pose"%[hero,action,speed])
					var expected_count:=4 if hero=="hangyeol" and action=="skill" else 3 if hero=="hangyeol" and action=="chain" else 2 if hero=="uram" and action=="attack" else 1
					check(contacts.size()==expected_count,"%s %s %.0fX no extra or lost hits"%[hero,action,speed])
				check(u.move=="idle","%s %s %.0fX returns to idle"%[hero,action,speed])
		lab.queue_free();await process_frame;await process_frame
	check(Tempo.rate("uram","chain",true)==1.0,"parry exempt from action acceleration")
	check(preload("res://scripts/hunt_skill_charge.gd").advance(0.0,8.0)==2.0,"SP 2 unchanged at eight seconds")
	print("TEMPO445 checks ",checks," failures ",failures)
	quit(int(failures>0))


