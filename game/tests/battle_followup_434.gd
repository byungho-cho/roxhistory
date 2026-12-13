extends SceneTree
const Info=preload("res://scripts/hunt_stage_information.gd")
const Charge=preload("res://scripts/hunt_skill_charge.gd")
const Rules=preload("res://scripts/deer_hunt_rules.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
var checks:=0
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1;push_error(label)
	print("FOLLOWUP ","PASS " if ok else "FAIL ",label)
func run():
	var panel=Info.new();root.add_child(panel)
	for n in range(1,11):
		var cards=Info.cards(n);var count:=0
		for card in cards:
			count+=card.count
			check(card.level==Catalog.prey_level(n),"actual enemy LV "+str(n))
		check(count==Catalog.encounter(n).prey.size(),"actual encounter count "+str(n))
		panel.present(n)
		check(panel.size==Vector2(625,264),"corrected fixed frame regardless of count "+str(n))
		check(panel.content.find_children("EnemyCard*","Panel",true,false).size()==cards.size(),"no empty cards "+str(n))
	var stage5=Info.cards(5)[0];var boss=Info.cards(10)[0]
	check(stage5.rank=="strong" and stage5.parry and boss.rank=="boss" and boss.parry,"grade and parry stored independently")
	var stage6=Info.cards(6).filter(func(card):return card.species=="juvenile")[0]
	check(stage6.rank=="normal" and stage6.parry,"ordinary charging boar remains normal grade")
	check(not Info.cards(2)[0].parry,"normal stage 2 has no nonexistent charge/parry")
	panel.present(5);var normal=panel.content.get_node("EnemyCard0");var gap=normal.get_node("ParryChip").position.y-normal.size.y
	panel.present(10);var large=panel.content.get_node("EnemyCard0")
	check(large.size==Vector2(300,250) and normal.size==Vector2(245,211),"approved corrected boss and normal card proportions")
	check(is_equal_approx(gap,large.get_node("ParryChip").position.y-large.size.y) and is_equal_approx(gap*panel.shell.scale.y,13.),"equal 13px card to parry chip gap")
	panel.present(8)
	check(panel.content.has_node("Count_normal") and not panel.content.has_node("Count_strong"),"stage8 actual normal3 header is not changed to reference strong1")
	var boar=panel.content.get_node("EnemyCard2")
	check(boar.get_meta("entry").rank=="normal" and boar.has_node("ParryChip") and not boar.has_node("RankTag"),"normal boar parry stays separate from grade")
	check(panel.content.get_node("EnemyCard0/PortraitMask/Portrait_stag").texture!=panel.content.get_node("EnemyCard1/PortraitMask/Portrait_forest").texture,"stag and flower deer have distinct source portraits")
	var identity=panel.get_instance_id()
	for n in [2,3,4,10,1,8,9,3]:panel.present(n)
	check(panel.get_instance_id()==identity and panel.shown_number==3 and panel.modulate.a==1.,"rapid last selection keeps common frame opaque")
	check(Rules.new().charges==[1.,1.,1.],"campaign starts with one SP")
	print("FOLLOWUP checks ",checks," failures ",failures)
	quit(0 if failures==0 else 1)
