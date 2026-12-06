extends Control

const ART := "res://assets/ui/hunt-result/"
const FAILURE_ROW_WIDTH := 436.0
const CTA_WIDTH := 170.0
const VICTORY_INITIAL_SECONDS := 5.0
const DEFEAT_INITIAL_SECONDS := 3.0

var app: Node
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
		float warm = radial * .29 + .045;
		COLOR = vec4(vec3(.98,.73,.30), warm);
	} else {
		float spot = (1.0-smoothstep(0.0,1.0,length((p-vec2(.26,.40))/vec2(.22,.66))));
		COLOR = vec4(mix(vec3(.09,.17,.22),vec3(.85,.68,.43),spot*.86), mix(.42,.24,spot*level));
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
	make_actor()
	bonus = Node2D.new()
	bonus.name = "Res065Bursts"
	plate.add_child(bonus)
	bonus.draw.connect(draw_bursts)
	title_group = section(plate,"ResultTitleGroup")
	make_title()
	build_header()
	build_actions()
	if won:
		build_rewards()
	else:
		write(title_group,"전력을 정비하고 다시 도전하세요.",Rect2(497,151,406,25),18,Color("f4e7cc"))
		var hints := section(title_group,"ResultFailureHints")
		hints.position.x = 497.0
		followup(hints,"전투력 향상",180,"icon-spear.png")
		followup(hints,"모집",241,"icon-horn.png")
		for item in hints.get_children():
			item.scale = Vector2(406.0/FAILURE_ROW_WIDTH,.92)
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
	var factor := maxf(.01,minf(size.x/960.0,size.y/540.0))
	layout.scale = Vector2.ONE*factor
	layout.position = (size-layout.size*factor)*.5
	var bounds := Rect2(-layout.position/factor,size/factor)
	if is_instance_valid(header):
		header.position = bounds.position+Vector2(24,24)
	if is_instance_valid(result_actions):
		var width := 326.0 if result_actions.get_child(1).visible else 154.0
		result_actions.position = bounds.end-Vector2(24+width,24+45)
	if not won:
		grade_layer.position = -layout.position / factor
		grade_layer.size = size / factor
		var viewport_size := size.max(Vector2.ONE)
		grade.set_shader_parameter("presentation_size", layout.size * factor / viewport_size)
		grade.set_shader_parameter("presentation_offset", layout.position / viewport_size)

func build_header() -> void:
	header = section(plate,"Res065StageHeader")
	var chapter: int = app.hunt_stage / 6
	var step: int = app.hunt_stage % 6
	var story := int(app.chapter_one_story_number(int(app.hunt_stage)))
	if story > 0:
		chapter = 0
		step = story - 1
	var region := "초원" if chapter == 0 else "숲"
	var boss := story == 10 if story > 0 else step == 5
	var detail := "두목" if boss else "%d단계" % (step+1)
	write(header,"%d장 · %s / %s" % [chapter+1,region,detail],Rect2(61,1.5,360,38),28,Color("fff0d0"))
	header.get_child(0).name = "ResultStageContext"
	village_back=app.button(header,"",func(): _leave(app.leave_hunt_result_to_village))
	village_back.name="ResultBackToVillage"
	village_back.position=Vector2(-5,-5)
	village_back.size=Vector2(51,52)
	for state in ["normal","hover","pressed","focus"]:
		village_back.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	app.picture(village_back,preload("res://assets/ui/d0024/08-ui-back-button.png"),Rect2(5,5,41,41))

func build_actions() -> void:
	result_actions = section(plate,"ResultActions")
	result_actions.position = Vector2(575,449)
	var a := result_button(result_actions,"사냥터 선택" if won else "마을로",0,false,app.close_hunt if won else app.leave_hunt_result_to_village)
	var b := result_button(result_actions,"이어서 하기" if won else "다시 준비",172,true,app.prepare_next_hunt if won else app.retry_hunt)
	a.name = "ResultStageSelect" if won else "ResultLeave"
	b.name = "ResultNextStage" if won else "ResultRetry"
	for item in [a,b]:
		item.position.y = 0.0
		item.size = Vector2(154,45)
		var skin := item.get_child(0) as TextureRect
		skin.size = item.size
	if won and app.next_hunt_stage_id() < 0:
		b.hide()

func make_title() -> void:
	var tone := Color("ffdf9a") if won else Color("e1cba1")
	var badge := Node2D.new()
	badge.position = Vector2(530,109)
	title_group.add_child(badge)
	badge.draw.connect(func():
		badge.draw_arc(Vector2.ZERO,34.0,.08,TAU-.12,48,tone,1.5,true)
		var shapes := [PackedVector2Array([Vector2(-14,4),Vector2(2,-28),Vector2(8,-15),Vector2(5,-5),Vector2(-5,14)])]
		if won:
			shapes[0] = PackedVector2Array([Vector2(-14,5),Vector2(2,-28),Vector2(10,-17),Vector2(7,1),Vector2(-7,24)])
		else:
			shapes[0] = PackedVector2Array([Vector2(-7,-2),Vector2(2,-28),Vector2(9,-17),Vector2(7,-5),Vector2(1,-8)])
			shapes.append(PackedVector2Array([Vector2(-14,4),Vector2(-5,-2),Vector2(4,0),Vector2(-7,23)]))
		for shape in shapes:
			badge.draw_colored_polygon(shape,Color(tone,.87))
	)
	var tex := AtlasTexture.new()
	tex.atlas = load(RES+("victory-title-glyph.png" if won else "defeat-title-glyph.png"))
	tex.region = Rect2(0,0,690,156)
	var title_rect := Rect2(580,77,269,60)
	var outline: TextureRect = app.picture(title_group,tex,Rect2(title_rect.position+Vector2(2,3),title_rect.size))
	outline.modulate = Color(.15,.095,.055,.94)
	app.picture(title_group,tex,title_rect).modulate=tone

func build_rewards() -> void:
	var unlocked: bool = progression_advanced and app.next_hunt_stage_id() >= 0
	var message := "진행 보상 · 다음 단계 해금" if unlocked else ("진행 보상" if progression_advanced else "이미 완료한 사냥입니다.")
	progress_note = app.label(title_group,message,18,Color("f1daaf"))
	progress_note.name="ResultProgressNotice"
	progress_note.position=Vector2(497,151)
	progress_note.size=Vector2(401,25)
	apply_text_shadow(progress_note)
	for i in clampi(stars,0,3):
		var star: Label = app.label(plate,"★",32,Color("ffce64"))
		star.position = Vector2(498+34*i,196)
		star.size = Vector2(37,41)
		apply_text_shadow(star)
		star_labels.append(star)
	reward_group=section(plate,"ResultRewardReveal")
	reward_group.position=Vector2(497,239)
	if int(reward.get("meat",0)) > 0:
		app.picture(reward_group,DemoArt.icon("meat"),Rect2(0,0,31,31)).name="HuntRewardMeatIcon"
		coin_count=app.label(reward_group,"고기 +%d" % int(reward.meat),22,Color("fff0d0"))
		coin_count.name="HuntRewardMeat"
		coin_count.position=Vector2(41,0)
		coin_count.size=Vector2(330,34)
		apply_text_shadow(coin_count)

func make_actor() -> void:
	var prefix := RES+"han-result-"+("success" if won else "failure")
	var stream := load(prefix+".ogv") as VideoStream if not reduced_motion else null
	var actor_rect := Rect2(-263,70,1008,567) if won else Rect2(-255,23,1040,585)
	result_last=app.picture(plate,load(prefix+"-end.png"),actor_rect)
	result_last.name="ConfirmedResultStill"
	if stream == null:
		return
	result_last.hide()
	result_first=app.picture(plate,load(prefix+"-start.png"),actor_rect)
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
	header.modulate.a=h
	village_back.disabled=h<=.01
	title_group.modulate.a=1.0 if won else smoothstep(2.27,2.66,elapsed)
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
	if not is_visible_in_tree() or not app.application_active:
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
			if Rect2(38,26,302,55).has_point(at) or Rect2(496,77,363,190).has_point(at): continue
			var alpha := (1.0-smoothstep(.45,1.48,age)) * (.70+.30*absf(sin(ray*2.7+age*9)))
			bonus.draw_line(at-axis*(3.0+12*phase),at,Color(tint,.28*alpha),4.3,true)
			bonus.draw_line(at-axis*(2.0+8*phase),at,Color(tint,alpha),1.4,true)
	if time>=2.15 and time<=2.55 and elapsed<3.0 and int(reward.get("meat",0))>0:
		var p := (time-2.15)/.40
		for i in 22:
			var axis := Vector2.from_angle(i*TAU/22)
			var at := Vector2(512,253)+axis*(5.0+41.0*p)
			bonus.draw_circle(at,2.8*(1-p)+.6,Color("ffe59c",1.0-p))


func write(parent: Control, value: String, rect: Rect2, font_size: int, color: Color) -> void:
	var label: Label = app.label(parent,value,font_size,color)
	label.position = rect.position
	label.size = rect.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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
	button.size = Vector2(CTA_WIDTH,52)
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
