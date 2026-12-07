extends SceneTree
const Squad=preload("res://scripts/hunt_duel_local_squad.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
var app
var b
var checks:=0
var failures:=0
var cues:Array[Dictionary]=[]
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1;push_error("V25 FAIL "+label)
func fixture(enemies:=1):
	if is_instance_valid(b):b.free()
	b=Squad.new()
	var row=Catalog.encounter(10)
	row.party=["han","uram","saebom"];row.opening_party=row.party.duplicate();row.story_join=[];row.first_visit=false;row.free_replay=true
	row.prey=[]
	for i in enemies:row.prey.append("forest")
	b.configure_story_encounter(row)
	app.stage.add_child(b)
	b.setup(Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),1.15,Callable(),Callable(),Callable(),Callable(),Callable(),true)
	b.story_entry_done=true;b.story_first_charge_resolved=true;b.han_entry_draw_at=INF
	for i in b.units.size():
		b.units[i].next=INF
		b.units[i].feet=Vector2(400,300)+Vector2(50*(i-2),0)
		if i in [0,2]:b.units[i].hp=0;b.units[i].story_dormant=true
	b.units[1].feet=Vector2(400,300)
	b.units[1].sp=3.0
	for i in range(3,b.units.size()):b.units[i].feet=Vector2(450+(i-3)*10,300)
	b.story_contact_audio.connect(func(key,priority):cues.append({"key":key,"priority":priority,"at":b.elapsed}))
	cues.clear()
	b._draw_pose(0.0)
func tick(seconds:float):
	for frame in roundi(seconds/.005):b.tick(.005,false)
func hit_count()->int:
	return b.hits.filter(func(hit):return hit.get("from")==1 and hit.get("type")=="attack" and hit.get("result")=="hit").size()
func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("D0090-QA"):quit(90);return
	app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
	app.application_active=true;app.screen="play";app.model.start_new({},true)
	var saved=app.model.state.duplicate(true)
	fixture()
	var hp:int=b.units[3].hp
	var basic:int=b._campaign_ally_stats(1).attack
	b._begin(1,"attack",3)
	tick(.205);check(b.units[3].hp==hp,"no premature first fist")
	tick(.015);check(hp-b.units[3].hp==floori(basic*.5) and hit_count()==1,"first fist contact and share")
	tick(.155);check(hit_count()==1,"second fist not early")
	tick(.02);check(hp-b.units[3].hp==basic and hit_count()==2,"second fist preserves total damage")
	check(cues.filter(func(cue):return cue.key=="campaign_uram_basic").size()==2,"two contact sounds")
	check(is_equal_approx(b.units[1].actor.duration,1.2/1.15),"approved basic speed")
	check(is_equal_approx(b.units[1].next,(1.2/1.15)/1.5+.4),"independent .4 second basic rest")
	b.units[1].next=INF # Isolate this cast from the intentionally faster next basic.
	tick(1.0);check(hit_count()==2,"no duplicate late fist contacts")
	fixture()
	hp=b.units[3].hp
	b.units[3].feet=Vector2(900,300)
	b._begin(1,"attack",3)
	tick(.7)
	check(b.units[3].hp==hp and hit_count()==0,"both fists retain native melee range check")
	fixture()
	b._request("skill",1)
	check(b.units[1].sp==1.0,"2SP retains unused third orb")
	check(b.uram_res072.taunt.target<0,"no forced production taunt target")
	tick(3.0);check(not b.units[3].has("uram_spirit_taunt_hit"),"already targeting Uram not forcibly taunted")
	fixture()
	b.units[0].hp=b.units[0].max_hp;b.units[0].story_dormant=false
	b.units[0].feet=b.units[3].feet+Vector2(5,0)
	b._begin(3,"attack",0);b.units[3].contact=5.;b.units[3].actor.duration=6.
	b._request("skill",1)
	check(b.uram_res072.taunt.target==3,"native taunt selection redirects other ally threat")
	tick(2.055/1.6);check(not b.uram_res072.taunt.has("hit_at"),"taunt not early")
	tick(.015/1.6);check(b.uram_res072.taunt.has("hit_at"),"taunt release at 2.06/1.6")
	check(is_equal_approx(b.units[3].uram_taunted_until-b.units[3].uram_spirit_taunt_start,20.),"20 second taunt")
	check(is_equal_approx(b.units[1].uram_taunt_guard_until-b.units[1].uram_taunt_guard_start,5.),"five second defensive buff unchanged")
	tick(.51);check(b._target(3)==1,"settled target follows Uram")
	var expires:float=b.units[3].uram_taunted_until
	b.units[1].next=INF
	tick(expires-b.elapsed-.02)
	check(b._target(3)==1,"target lock persists until taunt expiry")
	tick(.04)
	b.units[0].feet=b.units[3].feet+Vector2(1,0)
	check(b._target(3)==0,"target lock releases after twenty seconds")
	fixture(3)
	var before:Array=[]
	for i in range(3,6):before.append(b.units[i].hp)
	var total:int=b._campaign_ally_stats(1).skill
	b._request("chain",1)
	check(b.units[1].sp==0.0 and b.units[1].get("uram_ultimate_active",false),"independent ordinary ultimate consumes 3SP without threat")
	check(b._campaign_cast_lights(3,b.units[1]) and b._campaign_cast_lights(4,b.units[1]) and b._campaign_cast_lights(5,b.units[1]),"all actual enemy targets above dim")
	tick(1.61/1.3);check(not b.uram_res072.slam.has("hit_at"),"no ground damage before 1.62/1.3")
	tick(.02/1.3)
	var loss:=0
	for i in range(3,6):
		loss+=int(before[i-3])-int(b.units[i].hp)
		check(is_equal_approx(b.units[i].uram_splash_stun_until-b.uram_res072.slam.hit_at,3.),"native three second stun "+str(i))
	check(loss==total,"ordinary ultimate total shared over live enemies")
	check(b.uram_res072.slam.has("wave_origin") and b.uram_res072.parry.is_empty(),"ground contact and ordinary/parry isolation")
	tick(1.5)
	var after:=0
	for i in range(3,6):after+=int(before[i-3])-int(b.units[i].hp)
	check(after==loss,"single ultimate damage event")
	check(cues.filter(func(cue):return cue.key=="campaign_uram_ground").size()==1,"ground sound once on contact")
	tick(1.)
	check(hit_count()>0,"ordinary ultimate resumes automatic basic attacks")
	fixture()
	hp=b.units[3].hp
	b._request("chain",1);tick(.5);b._play(b.units[1],"death");b.units[1].hp=0;tick(2.)
	check(b.units[3].hp==hp and b.uram_res072.slam.is_empty(),"death cancels pending ground strike")
	for lead in [.30,.90]:
		fixture()
		b._begin(3,"skill",1)
		var contact:float=b.units[3].contact
		b.units[3].age=contact-lead
		b._sync_uram_anticipation()
		check(not b.uram_res072.parry_hint.is_empty(),"visible anticipation without granting guard")
		var ally_hp:int=b.units[1].hp
		hp=b.units[3].hp
		b._request("chain",1)
		check(not b.units[1].get("uram_ultimate_active",false),"pending threat uses parry branch "+str(lead))
		tick(1.3)
		var success:bool=lead<.62
		check((b.units[1].hp==ally_hp)==success,"actual parry input boundary "+str(lead))
		check((b.units[3].hp<hp)==success,"counter only on actual success "+str(lead))
		check(b.uram_res072.slam.is_empty(),"parry never plays ultimate earthbreak")
		if not success:
			check(not b.units[3].has("uram_splash_stun_until"),"failed parry no stun")
			check(not b.uram_res072.parry.has("hit_at"),"failed parry no success wave")
	fixture()
	b.units[0].hp=b.units[0].max_hp;b.units[0].story_dormant=false
	b._begin(3,"skill",0)
	check(b._pending_uram_skill()<0,"other ally threat never arms Uram anticipation")
	check(app.model.state==saved,"production fixture does not change save")
	b.free();b=null
	app.start_motion_lab();await process_frame
	app.select_motion_lab("uram");await process_frame
	var lab=app.parry_lab
	lab.set_process(false)
	lab.view._select_motion("attack")
	for frame in 70:lab._process(.02)
	check(lab.battle.units[3].hp==10000-int(lab.battle._campaign_ally_stats(1).attack),"1v1 fixed presentation lands both native fist contacts")
	print("V25 checks ",checks," failures ",failures)
	quit(1 if failures else 0)

