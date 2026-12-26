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
var path_visible:=false
const Guide:=FirstQuests.Guide
var village_step:=-1
var track_index:=-1
var route_info:Dictionary={}
var next_line:Label
var path_tick:=0.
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
	var guide:bool=not app.review_all_menus and not sample_active() and FirstQuests.on_path(app.model.state)
	var post:=Guide.active(app.model.state) and active<0 and not sample_active()
	var step:=Guide.current(app.model.state) if post else -1
	var focus:=step
	if post:
		for index in ids:
			if index>=Guide.START:focus=index
	var visible_ids := ids.slice(0,0 if guide or focus>=0 else 3)
	var info:=Guide.route(app.model,focus) if focus>=Guide.START and focus not in ids else {}
	if info!=route_info or current != active or shown_ids != visible_ids or path_visible!=guide or village_step!=step or track_index!=focus:
		route_info=info
		village_step=step
		track_index=focus
		summary_progress=-1.
		path_visible=guide
		path_tick=0.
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
	title.text = FirstQuests.TITLES[current] if current>=0 else ("마을 성장 완료" if Guide.active(app.model.state) else "첫 여정 완료")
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
	if track_index>=Guide.START:
		var index:=track_index
		var ready:bool=index in pending()
		var step:Dictionary=Guide.STEPS[index-Guide.START]
		title.text=step.title
		emblem.texture=QuestRewards.objective_icon(index)
		instruction=caption(detail,"목표 달성  ·  보상을 받으세요" if ready else route_info.get("text",step.goal),Rect2(15,3,width-28,25),15,Color("ffdf90") if ready else Color("fff9df"))
		var follow:=village_step if ready else index+1
		while follow>=Guide.START and follow<Guide.START+Guide.STEPS.size() and (Guide.optional(follow) or Guide.STEPS[follow-Guide.START].id in app.model.state.get(Guide.DONE,[])):follow+=1
		var upcoming:String="다음  ·  "+FirstQuests.title(follow) if follow>=Guide.START and follow<Guide.START+Guide.STEPS.size() else "마을 성장  ·  마지막 목표"
		if route_info.get("extra","")!="":upcoming=route_info.extra
		if route_info.get("waiting",false):
			var hunt:=QuestRewards.art_button(app,detail,"DuringWork",Rect2(12,26,143,24),app.guide_hunt,"ui")
			hunt.text="사냥 다녀오기  ›"
			hunt.add_theme_font_override("font",VillageHudArt.font())
			hunt.add_theme_font_size_override("font_size",14)
			hunt.add_theme_color_override("font_color",Color("ffdc92"))
			for style in ["normal","hover","focus","pressed"]:hunt.add_theme_stylebox_override(style,StyleBoxEmpty.new())
			if route_info.get("extra","")!="":caption(detail,upcoming.replace("    ·    "," · "),Rect2(154,27,155,22),12,Color("c1d3ce"))
		else:caption(detail,upcoming,Rect2(15,29,width-30,21),13,Color("c1d3ce"))
		QuestRewards.reward_strip(app,detail,index,Rect2(14,51,190,37),15)
		var button:=QuestRewards.art_button(app,detail,"GuideAction",Rect2(207,50,94,39),claim.bind(index) if ready else app.track_village_guide.bind(index),"")
		button.text="보상 받기" if ready else "현장 보기" if route_info.get("waiting",false) else "바로가기"
		button.accessibility_name=button.text
		button.add_theme_font_override("font",VillageHudArt.font())
		button.add_theme_font_size_override("font_size",15)
		for state in ["normal","hover","pressed"]:
			var color:=Color("efbd6d") if ready else Color("244a4c")
			button.add_theme_stylebox_override(state,Skin201.plate(color.darkened(.2) if state=="pressed" else color,Color("ffdb97") if ready else Color("b39d71"),8,1))
			button.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color("38200d") if ready else Color("ffeac0"))
		y=96.
	elif path_visible:
		instruction=caption(detail,"",Rect2(16,5,width-32,26),16,Color("fff9d2"))
		next_line=caption(detail,"",Rect2(16,34,width-32,22),13,Color("cbdad6"))
		next_line.name="NextQuestPreview"
		for i in 3:
			var segment:=paint(detail,Rect2(16+94*i,63,90,3),Color("466160"),Color.TRANSPARENT,1)
			segment.name="Chapter"+str(i)
		y=73.
		path_copy()
	elif current >= 0:
		var description := caption(detail,FirstQuests.OBJECTIVES[current],Rect2(17,y,width-34,22),14)
		instruction = description
		if current in [0,1,2,3] and app.model.state.get("guided_intro",false):
			description.add_theme_font_size_override("font_size",16)
			description.text = ["표시된 나무를 눌러 주세요.","표시된 바위를 눌러 주세요.","아래 ‘건설’을 눌러 주세요.","‘건설’에서 움집을 지어 보세요."][current]
		description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		if VillageHudArt.font().get_string_size(description.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>width-34:description.size.y=44
		y += description.size.y+6
	if not path_visible and current >= 0 and current+1 < FirstQuests.IDS.size():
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
			var row_title := caption(row,FirstQuests.title(index),Rect2(38,0,width-193,ROW_HEIGHT-3),12)
			row_title.clip_text=true
			var award := QuestRewards.art_button(app,row,"Award",Rect2(row.size.x-136,0,136,row.size.y),claim.bind(index),"")
			award.set_meta("semantic_text",FirstQuests.title(index)+" 보상 받기")
			QuestRewards.reward_strip(app,award,index,Rect2(0,0,136,row.size.y),11)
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
	if index==track_index and index>=Guide.START and detail.has_node("GuideAction"):
		origins.append(detail.get_node("GuideAction").get_global_rect().get_center())
	if origins.is_empty():origins.append(badge.get_global_rect().get_center())
	busy = true
	var preview := sample_active()
	var committed := QuestRewards.take(app,index)
	if not committed:
		busy=false
		return
	update_badge()
	app.chrome.quest_reward_effect(origins,FirstQuests.Guide.total(matching),preview)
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
	var guided:bool=track_index>=0 or path_visible or app.chrome.fixed_resources() or (is_instance_valid(app.tutorial) and app.tutorial.active())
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
	if app.screen=="play" and not busy and not app.world_map_open:
		path_tick-=delta
		if path_tick<=0.:
			path_tick=.16
			if path_visible!=(not app.review_all_menus and not sample_active() and FirstQuests.on_path(app.model.state)):refresh()
			if path_visible:path_copy()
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


# A single compact active objective. Claims are still available from the badge and journal.
const ROAD_TITLES:=["나무 채집","석재 채집","촌장집 짓기","첫 움집 짓기","주민 맞이","촌장집 2단계","첫 농장 짓기","농부 배정","첫 수확","첫 사냥"]
const ROUTE:=["첫 터전","첫 이웃","첫 수확"]
func path_copy()->void:
	if not path_visible or not is_instance_valid(instruction) or not is_instance_valid(next_line):return
	var s:Dictionary=app.model.state
	var load_step:=FirstQuests.first_load(s) if current<0 else ""
	var idx:=current if current>=0 else (9 if load_step=="stored" else 8)
	var phase:=0 if idx<3 else (1 if idx<6 else 2)
	var heading:String=ROAD_TITLES[idx]
	if idx==8 and load_step=="carry":heading="첫 곡식 운반"
	if title.text!=heading:
		title.text=heading
		update_badge()
	var follow:=idx+1
	while follow<8 and FirstQuests.IDS[follow] in s.get("quests_done",[]):follow+=1
	var info:String="다음  ·  "+ROAD_TITLES[follow] if follow<10 else "1-1  ·  초원"
	if idx==2:info="보상 수령 후 가방 해금"
	if idx==5 and follow==8:info="다음  ·  첫 곡식 입고"
	if idx==8:info="첫 곡식 입고 후 사냥 해금"
	var seq:=idx+1 if phase==0 else (idx-2 if phase==1 else idx-5)
	next_line.text="%s  %d/%d    ·    %s"%[ROUTE[phase],seq,4 if phase==2 else 3,info]
	for i in 3:
		var tone:=Color("f3c36d") if phase==i else (Color("80cbb4") if phase>i else Color("49625f"))
		var style:StyleBoxFlat=detail.get_node("Chapter"+str(i)).get_theme_stylebox("panel")
		if style.bg_color!=tone:style.bg_color=tone
	if idx<3:
		if instruction.text.is_empty():instruction.text=["표시된 나무를 눌러 주세요.","표시된 바위를 눌러 주세요.","아래 ‘건설’을 눌러 주세요."][idx]
		return
	if not is_instance_valid(app.build_preview) or not is_instance_valid(app.first_book):return
	var line:=""
	match idx:
		3,6:
			var kind:="hut" if idx==3 else "farm"
			var noun:="움집" if idx==3 else "농장"
			var cost:Dictionary=app.model.building_cost(kind,1)
			if app.model.pending_construction_count(kind)>0:line=noun+"을 짓고 있어요."
			elif not app.model.builder_available():line="진행 중인 공사가 끝나면 지어요."
			elif int(s.wood)<cost.wood:line="나무를 눌러 목재를 모아 주세요."
			elif int(s.stone)<cost.stone:line="바위를 눌러 석재를 모아 주세요."
			elif app.choosing_plot and app.build_kind==kind:
				line="빈 땅을 눌러 터를 정해 주세요."
				if app.build_preview.active():line="파란 체크로 공사를 시작해요." if app.build_preview.block_reason().is_empty() else "빈 땅으로 터를 옮겨 주세요."
			elif app.first_book.visible:line="‘터 고르기’를 눌러 주세요." if app.first_book.selected==kind else noun+"을 선택해 주세요."
			elif not app.menu_expanded:line="오른쪽 아래 메뉴를 펼쳐 주세요."
			else:line="‘건설’에서 "+noun+"을 지어 보세요."
		4:
			if app.family.phase=="ask":line="‘함께하기’로 주민을 맞이해요."
			elif not app.family.phase.is_empty():line="이웃이 새집으로 가고 있어요."
			else:line="‘주민 맞이하기’를 눌러 주세요." if app.model.family_available() else "첫 이웃이 찾아오고 있어요."
		5:
			var cost:Dictionary=app.model.chief_upgrade_cost()
			if s.has("chief_upgrade"):line="촌장집 확장 중   ·   %d초 남음"%ceili(app.model.chief_upgrade_remaining())
			elif app.modal and is_instance_valid(app.overlay) and app.overlay==app.building_workflow.confirmation_overlay:line="재료를 확인하고 ‘업그레이드’를 눌러요."
			elif not app.model.builder_available():line="진행 중인 공사가 끝나면 올려요."
			elif int(s.wood)<cost.wood:line="나무를 눌러 목재를 모아 주세요."
			elif int(s.stone)<cost.stone:line="바위를 눌러 석재를 모아 주세요."
			elif is_instance_valid(app.building_menu) and app.building_menu.visible and app.building_menu.selected_key=="chief":line="위쪽 화살표로 단계를 올려요."
			else:line="촌장집을 눌러 마을을 넓혀요."
		7:
			if app.modal and is_instance_valid(app.overlay) and app.overlay.name=="FirstFarmer":line="‘농부로 배정하기’를 눌러 주세요."
			elif app.building_menu.visible and app.building_menu.selected_key==FirstQuests.field_key(s):line="농장 위 주민 표시를 눌러 주세요."
			else:line="농장을 눌러 일할 주민을 골라요."
		8:
			var key:=FirstQuests.field_key(s)
			var cycle:Dictionary=s.get("farm_cycles",{}).get(key,{})
			if load_step=="carry":line="첫 곡식을 나르고 있어요."
			elif key.is_empty():line="건설에서 농장을 지어 주세요."
			elif app.model.lookup_building(key).get("data",{}).has("upgrade"):line="농장 공사 후 재배를 이어가요."
			elif ResidentJobs.new(app.model).assigned_to(key).is_empty():line="농장에 주민을 다시 배정해요."
			elif load_step=="ready":line="농부가 첫 곡식을 거두고 있어요."
			elif not cycle.is_empty():line=("씨앗을 심고 있어요" if load_step=="prepare" else "곡식이 자라고 있어요")+"  ·  %d초"%FarmProduction.seconds_left(cycle)
			else:line="농장에서 씨앗을 준비해요."
		9:
			line="한결과 함께 첫 사냥을 떠나요." if app.menu_expanded else "메뉴를 펼치고 ‘사냥’을 눌러요."
	explain_step(current,line)
