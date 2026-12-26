extends Control
const Skin201=preload("res://scripts/village_ui.gd")

const UPDATE_ART := "res://assets/ui/d0020/"
const FINISH_ART := "res://assets/ui/d0021/"
const DESIGN_SIZE := Vector2(652,346)
var app: Node
var kind: String
var current: int
var costs: Dictionary
var confirm: Callable
var instant_confirm: Callable
var art: Control
var unsupported_notice: Label
var notice_fade: Tween
var shortage_items: Dictionary = {}
var shortage_labels: Dictionary = {}
var shortage_motion: Tween
var submission_pending := false
var footer_buttons: Array[DemoButton] = []
var footer_rule: ColorRect
var header_rule: ColorRect
var effects_box: ColorRect
var effects_divider: ColorRect
var capacity_label: Label
const COST_INK := Color("f4e7cc")
const SHORTAGE_INK := Color("ff9981")

func _init(owner: Node, building_kind: String, level: int, cost: Dictionary, callback: Callable, instant_callback := Callable()) -> void:
	app=owner;kind=building_kind;current=level;costs=cost;confirm=callback
	instant_confirm=instant_callback
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	size_flags_vertical=Control.SIZE_EXPAND_FILL

func _ready() -> void:
	art=Control.new()
	art.size=DESIGN_SIZE
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(art)
	resized.connect(fit)
	fit()
	header_rule = rule(Rect2(0,0,652,1))
	rule(Rect2(284,20,1,239))
	footer_rule = rule(Rect2(0,277,652,1))
	var sparkle := Gradient.new()
	sparkle.colors=PackedColorArray([Color(1,.95,.64,.76),Color(1,.77,.30,0)])
	sparkle.add_point(.45,Color(1,.77,.30,.34))
	var ray := GradientTexture2D.new()
	ray.gradient=sparkle
	ray.fill=GradientTexture2D.FILL_RADIAL
	ray.fill_from=Vector2(.5,.5)
	ray.fill_to=Vector2(1,.5)
	var glow_art: TextureRect=app.picture(art,ray,Rect2(27,55,230,175))
	glow_art.stretch_mode=TextureRect.STRETCH_SCALE
	glow_art.modulate.a=.52
	var seal:=Control.new()
	seal.mouse_filter=Control.MOUSE_FILTER_IGNORE
	seal.position=Vector2(142,123)
	seal.draw.connect(func():
		for side in [0.,PI]:
			seal.draw_arc(Vector2.ZERO,95.,side+.12,side+PI-.12,60,Color("ebc78265"),1.2,true)
			seal.draw_arc(Vector2.ZERO,89.,side+.29,side+PI-.29,48,Color("ffcc6630"),1.,true)
		for n in 24:
			var ray_dir:=Vector2.from_angle(n*TAU/24.)
			seal.draw_line(ray_dir*96,ray_dir*(99 if n%3 else 104),Color("e5b16b88"),1.2,true)
		for dir in [-1,1]:Skin201.gleam(seal,Vector2(dir*95,0),6.,Skin201.GOLD))
	art.add_child(seal)
	var fade := create_tween()
	fade.tween_property(glow_art,"modulate:a",1.0,.24)
	fade.tween_property(glow_art,"modulate:a",.56,.66)
	# Match the map's atlas UVs, material, separate contact shadow and Lv.4 crest.
	var stage5:bool=app.model.visual_chief_level()>=5
	var preview:=building_art(art,kind,current+1,stage5,Rect2(37,39,210,144))
	preview.name="UpgradeBuildingPreview"
	if not app.reduced_ui_motion():
		preview.scale=Vector2(.93,.93)
		preview.create_tween().tween_property(preview,"scale",Vector2.ONE,.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var tag:=Panel.new()
	tag.position=Vector2(80,187)
	tag.size=Vector2(124,26)
	tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var ink:=StyleBoxFlat.new()
	ink.bg_color=Color("122d2e")
	ink.border_color=Color("bc995b")
	ink.set_border_width_all(1)
	ink.set_corner_radius_all(13)
	tag.add_theme_stylebox_override("panel",ink)
	art.add_child(tag)
	var caption:=FigmaArt.text(tag,"Lv. %d  완성 모습"%(current+1),Rect2(0,-1,124,26),14,FigmaArt.BODY,Color("f9df9e"),false)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	FigmaArt.text(art,"Lv. %d" % current,Rect2(308,24,86,38),27,FigmaArt.BODY,Color("c8dcd6"),false)
	app.picture(art,preload(FINISH_ART+"upgrade-level-arrow-gold-right.svg"),Rect2(392,28,36,36))
	FigmaArt.text(art,"Lv. %d"%(current+1),Rect2(445,24,122,40),31,FigmaArt.BODY,Color("ffdb88"),false)
	var detail := ""
	match kind:
		"chief":
			if current==4:detail="고조선 개막  ·  4-10 승리 필요" if not app.model.state.get("hunt_ch1_completed",{}).get("ch4-10",false) else "고조선 개막  ·  4-10 승리 완료"
			elif current>=5:detail="일반 건물 승급 상한  Lv.%d → Lv.%d"%[current,current+1]
			elif current < DemoConfig.MAX_RESIDENT_HOMES:
				detail = "건설 가능 움집"
		"hut":
			var limits := [1,2,3,5]
			if current<limits.size():detail = "주민 수용  %d → %d" % [limits[current-1],limits[current]]
		"wood_store","stone_store","farm":
			detail = "저장 한도  %d → %d" % [BuildingRules.storage(kind,current),BuildingRules.storage(kind,current+1)]
			if kind!="farm" and current<4:detail+="\n주민 배정  %d → %d"%[current,current+1]
	var unlocks: Array[String] = []
	if kind=="chief":
		for building: String in BuildingRules.REQUIRED_HQ:
			if BuildingRules.REQUIRED_HQ[building]==current+1: unlocks.append(building)
	if not detail.is_empty() or not unlocks.is_empty():
		FigmaArt.text(art,"업그레이드 효과",Rect2(308,82,242,21),17,FigmaArt.BODY,Color("f4e7cc"),false)
		var group := ColorRect.new()
		effects_box = group
		group.color=Color.TRANSPARENT
		group.position=Vector2(304,122)
		group.size=Vector2(348,(58.0 if not detail.is_empty() else 0.0)+(81.0 if not unlocks.is_empty() else 0.0))
		group.mouse_filter=Control.MOUSE_FILTER_IGNORE
		art.add_child(group)
		var inset:=Panel.new()
		inset.mouse_filter=Control.MOUSE_FILTER_IGNORE
		inset.add_theme_stylebox_override("panel",Skin201.plate(Skin201.TILE,Skin201.LINE,10))
		group.add_child(inset)
		inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if kind=="hut":
			var places:=[1,2,3,5]
			group.size.y=116
			Skin201.label_on(group,"주민 수용",Rect2(19,11,144,28),16,Skin201.IVORY)
			var addition:=Skin201.label_on(group,"+%d명"%(places[current]-places[current-1]),Rect2(244,12,74,26),16,Color("ffde99"),true)
			addition.add_theme_stylebox_override("normal",Skin201.plate(Color("324136"),Color("b38a57"),8))
			if not app.reduced_ui_motion():Skin201.rise(addition,.1)
			for stage in 2:
				var f:int=places[current-1+stage]
				var w:=minf(29.,93./f)
				for n in f:
					var tick:=Panel.new()
					tick.mouse_filter=Control.MOUSE_FILTER_IGNORE
					tick.add_theme_stylebox_override("panel",Skin201.plate(Color("9fb6ac") if stage==0 else Skin201.GOLD,Color.TRANSPARENT,2))
					tick.position=Vector2((67 if stage==0 else 281)+(n-f*.5)*w+1,98)
					tick.size=Vector2(w-2,4)
					group.add_child(tick)
					if not app.reduced_ui_motion():Skin201.rise(tick,.05+.15*stage+.05*n)
			Skin201.label_on(group,"%d명"%places[current-1],Rect2(18,48,98,46),26,Color("bcd3ce"),true)
			app.picture(group,preload(FINISH_ART+"upgrade-level-arrow-gold-right.svg"),Rect2(151,55,37,34))
			Skin201.label_on(group,"%d명"%places[current],Rect2(232,48,98,46),29,Skin201.GOLD,true)
		elif not detail.is_empty():
			FigmaArt.text(group,detail,Rect2(14,0,320,58),17,FigmaArt.BODY,Color("f4e7cc"),false)
		if kind=="chief" and current<4 and not detail.is_empty():
			capacity_label = FigmaArt.text(group,"%d채 → %d채"%[current,current+1],Rect2(230,0,104,58),17,FigmaArt.BODY,Color("f4e7cc"),false)
			capacity_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		if not unlocks.is_empty():
			var y := 8.0
			if not detail.is_empty():
				effects_divider = rule(Rect2(14,58,320,1),group)
				y += 58.0
			FigmaArt.text(group,"신규 건설",Rect2(14,y,244,19),17,FigmaArt.BODY,Color("f4e7cc"),false)
			for i in unlocks.size():
				var pitch:=minf(142.,320./unlocks.size())
				building_art(group,unlocks[i],1,current+1>=5,Rect2(14+i*pitch,y+26,40,38))
				Skin201.label_on(group,BuildingWorkflow.building_name(unlocks[i]),Rect2(61+i*pitch,y+26,pitch-47,38),15,Skin201.IVORY)
	if kind=="chief" and current==4 and not ResourceStorage.capacity_hint(app.model,costs).is_empty():
		var top:=185
		for need in ResourceStorage.expansion_needs(app.model,costs):
			var row:=Button.new()
			row.name="Prerequisite_"+need.kind
			row.position=Vector2(304,top)
			row.size=Vector2(348,40)
			row.text="%s    Lv.%d / %d      %s"%[need.name,need.level,need.target,"완료" if need.ok else "바로가기  ›"]
			row.disabled=need.ok
			row.tooltip_text="확장 조건을 충족했어요." if need.ok else "%s Lv.%d까지 확장해 주세요."%[need.name,need.target]
			row.add_theme_font_override("font",VillageHudArt.font())
			row.add_theme_font_size_override("font_size",17)
			for style in ["normal","hover","pressed","disabled","focus"]:
				row.add_theme_stylebox_override(style,Skin201.plate(Color("213c39") if need.ok else Color("503922") if style=="normal" else Color("79522e"),Color("56897a") if need.ok else Color("d9a358"),8,1))
				row.add_theme_color_override("font_color" if style=="normal" else "font_"+style+"_color",Color("a8e4be") if need.ok else Color("ffe5aa"))
			row.pressed.connect(_guide_store.bind(need.kind))
			art.add_child(row)
			top+=45
	var cost_row := HBoxContainer.new()
	cost_row.position = Vector2(0,238)
	cost_row.size = Vector2(284,32)
	cost_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_row.add_theme_constant_override("separation",18)
	art.add_child(cost_row)
	for resource in ["wood","stone"]:
		var item := HBoxContainer.new()
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost_row.add_child(item)
		var icon: TextureRect = app.picture(item,DemoArt.icon(resource),Rect2(0,0,32,32))
		icon.custom_minimum_size = Vector2(32,32)
		var amount := FigmaArt.text(item,str(costs.get(resource,0)),Rect2(0,0,0,32),18,FigmaArt.BODY,Color("f4e7cc"),false)
		amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_shortage_art(item,amount,resource)
	var seconds := int(app.model.building_duration(current+1,kind))
	var time := "%d초" % seconds if seconds<60 else "%d분" % (seconds/60)
	if seconds>=3600:time="%d시간"%[seconds/3600]+("%d분"%[(seconds%3600)/60] if seconds%3600!=0 else "")
	action(Rect2(282,300,176,44),"즉시 업그레이드",str(BuildingRules.INSTANT_DIAMOND_COST),preload(UPDATE_ART+"diamond-premium-illustrated.png"),true)
	action(Rect2(476,300,176,44),"업그레이드",time,preload(UPDATE_ART+"hourglass-teal-amber-illustrated.png"),false)
	unsupported_notice=FigmaArt.text(art,"",Rect2(0,300,272,44),14,FigmaArt.BODY,Color("f4e7cc"))
	unsupported_notice.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	unsupported_notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	unsupported_notice.modulate.a=0.0
	refresh_cost_ink()
	app.model.changed.connect(refresh_cost_ink)
	fit()

func _guide_store(kind:String)->void:
	var host=app
	host.close_modal()
	host.call_deferred("guide_store",kind)

func add_shortage_art(item: Control, amount: Label, resource: String) -> void:
	var badge := Label.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_override("font",VillageHudArt.font())
	badge.add_theme_font_size_override("font_size",13)
	badge.add_theme_color_override("font_color",Color("fff2d4"))
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("9f3325")
	fill.set_border_width_all(1)
	fill.border_color=Color("fa9374")
	fill.set_corner_radius_all(5)
	badge.add_theme_stylebox_override("normal",fill)
	art.add_child(badge)
	var align := func():
		var at: Vector2 = art.get_global_transform().affine_inverse()*item.get_global_transform().origin
		badge.position = at+Vector2(0,-22)
		badge.set_meta("rest_x",badge.position.x)
		badge.size = Vector2(item.size.x,18)
	item.item_rect_changed.connect(align)
	align.call_deferred()
	shortage_items[resource] = amount
	shortage_labels[resource] = badge

func resource_deficit(resource: String) -> int:
	return int(costs.get(resource,0))-int(app.model.state.get(resource,0))

func refresh_cost_ink() -> void:
	if submission_pending or not can_process(): return
	var prereq:=kind=="chief" and current==4 and not ResourceStorage.capacity_hint(app.model,costs).is_empty()
	for resource: String in shortage_items:
		var amount: Label = shortage_items[resource]
		var missing := resource_deficit(resource)
		var required := int(costs.get(resource,0))
		amount.text = "%d/%d"%[required-missing,required] if required>0 else "0"
		amount.add_theme_color_override("font_color",SHORTAGE_INK if missing>0 and not prereq else COST_INK)
		var badge: Label = shortage_labels[resource]
		var limited:=required>ResourceStorage.capacity(app.model,resource)
		badge.text = "한도 부족" if limited else ("%d 부족"%missing if missing>0 else "")
		badge.visible = (limited or missing>0) and not prereq
		amount.add_theme_font_size_override("font_size",12 if amount.text.length()>10 else 16)
	var lacks:=not ResourceStorage.capacity_hint(app.model,costs).is_empty() or resource_deficit("wood")>0 or resource_deficit("stone")>0
	for b in footer_buttons:
		if b.has_meta("lacks_material") and b.get_meta("lacks_material")==lacks:continue
		b.set_meta("lacks_material",lacks)
		for style in ["normal","hover","pressed","focus"]:
			b.add_theme_stylebox_override(style,Skin201.plate(Color("243331") if style=="pressed" else Color("30403d"),Color("66746b"),9) if lacks else b.get_meta(style))
		for node in b.get_children():
			if node is Label:node.add_theme_color_override("font_color",Skin201.MUTED if lacks else node.get_meta("ready_ink"))
		b.queue_redraw()

func play_shortage() -> bool:
	refresh_cost_ink()
	if ResourceStorage.capacity_hint(app.model,costs).is_empty() and resource_deficit("wood")<=0 and resource_deficit("stone")<=0: return false
	app.audio.cue("upgrade_insufficient")
	show_instant_notice(ResourceStorage.shortage_hint(app.model,costs))
	if app.reduced_ui_motion(): return true
	if shortage_motion and shortage_motion.is_valid(): shortage_motion.kill()
	shortage_motion = create_tween().set_parallel()
	for resource: String in shortage_labels:
		var badge: Label = shortage_labels[resource]
		var rest: float = badge.get_meta("rest_x",badge.position.x)
		badge.position.x = rest
		if badge.visible:
			var shake := func(phase: float): badge.position.x = rest + sin(phase*TAU)*4.0
			shortage_motion.tween_method(shake,0.0,1.0,.20)
	return true

func request_upgrade() -> void:
	if submission_pending or not can_process() or play_shortage(): return
	submission_pending = true
	if not confirm.call():
		submission_pending = false
		refresh_cost_ink()

func rule(rect: Rect2, parent: Control = null) -> ColorRect:
	var line := ColorRect.new()
	line.position=rect.position
	line.size=rect.size
	line.color=Color("bea06777")
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	(parent if parent else art).add_child(line)
	return line

func request_instant_upgrade() -> void:
	if submission_pending or not can_process(): return
	if not instant_confirm.is_valid(): return
	if play_shortage(): return
	var price := BuildingRules.INSTANT_DIAMOND_COST
	if app.model.diamonds()<price:
		show_instant_notice("%d 다이아 부족"%(price-app.model.diamonds()))
		return
	submission_pending = true
	if not instant_confirm.call():
		submission_pending = false
		refresh_cost_ink()

func show_instant_notice(message: String) -> void:
	unsupported_notice.text = message.replace(" · ","\n")
	if notice_fade and notice_fade.is_valid():notice_fade.kill()
	unsupported_notice.modulate.a=1.0
	notice_fade=create_tween()
	notice_fade.tween_property(unsupported_notice,"modulate:a",0.0,.2).set_delay(2.5)

func fit() -> void:
	var factor := minf(1.0,minf(size.x/DESIGN_SIZE.x,size.y/DESIGN_SIZE.y))
	art.scale=Vector2.ONE*factor
	art.position=Vector2(0,(size.y-art.size.y*factor)*.5)
	if factor<=0.0 or footer_buttons.size()!=2: return
	var anchor := (size-art.position)/factor
	if is_instance_valid(unsupported_notice):
		unsupported_notice.position=Vector2(0,anchor.y-44)
		unsupported_notice.size=Vector2(anchor.x-380,44)
	for i in footer_buttons.size():
		footer_buttons[i].position = anchor-Vector2(370-194*i,44)
	header_rule.size.x = anchor.x
	footer_rule.size.x = anchor.x
	if effects_box:
		effects_box.size.x = anchor.x-effects_box.position.x
		for item in art.get_children():
			if str(item.name).begins_with("Prerequisite_"):item.size.x=effects_box.size.x
		if effects_divider: effects_divider.size.x = effects_box.size.x-28
		if capacity_label: capacity_label.position.x = effects_box.size.x-capacity_label.size.x-14

func action(rect: Rect2, title: String, value: String, icon: Texture2D, locked: bool) -> void:
	var button: DemoButton=app.button(art,"",request_upgrade if not locked else request_instant_upgrade,false,"","")
	button.name="InstantUpgrade" if locked else "ConfirmUpgrade"
	footer_buttons.append(button)
	button.custom_minimum_size=Vector2.ZERO
	button.position=rect.position
	button.size=rect.size
	for state in ["normal","hover","pressed","focus","disabled"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	Skin201.action(button,locked)
	for style in ["normal","hover","pressed","focus"]:button.set_meta(style,button.get_theme_stylebox(style))
	var icon_x := 12.0 if locked else 15.0
	app.picture(button,icon,Rect2(icon_x,9,25,25))
	var ink := Color("fff3df") if locked else Color("472e1d")
	FigmaArt.text(button,value,Rect2(icon_x+26,0,50,42),11 if value.length()>4 else 13,FigmaArt.BODY,ink,false)
	FigmaArt.text(button,title,Rect2(66.0 if locked else 78.0,0,104,42),15,FigmaArt.BODY,ink,false)

	for node in button.get_children():
		if node is Label:node.set_meta("ready_ink",ink)

func building_art(parent:Control,category:String,target:int,dawn:bool,box:Rect2)->Node2D:
	var anchor:=Node2D.new()
	parent.add_child(anchor)
	anchor.position=box.get_center()
	var sprite:=Sprite2D.new()
	anchor.add_child(sprite)
	BuildingVisuals.apply(sprite,category,target,230.,dawn)
	if not dawn and is_instance_valid(app.world) and app.world.local_buildings():
		app.world.regional313.local_art(sprite,category,target,230.)
	var bounds:=sprite.get_rect()
	if bounds.has_area():
		sprite.scale=Vector2.ONE*minf(box.size.x/bounds.size.x,box.size.y/bounds.size.y)
		sprite.position=-bounds.get_center()*sprite.scale
	if app.reduced_ui_motion() and sprite.has_node("OxCrest"):
		sprite.get_node("OxCrest").process_mode=Node.PROCESS_MODE_DISABLED
	return anchor
