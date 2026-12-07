extends SceneTree
const Bau=preload("res://scripts/bau_motion_lab.gd")
const Gahui=preload("res://gahui_trial/combat_retouch/combat_lab.gd")
const Tempo=preload("res://scripts/combat_action_tempo.gd")
class Quiet extends RefCounted:
	func enabled(_settings):return false
class AppStub extends Node:
	var application_active:=true
	var settings:=ConfigFile.new()
	var performance_diagnostics:=Quiet.new()
	func select_motion_lab(_hero):pass
var checks:=0
var failures:=0
var contacts:Array=[]
var wall:=0.0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1;push_error(label)
	print("TEMPO_LABS445 ","PASS " if ok else "FAIL ",label)
func advance(lab,seconds:float):
	for i in ceili(seconds*120.):wall+=1./120.;lab._process(1./120.)
func run():
	if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
	var app=AppStub.new();root.add_child(app)
	var b=Bau.new();b.app=app;b.one_on_one=true;root.add_child(b);b.set_process(false)
	await process_frame
	b.approved.visual_contact.connect(func(action,index,point):contacts.append({"action":action,"index":index,"point":point,"at":wall}))
	for speed in [1.0,2.0]:
		b.view.speed=speed
		for spec in [[b.approved.BASIC,"attack",1.8,[.555,1.095]],[b.approved.SKILL,"skill",3.,[.62,.90,1.18,1.86]],[b.approved.ULTIMATE,"chain",3.,[2.30]]]:
			for attempt in 3:
				contacts.clear();wall=0.;b._play(spec[0])
				advance(b,float(spec[2])/Tempo.rate("bau",spec[1])/speed+.03)
				check(contacts.size()==spec[3].size(),"Bau %s %.0fX repetition %d contact count"%[spec[1],speed,attempt])
				for i in mini(contacts.size(),spec[3].size()):
					check(absf(float(contacts[i].at)-float(spec[3][i])/Tempo.rate("bau",spec[1])/speed)<.02,"Bau %s contact %d follows accelerated pose"%[spec[1],i])
				check(b.motion==Bau.COMBAT_IDLE,"Bau returns to back-carry idle")
	check(b.approved.ultimate_fx.mode==1 and b.effects.quake==null,"only approved ultimate one is connected; legacy quake path suppressed")
	check(b.approved.ultimate_sound.players.all(func(p):return p.pitch_scale==1.),"ultimate sound sections preserve original pitch")
	check(absf(b.approved.ultimate_sound.players.reduce(func(total,p):return total+p.stream.get_length(),0.)-3.)<.001,"ultimate sound sections preserve source length")
	b._play(b.approved.ULTIMATE);advance(b,.8);b._play("Bau_17_Death")
	check(b.approved.ultimate_fx.props.all(func(p):return not p.visible) and not b.approved.ultimate_fx.quake.visible,"death clears summoned ultimate and field")
	check(b.approved.ultimate_sound.players.all(func(p):return not p.playing),"death stops ultimate sound")
	b.queue_free();await process_frame;await process_frame
	var g=Gahui.new();g.app=app;g.one_on_one=true;root.add_child(g);g.set_process(false)
	await process_frame
	check(absf(g.HEAL_SOUND.get_length()-6.)<.001,"approved healing source is exactly six seconds")
	for speed in [1.,2.]:
		g.view.speed=speed
		g._start("basic");advance(g,.59/1.7/speed)
		check(g.cast_hits==0,"Gahui basic has no premature hit")
		advance(g,.04/1.7/speed)
		check(g.cast_hits==1,"Gahui basic commits once at new contact")
		advance(g,1.3/1.7/speed)
		check(g.rig.clip=="09_CombatReady","Gahui basic returns to ready")
		g._start("barrage");advance(g,3.05/1.3/speed)
		check(g.water_hits.size()==4 and g.cast_hits==3 and g.hp[1]==73,"Gahui keeps four visual contacts and three damage events")
		check(g.cast_audio.all(func(p):return p.pitch_scale==1.),"Gahui shot sounds retain source pitch")
		g._start("heal");check(g.heal_audio.stream==g.HEAL_SOUND,"healing sound starts at cast start")
		advance(g,1.70/1.5/speed);check(not g.landed,"heal waits for accelerated contact")
		advance(g,.05/1.5/speed);check(g.landed and g.hp[0]==93,"heal amount unchanged at accelerated contact")
		g._start("idle");check(g.heal_audio.playing,"idle does not cut six-second healing tail")
		g._start("basic");check(g.heal_audio.playing,"next attack does not cut healing tail")
		g._start("death");check(not g.heal_audio.playing,"death still cancels healing audio")
	g.queue_free();await process_frame;await process_frame
	print("TEMPO_LABS445 checks ",checks," failures ",failures)
	quit(int(failures>0))
