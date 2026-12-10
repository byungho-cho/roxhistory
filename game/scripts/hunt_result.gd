extends Control

const ART := "res://assets/ui/hunt-result/"
const FAILURE_ROW_WIDTH := 436.0
const CTA_WIDTH := 152.0
const VICTORY_CTA_SIZE := Vector2(156,44)
const VICTORY_CTA_GAP := 14.0
const RESULT_SERIF := preload("res://assets/ui/hunt-prep-02e/NotoSerifKR-Bold.ttf")
const VICTORY_INITIAL_SECONDS := 5.0
const DEFEAT_INITIAL_SECONDS := 3.0

var app: Node
var participants:Array[Dictionary]=[]
var first_story_attempt:=false
var level_panel:Control
var smoke:TextureRect
var result_title:Label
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

const ACTOR_MASK := """
shader_type canvas_item;
void fragment() {
	vec2 uv = UV * vec2(0.5, 1.0);
	vec3 rgb = texture(TEXTURE, uv).rgb;
	float matte = texture(TEXTURE, uv + vec2(0.5, 0.0)).r;
	COLOR = vec4(rgb, smoothstep(0.025, 0.975, matte));
}
"""

const RES := "res://assets/ui/hunt-result/res065/"
const STAR_TIMES := [0.70, 1.20, 1.77]
const BLOOMS := [
	[Vector2(472,158),.867,161,Color("ffe094")],
	[Vector2(125,217),1.033,115,Color("ffc8a5")],
	[Vector2(829,201),1.033,115,Color("a7ddf2")],
	[Vector2(357,113),1.77,49,Color("aad8eb")],
	[Vector2(731,296),2.08,57,Color("ffc8a5")],
	[Vector2(895,132),2.42,38,Color("ffe094")],
	[Vector2(89,284),3.59,52,Color("ffe094")],
	[Vector2(785,261),3.87,42,Color("ffc8a5")],
]
const LIGHT := """
shader_type canvas_item;
uniform bool victory = true;
uniform float level = 1.0;
uniform vec2 presentation_size = vec2(1.0);
uniform vec2 presentation_offset = vec2(0.0);
void fragment() {
	vec2 p = (UV-presentation_offset)/presentation_size;
	float radial = (1.0-smoothstep(0.0,1.0,length((p-vec2(.25,.46))/vec2(.41,.73))));
	if (victory) {
		// Dim the existing battlefield, with a restrained warm pool behind Han.
		// Actor and UI are drawn after this layer and retain their own colours.
		COLOR = vec4(mix(vec3(.0),vec3(.98,.70,.27),radial*.70), .50-radial*.16);
	} else {
		float spot = (1.0-smoothstep(0.0,1.0,length((p-vec2(.26,.40))/vec2(.22,.66))));
		COLOR = vec4(vec3(.035,.025,.02), .46);
	}
}
"""
var plate: Control
var grade: ShaderMaterial
var grade_layer: ColorRect
var header: Control
var title_group: Control
var reward_group: Control
var coin_count: Label
var progress_note: Label
var bonus: Node2D
var result_audio: AudioStreamPlayer
var sound_started := false
var motion_in_hold := false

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
	var light_shader := Shader.new()
	light_shader.code = LIGHT
	grade = ShaderMaterial.new()
	grade.shader = light_shader
	grade.set_shader_parameter("victory",won)
	grade_layer.material = grade
	plate.add_child(grade_layer)
	if not won:
		smoke=preload("res://scripts/result_smoke_00121.gd").new()
		plate.add_child(smoke)
	make_actor()
	bonus = Node2D.new()
	bonus.name = "Res065Bursts"
	plate.add_child(bonus)
	bonus.draw.connect(draw_bursts)
	bonus.z_as_relative=false;bonus.z_index=4000
	title_group = section(plate,"ResultTitleGroup")
	make_title()
	build_header()
	build_actions()
	if won:
		build_rewards()
	else:
		write(title_group,"전력을 정비하고 다시 도전하세요.",Rect2(0,160,432,32),20,Color("f4e7cc"))
		title_group.get_child(title_group.get_child_count()-1).name="DefeatMessage"
		if not first_story_attempt:build_participants()
	result_audio = AudioStreamPlayer.new()
	result_audio.name = "Res065OneShot"
	var sound_file := "defeat-final.ogg"
	if won:
		sound_file = "victory-%d-stars.ogg" % stars if stars in [1,2] else "victory-final.ogg"
	result_audio.stream = load(RES+sound_file)
	add_child(result_audio)
	resized.connect(fit.bind(plate))
	fit(plate)
	update_reveal()
	if won:
		play_result_audio()
	set_process(true)

func fit(layout: Control) -> void:
	var factor:=maxf(.01,minf(size.x/960.,size.y/540.))
	layout.size=Vector2(size.x/factor,size.y/factor)
	layout.scale=Vector2.ONE*factor
	layout.position=Vector2.ZERO
	if won:
		fit_victory(layout)
		return
	var axis:=layout.size.x*.6583
	title_group.position=Vector2(axis-216.,0)
	stage_label.position=Vector2(0,layout.size.y*.197)
	result_title.add_theme_font_size_override("font_size",144)
	result_title.size=Vector2(432,result_title.get_combined_minimum_size().y)
	result_title.scale=Vector2(1.15 if won else .90,layout.size.y*(.185 if won else .215)/result_title.size.y)
	result_title.position=Vector2((432.-432.*result_title.scale.x)*.5,layout.size.y*.33-result_title.size.y*result_title.scale.y*.5)
	title_brush.position=Vector2(76,layout.size.y*.389)
	title_brush.size=Vector2(280,layout.size.y*(.033 if won else .045))
	var message=title_group.get_node_or_null("DefeatMessage")
	if message:message.position=Vector2(0,layout.size.y*.442)
	var rows=title_group.get_node_or_null("ResultParticipants")
	if rows:rows.position.y=layout.size.y*.54
	if is_instance_valid(participants_heading):participants_heading.position.y=layout.size.y*.494
	header.position=Vector2(24,24)
	result_actions.position=Vector2(axis-(CTA_WIDTH*2.+16.)*.5,layout.size.y*.786)
	grade_layer.size=layout.size
	grade.set_shader_parameter("presentation_size",Vector2.ONE)
	grade.set_shader_parameter("presentation_offset",Vector2.ZERO)
	var actor_scale:=minf(layout.size.y/540.*.975,1.32)
	actor_rect=Rect2(Vector2(layout.size.x*.30-480*actor_scale,layout.size.y*.833-418*actor_scale),Vector2(960,540)*actor_scale)
	for actor in [result_last,result_first,result_video]:
		if is_instance_valid(actor):actor.position=actor_rect.position;actor.size=actor_rect.size
	if is_instance_valid(smoke):
		var height:=layout.size.y*.82
		smoke.size=Vector2(height*176./185.,height)
		smoke.position=Vector2(layout.size.x*.30-smoke.size.x*.5,layout.size.y*.833-height)
	for i in star_labels.size():star_labels[i].position=title_group.position+Vector2((432.-star_labels.size()*44.)*.5+44*i,layout.size.y*.439)
	if is_instance_valid(reward_group):reward_group.position=title_group.position+Vector2(113,layout.size.y*.505)
	if is_instance_valid(progress_note):progress_note.position.y=layout.size.y*.58

func fit_victory(layout:Control)->void:
	# The approved image is a 4:3 field contained by a wider Figma frame.
	# Anchor to the actual game viewport; never reproduce its black side margins.
	var axis:=layout.size.x*.6556
	title_group.position=Vector2(axis-216.,0)
	stage_label.position=Vector2(0,layout.size.y*.196)
	stage_label.add_theme_font_size_override("font_size",24)
	# Retain the current title/brush pending the supplied separated approved art.
	# Their final glyph/texture is not reconstructed from the full-screen image.
	result_title.add_theme_font_size_override("font_size",144)
	result_title.size=Vector2(432,result_title.get_combined_minimum_size().y)
	result_title.scale=Vector2(1.15,layout.size.y*.185/result_title.size.y)
	result_title.position=Vector2((432.-432.*result_title.scale.x)*.5,layout.size.y*.33-result_title.size.y*result_title.scale.y*.5)
	title_brush.position=Vector2(76,layout.size.y*.389)
	title_brush.size=Vector2(280,layout.size.y*.033)
	header.position=Vector2(24,24)
	var button_width:=VICTORY_CTA_SIZE.x*2.+VICTORY_CTA_GAP
	result_actions.position=Vector2(layout.size.x*.664-button_width*.5,layout.size.y*.784)
	for i in result_actions.get_child_count():
		var button:Control=result_actions.get_child(i)
		button.position=Vector2(i*(VICTORY_CTA_SIZE.x+VICTORY_CTA_GAP),0)
		button.size=VICTORY_CTA_SIZE
		(button.get_child(0) as TextureRect).size=VICTORY_CTA_SIZE
	grade_layer.size=layout.size
	grade.set_shader_parameter("presentation_size",Vector2.ONE)
	grade.set_shader_parameter("presentation_offset",Vector2.ZERO)
	var actor_scale:=minf(layout.size.y/540.,layout.size.x/960.*1.45)
	actor_rect=Rect2(Vector2(layout.size.x*.31-480*actor_scale,layout.size.y*.83-418*actor_scale),Vector2(960,540)*actor_scale)
	for actor in [result_last,result_first,result_video]:
		if is_instance_valid(actor):actor.position=actor_rect.position;actor.size=actor_rect.size
	for i in star_labels.size():
		star_labels[i].size=Vector2(44,41)
		star_labels[i].horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		star_labels[i].position=title_group.position+Vector2((432.-star_labels.size()*44.)*.5+44*i,layout.size.y*.419)
	if is_instance_valid(reward_group):reward_group.position=title_group.position+Vector2(112,layout.size.y*.503)
	if is_instance_valid(progress_note):progress_note.position.y=layout.size.y*.57

func stage_caption()->String:
	var number:int=app.chapter_one_story_number(int(app.hunt_stage))
	if number>0:return "1-%d. 초원"%number
	return "%d-%d. %s"%[int(app.hunt_stage)/6+1,int(app.hunt_stage)%6+1,"초원" if int(app.hunt_stage)<6 else "숲"]

func build_header() -> void:
	header = section(plate,"Res065StageHeader")
	village_back=app.button(header,"",func(): _leave(app.leave_hunt_result_to_village))
	village_back.name="ResultBackToVillage"
	village_back.position=Vector2(-5,-5)
	village_back.size=Vector2(51,52)
	for state in ["normal","hover","pressed","focus"]:
		village_back.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	app.picture(village_back,preload("res://assets/ui/combat-stone-00119/back.png"),Rect2(5,5,41,41))

func build_actions() -> void:
	result_actions = section(plate,"ResultActions")
	result_actions.position = Vector2(575,449)
	var a := result_button(result_actions,"전장 선택" if won else "마을로",0,false,app.close_hunt if won else app.leave_hunt_result_to_village)
	var b := result_button(result_actions,"이어서 하기" if won else "다시 준비",CTA_WIDTH+16.,true,app.prepare_next_hunt if won else app.retry_hunt)
	a.name = "ResultStageSelect" if won else "ResultLeave"
	b.name = "ResultNextStage" if won else "ResultRetry"
	for item in [a,b]:
		item.position.y = 0.0
		item.size = Vector2(CTA_WIDTH,40)
		var skin := item.get_child(0) as TextureRect
		skin.size = item.size
	if won and app.next_hunt_stage_id() < 0:
		b.hide()

func make_title() -> void:
	write(title_group,stage_caption(),Rect2(0,0,432,34),22,Color("fff0d0"))
	stage_label=title_group.get_child(title_group.get_child_count()-1) as Label
	stage_label.name="ResultStageCaption"
	var brush:=AtlasTexture.new();brush.atlas=preload("res://assets/ui/hunting-match/brush.png")
	brush.region=Rect2(16,180,2144,380)
	title_brush=app.picture(title_group,brush,Rect2(76,210,280,28))
	title_brush.stretch_mode=TextureRect.STRETCH_SCALE
	title_brush.name="ResultTitleBrush";title_brush.modulate=Color(.65,.50,.35,.84) if won else Color(0,0,0,.88)
	result_title=app.label(title_group,"승리" if won else "패배",116,Color("ecd8a8") if won else Color("c7caca"))
	result_title.name="BattleResultTitle"
	result_title.add_theme_color_override("font_outline_color",Color("ecd8a8") if won else Color("c7caca"))
	result_title.add_theme_constant_override("outline_size",3 if won else 1)
	result_title.add_theme_font_override("font",preload("res://assets/fonts/NanumBrushScript-Regular.ttf"))
	result_title.position=Vector2(0,25);result_title.size=Vector2(432,130)
	result_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	result_title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	apply_text_shadow(result_title)
	if not won:
		var ash:=Shader.new()
		ash.code="""shader_type canvas_item;
uniform float age=0.;
void fragment(){
 vec4 c=COLOR;float edge=1.-smoothstep(.25,.88,c.a);
 float grain=fract(sin(dot(FRAGCOORD.xy,vec2(12.9898,78.233)))*43758.5453);
 c.a*=1.-edge*grain*.55*smoothstep(.8,2.4,age);COLOR=c;
}"""
		var material:=ShaderMaterial.new();material.shader=ash;result_title.material=material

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
	level_panel=preload("res://scripts/hero_level_up_screen.gd").new()
	level_panel.app=app
	level_panel.selected=HeroGrowth.HEROES.find(hero)
	level_panel.return_action=dismiss_level_up
	add_child(level_panel);level_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	level_panel.z_index=3000
	plate.hide();set_process(false)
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
	progress_note = app.label(title_group,message,18,Color("f1daaf"))
	progress_note.name="ResultProgressNotice"
	progress_note.add_theme_font_override("font",RESULT_SERIF)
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

func make_actor() -> void:
	var prefix := RES+"han-result-"+("success" if won else "failure")
	var stream := load(prefix+".ogv") as VideoStream if not reduced_motion else null
	actor_rect = Rect2(-312,23,1104,621)
	result_last=app.picture(plate,load(prefix+"-end.png"),actor_rect)
	result_last.name="ConfirmedResultStill"
	key_still(result_last)
	if stream == null:
		return
	result_last.hide()
	result_first=app.picture(plate,load(prefix+"-start.png"),actor_rect)
	key_still(result_first)
	result_video=VideoStreamPlayer.new()
	result_video.name="ConfirmedResultMotion"
	result_video.stream=stream
	result_video.expand=true
	result_video.position=actor_rect.position
	result_video.size=actor_rect.size
	result_video.volume_db=-80.0
	result_video.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code=ACTOR_MASK
	var mask:=ShaderMaterial.new()
	mask.shader=shader
	result_video.material=mask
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
	var h := clampf((elapsed-1.0)/.40,0,1)
	header.modulate.a=1.0
	village_back.disabled=false
	title_group.modulate.a=1.0
	var message=title_group.get_node_or_null("DefeatMessage")
	if message:message.modulate.a=smoothstep(2.27,2.66,elapsed)
	if is_instance_valid(smoke):smoke.sample(elapsed,reduced_motion,presentation_skipped)
	if not won and result_title.material:result_title.material.set_shader_parameter("age",elapsed)
	var rows=title_group.get_node_or_null("ResultParticipants")
	if rows:rows.modulate.a=smoothstep(2.3,2.7,elapsed)
	result_actions.visible=elapsed >= (3.2 if won else 2.74)
	if is_instance_valid(progress_note):
		progress_note.modulate.a=smoothstep(3.20,3.80,elapsed)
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
	if not won:
		grade.set_shader_parameter("level",1.0-.42*smoothstep(1.22,2.32,elapsed))

func _input(event: InputEvent) -> void:
	if is_instance_valid(level_panel) or not is_visible_in_tree() or not app.application_active:
		return
	var pointer: int
	if event is InputEventScreenTouch:
		pointer = event.index
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer = -1
	else:
		return
	if event.is_pressed() and not event.is_canceled():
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
	presentation_skipped = true
	app.audio.stop_hunt_result_bgm()
	elapsed = VICTORY_INITIAL_SECONDS if won else DEFEAT_INITIAL_SECONDS
	if is_instance_valid(result_video):
		result_video.stop()
		finish_actor_motion()
	result_audio.stop()
	update_reveal()
	bonus.queue_redraw()
	set_process(false)


func finish_actor_motion() -> void:
	result_last.show()
	result_video.hide()
	result_first.hide()


func _process(delta: float) -> void:
	if is_instance_valid(result_video):
		result_video.paused=not app.application_active
	if is_instance_valid(result_audio):
		result_audio.stream_paused=not app.application_active
	if not app.application_active: return
	var prior := elapsed
	elapsed+=delta
	update_reveal()
	if not won and elapsed>=2.30:
		play_result_audio()
	if won and not reduced_motion:
		bonus.queue_redraw()
	if won and not reduced_motion and is_instance_valid(result_video) and floori(prior/6.0)!=floori(elapsed/6.0):
		if not motion_in_hold:
			motion_in_hold=true
			result_video.stream=load(RES+"han-result-success-glint.ogv")
		result_video.show()
		result_last.hide()
		result_video.play()
	if is_instance_valid(result_video) and result_video.is_playing() and result_video.stream_position>.03:
		result_first.hide()

func draw_bursts() -> void:
	if not won or reduced_motion or presentation_skipped: return
	var time := fposmod(elapsed,6.0)
	for i in BLOOMS.size():
		var info: Array = BLOOMS[i]
		var age: float = time-float(info[1])
		if age<=0 or age>=1.48: continue
		var phase := smoothstep(0.0,1.15,age)
		var origin: Vector2 = info[0]
		var tint: Color = info[3]
		var rays := 90 if i==0 else (60 if i<=2 else 34)
		for ray in rays:
			var angle := TAU*ray/rays + .016*sin(45.0*ray)
			var axis := Vector2.from_angle(angle)
			var reach := float(info[2]) * phase * (.78+.20*absf(sin(17.35*ray)))
			var at := origin + axis*reach + Vector2(0,30*age*age)
			var alpha := (1.0-smoothstep(.45,1.48,age)) * (.70+.30*absf(sin(ray*2.7+age*9)))
			bonus.draw_line(at-axis*(3.0+12*phase),at,Color(tint,.28*alpha),4.3,true)
			bonus.draw_line(at-axis*(2.0+8*phase),at,Color(tint,alpha),1.4,true)
	if time>=2.15 and time<=2.55 and elapsed<3.0 and int(reward.get("meat",0))>0:
		var p := (time-2.15)/.40
		for i in 22:
			var axis := Vector2.from_angle(i*TAU/22)
			var at := reward_group.position+(reward_group.get_node("HuntRewardMeatIcon") as TextureRect).get_rect().get_center()+axis*(5.0+41.0*p)
			bonus.draw_circle(at,2.8*(1-p)+.6,Color("ffe59c",1.0-p))


func write(parent: Control, value: String, rect: Rect2, font_size: int, color: Color) -> void:
	var label: Label = app.label(parent,value,font_size,color)
	label.add_theme_font_override("font",RESULT_SERIF)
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
	if leaving or app.hunt_preparing:
		return
	leaving = true
	callback.call()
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
	button.add_theme_font_override("font",RESULT_SERIF)
	button.add_theme_font_size_override("font_size",22 if won else 19)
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
	if is_instance_valid(result_video):
		result_video.stop()
		result_video.stream=null

func key_still(view:TextureRect)->void:
	var shader:=Shader.new()
	shader.code="""shader_type canvas_item;
void fragment(){vec4 c=COLOR;float key=step(c.r*1.7,c.b)*step(c.g*1.35,c.b)*step(c.r*1.2,c.g);COLOR=vec4(c.rgb,c.a*(1.-key));}"""
	var material:=ShaderMaterial.new();material.shader=shader;view.material=material
