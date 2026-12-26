class_name QuestRewards
extends RefCounted
const Skin201=preload("res://scripts/village_ui.gd")

const ICONS:=preload("res://assets/quest-rewards/icons.png")
const CREAM:=Color("f5e1bb")
const INK:=Color("392513")
const BAG:=Rect2(648.23,67.85,770.21,232.8)
const OBJECTIVE_ICONS:=[Rect2(5.41,66.36,533.66,225.55),Rect2(108.98,55.29,527.18,212.94),Rect2(173.76,47.53,431.81,198.9)]

static func part(source:Texture2D,crop:Rect2)->AtlasTexture:
	var texture:=AtlasTexture.new()
	texture.atlas=source
	var dimensions:=source.get_size()
	texture.region=Rect2(crop.position/crop.size*dimensions,Vector2(100,100)/crop.size*dimensions)
	texture.filter_clip=true
	return texture

static func sliced_art(parent:Control,source:Texture2D,rect:Rect2,cap:int)->NinePatchRect:
	var art:=NinePatchRect.new()
	art.texture=source.atlas if source is AtlasTexture else source
	art.region_rect=source.region if source is AtlasTexture else Rect2(Vector2.ZERO,source.get_size())
	var factor:=minf(1.0,rect.size.y/art.region_rect.size.y)
	art.position=rect.position
	art.size=rect.size/factor
	art.scale=Vector2.ONE*factor
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		art.set_patch_margin(side,cap)
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	return art

static func art_button(app:Node,parent:Control,name:String,rect:Rect2,action:Callable,click_cue := "ui")->DemoButton:
	var button:DemoButton=app.button(parent,"",action,false,"",click_cue)
	button.name=name
	button.custom_minimum_size=Vector2.ZERO
	button.position=rect.position
	button.size=rect.size
	for style in ["normal","hover","pressed","disabled","focus"]:
		button.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	return button

static func caption(app:Node,parent:Control,value:String,rect:Rect2,font_size:int,color:Color)->Label:
	var label:Label=app.label(parent,value,font_size,color)
	label.position=rect.position
	label.size=rect.size
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return label

static func install_entry(app:Node)->Label:
	var k:=VillageHudArt.factor(app)*1.3
	var at:=Vector2(VillageHudArt.inset(app).x,VillageHudArt.footer(app))
	var journal:=art_button(app,app.stage,"JournalButton",Rect2(at,Vector2(82,103)*k),app.quest_details)
	journal.z_index=35
	var summon:=art_button(app,app.stage,"FolioEntry",Rect2(at-Vector2(0,journal.size.y*1.06),journal.size),app.open_folio)
	summon.z_index=35
	app.picture(summon,VillageHudArt.PLINTH,Rect2(Vector2(3,45)*k,Vector2(75,52)*k))
	var upper:=Vector2(72.84,70.72)
	var pivot:=Vector2(.5,.7093)*upper
	app.picture(summon,preload("res://assets/ui/folio181/menu-upper.png"),Rect2((Vector2(41-upper.x*.5,13)-pivot*.10)*k,upper*k*1.10))
	caption(app,summon,"영웅 소환",Rect2(Vector2(9.5,69)*k,Vector2(62,20)*k),roundi(11*k),CREAM)
	entry_art(app,journal,VillageHudArt.MISSION,"임무",1.0)
	app.journal_count=number_badge(app,journal,k)
	refresh_journal(app)
	var button:=art_button(app,app.stage,"QuestRewardEntry",Rect2(at+Vector2(VillageHudArt.MENU_STEP*k,0),Vector2(82,103)*k),func():
		if not app.modal and not app.world_map_open and not app.map_transition_active:open(app),"")
	button.z_index=35
	entry_art(app,button,VillageHudArt.REWARD,"보상",1.0)
	return number_badge(app,button,k)

static func number_badge(app:Node,button:Control,k:float)->Label:
	var badge:=Panel.new();badge.position=Vector2(43,6)*k;badge.size=Vector2.ONE*22*k
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel",VillageHudArt.panel(Color("c9511b"),11))
	button.add_child(badge)
	return caption(app,badge,"",Rect2(Vector2.ZERO,badge.size),roundi(14*k),Color.WHITE)

static func optional_ready(s:Dictionary)->bool:
	return s.get("hunt_ch1_completed",{}).get("ch4-10",false) and "shrine" in s.get(FirstQuests.Guide.DONE,[])

static func open_ids(s:Dictionary)->Array[String]:
	var ids:Array[String]=[]
	if s.is_empty():return ids
	var i:=FirstQuests.display(s)
	if i>=0 and i<FirstQuests.Guide.START and not FirstQuests.intro_reward_ready(s,i):
		ids.append(FirstQuests.IDS[i])
	if FirstQuests.Guide.active(s):
		for j in FirstQuests.Guide.STEPS.size():
			var row:Dictionary=FirstQuests.Guide.STEPS[j]
			if row.id in s.get(FirstQuests.Guide.DONE,[]):continue
			if i==FirstQuests.Guide.START+j or (row.get("optional",false) and optional_ready(s)):ids.append(row.id)
	return ids

static func refresh_journal(app:Node)->void:
	if not is_instance_valid(app.journal_count):return
	var state:Dictionary=app.model.state
	var seen:Array=app.settings.get_value("journal","seen",[]) if app.settings.get_value("journal","run","")==state.get("notification_run","legacy") else []
	var n:=0
	for key in open_ids(state):
		if key not in seen:n+=1
	app.journal_count.text=str(n)
	app.journal_count.get_parent().visible=n>0

static func mark_journal_seen(app:Node)->void:
	var run:String=app.model.state.get("notification_run","legacy")
	var seen:Array=app.settings.get_value("journal","seen",[]).duplicate() if app.settings.get_value("journal","run","")==run else []
	var before:=seen.size()
	for key in open_ids(app.model.state):
		if key not in seen:seen.append(key)
	if before==seen.size():return
	app.settings.set_value("journal","run",run)
	app.settings.set_value("journal","seen",seen)
	if app.settings.save(app.prefs_path)!=OK:push_warning("새 임무 확인 상태를 저장하지 못했어요.")
	refresh_journal(app)

static func entry_art(app:Node,button:DemoButton,icon:Texture2D,title:String,_visible_height:float,_icon_scale:float=1.0)->void:
	var k:=VillageHudArt.factor(app)*1.3
	app.picture(button,VillageHudArt.PLINTH,Rect2(Vector2(3,45)*k,Vector2(75,52)*k))
	var dimensions:=Vector2(35.2,42.4) if title=="임무" else Vector2(39.408,40)
	dimensions*=54.4/dimensions.y
	var at:=Vector2((82-dimensions.x)*.5,69-dimensions.y)
	var image:TextureRect=app.picture(button,icon,Rect2(at*k,dimensions*k))
	image.name="EntryIcon";image.set_meta("visible_baseline",dimensions.y*k)
	caption(app,button,title,Rect2(Vector2(9.5,69)*k,Vector2(62,20)*k),roundi(12*k),CREAM)

static func paper_style() -> StyleBoxFlat:
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("f9edd2")
	paper.border_color = Color("bc985f")
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(20)
	paper.shadow_color = Color(0.2,0.11,0.04,0.3)
	paper.shadow_size = 8
	paper.shadow_offset = Vector2(0,4)
	return paper

static func dialog(app:Node, id:String, dimensions:Vector2, factor:float) -> Panel:
	app.show_modal("","",[],false,true,false,Vector2.ZERO,false,true)
	app.clear_children(app.overlay)
	var shade := ModalBackdrop.new()
	shade.color = Color(0,0,0,.38)
	shade.dismiss = app.close_modal
	app.overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Panel.new()
	panel.name = id
	panel.size = dimensions
	panel.scale = Vector2.ONE * factor
	panel.position = (Vector2(app.w,app.h) - dimensions * factor) * .5
	panel.add_theme_stylebox_override("panel",paper_style())
	app.overlay.add_child(panel)
	app.animate_popup(panel)
	return panel

static func rule(parent:Control, rect:Rect2) -> ColorRect:
	var divider := ColorRect.new()
	divider.color = Color("c7ac81")
	divider.position = rect.position
	divider.size = rect.size
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(divider)
	return divider

static func gold_button(app:Node,parent:Control,id:String,rect:Rect2,action:Callable,click_cue := "ui") -> DemoButton:
	var button := art_button(app,parent,id,rect,action,click_cue)
	sliced_art(button,preload("res://assets/ui/d0026/common-gold-default.svg"),Rect2(Vector2.ZERO,rect.size),8)
	return button

static func reward_strip(app:Node,parent:Control,index:int,rect:Rect2,px:int)->void:
	var amounts:=FirstQuests.Guide.reward(index)
	var span:float=rect.size.x/float(3-amounts.count(0))
	var x:=rect.position.x
	for i in 3:
		if amounts[i]==0:continue
		var kind:String=FirstQuests.INTRO_KINDS[i]
		var d:=minf(rect.size.y,px*1.6)
		var icon=VillageHudArt.SINGLE_CORN if kind=="grain" else DemoArt.icon(kind)
		app.picture(parent,icon,Rect2(x,rect.get_center().y-d*.5,d,d))
		var value:=caption(app,parent,"+%d"%amounts[i],Rect2(x+d+2,rect.position.y,span-d-2,rect.size.y),13 if amounts[i]>=100 and span<70 else px,Color("ffe6b4"))
		value.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		value.add_theme_font_override("font",VillageHudArt.font())
		value.accessibility_name="%s +%d"%[FirstQuests.INTRO_RESOURCES[i],amounts[i]]
		x+=span

static func objective_icon(index:int,app:Node=null) -> Texture2D:
	if is_instance_valid(app) and is_instance_valid(app.world) and app.world.local_buildings():
		if index in [2,5]:return app.world.site_texture("chief",2 if index==5 else 1)
		if index==3:return app.world.site_texture("hut")
		if index==6:return app.world.site_texture("farm")
		if index>=FirstQuests.Guide.START and index not in [30,31]:
			var site_kind:String=FirstQuests.Guide.STEPS[index-FirstQuests.Guide.START].kind
			if site_kind in BuildingRules.KINDS:return app.world.site_texture(site_kind)
	if index>=FirstQuests.Guide.START:
		var kind:String=FirstQuests.Guide.STEPS[index-FirstQuests.Guide.START].kind
		if index in [30,31]:return BuildingVisuals.texture("chief",5,true)
		if kind=="hunt":return DemoArt.icon("meat")
		if kind=="hero":return VillageHudArt.REWARD
		if kind in ["wood","stone"]:return DemoArt.icon(kind)
		return BuildingVisuals.texture(kind,1)
	match index:
		0: return DemoArt.icon("wood")
		1: return DemoArt.icon("stone")
		2: return BuildingVisuals.texture("chief",1)
		3,4,5: return part(ICONS,OBJECTIVE_ICONS[index-3])
		6: return preload("res://assets/ui/construction-side-v006/menu-farm.png")
		7: return part(ICONS,OBJECTIVE_ICONS[1])
		_: return PlayChrome.RESIDENT_ICON

static func open(app:Node)->void:
	var room:=Vector2(app.w,app.h)-Vector2(app.safe)*2.0-Vector2(18,18)
	var count:=clampi(pending(app).size(),1,5)
	var extent:=count*94.
	var height:=extent+228.
	var factor:=minf(minf(app.w/1500.0,app.h/844.0),minf(room.x/870.0,room.y/height))
	var panel:=dialog(app,"QuestRewardPanel",Vector2(870,height),factor)
	Skin201.frame(panel,0,true)
	app.overlay.get_child(0).color=Color("060f1185")
	app.picture(panel,VillageHudArt.REWARD,Rect2(35,19,66,67))
	var heading:=caption(app,panel,"퀘스트 보상",Rect2(111,22,590,59),34,Color("ffefcf"))
	heading.name="QuestRewardHeading";heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	heading.add_theme_font_override("font",VillageHudArt.font())
	var hit:=Vector2.ONE*maxf(58.,48./factor)
	var center:=Vector2(813,53)
	var close:=art_button(app,panel,"QuestRewardClose",Rect2(center-hit*.5,hit),app.close_modal)
	Skin201.corner(panel,close)
	rule(panel,Rect2(30,93,810,1.5)).color=Color("e5bf7066")
	var scroll:=DevelopmentSettingsScroll.new();scroll.name="QuestRewardList"
	scroll.position=Vector2(30,105);scroll.size=Vector2(810,extent)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO;panel.add_child(scroll)
	SharedPopupArt.style_scroll(scroll)
	var cards:=VBoxContainer.new();cards.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation",0);scroll.add_child(cards)
	rule(panel,Rect2(30,extent+116,810,1.5)).color=Color("e5bf7066")
	var hint:=caption(app,panel,"저장 한도를 넘어도 보상을 모두 받아요.",Rect2(40,extent+133,445,60),20,Skin201.MUTED)
	hint.name="ClaimHint"
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT;hint.add_theme_font_override("font",VillageHudArt.font())
	var claim_all:=art_button(app,panel,"ClaimAllQuestRewards",Rect2(528,extent+134,306,60),func():
		receive(app,cards,panel.get_node("ClaimAllQuestRewards")),"")
	Skin201.action(claim_all)
	var text:=caption(app,claim_all,"모두 받기",Rect2(0,0,306,60),23,Color("301b09"))
	text.name="ClaimAllCaption";text.add_theme_font_override("font",VillageHudArt.font())
	fill_cards(app,cards);reveal_rows(app,cards,mini(5,pending(app).size()))

static func reveal_rows(app: Node, cards: VBoxContainer, count: int) -> void:
	if app.reduced_ui_motion(): return
	for index in mini(count,cards.get_child_count()):
		var row := cards.get_child(index) as Control
		row.modulate.a = .16
		row.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_property(row,"modulate:a",1.0,.13).set_delay(.03*index)

static func in_sample(app: Node) -> bool:
	return is_instance_valid(app.quest_hud) and app.quest_hud.sample_active()

static func pending(app: Node) -> Array[int]:
	if in_sample(app): return app.quest_hud.pending()
	return FirstQuests.pending(app.model.state)

static func take(app: Node, index: int) -> bool:
	var ids := pending(app)
	if ids.is_empty() or (index >= 0 and not index in ids): return false
	if not in_sample(app):
		return app.model.claim_all_quest_rewards() if index < 0 else app.model.claim_quest_reward(index)
	if index < 0: app.quest_hud.sample_ids.clear()
	else: app.quest_hud.sample_ids.erase(index)
	app.quest_hud.refresh()
	return true

static func receive(app: Node, cards: VBoxContainer, source: DemoButton, index := -1) -> void:
	var overlay: Control = app.overlay
	if not is_instance_valid(overlay) or not overlay.is_ancestor_of(source) or source.disabled: return
	var preview := in_sample(app)
	if preview != bool(source.get_meta("sample_context",false)):
		fill_cards(app,cards)
		return
	var indices:Array=pending(app) if index<0 else [index]
	var qty:=indices.size()
	var at := source.get_global_rect().get_center()
	var scroll := cards.get_parent() as ScrollContainer
	var offset := scroll.scroll_vertical
	var origins := PackedVector2Array([at])
	if index < 0:
		origins.clear()
		for card in cards.get_children():
			var reward := card.find_child("ClaimQuest*",false,false) as Control
			if reward and scroll.get_global_rect().has_point(reward.get_global_rect().get_center()):
				origins.append(reward.get_global_rect().get_center())
		while origins.size() < qty: origins.append(at+Vector2((origins.size()%3-1)*12,0))
	if not take(app,index): return
	app.chrome.quest_reward_effect(origins,FirstQuests.Guide.total(indices),preview)
	fill_cards(app,cards)
	scroll.set_deferred("scroll_vertical",offset)

static func fill_cards(app:Node, cards:VBoxContainer) -> void:
	app.clear_children(cards)
	var pending_ids := pending(app)
	var all_button: Button = app.overlay.find_child("ClaimAllQuestRewards",true,false)
	all_button.set_meta("sample_context",in_sample(app))
	var panel_heading := app.overlay.find_child("QuestRewardHeading",true,false) as Label
	panel_heading.text = "퀘스트 보상 · 테스트" if in_sample(app) else "퀘스트 보상"
	all_button.disabled = pending_ids.is_empty()
	all_button.get_parent().get_node("ClaimHint").visible=not pending_ids.is_empty()
	all_button.get_node("ClaimAllCaption").text="수령 완료" if pending_ids.is_empty() else "모두 받기  (%d)"%pending_ids.size()
	all_button.get_node("ClaimAllCaption").add_theme_color_override("font_color",Color("e5ded3") if all_button.disabled else Color("301b09"))
	all_button.modulate.a = .88 if all_button.disabled else 1.0
	if pending_ids.is_empty():
		var empty := caption(app,cards,"모든 보상을 받았어요",Rect2(0,0,810,77),28,CREAM)
		empty.custom_minimum_size = Vector2(0,77)
	for index in pending_ids:
		var card := Control.new()
		card.custom_minimum_size = Vector2(0,94)
		cards.add_child(card)
		var background:=Panel.new();background.mouse_filter=Control.MOUSE_FILTER_IGNORE
		background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		background.offset_top=4; background.offset_bottom=-4
		background.add_theme_stylebox_override("panel",Skin201.plate(Skin201.TILE,Skin201.LINE,11));card.add_child(background)
		app.picture(card,objective_icon(index,app),Rect2(18,12,76,70))
		var title := caption(app,card,FirstQuests.title(index),Rect2(116,0,232,94),23,Color("f5ebd1"))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.add_theme_font_override("font",VillageHudArt.font())
		var claim := art_button(app,card,"ClaimQuest%d"%index,Rect2(0,6,112,67),func():
			receive(app,cards,card.get_node("ClaimQuest%d"%index),index),"")
		claim.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		claim.offset_left = -168
		claim.offset_right = -16
		claim.offset_top = 16
		claim.offset_bottom = 78
		Skin201.action(claim,true)
		for state in ["normal","hover","pressed"]:
			claim.add_theme_stylebox_override(state,Skin201.plate(Color("1a2621") if state=="normal" else Color("39483b"),Color("dfae5d"),10,2))
		claim.set_meta("sample_context",in_sample(app))
		claim.set_meta("semantic_text",FirstQuests.title(index)+" 보상 받기")

		reward_strip(app,card,index,Rect2(327,16,288,62),22)

		claim.draw.connect(func():
			Skin201.gleam(claim,Vector2(16,15),4.,Color("ffe5a9"))
			Skin201.gleam(claim,Vector2(131,46),3.,Color("ffc16e")))
		caption(app,claim,"받기",Rect2(0,0,152,62),25,Color("f5ebd1")).add_theme_font_override("font",VillageHudArt.font())
