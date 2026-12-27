extends Control

const ART := "res://assets/ui/hunt-result/"
const FAILURE_ROW_WIDTH := 436.0
const CTA_WIDTH := 152.0
const VICTORY_CTA_SIZE := Vector2(172,51)
const VICTORY_CTA_GAP := 14.0
const TITLE_ART := [preload("res://assets/ui/result-title-00122/defeat-title.svg"),preload("res://assets/ui/result-title-00122/victory-title.svg")]
const BRUSH_ART := [preload("res://assets/ui/result-title-00122/defeat-brush.svg"),preload("res://assets/ui/result-title-00122/victory-brush.svg")]
const TITLE_RECTS := [Rect2(780,283,335,167),Rect2(785,270,310,174)]
const BRUSH_RECTS := [Rect2(735,413,446,67),Rect2(735,415,445,61)]
const RESULT_FONT := FigmaArt.NOTO
const RESULT_SERIF := RESULT_FONT # Existing ceremony renderer API.
const ACTOR_MOTION_SECONDS := 97.0 / 24.0
const VICTORY_INITIAL_SECONDS := ACTOR_MOTION_SECONDS
const DEFEAT_INITIAL_SECONDS := ACTOR_MOTION_SECONDS

var app: Node
var participants:Array[Dictionary]=[]
var first_story_attempt:=false
var level_panel:Control
var smoke:TextureRect
var result_title:Label
var result_title_art:TextureRect
var title_ash:Node2D
var actor_rect:=Rect2()
var title_brush:TextureRect
var stage_label:Label
var participants_heading:Label
var won: bool
var stars := 0
var reward: Dictionary = {}
var progression_advanced := false
var star_labels: Array[Label] = []
var reduced_motion := false
var elapsed := 0.0
var leaving := false
var result_video: VideoStreamPlayer
var result_last: TextureRect
var result_first: TextureRect
var result_actions: Control
var village_back: DemoButton
var presentation_skipped := false
var skip_pointers: Dictionary[int, bool] = {}

const RES := "res://assets/ui/hunt-result/res065/"
const STAR_TIMES := [0.70, 1.20, 1.77]
var plate: Control
var grade_layer: ColorRect
var header: Control
var title_group: Control
var reward_group: Control
var coin_count: Label
var progress_note: Label
var result_audio: AudioStreamPlayer
var sound_started := false
var previous_stars:=0
var saved_stars:=0
var auto_rank:=0
var assisted153:=false
var meat_tier153:=0
var show_source153:=false
var rank_before:=0
var rank_after:=0
var story_number:=0
var clock:=-1.
var limit_sec:=0.
var hp_left:=-1
var fallen:=false
var guard_log:Array[String]=[]
var missed_openings:=0
var missed_sp:=0
var unused_break:=false

func _guard_tip() -> String:
	if guard_log.has("패링 성공"):
		return "방어 붕괴 중에 공격 스킬을 써 보세요" if unused_break else ""
	if not guard_log.is_empty():
		if guard_log.all(func(n):return n=="조금 빨랐어요"):return "조금 빨랐어요. ‘지금 패링!’이 뜨면 누르세요"
		if guard_log.all(func(n):return n=="조금 늦었어요"):return "조금 늦었어요. 신호가 뜨자마자 누르세요"
		return "‘지금 패링!’이 뜰 때 우람을 눌러 보세요"
	if missed_openings>0:return "‘지금 패링!’이 뜨면 우람을 눌러 보세요"
	if missed_sp>0:return "돌진에 대비해 우람의 SP를 3칸 남겨 두세요"
	return ""

var detail:Label
var map_link:DemoButton
var record_broken:=false
var accent:AudioStreamPlayer
var chimed:=false
var route_fade:ColorRect

func return_village():
	if not is_instance_valid(level_panel) and not has_node("StoryArrival"):_leave(app.leave_hunt_result_to_village)

func retry_now():
	var old=app.hunt
	var team:Array=old.prep_ally_indices.duplicate()
	var spots:Array=old.assigned_cells.duplicate()
	if not old.replay_ready(team,spots):
		app.retry_hunt()
		return
	await app.retry_hunt(true)
	if is_instance_valid(app.hunt) and app.hunt!=old:app.hunt.request_direct_replay(team,spots)

func update_summary():
	var text:=""
	var hint:=""
	var time_text:="%.2f초"%clock if clock>=0 else "전투 완료"
	if won:
		record_broken=previous_stars>0 and stars>previous_stars and saved_stars==stars
		var goal:=""
		if not assisted153 and not first_story_attempt and limit_sec>0 and story_number>=1 and stars<3:
			var target:=3 if stars==2 else 2
			var cut:=clock-HuntChapterOneCatalog.star_threshold(limit_sec,target)-.000001
			if target==3 and fallen:
				goal="별 3개 목표  ·  전원 생존%s"%("  /  %.2f초 이내"%[snappedf(HuntChapterOneCatalog.star_threshold(limit_sec,3),.01)] if cut>0 else "")
			elif cut>0:
				goal="별 %d개까지  %.2f초 단축"%[target,maxf(.01,snappedf(cut,.01))]
		text=("전투 시간  "+time_text) if clock>=0 else "전투 완료"
		if record_broken:text="최고 기록 경신   ·   별 %d개 → %d개"%[previous_stars,stars]
		if reward.get("discovery",false):
			hint="숨은 길을 발견했습니다"
		elif reward.get("joined","")=="dangun":hint="단군왕검 획득"
		elif reward.has("joined"):hint=("가희" if reward.joined=="gahui" else "바우")+" 합류"
		elif reward.get("show_closing",false):
			hint=app.chapter_six_hint()
		elif rank_after>rank_before:hint="자동 전투 숙련도 상승   ·   Lv.%d"%rank_after
		elif not goal.is_empty():hint=goal
		elif progression_advanced:hint="다음 전장 해금" if app.next_hunt_stage_id()>=0 else "전장 첫 승리"
		elif record_broken:hint="전투 시간  "+time_text
		elif saved_stars>0:hint="이 전장 최고 기록   ·   별 %d개"%saved_stars
		else:hint="전장 선택에서 기록을 확인하세요"
		if assisted153:
			var factor:String=preload("res://scripts/auto_mastery158.gd").PAYOUT_TEXT[clampi(meat_tier153,1,3)]
			text="AUTO   ·   고기 %s   ·   %s"%[factor,time_text]
			if not (reward.has("joined") or reward.get("discovery",false) or reward.get("show_closing",false)):
				hint="별은 수동 전투에서만 기록됩니다"
		elif show_source153 and stars==3 and not record_broken:
			text="직접 3성   ·   "+time_text
		progress_note.text=text
	else:
		var wiped:=not participants.is_empty() and participants.all(func(p):return p.dead)
		if wiped and clock>=0:text="전원 쓰러짐   ·   %.2f초 생존"%clock
		elif limit_sec>0 and clock>=limit_sec-.001:text="시간 초과"
		else:text="전투 종료"
		if hp_left>0 and not wiped:text+="   ·   보스 체력 %d%% 남음"%hp_left
		hint="영웅을 눌러 전력을 높여 보세요" if not first_story_attempt else "다시 준비해 도전해 보세요"
		var tip:=_guard_tip()
		if not tip.is_empty():hint=tip
		elif wiped and guard_log.size()<2 and not first_story_attempt:
			hint="영웅의 레벨과 배치를 확인해 보세요"
		elif hp_left in range(1,11):hint="거의 다 왔어요. 한 번 더 도전해 보세요"
		if auto_rank>0:
			text="자동사냥 실패"
			hint="AUTO Lv.%d  ·  직접 승리하면 숙련도가 올라요"%auto_rank
		title_group.get_node("DefeatMessage").text=text
	write(title_group,hint,Rect2(0,379 if won else 207,432,28),17 if won else 15,Color("673812" if won else "b9d3e7"))
	detail=title_group.get_child(-1)
	detail.name="ResultHint"
	detail.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if won:
		detail.add_theme_color_override("font_shadow_color",Color("fff9da",.40))
		detail.add_theme_constant_override("shadow_offset_x",0)
		detail.add_theme_constant_override("shadow_offset_y",1)
		detail.add_theme_color_override("font_outline_color",Color("fff9dc",.26))
		detail.add_theme_constant_override("outline_size",1)
	accent=AudioStreamPlayer.new()
	accent.bus=&"SFX"
	accent.stream=preload("res://scripts/result191/record18.res") if record_broken else (preload("res://scripts/result191/award18.res") if won else preload("res://scripts/result191/resolve18.res"))
	add_child(accent)


func section(parent: Node, named: String) -> Control:
	var layer := Control.new()
	layer.name = named
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(layer)
	return layer

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	reduced_motion = app.reduced_ui_motion()
	plate = section(self,"Res065Presentation")
	plate.size = Vector2(960,540)
	grade_layer = ColorRect.new()
	grade_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade_layer.size = plate.size
	plate.add_child(grade_layer)
	if not won:
		smoke=preload("res://scripts/result_smoke_00121.gd").new()
		plate.add_child(smoke)
	make_actor()
	title_group = section(plate,"ResultTitleGroup")
	make_title()
	build_header()
	build_actions()
	if won:
		build_rewards()
		if reward.get("joined","") in ["gahui","bau"]:
			var arrival=preload("res://scripts/story_arrival.gd").new()
			arrival.hero=reward.joined
			arrival.app=app
			add_child(arrival)
			arrival.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		write(title_group,"전력을 정비하고 다시 도전하세요.",Rect2(0,160,432,32),20,Color("f4e7cc"))
		title_group.get_child(title_group.get_child_count()-1).name="DefeatMessage"
		if not first_story_attempt:build_participants()
	update_summary()
	result_audio = AudioStreamPlayer.new()
	result_audio.bus=&"SFX"
	result_audio.name="Res065OneShot"
	var mix:="victory%d"%clampi(stars,1,3) if won else "defeat"
	result_audio.stream=load("res://scripts/result191/"+mix+".res")
	add_child(result_audio)
	resized.connect(fit.bind(plate))
	fit(plate)
	ceremony=preload("res://scripts/result191/ceremony.gd").new()
	plate.add_child(ceremony)
	plate.move_child(ceremony,title_group.get_index())
	ceremony.setup(self)
	if reduced_motion:elapsed=ACTOR_MOTION_SECONDS
	update_reveal()
	play_result_audio()
	set_process(true)

var ceremony
func fit(layout: Control) -> void:
	var factor:=maxf(.01,minf(size.x/960.,size.y/540.))
	layout.size=Vector2(size.x/factor,size.y/factor)
	layout.scale=Vector2.ONE*factor
	layout.position=Vector2.ZERO
	fit_result(layout)

func fit_result(layout:Control)->void:
	header.position=Vector2(24,24)
	grade_layer.size=layout.size
	var actor_scale:=minf(layout.size.y/540.,layout.size.x/960.*1.45)
	actor_rect=Rect2(Vector2(layout.size.x*.31-480*actor_scale,layout.size.y*.83-418*actor_scale),Vector2(960,540)*actor_scale)
	for actor in [result_last,result_first,result_video]:
		if is_instance_valid(actor):actor.position=actor_rect.position;actor.size=actor_rect.size
	if is_instance_valid(smoke):
		var height:=layout.size.y*.82
		smoke.size=Vector2(height*176./185.,height)
		smoke.position=Vector2(layout.size.x*.31-smoke.size.x*.5,layout.size.y*.83-height)
	if is_instance_valid(ceremony):
		ceremony.reflow()
		# A fold or resize can move the panel after the timeline has settled.
		if elapsed>=5.5:update_reveal()

func stage_caption()->String:
	var number:int=app.chapter_one_story_number(int(app.hunt_stage))
	if number>0:return HuntChapterOneCatalog.Expansion.caption(number)
	return "초원"

func build_header() -> void:
	header = section(plate,"Res065StageHeader")
	village_back=app.button(header,"",return_village)
	village_back.name="ResultBackToVillage"
	village_back.position=Vector2(-5,-5)
	village_back.size=Vector2(100,52)
	for state in ["normal","hover","pressed","focus"]:
		village_back.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	app.picture(village_back,preload("res://assets/ui/combat-stone-00119/back.png"),Rect2(5,5,41,41))
	write(village_back,"마을",Rect2(43,6,51,40),17,Color("fff2d2"))
	var home=village_back.get_child(-1)
	home.mouse_filter=Control.MOUSE_FILTER_IGNORE
	home.add_theme_color_override("font_outline_color",Color("172333",.85))
	home.add_theme_constant_override("outline_size",4)
	village_back.accessibility_name="마을로"

func build_actions() -> void:
	result_actions = section(plate,"ResultActions")
	result_actions.position = Vector2(575,449)
	var quick:bool=not first_story_attempt and not app.hunt.chapter_record_entry and story_number>=5 and not app.hunt_auto.locked
	var next:bool=won and app.next_hunt_stage_id()>=0
	var repeat:bool=won and quick and next
	var edit:bool=not won and quick
	var a := result_button(result_actions,("한 번 더" if repeat else "전장 선택") if won else ("편성 변경" if edit and app.hunt._free_formation() else ("다시 준비" if edit else "마을로")),0,false,(retry_now if repeat else app.close_hunt) if won else (app.retry_hunt if edit else app.leave_hunt_result_to_village))
	var bridge:bool=won and story_number==50 and reward.get("show_closing",false) and not app.hunt.chapter_record_entry
	var text_b:="다음 전장" if won else ("재도전" if edit else "다시 준비")
	var action_b:Callable=app.prepare_next_hunt if won else (retry_now if edit else app.retry_hunt)
	if bridge:
		text_b="6-1 보기" if app.hunt_stage_is_unlocked(151) else ("마을로" if app.model.chief_level()<5 else "월드맵")
		action_b=app.continue_after_river
	var b := result_button(result_actions,text_b,CTA_WIDTH+16.,true,action_b)
	a.name = ("ResultRepeat" if repeat else "ResultStageSelect") if won else ("ResultChange" if edit else "ResultLeave")
	b.name = "ResultNextStage" if won else "ResultRetry"
	if repeat:
		map_link=app.button(title_group,"전장 선택",func():_leave(app.close_hunt))
		map_link.name="ResultStageSelect"
		map_link.position=Vector2(144,475)
		map_link.custom_minimum_size=Vector2.ZERO
		map_link.size=Vector2(144,45)
		map_link.add_theme_font_size_override("font_size",16)
		map_link.add_theme_font_override("font",RESULT_FONT)
		for state in ["normal","hover","pressed","focus","disabled"]:map_link.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		for state in ["font_color","font_hover_color","font_pressed_color"]:map_link.add_theme_color_override(state,Color("fff0cd"))
		map_link.add_theme_constant_override("outline_size",3)
		map_link.add_theme_color_override("font_outline_color",Color("233334",.84))
	for item in [a,b]:
		item.position.y = 0.0
		item.size = Vector2(CTA_WIDTH,40)
		var skin := item.get_child(0) as TextureRect
		skin.size = item.size
	if bridge:b.name="ResultRiverRoute"
	elif won and app.next_hunt_stage_id() < 0:
		b.hide()

func make_title() -> void:
	write(title_group,stage_caption(),Rect2(0,0,432,34),22,Color("fff0d0"))
	stage_label=title_group.get_child(title_group.get_child_count()-1) as Label
	stage_label.name="ResultStageCaption"
	var index:=1 if won else 0
	title_brush=app.picture(title_group,BRUSH_ART[index],BRUSH_RECTS[index])
	title_brush.stretch_mode=TextureRect.STRETCH_SCALE
	title_brush.name="ResultTitleBrush"
	# Keep a semantic label for accessibility; the visible glyphs are the
	# approved supplied paths, never a newly typeset or stretched font.
	result_title=app.label(title_group,"승리" if won else "패배",1,Color.TRANSPARENT)
	result_title.name="BattleResultTitle"
	result_title.accessibility_name="승리" if won else "패배"
	result_title.add_theme_color_override("font_color",Color.TRANSPARENT)
	result_title.add_theme_color_override("font_outline_color",Color.TRANSPARENT)
	result_title.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
	result_title.add_theme_constant_override("outline_size",0)
	result_title_art=app.picture(title_group,TITLE_ART[index],TITLE_RECTS[index])
	result_title_art.name="ResultTitleApprovedSVG"
	if not won:
		var ash:=Shader.new()
		ash.code="""shader_type canvas_item;
uniform float age=0.;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec4 c=texture(TEXTURE,UV)*tint;float edge=1.-smoothstep(.25,.88,c.a);
 float grain=fract(sin(dot(FRAGCOORD.xy,vec2(12.9898,78.233)))*43758.5453);
 float brief=smoothstep(.22,.42,age)*(1.-smoothstep(.80,1.12,age));
 c.a*=1.-edge*grain*.55*brief;COLOR=c;
}"""
		var material:=ShaderMaterial.new();material.shader=ash;result_title_art.material=material
		title_ash=preload("res://scripts/result_title_ash_484.gd").new()
		title_ash.source=TITLE_ART[index];result_title_art.add_child(title_ash)

func build_participants()->void:
	write(title_group,"캐릭터 레벨업",Rect2(0,0,432,24),14,Color("dfc38f"))
	participants_heading=title_group.get_child(title_group.get_child_count()-1) as Label
	participants_heading.name="ResultParticipantsHeading"
	var row:=section(title_group,"ResultParticipants")
	row.position=Vector2((432.-(participants.size()*112.-16.))*.5,212)
	for i in participants.size():
		var unit:Dictionary=participants[i]
		var id:=str(unit.id)
		var key:="hangyeol" if id=="han" else id
		var button:DemoButton=app.button(row,"",open_level_up.bind(id))
		button.name="ResultLevelUp_"+id;button.accessibility_name=str(unit.get("name",id))+" 레벨업"
		button.position=Vector2(i*112.,0);button.size=Vector2(96,114);button.custom_minimum_size=Vector2.ZERO
		for state in ["normal","hover","pressed","focus"]:button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		var portrait=preload("res://scripts/duel_skill_hud.gd").DEFEATED[key] if unit.dead else preload("res://scripts/duel_skill_hud.gd").PORTRAITS[key]
		var mask:=Panel.new()
		mask.mouse_filter=Control.MOUSE_FILTER_IGNORE
		mask.position=Vector2(4,0);mask.size=Vector2(88,88)
		var rim:=StyleBoxFlat.new();rim.bg_color=Color("172731");rim.border_color=Color("a78c57")
		rim.set_corner_radius_all(44);rim.set_border_width_all(2)
		mask.add_theme_stylebox_override("panel",rim)
		mask.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
		button.add_child(mask)
		app.picture(mask,portrait,Rect2(0,0,88,88)).stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		write(button,"↑",Rect2(72,60,24,28),25,Color("ffe1a0"))
		write(button,str(unit.get("name",id)),Rect2(0,90,96,24),18,Color("fff0d0"))

func open_level_up(hero:String)->void:
	if is_instance_valid(level_panel) or leaving or first_story_attempt:return
	level_panel=load("res://scripts/hero_level_up_screen.gd").new()
	level_panel.app=app
	level_panel.selected=HeroGrowth.HEROES.find(hero)
	level_panel.return_action=dismiss_level_up
	add_child(level_panel);level_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	level_panel.z_index=3000
	plate.hide();set_process(false)
	accent.stream_paused=true
	if is_instance_valid(result_video):result_video.paused=true
	if is_instance_valid(result_audio):result_audio.stream_paused=true

func dismiss_level_up()->bool:
	if not is_instance_valid(level_panel):return false
	level_panel.stop_hero_motion()
	level_panel.queue_free();level_panel=null;plate.show()
	if is_instance_valid(result_video):result_video.paused=not app.application_active
	if is_instance_valid(result_audio):result_audio.stream_paused=not app.application_active
	set_process(not presentation_skipped)
	return true

func build_rewards() -> void:
	var unlocked: bool = progression_advanced and app.next_hunt_stage_id() >= 0
	var message := "진행 보상 · 다음 전장 해금" if unlocked else ("진행 보상" if progression_advanced else "이미 완료한 전장입니다.")
	if reward.get("discovery",false):message="숨은 길을 발견했습니다"
	progress_note = app.label(title_group,message,18,Color("f1daaf"))
	progress_note.name="ResultProgressNotice"
	progress_note.add_theme_font_override("font",RESULT_FONT)
	progress_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	progress_note.position=Vector2(0,292)
	progress_note.size=Vector2(432,32)
	apply_text_shadow(progress_note)
	for i in clampi(stars,0,3):
		var star: Label = app.label(plate,"★",32,Color("ffce64"))
		star.position = Vector2(498+34*i,196)
		star.size = Vector2(37,41)
		apply_text_shadow(star)
		star_labels.append(star)
	reward_group=section(plate,"ResultRewardReveal")
	reward_group.position=Vector2(497,239)
	var chip:=Panel.new();chip.name="RewardChip";chip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var chip_style:=StyleBoxFlat.new();chip_style.bg_color=Color("4f2f14");chip_style.set_corner_radius_all(15)
	chip.add_theme_stylebox_override("panel",chip_style);chip.size=Vector2(208,44);reward_group.add_child(chip)
	if int(reward.get("meat",0)) > 0:
		# Native Figma reward overlay: Noto Sans KR, wght600, original-colour icon.
		var reward_font:=FontVariation.new();reward_font.base_font=FigmaArt.NOTO
		reward_font.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):600.0}
		var amount_text:="+%d"%int(reward.meat)
		var amount_width:=ceilf(reward_font.get_string_size(amount_text,HORIZONTAL_ALIGNMENT_LEFT,-1,29).x)+2.
		var reward_left:=(208.-38.-9.-amount_width)*.5
		app.picture(reward_group,DemoArt.icon("meat"),Rect2(reward_left,3,38,38)).name="HuntRewardMeatIcon"
		coin_count=app.label(reward_group,amount_text,29,Color("fff0d0"))
		coin_count.name="HuntRewardMeat"
		coin_count.add_theme_font_override("font",reward_font)
		coin_count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		coin_count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		coin_count.position=Vector2(reward_left+47.,0)
		coin_count.size=Vector2(amount_width,44)

static func prepare_victory(parent: Control) -> VideoStreamPlayer:
	var stream := load(RES+"han-result-success.ogv") as VideoStream
	if stream == null:
		return null
	var player := VideoStreamPlayer.new()
	player.hide()
	player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player.stream = stream
	parent.add_child(player)
	return player

func make_actor() -> void:
	var prefix := RES+"han-result-"+("success" if won else "failure")
	var stream := load(prefix+".ogv") as VideoStream if not reduced_motion else null
	actor_rect = Rect2(-312,23,1104,621)
	result_last=app.picture(plate,load(prefix+"-end.png"),actor_rect)
	result_last.name="ConfirmedResultStill"
	if stream == null:
		return
	result_last.hide()
	result_first=app.picture(plate,load(prefix+"-start.png"),actor_rect)
	if not is_instance_valid(result_video):
		result_video=VideoStreamPlayer.new()
		result_video.stream=stream
	result_video.name="ConfirmedResultMotion"
	result_video.expand=true
	result_video.position=actor_rect.position
	result_video.size=actor_rect.size
	result_video.volume_db=-80.0
	result_video.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if result_video.get_parent():
		result_video.reparent(plate, false)
		result_video.show()
	else:
		plate.add_child(result_video)
	result_video.finished.connect(func():
		finish_actor_motion()
	)
	result_video.play()

func play_result_audio() -> void:
	if sound_started or not is_instance_valid(result_audio): return
	sound_started=true
	result_audio.play()

func update_reveal() -> void:
	if is_instance_valid(ceremony):ceremony.sample(elapsed)
	var h := clampf((elapsed-1.0)/.40,0,1)
	header.modulate.a=1.0
	village_back.disabled=false
	title_group.modulate.a=1.0
	var message=title_group.get_node_or_null("DefeatMessage")
	if message:message.modulate.a=smoothstep(.68,1.08,elapsed)
	detail.modulate.a=smoothstep(2.90,3.23,elapsed) if won else smoothstep(1.22,1.59,elapsed)
	if is_instance_valid(map_link):
		map_link.modulate.a=smoothstep(3.2,3.49,elapsed)
		map_link.visible=map_link.modulate.a>0.
	if elapsed>=(2.67 if record_broken else (2.32 if won else 2.44)) and not chimed:
		chimed=true
		if app.audio.enabled and app.audio.active and not presentation_skipped and not reduced_motion:accent.play()

	if not won and not is_instance_valid(ceremony) and result_title_art.material:result_title_art.material.set_shader_parameter("age",2. if reduced_motion or presentation_skipped else elapsed)
	if is_instance_valid(title_ash):title_ash.sample(elapsed,reduced_motion or presentation_skipped)
	var rows=title_group.get_node_or_null("ResultParticipants")
	if rows:
		rows.modulate.a=smoothstep(2.3,2.7,elapsed)
		for portrait in rows.get_children():portrait.visible=rows.modulate.a>0 and portrait.modulate.a>0
	result_actions.visible=elapsed >= (3.2 if won else 2.74)
	if is_instance_valid(progress_note):
		progress_note.modulate.a=smoothstep(2.55,2.85,elapsed)
	for i in star_labels.size():
		var beat: float = STAR_TIMES[i]
		var reveal := smoothstep(beat,beat+.14,elapsed)
		star_labels[i].modulate.a=reveal
		if not reduced_motion:
			star_labels[i].scale=Vector2.ONE*(1.0+.19*sin(reveal*PI))
	if is_instance_valid(reward_group):
		reward_group.modulate.a=smoothstep(2.15,2.29,elapsed)
		if is_instance_valid(coin_count):
			coin_count.modulate.a=smoothstep(2.30,2.52,elapsed)

var award183
var award_started183=false
func _input(event: InputEvent) -> void:
	if is_instance_valid(award183):return
	if leaving or is_instance_valid(level_panel) or not is_visible_in_tree() or not app.application_active:
		return
	var pointer: int
	if event is InputEventScreenTouch:
		pointer = event.index
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer = -1
	else:
		return
	if event.is_pressed() and not event.is_canceled():
		if leaving or app.modal or app.hunt_auto.locked:return
		for btn in [village_back,map_link]+result_actions.get_children()+([] if not title_group.has_node("ResultParticipants") else title_group.get_node("ResultParticipants").get_children()):
			if is_instance_valid(btn) and btn.is_visible_in_tree() and not btn.disabled and Rect2(Vector2.ZERO,btn.size).has_point(btn.get_global_transform_with_canvas().affine_inverse()*event.position):
				return
		var initial_seconds := VICTORY_INITIAL_SECONDS if won else DEFEAT_INITIAL_SECONDS
		if presentation_skipped or elapsed >= initial_seconds:
			return
		skip_pointers[pointer] = true
	elif skip_pointers.has(pointer):
		skip_pointers.erase(pointer)
		if not event.is_canceled() and not presentation_skipped:
			skip_presentation()
	else:
		return
	get_viewport().set_input_as_handled()


func skip_presentation() -> void:
	if reward.get("joined","")=="dangun" and not award_started183:
		elapsed=3.12
		return
	presentation_skipped = true
	accent.stop()
	app.audio.stop_hunt_result_bgm()
	elapsed = VICTORY_INITIAL_SECONDS if won else DEFEAT_INITIAL_SECONDS
	if is_instance_valid(result_video):
		result_video.stop()
		finish_actor_motion()
	result_audio.stop()
	update_reveal()
	set_process(false)


func finish_actor_motion() -> void:
	result_last.show()
	if is_instance_valid(result_video):result_video.hide()
	if is_instance_valid(result_first):result_first.hide()


func _process(delta: float) -> void:
	if is_instance_valid(result_video):
		result_video.paused=not app.application_active
	if is_instance_valid(result_audio):
		result_audio.stream_paused=not app.application_active
	accent.stream_paused=not app.application_active or is_instance_valid(level_panel)
	if not app.application_active: return
	var animating:=elapsed<5.5 or (is_instance_valid(result_video) and result_video.is_playing())
	elapsed+=delta
	if not award_started183 and won and reward.get("joined","")=="dangun" and elapsed>=3.12:
		award_started183=true
		award183=preload("res://scripts/award183.gd").new()
		award183.app=app
		award183.reduced=reduced_motion
		plate.add_child(award183)
		award183.size=plate.size
	if animating:
		update_reveal()
	# The approved end pose remains still. No legacy six-second glint restart.
	if is_instance_valid(result_video) and result_video.is_playing() and result_video.stream_position>.03:
		result_first.hide()

func write(parent: Control, value: String, rect: Rect2, font_size: int, color: Color) -> void:
	var label: Label = app.label(parent,value,font_size,color)
	label.add_theme_font_override("font",preload("res://scripts/hunt_guide_ink.gd").typeface(600 if font_size<=17 else 750))
	label.position = rect.position
	label.size = rect.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	apply_text_shadow(label)

func apply_text_shadow(label: Label) -> void:
	label.add_theme_color_override("font_shadow_color", Color(.12,.09,.045,.45))
	label.add_theme_constant_override("shadow_offset_x",1)
	label.add_theme_constant_override("shadow_offset_y",2)

func _leave(callback: Callable) -> void:
	if leaving or app.hunt_preparing or app.modal or app.hunt_auto.locked or is_instance_valid(level_panel):
		return
	leaving = true
	result_audio.stop()
	accent.stop()
	if callback==retry_now and not reduced_motion:
		route_fade=ColorRect.new()
		route_fade.color=Color("0b1521")
		route_fade.modulate.a=0.
		add_child(route_fade)
		route_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await route_fade.create_tween().tween_property(route_fade,"modulate:a",1.,.15).finished
	if app.application_active and not app.modal and not app.hunt_auto.locked and app.hunt==get_parent():
		if callback==retry_now:await retry_now()
		else:callback.call()
	if not is_inside_tree():return
	if is_instance_valid(route_fade):route_fade.queue_free()
	if not app.hunt_preparing and app.hunt==get_parent():leaving=false
	# A canceled async warm-up leaves this result visible and usable.
	if app.hunt_preparing:
		while is_inside_tree() and app.hunt_preparing:
			await get_tree().process_frame
		if is_inside_tree():
			leaving = false

func result_button(parent: Control, value: String, x: float, primary: bool, callback: Callable) -> DemoButton:
	var button: DemoButton = app.button(parent,value,func(): _leave(callback))
	button.position = Vector2(x,427)
	button.custom_minimum_size = Vector2.ZERO
	button.size = Vector2(CTA_WIDTH,40)
	button.add_theme_font_override("font",preload("res://scripts/hunt_guide_ink.gd").typeface(750))
	button.add_theme_font_size_override("font_size",21)
	button.alignment=HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal","hover","pressed","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for key in ["font_color","font_hover_color","font_pressed_color"]:
		button.add_theme_color_override(key,Color("49321e") if primary else Color("f3f5f6"))
	var path := "button-gold.png" if primary else "button-silver.png"
	var skin: TextureRect = app.picture(button,load(RES+path),Rect2(Vector2.ZERO,button.size))
	skin.stretch_mode = TextureRect.STRETCH_SCALE
	skin.show_behind_parent = true
	return button

func followup(parent: Control, value: String, y: float, icon: String) -> void:
	var row := Panel.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color(.125,.143,.148,.75)
	skin.border_color = Color(.66,.79,.83,.37)
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(10)
	row.add_theme_stylebox_override("panel",skin)
	parent.add_child(row)
	row.position = Vector2(0,y)
	row.name = "ResultFailureHint"
	row.size = Vector2(FAILURE_ROW_WIDTH,56)
	app.picture(row,load(ART+icon),Rect2(10,8,40,40))
	write(row,value,Rect2(62,0,220,56),21,Color("eae6db"))
	write(row,"준비 중",Rect2(FAILURE_ROW_WIDTH-108,0,66,56),15,Color("c2c9ca"))
	app.picture(row,preload("res://assets/ui/hunt-result/chevron-right.svg"),Rect2(FAILURE_ROW_WIDTH-37,18,20,20))

func _exit_tree()->void:
	if is_instance_valid(result_audio):result_audio.stop()
	if is_instance_valid(result_video):
		result_video.stop()
		result_video.stream=null
