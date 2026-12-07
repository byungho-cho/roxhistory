extends SceneTree
const Info=preload("res://scripts/hunt_stage_information.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1;push_error(label)
	print("FINAL_ART ","PASS " if ok else "FAIL ",label)
func run():
	var panel=Info.new();root.add_child(panel)
	check(Info.ART.size()==13 and Info.PORTRAITS.size()==4,"13 separated UI assets and four final portraits")
	for key in Info.ART:
		var texture=Info.ART[key]
		check(texture.resource_path.contains("/final/") and texture.get_width()>0,"final UI source "+key)
	var background=panel.shell.get_node("PanelBlack80")
	var frame=panel.shell.get_node("PanelGoldFrame")
	var alpha=background.texture.get_image().get_pixel(636,268).a
	check(absf(alpha-.8)<.01,"background asset alone carries eighty-percent black")
	check(background.modulate.a==1. and frame.modulate.a==1. and panel.modulate.a==1.,"no second alpha multiplier on frame or background")
	check(frame.texture.get_image().get_pixel(636,268).a==0.,"gold frame does not cover transparent interior")
	var files={"forest":"flower_deer.png","stag":"stag.png","juvenile":"young_boar.png","adult":"boss_boar.png"}
	for number in range(1,11):
		panel.present(number)
		check(panel.size==Vector2(625,264),"fixed outer geometry stage "+str(number))
		var title=panel.content.get_node("StageInformationTitle")
		check(title.texture==Info.ART.title and title.accessibility_name=="전장정보","single title image stage "+str(number))
		for card in panel.content.find_children("EnemyCard*","Panel",true,false):
			var species=card.get_meta("entry").species
			var mask=card.get_node("PortraitMask")
			var portrait=mask.get_node("Portrait_"+species)
			check(portrait.texture.resource_path.ends_with(files[species]) and portrait.texture.get_size()==Vector2(512,512),"correct final face "+species+" stage "+str(number))
			check(not portrait.texture is AtlasTexture and portrait.material==null,"no old crop or portrait shader "+species)
			check(portrait.position==Vector2.ZERO and portrait.size==card.size and portrait.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_COVERED,"portrait covers full card with preserved aspect "+species)
			check(mask.clip_children==CanvasItem.CLIP_CHILDREN_AND_DRAW,"portrait stays inside rounded card "+species)
			if card.has_node("ParryChip"):
				check(is_equal_approx((card.get_node("ParryChip").position.y-card.size.y)*panel.shell.scale.y,13.),"parry gap remains thirteen pixels")
	panel.present(8)
	check(panel.content.has_node("Count_normal") and not panel.content.has_node("Count_strong"),"stage8 uses actual normal3, not preview grades")
	check(panel.content.get_node("EnemyCard2").has_node("ParryChip") and not panel.content.get_node("EnemyCard2").has_node("RankTag"),"parry and rank remain independent")
	panel.queue_free();await process_frame
	print("FINAL_ART checks ",checks," failures ",failures)
	quit(0 if failures==0 else 1)
