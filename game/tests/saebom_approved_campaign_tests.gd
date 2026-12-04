extends SceneTree

const Squad := preload("res://scripts/hunt_duel_local_squad.gd")
const Catalog := preload("res://scripts/hunt_chapter_one_catalog.gd")
var failures:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,what:String)->void:
	print("PASS " if ok else "FAIL ",what)
	if not ok:failures+=1

func run()->void:
	var b:=Squad.new()
	root.add_child(b)
	b.configure_story_encounter(Catalog.encounter(10))
	b.setup(Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),1.15,Callable(),Callable(),Callable(),Callable(),Callable(),true)
	var u:Dictionary=b.units[2]
	var beast:Dictionary=b.units[3]
	var art:=b.campaign_saebom
	check(art!=null and art.model.scene_file_path.ends_with("saebom-approved/saebom.glb"),"chapter uses approved rig")
	for key in art.CLIPS:
		art.sync(key,.2)
		check(art.player.assigned_animation==art.CLIPS[key] and art.rig.find_bone("RightHand")>=0,"native "+key)
	var hold:=999.
	for unit in b.units:unit.next=hold
	u.feet=Vector2(300,260);beast.feet=u.feet+Vector2(b._gap(2),0)
	u.approved_drawn=true
	b._play(u,"idle")
	b._begin(2,"attack",3)
	check(not u.bom_shove and is_equal_approx(u.contact,13./30.),"basic dagger release")
	b._begin(2,"skill",3)
	check(not u.bom_near_skill and is_equal_approx(u.contact,68./30.),"RES-073 final release at frame 68")
	for frame in [9,19,29]:
		u.age=float(frame)/30.
		b._advance_campaign_throw(u,1./30.)
	check(b.campaign_bolts.size()==3,"three preliminary throws")
	b._play(u,"idle")
	b._begin(2,"chain",3)
	b.elapsed+=u.contact
	b._resolve(2)
	check(is_equal_approx(u.rally,b.elapsed+5.) and is_equal_approx(b.units[0].rally,u.rally) and is_equal_approx(b.units[1].rally,u.rally),"caster and both allies share one five-second buff")
	b._begin(2,"skill",3)
	var pending:float=u.contact
	b._damage(3,2,1,"skill")
	b._sync_campaign_saebom(u)
	check(u.move=="skill" and is_equal_approx(u.contact,pending) and art.player.assigned_animation=="14_HeavyHit","charge recoil preserves committed skill")
	b.elapsed+=1.5
	b._play(u,"idle")
	var before:int=u.hp
	b._damage(3,2,1,"skill")
	b._sync_campaign_saebom(u)
	check(beast.id in ["juvenile","adult"] and u.hp==before-1 and art.player.assigned_animation=="14_HeavyHit","boar charge applies health damage and native standing heavy hit")
	u.age=1.41
	b._step(.001)
	b._sync_campaign_saebom(u)
	check(u.move=="idle" and art.player.assigned_animation=="09_CombatReady","heavy hit recovers directly to combat ready")
	b._damage(3,2,1,"attack")
	b._sync_campaign_saebom(u)
	check(art.player.assigned_animation=="13_Hit","basic hit is distinct")
	b._damage(3,2,99999,"skill")
	b._present_story_ally_death(u)
	check(u.move=="death" and art.player.assigned_animation=="17_Death","lethal charge uses death")
	b.queue_free()
	await process_frame
	print("SAEBOM APPROVED failures ",failures)
	quit(failures)
