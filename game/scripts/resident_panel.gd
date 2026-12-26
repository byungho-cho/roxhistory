class_name ResidentPanel
extends Control
const Skin201=preload("res://scripts/village_ui.gd")
## Assignment state is shared by chief management and building entry bubbles.
var app:Node
var counter_button:DemoButton
var bubbles:Dictionary={}
var waiting_overlay: ColorRect
var assignment_list: VBoxContainer
var assignment_count: Label
var assignment_building := ""
var status_labels:Array[Label]=[]
var status_elapsed:=0.0
const Notice=preload("res://scripts/production_notice126.gd")
var first_draw:=true
var fresh:Array[String]=[]
const JOB_NAMES:={"idle":"미배정","wood":"나무꾼","stone":"석공","farmer":"농부","guard":"보초"}
func _init(owner_app:Node)->void:app=owner_app
func _ready()->void:
	name="ResidentPanel";mouse_filter=Control.MOUSE_FILTER_IGNORE;z_index=4;process_priority=30
	counter_button=app.button(self,"",show_summary);counter_button.name="ResidentCounter";counter_button.z_index=28
	counter_button.custom_minimum_size=Vector2.ZERO
	for state in ["normal","hover","pressed","disabled","focus"]: counter_button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	app.model.changed.connect(refresh_counter)
	refresh_counter()

func refresh_counter() -> void:
	var count: int = app.model.resident_count()
	var capacity: int = app.model.resident_capacity()
	var bounds: Rect2 = app.chrome.slot("residents")
	counter_button.position = bounds.position
	counter_button.size = bounds.size
	counter_button.set_meta("semantic_text","주민 현황 %d/%d"%[count,capacity])

func job_name(job:String)->String:return JOB_NAMES.get(job,"미배정")
func id_at(index:int)->String:
	var ids:=ResidentAdmission.ids(app.model.state)
	return ids[index] if index>=0 and index<ids.size() else ""
func resident_line(index:int)->String:
	var id:=id_at(index);var item:=ResidentJobs.new(app.model).entry(id)
	return "%s · %s · %s"%[display_name(id),job_name(item.job),status(id)]
func display_name(id:String)->String:return "주민 %d"%(int(id.trim_prefix("resident-"))+1)
func status(id:String)->String:
	for actor in app.world.residents:
		if actor.resident_id==id:return actor.work_status()
	return "일을 배정해 주세요"
func icon(job:String)->Texture2D:
	match job:
		"farmer":return preload("res://assets/ui/resources-approved-v001/seeds.png")
		"guard":return preload("res://assets/ui/construction-side-v006/outpost.png")
		"wood","stone":return DemoArt.icon(job)
	return preload("res://assets/ui/resources-approved-v001/resident.png")
func art(parent:Control,texture:Texture2D,dimensions:Vector2)->TextureRect:
	var image:=TextureRect.new();image.texture=texture;image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;image.custom_minimum_size=dimensions;image.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(image);return image
func style_scroll(bar: ScrollBar, vertical: bool) -> void:
	for style_name: String in ["scroll","scroll_focus","grabber","grabber_highlight","grabber_pressed"]:
		var track := style_name.begins_with("scroll")
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color("59401e33") if track else Color("a87336") if style_name == "grabber" else Color("bd8b49")
		skin.set_corner_radius_all(4)
		if not track:
			skin.border_color = Color("e5bd79")
			skin.set_border_width_all(1)
		skin.content_margin_left = 4 if vertical else 8
		skin.content_margin_right = skin.content_margin_left
		skin.content_margin_top = 8 if vertical else 4
		skin.content_margin_bottom = skin.content_margin_top
		bar.add_theme_stylebox_override(style_name,skin)

func content(title:String,subtitle:String,height := 664.0)->VBoxContainer:
	var scroll:ScrollContainer=app.show_modal(title,"",[],false,true,false,Vector2(738 if title=="주민 배정" else 686,height))
	scroll.name="ResidentAssignmentScroll"
	var list:=VBoxContainer.new();list.name="AssignmentContent";list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;list.add_theme_constant_override("separation",14);scroll.add_child(list)
	var text:Label=app.label(list,subtitle,17);text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return list
func card(parent:Control)->HBoxContainer:
	var panel:=PanelContainer.new();parent.add_child(panel)
	var skin:=StyleBoxFlat.new();skin.bg_color=Color(1,.94,.77,.20);skin.border_color=Color("c8a46d");skin.set_border_width_all(1);skin.set_corner_radius_all(5);skin.content_margin_left=10;skin.content_margin_right=10;skin.content_margin_top=12;skin.content_margin_bottom=12;panel.add_theme_stylebox_override("panel",skin)
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",12);panel.add_child(row);return row
func action(parent:Control,text:String,callback:Callable)->DemoButton:
	var button:DemoButton=app.button(parent,text,callback)
	for state in ["normal","hover","pressed","disabled","focus"]:button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var skin := FigmaSlice.new("gold",42)
	skin.name = "AssignmentActionSkin"
	skin.show_behind_parent = true
	button.add_child(skin)
	skin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for color_key in ["font_color","font_hover_color","font_pressed_color","font_disabled_color"]:
		button.add_theme_color_override(color_key,Color("47240e"))
	button.custom_minimum_size=Vector2(80,44)
	return button
func open_slots(job: String, jobs: ResidentJobs) -> Array[String]:
	var slots: Array[String] = []
	if job in ["wood","stone"]:
		for index in maxi(0,jobs.gatherer_limit(job)-jobs.assigned_count(job)):slots.append("")
		return slots
	var kind := "farm" if job == "farmer" else "outpost"
	var buildings: Array = app.model.facilities() if kind == "farm" else app.model.outposts()
	for building in buildings:
		if str(building.get("kind","outpost")) != kind:continue
		var key := kind + ":" + str(building.uid)
		if jobs.assigned_to(key).is_empty():slots.append(key)
	return slots

func waiting(jobs: ResidentJobs) -> Array[String]:
	var ids: Array[String] = []
	for id in ResidentAdmission.ids(app.model.state):
		if jobs.entry(id).job == "idle":ids.append(id)
	return ids

func portrait_for(id: String) -> Texture2D:
	var index := ResidentAdmission.ids(app.model.state).find(id)
	return preload("res://assets/ui/d0010/resident-female-portrait.png") if index % 2 == 0 else preload("res://assets/ui/d0010/resident-male-portrait.png")

func assignment_icon(job: String) -> Texture2D:
	match job:
		"wood": return preload("res://assets/ui/d0009/resource-wood.png")
		"stone": return preload("res://assets/ui/d0009/resource-stone.png")
		"farmer": return preload("res://assets/ui/resource-bars/corn.png")
	return icon(job)

func assignment_slot(parent: Control, callback: Callable, texture: Texture2D, rect: Rect2, caption: String, state := "occupied") -> DemoButton:
	var button:DemoButton=app.button(parent,"",callback)
	var seated:=state=="occupied"
	var open:=state=="open"
	button.custom_minimum_size=Vector2(78,71 if seated else 66)
	button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var fill:=Color("183432") if open else Color("304944")
	var border:=Color("759e8c") if open else Color("ad935f")
	for k in ["normal","hover","pressed","focus","disabled"]:
		var hot:bool=k in ["hover","pressed","focus"]
		button.add_theme_stylebox_override(k,Skin201.plate(fill.lightened(.06) if hot else fill,Skin201.GOLD if hot else border,10))
	var picture:TextureRect=app.picture(button,texture,rect)
	picture.name="Portrait"
	if open:
		picture.modulate=Color(1.42,1.78,1.68,.85)
		Skin201.label_on(button,"+",Rect2(45,1,18,23),18,Skin201.GOLD,true)
	var caption_label:=Skin201.label_on(button,caption,Rect2(0,34 if seated else 40,78,20),13,Skin201.IVORY,true)
	caption_label.name="ResidentCaption"
	button.accessibility_name=caption
	return button

func add_delivery_label(parent:Control,id:String)->void:
	var line:Label=app.label(parent,"",11)
	line.name="DeliveryStatus"
	line.position=Vector2(0,71)
	line.size=Vector2(78,34)
	line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	line.set_meta("resident_id",id)
	status_labels.append(line)
	update_delivery_label(line)

func update_delivery_label(line:Label)->void:
	if line.has_meta("role"):
		var job:String=line.get_meta("role")
		var msg:=Notice.work(app.model,job,line.get_meta("building"))
		if msg=="" and line.get_meta("vacant",false):
			msg="이웃 맞이하기" if app.model.family_available() and app.model.resident_count()+app.model.family_visitor_count()<=app.model.resident_capacity() else "업무 변경 가능" if line.get_meta("no_free",false) else "주민 배정 가능"
		if msg=="" and line.get_meta("locked",false):msg="시설 준비 중"
		line.text=msg if not msg.is_empty() else {"wood":"목재 채집","stone":"석재 채집","farmer":"곡식 생산","guard":"마을 경비"}[job]
		line.add_theme_color_override("font_color",Skin201.MUTED if msg.is_empty() else Skin201.GOLD)
		return
	var id:String=line.get_meta("resident_id")
	var item:=ResidentJobs.new(app.model).entry(id)
	var message:=status(id)
	var warning:=message=="창고 가득"
	if not item.cargo.is_empty():
		var resource:String={"wood":"목재","stone":"석재","grain":"곡식"}[item.cargo.kind]
		warning=ResourceStorage.room(app.model,item.cargo.kind)==0
		var goods:="%s %d"%[resource,item.cargo.amount]
		if line.name=="DeliveryStatus":message=goods+"\n"+message
		else:message="창고 가득" if warning else "운반 중"
	elif item.job=="farmer":
		var key:String=item.get("building","")
		var stop:=Notice.work(app.model,"farmer",key)
		var phase:String=FarmProduction.entry(app.model,key).phase
		if not stop.is_empty():
			warning=true
			message="수확 보류" if stop=="곡식 창고 가득" else stop
		elif phase=="grow":message="성장 중"
	elif item.job=="guard" and message.length()>6:message="이동 중"
	if line.name!="DeliveryStatus" and message.length()>6:message=message.replace("자원으로 ","").replace("자원·경로 대기","채집 대기").replace("작업 준비 중","작업 준비")
	if line.text!=message:
		line.text=message
		line.add_theme_color_override("font_color",Color("ffba93") if warning else Color("b1d8c9"))

func show_summary(_page:int=0)->void:
	if app.screen!="play" or not app.application_active or app.world_map_open:return
	open_assignment_panel()

func open_assignment_panel(key := "") -> void:
	close_waiting()
	assignment_building = key
	first_draw=true
	fresh.clear()
	var heading_text := "주민 배정"
	if not key.is_empty():
		heading_text = BuildingWorkflow.building_name(key.get_slice(":",0)) + " · 주민 배정"
	var list := content(heading_text,"",498.0 if key.is_empty() else 231.0)
	assignment_list = list
	var header: HBoxContainer = list.get_parent().get_parent().get_node("ModalHeader")
	var heading := header.find_child("ModalTitle",true,false) as Label
	var spacer := Control.new()
	spacer.custom_minimum_size.x = HudButtons.CLOSE_TARGET
	header.add_child(spacer)
	header.move_child(spacer,0)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Skin201.frame(header.get_parent().get_parent(),SharedPopupArt.INSET)
	Skin201.header_skin(header,heading)
	SharedPopupArt.update_header_title(heading)
	var count: Label = list.get_child(0)
	assignment_count = count
	count.add_theme_font_override("font",FigmaArt.BODY)
	count.add_theme_font_size_override("font_size",14)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_theme_constant_override("separation",6)
	count.reparent(header,false)
	header.move_child(count,header.get_node("ModalClose").get_index())
	count.add_theme_color_override("font_color",Skin201.GOLD)
	count.custom_minimum_size=Vector2(182,32)
	count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	count.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var rim:=Skin201.plate(Skin201.TILE,Color("9b8153"),9)
	rim.content_margin_left=12
	rim.content_margin_right=12
	count.add_theme_stylebox_override("normal",rim)
	count.autowrap_mode=TextServer.AUTOWRAP_OFF
	spacer.custom_minimum_size.x=3
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	refresh_assignment_panel()

func refresh_assignment_panel() -> void:
	if not is_instance_valid(assignment_list) or not is_instance_valid(app.overlay) or not app.overlay.is_ancestor_of(assignment_list):
		return
	close_waiting()
	status_labels.clear()
	var list := assignment_list
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var jobs := ResidentJobs.new(app.model)
	var ids := ResidentAdmission.ids(app.model.state)
	var key := assignment_building
	var scoped := not key.is_empty()
	var building: Dictionary = app.model.lookup_building(key) if scoped else {}
	var scoped_job: String = ResidentJobs.BUILDING_JOBS.get(building.get("kind",""),"")
	var assigned := jobs.assigned_ids(key)
	var limit := jobs.gatherer_limit(scoped_job) if scoped_job in ["wood","stone"] else 1
	var free:=waiting(jobs)
	var total:=ids.size()
	assignment_count.text="배정 %d/%d    ·    대기 %d명"%[assigned.size() if scoped else total-free.size(),limit if scoped else total,free.size()]
	if not scoped:
		var room:int=app.model.resident_capacity()-total
		assignment_count.text+="   ·   빈자리 %d명"%room
		if app.model.family_available():assignment_count.text+="   ·   방문 %d명"%app.model.family_visitor_count()+(" (움집 확장)" if room<app.model.family_visitor_count() else "")
	var visible_jobs: Array = [scoped_job] if scoped else ["wood","stone","farmer","guard"]
	var animated:bool=not app.reduced_ui_motion()
	for job: String in visible_jobs:
		if job.is_empty():continue
		var active:Array[String]=[]
		for id in ids:
			if jobs.entry(id).job==job and (not scoped or assigned.has(id)):active.append(id)
		var vacant:=available_slots(job,jobs,key)
		var capacity:=active.size()+vacant.size()
		var can_work:=not vacant.is_empty() and not free.is_empty()
		var band:=PanelContainer.new()
		band.name="Row_"+job
		var rim:=Color("8e7952") if can_work else Color("3d5652")
		var skin:=Skin201.plate(Color("243f3c") if can_work else (Color("1e3332") if capacity else Color("182b2a")),rim,10)
		skin.content_margin_left=14
		skin.content_margin_right=14
		band.add_theme_stylebox_override("panel",skin)
		band.custom_minimum_size.y=106 if scoped else 85
		list.add_child(band)
		if animated and first_draw:Skin201.rise(band,.021*list.get_child_count())
		var row:=HBoxContainer.new()
		row.add_theme_constant_override("separation",11)
		band.add_child(row)
		var identity:=Control.new()
		identity.custom_minimum_size=Vector2(167,72)
		identity.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		row.add_child(identity)
		Skin201.role_medallion(identity,Skin201.BRASS if capacity else Color("728582"))
		var resource:TextureRect=app.picture(identity,assignment_icon(job),Rect2(5,15,42,42))
		if not capacity:resource.modulate=Color(.82,.84,.84,.76)
		Skin201.label_on(identity,job_name(job),Rect2(63,9,67,28),18,Skin201.IVORY if capacity else Skin201.MUTED)
		if capacity:
			Skin201.label_on(identity,"%d/%d"%[active.size(),capacity],Rect2(124,10,40,26),14,Skin201.GOLD,true)
		var job_info:=Skin201.label_on(identity,"",Rect2(63,38,104,23),12,Skin201.MUTED)
		job_info.set_meta("role",job)
		job_info.set_meta("vacant",capacity>0 and active.is_empty())
		job_info.set_meta("locked",capacity==0)
		job_info.set_meta("no_free",free.is_empty())
		var info_key:=key
		if job=="farmer" and not scoped and capacity==1:
			info_key=vacant[0] if active.is_empty() else str(jobs.entry(active[0]).get("building",""))
		job_info.set_meta("building",info_key)
		status_labels.append(job_info)
		update_delivery_label(job_info)
		var rule:=ColorRect.new()
		rule.color=Color("9ab6a738")
		rule.custom_minimum_size=Vector2(1,48)
		rule.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		row.add_child(rule)
		if not capacity:
			var blocked:=HBoxContainer.new()
			blocked.add_theme_constant_override("separation",9)
			blocked.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			blocked.alignment=BoxContainer.ALIGNMENT_CENTER
			row.add_child(blocked)
			art(blocked,preload("res://era_art/era-lock.png"),Vector2(23,23))
			var building_name:String={"wood":"제재소","stone":"채석장","farmer":"농장","guard":"초소"}[job]
			var pending_kind:String={"wood":"wood_store","stone":"stone_store","farmer":"farm","guard":"outpost"}[job]
			var text:=building_name+" 건설 후 배정"
			if app.model.pending_construction_count(pending_kind)>0:text=building_name+" 완공 후 배정"
			elif job=="guard" and app.model.chief_level()<BuildingRules.REQUIRED_HQ["outpost"]:text="촌장집 Lv.%d 이후 초소 건설"%int(BuildingRules.REQUIRED_HQ["outpost"])
			elif job=="farmer" and not app.model.built_count():text="주민 움집을 지은 뒤 농장 건설"
			var notice:Label=app.label(blocked,text,14,Skin201.MUTED)
			notice.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			continue
		var rail:=ScrollContainer.new()
		rail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		rail.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		rail.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
		rail.custom_minimum_size.y=76
		rail.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		style_scroll(rail.get_h_scroll_bar(),false)
		row.add_child(rail)
		var slots:=HBoxContainer.new()
		slots.add_theme_constant_override("separation",8)
		slots.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		slots.size_flags_vertical=Control.SIZE_EXPAND_FILL
		slots.alignment=BoxContainer.ALIGNMENT_BEGIN
		rail.add_child(slots)
		for id in active:
			var target:=str(jobs.entry(id).get("building",""))
			var slot:=assignment_slot(slots,show_waiting.bind(job,target,id),portrait_for(id),Rect2(17,1,44,39),display_name(id))
			slot.name="Assigned_"+id
			slot.accessibility_name=display_name(id)+" 교체 또는 배정 해제"
			var status_line:=Skin201.label_on(slot,"",Rect2(1,51,76,17),11,Color("a6d9c1"),true)
			status_line.set_meta("resident_id",id)
			status_labels.append(status_line)
			update_delivery_label(status_line)
			if animated and id in fresh:
				Skin201.seat(slot.get_node("Portrait"))
		for target in vacant:
			var add_btn:=assignment_slot(slots,open_vacancy.bind(job,target),preload("res://assets/ui/d0010/slot-silhouette.png"),Rect2(24,9,27,27),"주민 추가","open")
			add_btn.accessibility_name=job_name(job)+" 주민 추가"
			add_btn.set_meta("vacancy",job)
			if free.is_empty():add_btn.modulate=Color(.85,.86,.86,.76)
		var action_button:DemoButton
		if can_work:
			action_button=app.button(row,"자동 배정",auto_assign.bind(job,key))
			action_button.name="AutoAssign"
			Skin201.action(action_button)
		elif active.size()==1:
			var owner:=active[0]
			var target:=str(jobs.entry(owner).get("building",""))
			action_button=app.button(row,"교체 · 해제" if not free.is_empty() else "배정 관리",show_waiting.bind(job,target,owner))
			Skin201.action(action_button,true)
		else:
			var guide_text:Label=app.label(row,"대기 주민 없음" if not vacant.is_empty() else "초상화로 관리",13,Skin201.MUTED)
			guide_text.custom_minimum_size=Vector2(110,44)
			guide_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			guide_text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			continue
		action_button.custom_minimum_size=Vector2(110,44)
		action_button.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	first_draw=false
	fresh.clear()

func open_vacancy(job:String,target:String)->void:
	var available:=waiting(ResidentJobs.new(app.model))
	if available.size()==1 and not app.tutorial.active() and ResidentJobs.new(app.model).entry(available[0]).cargo.is_empty():
		assign_waiting(job,target,available[0])
		return
	show_waiting(job,target)

func next_unlock_level(job: String) -> int:
	if job in ["wood","stone"]:
		var capacity := ResidentJobs.new(app.model).gatherer_limit(job)
		return capacity+1 if capacity>0 else 0
	if job == "guard" and app.model.chief_level() < BuildingRules.REQUIRED_HQ["outpost"]:
		return BuildingRules.REQUIRED_HQ["outpost"]
	var level: int = app.model.chief_level()
	if job == "farmer" and level < 1: return 1
	if job == "farmer" and app.model.built_count() > 0 and level < 3:
		var farms: int = app.model.pending_construction_count("farm")
		for building in app.model.facilities():
			if building.kind == "farm": farms += 1
		if farms >= level: return level+1
	return 0

func available_slots(job: String, jobs: ResidentJobs, key: String) -> Array[String]:
	var slots := open_slots(job,jobs)
	if key.is_empty(): return slots
	var scoped: Array[String] = []
	if job in ["wood","stone"]:
		for slot in slots: scoped.append(key)
	elif slots.has(key):
		scoped.append(key)
	return scoped

func unlock_hint(job: String) -> String:
	if job in ["wood","stone"]:
		var store := ResourceStorage.building(app.model,job)
		if store.is_empty(): return "건설 후 해제"
		if int(store.get("level",1)) < 4:
			return "%s Lv.%d에서 자리가 하나 더 열려요." % [BuildingWorkflow.building_name(store.kind),int(store.get("level",1))+1]
	if job == "farmer":
		var level: int = app.model.chief_level()
		if level < 1:return "촌장집 Lv.1과 주민 움집을 갖추고 농장을 지어 주세요."
		if app.model.built_count() == 0:return "주민 움집을 지으면 농장을 지을 수 있어요."
		var farms: int = app.model.pending_construction_count("farm")
		for building in app.model.facilities():
			if building.kind == "farm":farms += 1
		if farms < mini(3,level):return "농장을 완공하면 자리가 열려요."
		if level < 3:return "촌장집 Lv.%d에서 농장 한도가 늘어요." % (level+1)
	if job == "guard":
		var level := int(BuildingRules.REQUIRED_HQ["outpost"])
		if app.model.chief_level() < level:return "촌장집 Lv.%d에서 초소를 지을 수 있어요." % level
		if app.model.outposts().size() < 3:return "초소를 완공하면 자리가 열려요."
	return ""

func close_waiting() -> void:
	if is_instance_valid(waiting_overlay):
		app.stop_popup_openings(waiting_overlay)
		waiting_overlay.hide()
		waiting_overlay.queue_free()
		waiting_overlay = null
		if is_instance_valid(assignment_list) and assignment_list.is_inside_tree():
			assignment_list.get_parent().get_parent().get_parent().show()

func show_waiting(job: String, target: String, occupant := "") -> void:
	if not app.application_active or not is_instance_valid(app.overlay):return
	var jobs := ResidentJobs.new(app.model)
	if occupant.is_empty() and not available_slots(job,jobs,assignment_building).has(target):
		app.toast("열린 작업 자리가 없어요.")
		return
	close_waiting()
	waiting_overlay = ColorRect.new()
	waiting_overlay.color = Color(0,0,0,.12)
	if is_instance_valid(assignment_list) and assignment_list.is_inside_tree():
		assignment_list.get_parent().get_parent().get_parent().hide()
	waiting_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	app.overlay.add_child(waiting_overlay)
	waiting_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var free_ids:=waiting(jobs)
	var changing:=not occupant.is_empty()
	# Keep short rows compact while preserving the same left edge as candidates are added.
	var content_width:=90.*free_ids.size()-12.+(126. if changing else 0.)
	var preferred:=532. if free_ids.is_empty() else clampf(content_width+64.,402. if changing else 332.,532.)
	var width:=minf(preferred,app.w-2*app.safe.x-22.)
	var cargo:=false
	for id in free_ids:
		if not jobs.entry(id).cargo.is_empty():cargo=true
	var panel_height:float=(294. if changing else 232.)+(42. if cargo else 0.)
	if free_ids.is_empty():panel_height=212.
	var height:=minf(panel_height,app.h-2*app.safe.y-24.)
	var panel:PanelContainer=app.box(waiting_overlay,Rect2((app.w-width)*.5,(app.h-height)*.5,width,height))
	app.animate_popup(panel)
	Skin201.frame(panel,26)
	var list:VBoxContainer=app.column(panel,10)
	var header:=HBoxContainer.new()
	header.add_theme_constant_override("separation",10)
	list.add_child(header)
	art(header,assignment_icon(job),Vector2(37,37))
	var title:Label=app.label(header,job_name(job)+(" 관리" if changing else " 배정"),22)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	SharedPopupArt.header_title(title)
	Skin201.corner(panel,HudButtons.create_modal_close(header,close_waiting,"CloseWaiting"))
	Skin201.header_text(title)
	var info:="일할 주민을 선택하세요."
	if changing:info="새로 일할 주민을 선택한 뒤 교체하세요."
	if free_ids.is_empty():
		info="대기 중인 주민이 없어요. 다른 일터에서 배정을 해제해 주세요." if app.model.resident_count()>0 else "움집에 주민을 먼저 맞이해 주세요."
		if changing:info=display_name(occupant)+" 근무 중   ·   교체할 대기 주민이 없어요."
	var message:Label=app.label(list,info,15,Skin201.MUTED)
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if not free_ids.is_empty():
		var rail:=ScrollContainer.new()
		rail.custom_minimum_size.y=121 if cargo else 83
		rail.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		style_scroll(rail.get_h_scroll_bar(),false)
		list.add_child(rail)
		var slots:=HBoxContainer.new()
		slots.alignment=BoxContainer.ALIGNMENT_BEGIN
		slots.add_theme_constant_override("separation",12)
		slots.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		rail.add_child(slots)
		if changing:
			var current:=Control.new()
			current.custom_minimum_size=Vector2(114,74)
			current.mouse_filter=Control.MOUSE_FILTER_IGNORE
			var line:=HBoxContainer.new()
			line.add_theme_constant_override("separation",12)
			list.add_child(line)
			line.add_child(current)
			rail.reparent(line,false)
			line.alignment=BoxContainer.ALIGNMENT_BEGIN
			rail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			app.picture(current,portrait_for(occupant),Rect2(17,2,46,43))
			Skin201.label_on(current,display_name(occupant),Rect2(0,44,80,23),14,Skin201.MUTED,true)
			current.draw.connect(func():
				current.draw_arc(Vector2(40,24),23.,0.,TAU,40,Skin201.BRASS,1.5,true)
				current.draw_polyline(PackedVector2Array([Vector2(91,27),Vector2(100,35),Vector2(91,43)]),Skin201.GOLD,2.5,true))
		var selected:=[""]
		var replace:DemoButton
		if changing:
			var actions:=HBoxContainer.new()
			actions.alignment=BoxContainer.ALIGNMENT_CENTER
			actions.add_theme_constant_override("separation",14)
			list.add_child(actions)
			add_release(actions,occupant)
			replace=app.button(actions,"교체",func():select_waiting(job,target,str(selected[0]),occupant))
			replace.name="ConfirmSwap"
			Skin201.action(replace)
			replace.custom_minimum_size=Vector2(154,44)
			replace.disabled=true
		for id in free_ids:
			var callback:=select_waiting.bind(job,target,id,occupant)
			if changing:callback=choose_replacement.bind(id,selected,replace,slots)
			var slot:=assignment_slot(slots,callback,portrait_for(id),Rect2(15,0,48,44),display_name(id),"picker")
			slot.set_meta("resident_id",id)
			slot.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
			if not jobs.entry(id).cargo.is_empty():add_delivery_label(slot,id)
	else:
		var actions:=HBoxContainer.new()
		actions.alignment=BoxContainer.ALIGNMENT_CENTER
		actions.size_flags_vertical=Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
		list.add_child(actions)
		if changing:add_release(actions,occupant)
		else:
			var back:DemoButton=app.button(actions,"주민 배정 보기",func():close_waiting();show_summary())
			Skin201.action(back)
			back.custom_minimum_size=Vector2(174,44)

func add_release(actions:Control,occupant:String)->void:
	var release:DemoButton=app.button(actions,"배정 해제",unassign_resident.bind(occupant))
	release.name="UnassignResident"
	Skin201.action(release,true)
	release.custom_minimum_size=Vector2(154,44)

func choose_replacement(id: String, selected: Array, replace: DemoButton, slots: HBoxContainer) -> void:
	selected[0] = id
	replace.disabled = false
	for slot: DemoButton in slots.get_children():
		var is_selected: bool = slot.get_meta("resident_id") == id
		var face:=Skin201.plate(Color("75502a") if is_selected else Color("2b4442"),Skin201.GOLD if is_selected else Color("718b82"),9)
		for key in ["normal","hover","pressed","focus"]:slot.add_theme_stylebox_override(key,face)
		slot.get_node("ResidentCaption").add_theme_color_override("font_color",Skin201.IVORY)
		if is_selected and not app.reduced_ui_motion():
			for visual in slot.get_children():
				if visual is TextureRect and visual.visible:Skin201.seat(visual)

func select_waiting(job: String, target: String, id: String, occupant: String) -> void:
	if occupant.is_empty():
		assign_waiting(job,target,id)
		return
	var jobs := ResidentJobs.new(app.model)
	if jobs.replace_assignment(occupant,id,job,target):
		fresh.append(id)
		refresh_assignment_panel()
		app.audio.cue("select")
	else:
		app.toast("주민이나 작업 자리 상태가 바뀌었어요.")

func unassign_resident(id: String) -> void:
	if ResidentJobs.new(app.model).assign(id,"idle"):
		refresh_assignment_panel()
	else:app.toast("주민 배정을 해제할 수 없어요.")

func assign_waiting(job: String, target: String, id: String) -> void:
	var jobs := ResidentJobs.new(app.model)
	if not waiting(jobs).has(id) or not available_slots(job,jobs,assignment_building).has(target):
		refresh_assignment_panel()
		app.toast("주민이나 작업 자리 상태가 바뀌었어요.")
		return
	if jobs.assign(id,job,target):
		fresh.append(id)
		refresh_assignment_panel()
		app.audio.cue("select")
	else:app.toast("주민과 일터를 다시 확인해 주세요.")

func auto_assign(job: String, key: String) -> void:
	var jobs := ResidentJobs.new(app.model)
	var assigned := 0
	var ids := waiting(jobs)
	var slots := available_slots(job,jobs,key)
	if slots.is_empty():app.toast("열린 작업 자리가 없어요.");return
	if ids.is_empty():app.toast("미배정 주민이 없어요.");return
	for i in mini(ids.size(),slots.size()):
		if not waiting(jobs).has(ids[i]) or not available_slots(job,jobs,key).has(slots[i]):break
		if not jobs.assign(ids[i],job,slots[i]):break
		fresh.append(ids[i])
		assigned += 1
	refresh_assignment_panel()
	if assigned:app.audio.cue("select")
	else:app.toast("배정할 수 없어요. 주민과 일터를 확인해 주세요.")
func show_assignment(index:int,selected_job:String="",selected_building:String="")->void:
	var id:=id_at(index)
	if id.is_empty():show_summary();return
	var jobs:=ResidentJobs.new(app.model);var item:=jobs.entry(id)
	if selected_job.is_empty():selected_job=str(item.job);selected_building=str(item.get("building",""))
	var list:=content("일 선택",display_name(id))
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",8);list.add_child(row)
	for job in ["wood","stone","farmer","guard","idle"]:
		var choice:String=job
		var button:=action(row,"",func():show_assignment(index,choice,""));button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button.custom_minimum_size=Vector2(0,88)
		button.get_node("AssignmentActionSkin").hide()
		var outline:=StyleBoxFlat.new();outline.bg_color=Color("f6e9c7");outline.border_color=Color("8aa151") if job==selected_job else Color("c8a46d");outline.set_border_width_all(2 if job==selected_job else 1);outline.set_corner_radius_all(4)
		for state in ["normal","hover","pressed","disabled","focus"]:button.add_theme_stylebox_override(state,outline)
		var layout:=VBoxContainer.new();layout.mouse_filter=Control.MOUSE_FILTER_IGNORE;button.add_child(layout);layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art(layout,icon(job),Vector2(42,46))
		var text:Label=app.label(layout,job_name(job),16);text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if selected_job in ["farmer","guard"]:
		var kind:="farm" if selected_job=="farmer" else "outpost"
		app.label(list,"일할 농장 선택" if kind=="farm" else "근무할 초소 선택",21)
		var buildings:Array=app.model.facilities() if kind=="farm" else app.model.outposts();var count:=0
		for building in buildings:
			if str(building.get("kind","outpost"))!=kind:continue
			count+=1;var key:=kind+":"+str(building.uid);var occupant:=jobs.assigned_to(key)
			var entry:=card(list);art(entry,icon(selected_job),Vector2(52,52))
			var text:Label=app.label(entry,("농장" if kind=="farm" else "초소")+" %d · "%count+("배정 가능" if occupant.is_empty() else display_name(occupant)+" 배정됨"),18);text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			var target:=key;var choose:=action(entry,"선택됨" if key==selected_building else "선택",func():show_assignment(index,selected_job,target));choose.disabled=not occupant.is_empty() and occupant!=id
		if count==0:app.label(list,"먼저 해당 건물을 지어 주세요.",18)
		app.label(list,"건물마다 주민 1명",16)
	var confirm:=action(list,"배정하기",func():assign(index,selected_job,selected_building));confirm.name="ConfirmResidentAssignment";confirm.disabled=selected_job in ["farmer","guard"] and selected_building.is_empty()
func assign(index:int,job:String,building:String="")->void:
	if not app.application_active:return
	var jobs := ResidentJobs.new(app.model)
	if job in ["wood","stone"] and jobs.entry(id_at(index)).job != job and jobs.assigned_count(job) >= jobs.gatherer_limit(job):
		app.toast("이 직업의 배정 자리가 가득 찼어요.")
		return
	if jobs.assign(id_at(index),job,building):
		app.close_modal();app.toast("%s · %s"%[display_name(id_at(index)),job_name(job)])
func show_building(key: String) -> void:
	if key == "chief":
		show_summary()
	elif not app.model.lookup_building(key).is_empty() and ResidentJobs.BUILDING_JOBS.has(key.get_slice(":",0)):
		open_assignment_panel(key)

func assignment_menu_open(key: String) -> bool:
	return app.building_menu.visible and app.building_menu.selected_key == key

func building_at_bubble(screen_point: Vector2) -> String:
	if app.choosing_plot:return ""
	var winner: String = ""
	var best := INF
	for key in bubbles:
		var button:DemoButton = bubbles[key]
		if not button.is_visible_in_tree() or button.modulate.a<.30:continue
		var bounds:=button.get_global_rect()
		if not bounds.has_point(screen_point):continue
		var dist:=screen_point.distance_squared_to(bounds.get_center())
		if dist<best:
			winner=key
			best=dist
	return winner

# Resolve the shared padding only. Visible art retains priority over invisible gutters.
func resolve_badges(point:Vector2, bubble:String, sign_key:String, signs:BuildingUpgradeSigns)->String:
	if bubble.is_empty():return sign_key
	if sign_key.is_empty() or bubble==sign_key:return bubble
	var face:Control=bubbles[bubble].get_node("BubbleVisual")
	var disk:=face.get_global_rect()
	var marker:Control=signs.signs[sign_key]
	var arrow:=marker.get_global_rect()
	var art_side:=40.0*clampf(app.world.player.zoom_factor,.78,1.6)
	var visible_sign:=arrow.grow((art_side-arrow.size.x)*.5)
	if disk.has_point(point)!=visible_sign.has_point(point):
		return bubble if disk.has_point(point) else sign_key
	return bubble if point.distance_squared_to(disk.get_center())<=point.distance_squared_to(arrow.get_center()) else sign_key

func roof_badge_center(origin:Vector2,roof_width:float,half:Vector2,occupied:Array[Rect2])->Vector2:
	var pos:=origin
	var limit:=minf(42.,roof_width*.39)
	for box in occupied:
		var delta:=pos-box.get_center()
		var reach:=half+box.size*.5+Vector2(6,5)
		if absf(delta.y)>=reach.y or absf(delta.x)>=reach.x:continue
		# A centred marker clears vertically. Tiny drift around zero must not flip the side.
		if absf(delta.x)<8. and delta.y<=0.:
			pos.y=box.position.y-half.y-5.
			continue
		# Follow the roof ridge, without moving the building or its hit box.
		var push:float=minf(reach.x-absf(delta.x),(reach.y-absf(delta.y))*4.8)
		var dir:=1. if delta.x>=0. else -1.
		pos.x=clampf(pos.x+dir*push,origin.x-limit,origin.x+limit)
	return pos

func open_bubble_assignment(key: String) -> void:
	if assignment_menu_open(key) and not app.choosing_plot and not app.modal:
		if app.tutorial.offer_farmer(key):return
		show_building(key)

# Reflect the current job phase. This never assigns a worker or advances a task.
func update_badge(visual:Panel,staffed:bool,working:bool,emphasized:bool)->void:
	var state:=3 if emphasized else (2 if working else (1 if staffed else 0))
	if visual.get_meta("roster_state",-1)==state:return
	visual.set_meta("roster_state",state)
	var style:=visual.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color=[Color("ebdfc4"),Color("ffedc5"),Color("fff0ce"),Color("fff2ca")][state]
	style.border_color=[Color("947349"),Color("ba8140"),Color("1c715d"),Color("ffc661")][state]
	style.set_border_width_all(2 if state<2 else 3)
	style.shadow_size=2
	style.shadow_offset=Vector2(0,2)
	style.shadow_color=Color("321a1044")
	visual.get_node("Working").visible=working and not emphasized

func _process(_delta:float)->void:
	if not is_instance_valid(app.world):return
	if not status_labels.is_empty():
		status_elapsed+=_delta
		if status_elapsed>=.25:
			status_elapsed=0.
			for i in range(status_labels.size()-1,-1,-1):
				if not is_instance_valid(status_labels[i]):status_labels.remove_at(i)
				else:update_delivery_label(status_labels[i])
	var zoom:float=app.world.player.zoom_factor
	var density:=BuildingUpgradeSigns.detail_amount(zoom)
	if app.modal or (app.choosing_plot and not app.tutorial.active()) or app.screen!="play" or app.world_map_open or app.map_transition_active or (density<.08 and not app.building_menu.visible and not app.tutorial.active()):
		for b in bubbles.values():b.hide()
		return
	var obstacles:=protected_hud_rects()
	for canopy in get_tree().get_nodes_in_group(&"canopies129"):
		if canopy.is_visible_in_tree():
			obstacles.append(canopy.get_global_transform_with_canvas()*canopy.cover_rect)
	var working_ids:Dictionary={}
	for actor in app.world.residents:
		if is_instance_valid(actor) and not actor.waiting_for_space and actor.job_phase in ["harvest","guard","return"]:
			working_ids[actor.resident_id]=true
	var keys:Array[String]=[]
	if app.model.chief_level()>0:keys.append("chief")
	for key in OwnedBuildingUpgrades.keys(app.model):
		if ResidentJobs.BUILDING_JOBS.has(key.get_slice(":",0)):keys.append(key)
	for key in bubbles.keys():
		if not key in keys:bubbles[key].queue_free();bubbles.erase(key)
	var occupied:Array[Rect2]=[]
	var signs:BuildingUpgradeSigns=app.stage.get_node_or_null("BuildingUpgradeSigns") if is_instance_valid(app.stage) else null
	if is_instance_valid(signs) and signs.is_visible_in_tree():
		for sign_key in signs.signs:
			var marker:Control=signs.signs[sign_key]
			if marker.is_visible_in_tree() and sign_key in keys:
				occupied.append(signs.art_rect(sign_key,marker.get_meta("kind"),zoom))
			elif marker.is_visible_in_tree():
				var bounds:=marker.get_global_rect()
				occupied.append(bounds.grow((40.*clampf(zoom,.78,1.6)-bounds.size.x)*.5))
	var sign_jobs:=ResidentJobs.new(app.model)
	var roster:Dictionary={}
	for id in ResidentAdmission.ids(app.model.state):
		var job:Dictionary=app.model.state.get("resident_jobs",{}).get(id,{})
		var slot:String=ResourceStorage.STORE_KINDS.get(job.get("job",""),job.get("building",""))
		if slot!="" and not roster.has(slot):roster[slot]=id
	for key in keys:
		if not bubbles.has(key):
			var target:=key;var button:DemoButton=app.button(self,"",open_bubble_assignment.bind(target));button.name="AssignmentBubble_"+key.replace(":","_")
			var frame:=StyleBoxFlat.new();frame.bg_color=Color("f4e5bf");frame.border_color=Color("aa8348");frame.set_border_width_all(1);frame.set_corner_radius_all(8)
			for state in ["normal","hover","pressed","disabled","focus"]:button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
			button.custom_minimum_size=Vector2(46,44);button.size=button.custom_minimum_size
			var visual:=Panel.new();visual.name="BubbleVisual";visual.mouse_filter=Control.MOUSE_FILTER_IGNORE;visual.add_theme_stylebox_override("panel",frame);visual.size=Vector2(46,44);visual.pivot_offset=Vector2(23,22);button.add_child(visual)
			var portrait:=art(visual,icon("idle"),Vector2.ZERO);portrait.name="AssignmentPortrait";portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);bubbles[key]=button
			var pin:=Panel.new()
			pin.name="Working";pin.position=Vector2(32,30);pin.size=Vector2(13,13)
			pin.mouse_filter=Control.MOUSE_FILTER_IGNORE
			var stone:=StyleBoxFlat.new()
			stone.set_corner_radius_all(7);stone.set_border_width_all(2)
			stone.bg_color=Color("57e3b0");stone.border_color=Color("155649")
			pin.add_theme_stylebox_override("panel",stone)
			visual.add_child(pin)
		var button:DemoButton=bubbles[key]
		var kind:String=key.get_slice(":",0)
		var occupant:String=roster.get(kind if kind in ["wood_store","stone_store"] else key,"")
		var face:TextureRect=button.get_node("BubbleVisual/AssignmentPortrait")
		var hint:bool=key.begins_with("farm:") and is_instance_valid(app.tutorial) and app.tutorial.farm_guided() and FirstQuests.current(app.model.state)==7
		var candidates:Array=waiting(sign_jobs) if hint else []
		var portrait_id:String=candidates[0] if candidates.size()==1 else occupant
		var shown:bool=not portrait_id.is_empty() and key.begins_with("farm:") and is_instance_valid(app.tutorial) and (hint or (key==app.tutorial.farmer_key and occupant==app.tutorial.farmer_id))
		face.texture=portrait_for(portrait_id) if shown or not occupant.is_empty() else icon("idle")
		face.modulate.a=1.0 if key=="chief" or shown or not occupant.is_empty() else .32
		var emphasized := assignment_menu_open(key)
		var important:bool=hint or shown or emphasized or app.tutorial.active()
		var amount:=1. if important else density*lerpf(.8,1.,smoothstep(.78,1.18,zoom))
		button.modulate.a=amount
		update_badge(button.get_node("BubbleVisual"),not occupant.is_empty() or key=="chief",working_ids.has(occupant),emphasized)
		var input_filter := Control.MOUSE_FILTER_STOP if emphasized and not app.choosing_plot else Control.MOUSE_FILTER_IGNORE
		if button.mouse_filter != input_filter:
			button.clear()
			button.mouse_filter = input_filter
		button.get_node("BubbleVisual").scale=Vector2.ONE*(1.0 if emphasized else .5)
		var sprite:Sprite2D=app.world.building_sprite(key)
		button.visible=amount>=.07 and not app.modal and app.screen=="play" and not app.world_map_open and not app.map_transition_active and is_instance_valid(sprite) and sprite.is_visible_in_tree()
		if button.visible:
			var bounds:Rect2=sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(sprite)
			var visual_height:float=44.0*(1.0 if emphasized else .5)
			var origin:=Vector2(bounds.get_center().x,bounds.position.y-visual_height*.5+8)
			var half:=Vector2(23,22)*(1. if emphasized else .5)
			if key.begins_with("farm:"):
				var plot:=sprite.get_parent().get_node_or_null("TemporaryCropVisual") as FarmPlotVisual
				if plot:
					var field_clock:=plot.screen_clock()
					if field_clock.has_area():origin.y=minf(origin.y,field_clock.position.y-half.y-5.)
			var spot:=roof_badge_center(origin,bounds.size.x,half,occupied)
			button.position=spot-Vector2(23,22)
			button.set_meta("roof_anchor",Vector2(bounds.get_center().x,bounds.position.y))
			button.visible=bounds.intersects(Rect2(0,0,app.w,app.h).grow(4)) and not covered(Rect2(spot-half,half*2.).grow(1.),obstacles)
			if button.visible:occupied.append(Rect2(spot-half,half*2.))

func fixed_hud_rects()->Array[Rect2]:
	var rects:Array[Rect2]=[Rect2(VillageHudArt.inset(app),Vector2(312,80)*VillageHudArt.factor(app))]
	for key in ["wood","stone","tokens","residents","diamonds"]:rects.append(app.chrome.slot(key).grow(2))
	rects.append(Rect2(Vector2(app.w-app.safe.x-108,app.safe.y-5),Vector2(116,122)))
	for control in [app.objective.get_parent(),app.map_toggle]:
		if control is Control and is_instance_valid(control) and control.is_visible_in_tree():rects.append(control.get_global_rect())
	for button in app.action_row.get_children():
		if button is Control and button.is_visible_in_tree():rects.append(button.get_global_rect())
	return rects

func protected_hud_rects()->Array[Rect2]:
	var rects:=fixed_hud_rects()
	if is_instance_valid(app.family.bubble) and app.family.bubble.is_visible_in_tree():rects.append(app.family.bubble.get_global_rect())
	for child in app.stage.get_children():
		if child is ConstructionProgress and child.is_visible_in_tree():
			rects.append(child.get_global_rect().grow(6))
			if is_instance_valid(child.cancel_button):rects.append(child.cancel_button.get_global_rect())
	return rects
func hud_occludes(bounds:Rect2)->bool:
	return covered(bounds,protected_hud_rects())
func covered(bounds:Rect2,rectangles:Array[Rect2])->bool:
	for rect in rectangles:
		if rect.intersects(bounds):return true
	return false

func fixed_hud_at(point:Vector2)->bool:
	for rect in fixed_hud_rects():
		if rect.has_point(point):return true
	return false
