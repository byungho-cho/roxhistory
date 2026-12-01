extends SceneTree
const Squad=preload("res://scripts/hunt_duel_local_squad.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const Audio=preload("res://scripts/hunt_audio.gd")
var failures:=0
var cues:Array[String]=[]
func _initialize()->void: call_deferred("run")
func check(ok:bool, label:String)->void:
	print("BUNDLE_AUDIO ", "PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func make(stage:int):
	var b=Squad.new()
	root.add_child(b)
	check(b.configure_story_encounter(Catalog.encounter(stage)),"valid campaign squad stage "+str(stage))
	b.setup(Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),1.15,Callable(),Callable(),Callable(),Callable(),Callable(),true)
	b.story_contact_audio.connect(func(c:String,_priority:int):cues.append(c))
	return b
func run()->void:
	var sound=Audio.new()
	root.add_child(sound)
	for id in Audio.CAMPAIGN_CUES:
		if id=="bom_chain" and "--await-rally-asset" in OS.get_cmdline_user_args():continue
		check(sound.streams.has("campaign_"+id),"runtime stream loads: "+id)
	var h=make(2)
	for spec in [["attack","campaign_han_basic"],["skill","campaign_han_skill"],["chain","campaign_han_chain"]]:
		cues.clear()
		h._damage(0,3,1,spec[0])
		check(cues.count(spec[1])==1,"Han real story contact: "+spec[0])
	cues.clear()
	h.units[0].move="idle"
	h._damage(3,0,1,"attack")
	check(cues.count("campaign_han_hit")==1 and not cues.has("ally_hit"),"Han ordinary damage plays only designated hit")
	cues.clear()
	h.units[0].move="idle"
	h._damage(3,0,1,"skill")
	check(cues.count("campaign_han_heavy_hit")==1 and not cues.has("campaign_han_hit"),"Han heavy damage is mutually exclusive")
	cues.clear()
	h._damage(3,0,int(h.units[0].hp),"attack")
	check(cues.count("campaign_han_death")==1 and not cues.has("campaign_han_hit") and not cues.has("ally_hit"),"Han death does not stack with hit")
	cues.clear()
	h._damage(3,0,1,"attack")
	check(not cues.has("campaign_han_death"),"Han death does not repeat")
	h.free()
	var b=make(4)
	b.units[2].hp=b.units[2].max_hp
	b.units[2].story_dormant=false
	b.units[2].bom_close=false
	for spec in [["attack","campaign_bom_basic","bom_basic"],["skill","campaign_bom_skill","bom_skill"]]:
		cues.clear()
		b._begin(2,spec[0],3)
		b._damage(2,3,1,spec[0])
		check(cues.count(spec[1])==1 and not cues.has(spec[2]),"Saebom launch and contact do not double: "+spec[0])
	cues.clear()
	b.units[2].story_arrival_rally=true
	b._begin(2,"chain",3)
	b._resolve(2)
	check(not cues.has("campaign_bom_chain"),"Arrival rally makes no manual ultimate cue")
	cues.clear()
	b._begin(2,"chain",3)
	b._resolve(2)
	check(cues.count("campaign_bom_chain")==1,"One 3SP audio per manual rally")
	check(b.hits.any(func(x):return x.get("type","")=="rally_cloud"),"Manual rally damage path remains active")
	b.free()
	var u=make(5)
	u.units[1].hp=u.units[1].max_hp
	u.units[1].story_dormant=false
	cues.clear()
	u._damage(1,3,1,"attack")
	check(cues.count("campaign_uram_basic")==1,"Uram basic uses campaign asset")
	cues.clear()
	u.units[1].victim=3
	u._resolve_uram_taunt()
	check(cues.count("campaign_uram_skill")==1,"Uram taunt sounds once")
	cues.clear()
	u._finish_uram_ordinary_counter(3)
	check(cues.count("campaign_uram_counter")==1 and not cues.has("campaign_uram_parry"),"Ordinary counter excludes parry cue")
	cues.clear()
	u.units[1].move="chain"
	u.units[1].age=.25
	u.units[1].actor.duration=.8
	u.units[1].guard_source=3
	u.units[1].guarded=false
	u._damage(3,1,1,"attack")
	check(cues.count("campaign_uram_parry")==1 and not cues.has("campaign_uram_counter"),"Successful parry excludes ordinary counter cue")
	u.free()
	sound.free()
	quit(1 if failures else 0)
