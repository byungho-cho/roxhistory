class_name QuestHud
extends Control
const Skin201=preload("res://scripts/village_ui.gd")

const ROW_HEIGHT := 40.0
const INK := Color("e3ebe7")
const PAPER := Color("284039a3")
const CREAM := Color("fff5dc")
const HEADER := 46.0
const CHEVRON_UP := preload("res://assets/ui/d0039/chevron-expanded.svg")
const CHEVRON_DOWN := preload("res://assets/ui/d0039/chevron-collapsed.svg")

var glass:=preload("res://scripts/village_hud_glass.gd").new(true)
var app: Node
var title: Label
var emblem: TextureRect
var arrow: TextureRect
var toggle: DemoButton
var badge: DemoButton
var body: Control
var detail: Control
var test_tag: Label
var instruction: Label

func explain_step(index: int, line: String) -> void:
	if current != index or not is_instance_valid(instruction) or instruction.text == line:return
	instruction.text = line
	instruction.add_theme_color_override("font_color",Color("fff9d2"))
var rows: Dictionary = {}
var shown_ids: Array[int] = []
var reward_sample := false
var sample_ids: Array[int] = []
var hold_cancelled := false
var hold_fired := false
var current := -2
var width := 0.0
var body_height := 0.0
var body_target := 0.0
var motion: Tween
var claim_animation: Tween
var busy := false
var wiggle_time := 0.0
var hold_id := -2
var hold_elapsed := 0.0
var hold_at := Vector2.ZERO

func _init(owner: Node) -> void:
	app = owner

func _ready() -> void:
	name = "QuestPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 40
	width = 312.0
	scale = Vector2.ONE*VillageHudArt.factor(app)
	position = VillageHudArt.inset(app)+Vector2(0,92.*VillageHudArt.factor(app))
	size = Vector2(width,HEADER)
	body = Control.new()
	body.z_index=3
	body.position = Vector2(0,HEADER)
	body.clip_contents = true
	body.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(body)
	var backdrop:=paint(self,Rect2(0,0,width,HEADER),Color("263937ba"),Color.TRANSPARENT,16)
	backdrop.name="QuestGlass"
	backdrop.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	backdrop.add_child(glass)
	glass.place(Vector2.ZERO,backdrop.size)
	var divider:=paint(backdrop,Rect2(14,HEADER-1,width-28,1),Color("c9b79035"),Color.TRANSPARENT,0)
	divider.name="Rule"
	backdrop.z_index=2
	emblem = app.picture(self,null,Rect2(14,10,26,26))
	emblem.z_index=3
	title = caption(self,"",Rect2(47,0,width-97,HEADER),18,Color("f4ce88"))
	title.z_index=3
	title.clip_text=true
	title.add_theme_color_override("font_outline_color",Color("101b20"))
	title.add_theme_constant_override("outline_size",2)
	toggle = QuestRewards.art_button(app,self,"QuestToggle",Rect2(width-50,0,50,HEADER),app.toggle_quest,"")
	toggle.z_index=3
	toggle.set_meta("semantic_text","퀘스트 상세 펼침·접힘")
	arrow = app.picture(toggle,CHEVRON_UP,Rect2(18,17,15,10))
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge = QuestRewards.art_button(app,self,"QuestPendingBadge",Rect2(width-137,12,82,23),func(): claim(-1),"")
	badge.z_index=4
	var all_skin:=VillageHudArt.panel(Color("edc37e"),7)
	badge.add_theme_stylebox_override("normal",all_skin)
	badge.add_theme_stylebox_override("pressed",all_skin)
	badge.pivot_offset = Vector2(10,17)
	test_tag = caption(self,"테스트",Rect2(width-85,0,33,HEADER),11,Color("ffd487"))
	test_tag.z_index = 3
	test_tag.hide()
	var number := caption(badge,"",Rect2(0,0,82,23),12,Color("342b17"))
	number.name="Count"
	number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	for item in [glass,title,emblem,arrow]:item.self_modulate.a=.90
	badge.modulate.a=.90
	body.modulate.a=.90
	refresh(true)

func caption(parent: Control,value: String,rect: Rect2,font_size: int,tint := INK) -> Label:
	var item := FigmaArt.text(parent,value,rect,font_size,FigmaArt.BODY,tint,false)
	item.add_theme_font_override("font",VillageHudArt.font())
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return item

func paint(parent: Control,rect: Rect2,fill: Color,rim: Color,radius: int) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.position=rect.position
	panel.size=rect.size
	var skin := StyleBoxFlat.new()
	skin.bg_color=fill
	skin.border_color=rim
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(radius)
	panel.add_theme_stylebox_override("panel",skin)
	parent.add_child(panel)
	return panel

func pending() -> Array[int]:
	if sample_active(): return sample_ids.duplicate()
	return FirstQuests.pending(app.model.state)

func update_badge() -> void:
	var count := pending().size()
	badge.visible = count > 0
	badge.get_node("Count").text = "모두 받기 %d"%count
	title.size.x=width-(190 if count>0 else 100)
	title.add_theme_font_size_override("font_size",15 if count>0 and title.text.length()>8 else 17 if count>0 else 18)
	badge.set_meta("semantic_text","미수령 보상 %d건 모두 받기"%count)

func refresh(immediate := false) -> void:
	var active := FirstQuests.current(app.model.state)
	var ids := pending()
	update_badge()
	if busy: return
	ids.reverse()
	var visible_ids := ids.slice(0,3)
	if current != active or shown_ids != visible_ids:
		var old_height := body_target
		current = active
		shown_ids = visible_ids
		draw_body()
		update_badge()
		if not immediate and expanded() and old_height > body_target:
			animate_height(body_target,false)
		else:
			if motion and motion.is_valid(): motion.kill()
			set_body_height(body_target if expanded() else 0.0)

func draw_body() -> void:
	app.clear_children(body)
	rows.clear()
	title.text = FirstQuests.TITLES[current] if current>=0 else "첫 여정 완료"
	if current in [0,1,2] and app.model.state.get("guided_intro",false):
		title.text = "%d/3   %s" % [current+1,title.text]
	emblem.texture = DemoArt.play_icon("scroll")
	if is_visible_in_tree() and not app.reduced_ui_motion():Skin201.rise(title,0.)
	detail = Control.new()
	detail.position.y = 0
	detail.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.add_child(detail)
	var paper := paint(detail,Rect2(0,0,width,1),Color.TRANSPARENT,Color.TRANSPARENT,0)
	paper.name = "Paper"
	var skin := paper.get_theme_stylebox("panel") as StyleBoxFlat
	skin.corner_radius_top_left = 0
	skin.corner_radius_top_right = 0
	skin.border_width_top = 0
	var y := 7.0
	if current >= 0:
		var description := caption(detail,FirstQuests.OBJECTIVES[current],Rect2(17,y,width-34,22),14)
		instruction = description
		if current in [0,1,2,3] and app.model.state.get("guided_intro",false):
			description.add_theme_font_size_override("font_size",16)
			description.text = ["표시된 나무를 눌러 주세요.","표시된 바위를 눌러 주세요.","아래 ‘건설’을 눌러 주세요.","‘건설’에서 움집을 지어 보세요."][current]
		description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		if VillageHudArt.font().get_string_size(description.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>width-34:description.size.y=44
		y += description.size.y+6
	if current >= 0 and current+1 < FirstQuests.IDS.size():
		var next := paint(detail,Rect2(15,y,width-30,22),Color.TRANSPARENT,Color.TRANSPARENT,0)
		next.name = "NextQuestPreview"
		caption(next,"다음 ·",Rect2(3,0,37,22),11,Color("b8c9bdd9"))
		var preview := caption(next,FirstQuests.TITLES[current+1],Rect2(42,0,next.size.x-45,22),11,Color("b8c9bdd9"))
		preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		preview.clip_text = true
		y += 27
	if not shown_ids.is_empty():
		caption(detail,"최근 미수령 보상",Rect2(17,y,width-35,22),12,Color("e2c9a3"))
		y += 23
		for index in shown_ids:
			var row := paint(detail,Rect2(15,y,width-30,ROW_HEIGHT-3),Color("fff2d410"),Color("f0ce793d"),7)
			row.name = "PendingQuest%d"%index
			rows[index] = row
			app.picture(row,QuestRewards.objective_icon(index),Rect2(5,4,28,28))
			var row_title := caption(row,FirstQuests.TITLES[index],Rect2(38,0,width-130,ROW_HEIGHT-3),12)
			row_title.clip_text=true
			var award := QuestRewards.art_button(app,row,"Award",Rect2(row.size.x-59,0,59,row.size.y),claim.bind(index),"")
			award.set_meta("semantic_text",FirstQuests.TITLES[index]+" 보상 받기")
			app.picture(award,VillageHudArt.SINGLE_CORN,Rect2(0,4,26,26))

			var amount := caption(award,"+"+str(FirstQuests.MANUAL_AMOUNT),Rect2(24,0,33,ROW_HEIGHT-3),12,Color("ffdb93"))
			amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			y += ROW_HEIGHT
	body_target = y+4 if y>7 else 0.0
	detail.get_node("Paper").size.y = body_target
	update_toggle()

func set_body_height(value: float) -> void:
	body_height = maxf(0.0,value)
	body.size = Vector2(width,body_height)
	size.y = HEADER+body_height
	get_node("QuestGlass").size.y=size.y
	glass.place(Vector2.ZERO,size)
	get_node("QuestGlass/Rule").visible=size.y>HEADER+4
	body.visible = body_height > .1

func animate_height(target: float, spring: bool) -> void:
	if motion and motion.is_valid():motion.kill()
	if app.reduced_ui_motion():
		set_body_height(target)
		return
	motion = create_tween()
	if spring and target>0:
		motion.tween_method(set_body_height,body_height,target+3.0,.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		motion.tween_method(set_body_height,target+3.0,target,.09).set_trans(Tween.TRANS_SINE)
	else:
		motion.tween_method(set_body_height,body_height,target,.23).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func update_toggle() -> void:
	toggle.visible = body_target > 0.0
	arrow.texture = CHEVRON_UP if expanded() else CHEVRON_DOWN

func fold() -> void:
	update_toggle()
	animate_height(body_target if expanded() else 0.0,true)

func claim(index: int) -> void:
	if busy or app.modal or app.world_map_open or not app.application_active or not is_instance_valid(app.chrome):
		return
	var ids := pending()
	if ids.is_empty() or (index>=0 and index not in ids):return
	var matching: Array[int] = [index]
	if index<0:matching = ids
	var origins := PackedVector2Array()
	var expanded: bool = expanded()
	if expanded:
		for id in shown_ids:
			if id not in matching:continue
			origins.append(rows[id].get_node("Award").get_global_rect().get_center())
	busy = true
	var preview := sample_active()
	var committed := QuestRewards.take(app,index)
	if not committed:
		busy=false
		return
	update_badge()
	app.chrome.quest_reward_effect(origins,matching.size()*FirstQuests.MANUAL_AMOUNT,preview)
	var instant: bool = app.reduced_ui_motion()
	for id in matching:
		if not rows.has(id):continue
		var row: Panel = rows[id]
		row.get_node("Award").hide()
		if expanded and not instant:
			var exit := row.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			exit.tween_property(row,"position:x",row.position.x-width,.23)
			exit.tween_property(row,"modulate:a",0.0,.23)
	if not expanded or instant:
		finish_claim()
		return
	claim_animation = create_tween()
	claim_animation.tween_interval(.23)
	claim_animation.tween_callback(finish_claim)

func finish_claim() -> void:
	busy=false
	var former: Dictionary = {}
	for index in rows:
		former[index] = rows[index].position.y
	refresh()
	if not expanded() or app.reduced_ui_motion():return
	for index in rows:
		if not former.has(index):continue
		var row: Panel = rows[index]
		var final_y := row.position.y
		if final_y>=float(former[index]):continue
		row.position.y=former[index]
		row.create_tween().tween_property(row,"position:y",final_y,.23).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

var summary_progress:=-1.0
func sync_summary()->void:
	if not is_instance_valid(app.chrome) or app.map_transition_active:return
	var guided:bool=app.chrome.fixed_resources() or (is_instance_valid(app.tutorial) and app.tutorial.active())
	var amount:float=1. if guided or reward_sample or busy else app.chrome.detail_amount()
	if summary_progress==amount:return
	if not app.chrome.guide_only and app.chrome.hud_reveal>=1.:
		position.y=VillageHudArt.inset(app).y+lerpf(61.,92.,amount)*scale.y
	summary_progress=amount
	title.add_theme_color_override("font_color",Color("fff5dc").lerp(Color("f4ce88"),amount))
	if not busy:
		if motion and motion.is_valid():motion.kill()
		set_body_height(body_target*amount if app.quest_expanded else 0.)
	update_toggle()

func _process(delta: float) -> void:
	sync_summary()
	if current==3 and is_instance_valid(instruction) and app.screen=="play" and app.model.state.get("guided_intro",false) and is_instance_valid(app.build_side) and is_instance_valid(app.build_preview):
		var text:="‘건설’에서 움집을 지어 보세요."
		if app.model.pending_construction_count("hut")>0:text="움집을 짓고 있어요."
		elif app.choosing_plot and app.build_kind=="hut":
			text="빈 땅을 눌러 자리를 정하세요."
			if app.build_preview.active():
				text="자리를 옮겨 보세요." if not app.build_preview.block_reason().is_empty() else "파란 체크로 건설을 시작하세요."
		elif (app.build_side.visible or app.first_book.visible):text="움집의 터를 골라 주세요." if app.first_book.hut.visible else "전체에서 움집을 찾아보세요."
		explain_step(3,text)
	if not app.quest_preview_enabled or not is_visible_in_tree() or app.world_map_open:
		hold_cancelled = true
		hide_sample()
	if app.modal or not app.application_active:
		hold_cancelled = true
	if hold_id != -2 and not hold_cancelled and not hold_fired:
		hold_elapsed += delta
		if hold_elapsed >= .65:
			hold_fired = true
			show_sample()
	if not badge.visible:
		wiggle_time=0.0
		return
	wiggle_time+=delta
	if wiggle_time>=5.0:
		wiggle_time=0.0
		if not app.reduced_ui_motion():
			var wiggle := badge.create_tween()
			for angle in [-10.0,7.0,-4.0,0.0]:
				wiggle.tween_property(badge,"rotation_degrees",angle,.10)

func sample_active() -> bool:
	return reward_sample

func expanded() -> bool:
	return bool(app.quest_expanded) and summary_progress!=0.

func show_sample() -> void:
	var choices: Array[int] = [3,4,5,6,7]
	choices.shuffle()
	sample_ids = choices.slice(0,randi_range(1,5))
	reward_sample = true
	test_tag.show()
	refresh(true)

func hide_sample() -> void:
	if not sample_active(): return
	reward_sample = false
	sample_ids.clear()
	test_tag.hide()
	refresh(true)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT: return
		var id: int = event.index if event is InputEventScreenTouch else -1
		if not event.pressed and id == hold_id:
			hold_id = -2
			if not hold_cancelled and not hold_fired and toggle.visible and toggle.get_global_rect().has_point(event.position):
				app.toggle_quest()
			get_viewport().set_input_as_handled()
		elif event.pressed and hold_id == -2 and app.quest_preview_enabled and not busy and not app.modal and not app.world_map_open and app.application_active and is_visible_in_tree():
			var header := Rect2(global_position,Vector2(width,HEADER)*scale)
			if not header.has_point(event.position) or (badge.visible and badge.get_global_rect().has_point(event.position)): return
			hold_id = id
			hold_at = event.position
			hold_elapsed = 0.0
			hold_fired = false
			hold_cancelled = false
			get_viewport().set_input_as_handled()
		elif event.pressed and hold_id != -2:
			hold_cancelled = true
	elif (event is InputEventScreenDrag and event.index == hold_id) or (event is InputEventMouseMotion and hold_id == -1):
		if hold_at.distance_to(event.position)>10.0: hold_cancelled = true
		if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			hold_id = -2
		get_viewport().set_input_as_handled()
