extends Control

## Visual slots are separate from the six playable encounters in each saved chapter.
const STAGES_PER_CHAPTER := 6
const HUNT_CHAPTER_ONE := preload("res://scripts/hunt_chapter_one_catalog.gd")
const CHAPTERS := ["초원","숲"]
const TOTAL_STAGES := STAGES_PER_CHAPTER*2
const ART := "res://assets/ui/d0024/"
const FINAL_ART := "res://assets/ui/hunt-selection-01-final/"
const DESIGN := Vector2(1672,941)
const MEADOW := Vector2(1280,720)
const FINAL_FIELD := preload(FINAL_ART + "background.png")
const STILL_BOAR := preload(FINAL_ART + "boar-idle-still.png")
const SERIF := preload(FINAL_ART + "NotoSerifKR-Black.ttf")
const MEADOW_IDLE := preload("res://assets/ui/hunt-selection/hunt-meadow-idle-loop.ogv")
const CAMP_MASK := """
shader_type canvas_item;
uniform sampler2D minimum_plate : filter_linear;
void fragment() {
	vec2 p=UV*vec2(1280.0,720.0);
	// Enlarge just the flame around its ground contact, not the whole camp.
	vec2 flame=vec2(126.0,375.0)+(p-vec2(126.0,375.0))/1.45;
	vec3 pixel=texture(TEXTURE,flame/vec2(1280.0,720.0)).rgb;
	// The source plume starts above the old tent roof. Re-anchor its base
	// to the fire without moving either the source video or its playback clock.
	float height=clamp((375.0-p.y)/285.0,0.0,1.0);
	vec2 plume=vec2(126.0+(p.x-126.0)/mix(1.0,1.35,height),(p.y-375.0)/1.8+285.0);
	vec3 vapour=texture(TEXTURE,plume/vec2(1280.0,720.0)).rgb;
	vec3 plate=texture(minimum_plate,(plume-vec2(40.0,100.0))/vec2(200.0,300.0)).rgb;
	float area=smoothstep(70.0,90.0,plume.x)*(1.0-smoothstep(215.0,235.0,plume.x))*smoothstep(125.0,145.0,plume.y)*(1.0-smoothstep(275.0,295.0,plume.y));
	float chroma=max(vapour.r,max(vapour.g,vapour.b))-min(vapour.r,min(vapour.g,vapour.b));
	float neutral=1.0-smoothstep(.12,.28,chroma);
	float light=dot(vapour,vec3(.299,.587,.114));
	float base=dot(plate,vec3(.299,.587,.114));
	float change=light-base;
	float smoke=clamp((change-.035)/max(.15,1.0-base)*.8,0.0,.36)*smoothstep(.035,.09,change)*neutral*area;
	smoke*=smoothstep(65.0,145.0,p.y)*(1.0-smoothstep(365.0,395.0,p.y));
	float fire_area=1.0-smoothstep(.65,1.0,length((flame-vec2(126.0,361.0))/vec2(29.0,43.0)));
	float fire=fire_area*smoothstep(.52,.85,pixel.r)*smoothstep(.08,.30,pixel.r-pixel.b)*smoothstep(.22,.52,dot(pixel,vec3(.299,.587,.114)));
	float alpha=max(smoke,fire);
	COLOR=vec4(mix(vec3(.91,.92,.92),pixel,fire/max(.001,fire+smoke)),alpha);
}
"""
const BOAR_DISPLAY_SCALE := .86
const FIELD := preload(ART+"02-meadow-background.png")
const CAMP_SOURCE := Vector2(126,375)
const CAMP_TARGET := Vector2(113,391)
const CAMP_SCALE := .52
const BOAR := preload(ART+"03-boar-entrance-atlas.png")
const HOLD := preload(ART+"05-boar-settled-pose.png")
const ENTRY_AUDIO := preload("res://assets/ui/d0027/boar-entry-sync.wav")
const TOP_ENTRY := 1.99
const FOOTER_ENTRY := 2.29
const ENTRY_END := 2.56
const ENTRY_AUDIO_LEAD := .30
const IDLE_ART := "res://assets/ui/d0031/"
# Coordinates in the approved 1672×941 scene.
const STONE_RECTS := [
	Rect2(172,597,124,86), Rect2(318.5,621,107,74), Rect2(455,615,110,76),
	Rect2(596.5,628,103,71), Rect2(715.6,596.8,140.7,91.2), Rect2(871.5,624,105,73),
	Rect2(1008.5,619,107,74), Rect2(1148,626,104,72), Rect2(1283.5,615,109,75),
	Rect2(1403,558,145.95,126),
]
const NUMBER_CENTERS := [
	Vector2(234,640), Vector2(371.15,659.2), Vector2(511.26,651.11),
	Vector2(647.18,664.66), Vector2(786,642.4), Vector2(922.67,662.3),
	Vector2(1062.75,654.8), Vector2(1198.73,663.7), Vector2(1338.78,651.3), Vector2(1476,621),
]
const STONE_ART := [
	"stage-01-selected.png", "stage-02-cleared.png", "stage-03-next.png", "stage-04-base.png",
	"stage-05-base.png", "stage-06-base.png", "stage-07-base.png", "stage-08-base.png",
	"stage-09-base.png", "stage-10-base.png",
]
const ORBIT_GLOW := """
shader_type canvas_item;
void fragment() {
	vec4 stone_glow = texture(TEXTURE, UV);
	float travel = fract(TIME * 0.66);
	float intensity = exp(-pow((UV.x - mix(0.06, 0.94, travel)) * 16.0, 2.0));
	intensity *= sin(travel * PI);
	COLOR = vec4(min(stone_glow.rgb + vec3(0.28, 0.19, 0.08) * intensity, vec3(1.0)), stone_glow.a);
}
"""
var app: Node
var page: Control
var top_group: Control
var footer: Control
var backdrop: TextureRect
var camp_idle: VideoStreamPlayer
var static_motion := false
var boar: TextureRect
var shadow: TextureRect
var boar_frame := AtlasTexture.new()
var frames: Array = []
var hold_index := 42
var hold_at := Vector2(204,217)
var frame_index := -1
var chapter := 0
var elapsed := 0.0
var entry_presented := false
var audio_clock_started := false
var audio_clock_active := false
var voice := AudioStreamPlayer.new()
var skip_hint: Label
var skip_mouse := false
var skip_touch := -1
var entry_finished := false
var idle_elapsed := 0.0
var idle_frames: Array[AtlasTexture] = []
var idle_origin := Vector2(207,228)
var idle_extent := Vector2(281,176)
var idle_fps := 24.0
var regular_font := FontVariation.new()
var bold_font := FontVariation.new()

func _ready() -> void:
	var weight := TextServerManager.get_primary_interface().name_to_tag("wght")
	regular_font.base_font=FigmaArt.NOTO
	regular_font.variation_opentype={weight:400.0}
	bold_font.base_font=FigmaArt.NOTO
	bold_font.variation_opentype={weight:700.0}
	app.warm_hunt_resources()
	mouse_filter=Control.MOUSE_FILTER_STOP
	clip_contents=true
	chapter=0 if int(app.chapter_one_story_number(int(app.hunt_stage))) > 0 else int(app.hunt_stage)/STAGES_PER_CHAPTER
	backdrop=app.picture(self,FINAL_FIELD if chapter==0 else FIELD,Rect2())
	backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var gradient := Gradient.new()
	gradient.colors=PackedColorArray([Color(0,0,0,.31),Color(0,0,0,0)])
	var soft := GradientTexture2D.new()
	soft.gradient=gradient
	soft.fill=GradientTexture2D.FILL_RADIAL
	soft.fill_from=Vector2(.5,.5)
	soft.fill_to=Vector2(1,.5)
	shadow=app.picture(self,soft,Rect2())
	shadow.stretch_mode=TextureRect.STRETCH_SCALE
	boar=app.picture(self,null,Rect2())
	boar.stretch_mode=TextureRect.STRETCH_SCALE
	boar_frame.atlas=BOAR
	boar_frame.filter_clip=true
	var metadata: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/d0024-boar-entrance.json"))
	if metadata is Dictionary:
		frames=metadata.get("frames",[])
		hold_index=int(metadata.get("hold_frame",42))
		var origin: Array=metadata.get("hold_pose_source_top_left_xy",[204,217])
		hold_at=Vector2(origin[0],origin[1])
	voice.bus=&"SFX"
	voice.stream=ENTRY_AUDIO
	voice.volume_db=linear_to_db(.50*preload("res://scripts/hunt_audio.gd").HUNT_GAIN)
	add_child(voice)
	skip_hint=title(self,"스킵",Rect2(),23)
	skip_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	skip_hint.add_theme_color_override("font_outline_color",Color("432e1c"))
	skip_hint.add_theme_constant_override("outline_size",4)
	static_motion=reduce_motion()
	if static_motion:
		entry_finished=true
		elapsed=ENTRY_END
		set_process(false)
	resized.connect(draw_page)
	draw_page()
	if not static_motion:
		for index in range(1,4):
			ResourceLoader.load_threaded_request(IDLE_ART+"boar-idle-atlas-%02d.png"%index)
	if not entry_finished:
		if DisplayServer.get_name()=="headless":
			entry_presented=true
		else:
			RenderingServer.frame_post_draw.connect(mark_entry_presented,CONNECT_ONE_SHOT)

func mark_entry_presented() -> void:
	entry_presented=true

func reduce_motion() -> bool:
	if OS.get_cmdline_user_args().has("--reduce-motion") or app.settings.get_value("app","reduce_motion",false):
		return true
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):return false
	var wrapper := Engine.get_singleton("JavaClassWrapper")
	if wrapper==null:return false
	var settings_class: Variant=wrapper.wrap("android.provider.Settings$Global")
	var activity: Variant=Engine.get_singleton("AndroidRuntime").getActivity()
	return settings_class!=null and activity!=null and float(settings_class.getFloat(activity.getContentResolver(),"animator_duration_scale",1.0))<=0.0

func _process(delta: float) -> void:
	if is_instance_valid(camp_idle):camp_idle.paused=not app.application_active
	if entry_finished:
		if chapter == 0 and not static_motion and app.application_active and is_visible_in_tree():
			if idle_frames.is_empty() and not load_boar_idle():
				return
			idle_elapsed += delta
			layout_boar()
		return
	if not entry_presented:return
	if not app.application_active:
		voice.stream_paused=true
		return
	voice.stream_paused=false
	if not audio_clock_started:
		audio_clock_started=true
		audio_clock_active = not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX"))
		if audio_clock_active:voice.play()
		return
	if voice.playing:
		var mixed_position := voice.get_playback_position()
		# Start interpolation only after the driver has mixed this stream.
		var audible_position := mixed_position
		if mixed_position>0.0:
			audible_position += AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency()
		elapsed=maxf(elapsed,audible_position-ENTRY_AUDIO_LEAD)
	else:
		if audio_clock_active:
			# The playback cursor resets at EOF while the queued tail still drains.
			audio_clock_active = false
			elapsed = maxf(elapsed,ENTRY_AUDIO.get_length()-AudioServer.get_output_latency()-ENTRY_AUDIO_LEAD)
		elapsed+=delta
	layout_boar()
	update_groups()
	if elapsed>=ENTRY_END:finish_entry()

func finish_entry(skipped := false) -> void:
	if entry_finished:return
	entry_finished=true
	elapsed=ENTRY_END
	if skipped:voice.stop()
	skip_hint.hide()
	layout_boar()
	update_groups()
	sync_camp_idle()

func sync_camp_idle() -> void:
	var allow_idle := chapter==0 and not static_motion and DisplayServer.get_name()!="headless"
	if not allow_idle:
		if is_instance_valid(camp_idle):
			camp_idle.stop()
			camp_idle.hide()
		return
	if not is_instance_valid(camp_idle):
		camp_idle = VideoStreamPlayer.new()
		camp_idle.name = "CampfireAndSmoke"
		camp_idle.stream = MEADOW_IDLE
		camp_idle.expand = true
		camp_idle.loop = true
		camp_idle.volume_db = -80.0
		camp_idle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		camp_idle.material = camp_material()
		add_child(camp_idle)
		move_child(camp_idle,backdrop.get_index()+1)
	camp_idle.show()
	fit_camp_idle()
	if not camp_idle.is_playing():camp_idle.play()
	camp_idle.paused=not app.application_active
	set_process(true)

func camp_material()->ShaderMaterial:
	var shader:=Shader.new();shader.code=CAMP_MASK
	var material:=ShaderMaterial.new();material.shader=shader
	material.set_shader_parameter("minimum_plate",preload("res://assets/ui/d0061/camp-min.png"))
	return material

func fit_camp_idle() -> void:
	if not is_instance_valid(camp_idle):return
	var cover := maxf(size.x/MEADOW.x,size.y/MEADOW.y)
	var offset:=(size-MEADOW*cover)*.5
	camp_idle.size=MEADOW*CAMP_SCALE*cover
	camp_idle.position=offset+(CAMP_TARGET-CAMP_SOURCE*CAMP_SCALE)*cover

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not app.application_active:return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed and not entry_finished and get_global_rect().has_point(event.position):
			skip_mouse=true
			finish_entry(true)
			get_viewport().set_input_as_handled()
		elif not event.pressed and skip_mouse:
			skip_mouse=false
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		if event.pressed and not entry_finished and get_global_rect().has_point(event.position):
			skip_touch=event.index
			finish_entry(true)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index==skip_touch:
			skip_touch=-1
			get_viewport().set_input_as_handled()

func layout_boar() -> void:
	if chapter == 0 and static_motion:
		var design_cover := maxf(size.x/DESIGN.x,size.y/DESIGN.y)
		boar.texture=STILL_BOAR
		boar.position=(size-DESIGN*design_cover)*.5+Vector2(280,303)*design_cover
		boar.size=Vector2(319,208)*design_cover
		shadow.hide()
		return
	shadow.show()
	var cover := maxf(size.x/MEADOW.x,size.y/MEADOW.y)
	var offset := (size-MEADOW*cover)*.5
	if entry_finished and chapter == 0 and not idle_frames.is_empty() and not static_motion:
		boar.texture = idle_frames[int(idle_elapsed * idle_fps) % idle_frames.size()]
		boar.position = offset + idle_origin * cover
		boar.size = idle_extent * cover
		frame_index = -1
		return
	var index := mini(hold_index,int(elapsed*24.0))
	var origin := hold_at
	var extent := HOLD.get_size()
	if not frames.is_empty():
		var data: Dictionary=frames[clampi(index,0,frames.size()-1)]
		var cut: Array=data.atlas_rect_xywh
		var at: Array=data.source_top_left_xy
		origin=Vector2(at[0],at[1])
		extent=Vector2(cut[2],cut[3])
		if index!=frame_index:
			boar_frame.region=Rect2(cut[0],cut[1],cut[2],cut[3])
			boar.texture=boar_frame
	else:
		boar.texture=HOLD
	frame_index=index
	var display_extent := extent*BOAR_DISPLAY_SCALE
	var display_origin := origin+Vector2((extent.x-display_extent.x)*.5,extent.y-display_extent.y-13)
	boar.position=offset+display_origin*cover
	boar.size=display_extent*cover
	shadow.position=offset+(display_origin+Vector2(display_extent.x*.08,display_extent.y-15))*cover
	shadow.size=Vector2(display_extent.x*.87,30)*cover

func load_boar_idle() -> bool:
	var paths: Array[String] = []
	for index in range(1,4):
		var path := IDLE_ART+"boar-idle-atlas-%02d.png"%index
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_LOADED:
			return false
		paths.append(path)
	var atlas_pages: Array[Texture2D] = []
	for path in paths:
		atlas_pages.append(ResourceLoader.load_threaded_get(path))
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/d0031-boar-idle.json"))
	if not data is Dictionary:
		return false
	var at: Array = data.source_top_left_xy
	var cell: Array = data.frame_cell_size_px
	idle_origin = Vector2(at[0],at[1])
	idle_extent = Vector2(cell[0],cell[1])
	idle_fps = float(data.fps)
	for entry in data.frames:
		var cut: Array = entry.rect_xywh
		var frame := AtlasTexture.new()
		frame.atlas = atlas_pages[int(entry.atlas)]
		frame.region = Rect2(cut[0],cut[1],cut[2],cut[3])
		frame.filter_clip = true
		idle_frames.append(frame)
	return not idle_frames.is_empty()

func update_groups() -> void:
	move_group(top_group,TOP_ENTRY,-18.0)
	move_group(footer,FOOTER_ENTRY,20.0)

func move_group(group: Control, start: float, shift: float) -> void:
	group.visible=elapsed>=start
	var phase := clampf((elapsed-start)/.30,0,1)
	group.modulate.a=smoothstep(0,.32,phase)
	group.position.y=shift*(1.0-Tween.interpolate_value(0.0,1.0,phase,1.0,Tween.TRANS_BACK,Tween.EASE_OUT))
	group.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_ENABLED if phase>=.32 else Control.MOUSE_BEHAVIOR_DISABLED

func progress() -> int:
	return int(app.model.state.get("hunt_cleared",0))

func layer(parent: Control) -> Control:
	var group := Control.new()
	group.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(group)
	return group

func draw_page() -> void:
	if size.x <= 0 or size.y <= 0: return
	backdrop.texture=FINAL_FIELD if chapter == 0 else FIELD
	backdrop.size=size
	sync_camp_idle()
	layout_boar()
	if is_instance_valid(page):
		remove_child(page)
		page.queue_free()
	page=layer(self)
	var unit := minf(size.x/DESIGN.x,size.y/DESIGN.y)
	skip_hint.visible=not entry_finished
	skip_hint.position=Vector2(size.x-maxf(20.0,app.safe.x)-60.0,size.y-maxf(20.0,app.safe.y)-31.0)
	skip_hint.size=Vector2(60,31)
	move_child(skip_hint,-1)
	page.scale=Vector2.ONE*unit
	page.position=(size-DESIGN*unit)*.5
	var margin := page.position/unit
	var fog_size := Vector2(320,195)
	var left := -margin.x
	var right := DESIGN.x+margin.x-fog_size.x
	var top := -margin.y
	var bottom := DESIGN.y+margin.y-fog_size.y
	art(page,"fog-bottom-right.png",Rect2(Vector2(right,bottom),fog_size))
	art(page,"fog-bottom-left.png",Rect2(Vector2(left,bottom),fog_size))
	art(page,"fog-top-right.png",Rect2(Vector2(right,top),fog_size))
	art(page,"fog-top-left.png",Rect2(Vector2(left,top),fog_size))
	top_group=layer(page)
	footer=layer(page)
	art(top_group,"chapter-cloud.png",Rect2(575,5,522,141)).name="SelectorTitlePlate"
	var chapter_title := title(top_group,"제%d장 %s"%[chapter+1,CHAPTERS[chapter]],Rect2(715.5,65,241,54),35,Color("f5e8ce"),SERIF)
	chapter_title.add_theme_color_override("font_shadow_color",Color(.07,.13,.22,.72))
	chapter_title.add_theme_constant_override("shadow_offset_y",2)
	chapter_arrow(-1, Rect2(700,79,26,26), "chapter-prev.png")
	chapter_arrow(1, Rect2(936,74,36,36), "chapter-next.png")
	var back := action(top_group,Rect2(30,50,65,64),exit_selection)
	back.name="HuntSelectionBack"
	back.accessibility_name="뒤로"
	art(back,"back.png",Rect2(Vector2.ZERO,back.size))
	var rules := action(top_group,Rect2(1487,61,147,55),open_rules)
	rules.name="HuntSelectionRules"
	rules.accessibility_name="사냥 규칙"
	art(rules,"rules-wood.png",Rect2(Vector2.ZERO,rules.size))
	art(rules,"rules-book.png",Rect2(17,16,23,23))
	title(rules,"규칙",Rect2(47,2,87,50),28,Color("fff1d1"))
	for slot in 10:
		add_stage(slot)
	var prepare := action(footer,Rect2(693,769,286,94),app.prepare_selected_hunt)
	prepare.name="PrepareHunt"
	prepare.accessibility_name="사냥 준비"
	art(prepare,"prepare-shadow.png",Rect2(6,75,263,17))
	art(prepare,"prepare-stone.png",Rect2(0,0,286,90))
	title(prepare,"사냥 준비",Rect2(91,19,164,50),30,Color("572d14"),SERIF)
	prepare.disabled=(0 if int(app.chapter_one_story_number(int(app.hunt_stage))) > 0 else int(app.hunt_stage)/STAGES_PER_CHAPTER)!=chapter or not app.hunt_stage_is_unlocked(int(app.hunt_stage))
	prepare.modulate.a=.62 if prepare.disabled else 1.0
	update_groups()

func chapter_arrow(direction: int, rect: Rect2, asset: String) -> void:
	var button := action(top_group,rect.grow(10),change_chapter.bind(direction))
	button.disabled=chapter+direction<0 or chapter+direction>=CHAPTERS.size()
	button.accessibility_name="이전 장" if direction<0 else "다음 장"
	art(button,asset,Rect2(Vector2(10,10),rect.size))


# Saved IDs are dense; displayed stages temporarily have unimplemented slots.
static func are_adjacent_playable_slots(current: int, next: int) -> bool:
	var chapter_size := STAGES_PER_CHAPTER
	var current_slot := current % chapter_size
	var next_slot := next % chapter_size
	var current_display := 9 if current_slot == chapter_size - 1 else current_slot
	var next_display := 9 if next_slot == chapter_size - 1 else next_slot
	return next == current + 1 and (next_display == current_display + 1 or (current_display == 9 and next_display == 0))


func add_stage(slot: int) -> void:
	var boss := slot==9
	var midboss := slot==4
	var story := chapter == 0 and bool(app.chapter_one_preview_enabled())
	var real := story or slot<5 or boss
	var stage_id := HUNT_CHAPTER_ONE.route_id(slot+1) if story else chapter*STAGES_PER_CHAPTER+(STAGES_PER_CHAPTER-1 if boss else slot)
	var unlocked := real and bool(app.hunt_stage_is_unlocked(stage_id))
	var completed: Dictionary = app.chapter_one_story_completions() if story else {}
	var done: bool = unlocked and (completed.get(HUNT_CHAPTER_ONE.STAGE_KEYS[slot], false) == true if story else stage_id<progress())
	var selected: bool = unlocked and stage_id==app.hunt_stage
	var current := unlocked and (HUNT_CHAPTER_ONE.next_number(completed)==slot+1 if story else stage_id==progress())
	var stone: Rect2 = STONE_RECTS[slot]
	var tile := action(footer,stone.grow(7),choose.bind(stage_id) if real else Callable())
	tile.name="HuntStage%d"%stage_id if real else "UnavailableSlot%d"%(slot+1)
	tile.disabled=not unlocked
	tile.accessibility_name="%d단계%s"%[slot+1," 잠김" if not unlocked else ""]
	if boss or midboss:
		var halo := Rect2(1376,538,199.95,163) if boss else Rect2(690.7,576.8,190.7,128.2)
		art(tile,"stage-10-halo.png" if boss else "stage-05-halo.png",Rect2(halo.position-tile.position,halo.size))
	var skin: String = STONE_ART[slot]
	if slot==0 and done and not selected:skin="stage-01-cleared.png"
	if slot==2 and selected:skin="stage-03-selected.png"
	if slot==1 and not done and not selected and not current:skin="stage-09-base.png"
	var rock := art(tile,skin,Rect2(stone.position-tile.position,stone.size))
	rock.name="StageStone"
	if done and not selected and slot>=2:
		rock.modulate=Color(.70,.68,.65)
	if selected:
		var orbit_size := Vector2(146,122)*stone.size.x/110.0
		var orbit_position := Vector2(stone.get_center().x-orbit_size.x*.5,stone.end.y-orbit_size.y*.90)
		var orbit := art(tile,"selected-orbit.png" if static_motion else "selected-orbit.svg",Rect2(orbit_position-tile.position,orbit_size))
		orbit.name="StageSelectedOrbit"
		if not static_motion:
			var shader := Shader.new()
			shader.code=ORBIT_GLOW
			var material := ShaderMaterial.new()
			material.shader=shader
			orbit.material=material
	elif current:
		var marker_at := Vector2(stone.get_center().x-16,stone.end.y+1)
		art(tile,"next-challenge-marker.png" if static_motion else "next-challenge-marker.svg",Rect2(marker_at-tile.position,Vector2(32,30))).name="StageNextChallenge"
	var number_at: Vector2 = NUMBER_CENTERS[slot]-tile.position
	var number_color := Color.WHITE if selected else Color("a19f9a") if done else Color("131211")
	var number := title(tile,str(slot+1),Rect2(number_at-Vector2(43.5,21),Vector2(87,42)),42 if selected else 32,number_color)
	number.name="StageNumber"
	number.add_theme_color_override("font_shadow_color",Color(.16,.10,.06,.72) if selected or done else Color(.58,.53,.47,.55))
	number.add_theme_constant_override("shadow_offset_y",1)
	if boss or midboss:
		var caption_y := 654.0 if boss else 658.0
		title(tile,"최종 보스" if boss else "중간 보스",Rect2(stone.get_center().x-58.5-tile.position.x,caption_y-tile.position.y,117,25),15,Color("faf0d7"))
	if not unlocked:
		var lock_size := 40.3 if boss else 39.0 if midboss else 35.1
		var lock_art := "stage-10-gold-lock.png" if boss else "stage-05-gold-lock.png" if midboss else "stage-04-gold-lock.png"
		var lock_origin := Vector2(stone.get_center().x-lock_size*.5,stone.position.y-17.5)-tile.position
		art(tile,lock_art,Rect2(lock_origin,Vector2.ONE*lock_size)).name="StageLockedIcon"


func choose(stage_id: int) -> void:
	if not app.hunt_stage_is_unlocked(stage_id):return
	app.hunt_stage=stage_id
	app.warm_hunt_resources(stage_id)
	draw_page()

func change_chapter(direction: int) -> void:
	chapter=clampi(chapter+direction,0,CHAPTERS.size()-1)
	draw_page()
	sync_camp_idle()

func exit_selection() -> void:
	app.show_screen("play")

func open_rules() -> void:
	if app.modal:return
	var scroll: ScrollContainer = app.show_modal("사냥 규칙","",[],false,true,false,Vector2(735,429),false,true)
	var overlay: Control = app.overlay
	var standard_panel := scroll.get_parent().get_parent() as Control
	standard_panel.hide()
	var backdrop_button := overlay.get_node("ModalBackdrop") as ColorRect
	backdrop_button.color=Color.TRANSPARENT
	var scrim := art(overlay,"rules-scrim.png",Rect2())
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := layer(overlay)
	panel.size=Vector2(1280,748)
	panel.mouse_filter=Control.MOUSE_FILTER_STOP
	var fit_panel := func():
		var area := overlay.size
		var factor := minf(area.x/DESIGN.x,area.y/DESIGN.y)
		panel.scale=Vector2.ONE*factor
		panel.position=(area-panel.size*factor)*.5
	overlay.resized.connect(fit_panel)
	fit_panel.call()
	art(panel,"rules-panel-parchment.png",Rect2(Vector2.ZERO,panel.size))
	var heading := title(panel,"사냥 규칙",Rect2(30,30,188,58),48,Color("3a2112"),SERIF)
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	art(panel,"rules-panel-divider.png",Rect2(30,112,1220,1))
	var close := action(panel,Rect2(1205,11,64,64),app.close_modal)
	close.name="HuntRulesClose"
	close.accessibility_name="사냥 규칙 닫기"
	art(close,"rules-panel-close.png",Rect2(Vector2.ZERO,close.size))
	var statements := [
		"[color=#733d18][b]스테이지[/b][/color]를 선택한 뒤 [color=#733d18][b]사냥 준비[/b][/color]를 누르세요.",
		"완료한 사냥터는 [color=#733d18][b]다시 도전[/b][/color]할 수 있습니다.",
		"일반 스테이지 다섯 곳을 완료하면 [color=#a32918][b]보스 스테이지[/b][/color]가 열립니다." if app.hunt_stage_is_unlocked(HUNT_CHAPTER_ONE.route_id(2)) or chapter>0 else "현재는 [color=#a32918][b]1-1[/b][/color]에 도전할 수 있습니다.",
	]
	for index in statements.size():
		var y := 150.0+index*78.0
		var badge := Panel.new()
		panel.add_child(badge)
		badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
		badge.position=Vector2(30,y)
		badge.size=Vector2(54,44)
		var style := StyleBoxFlat.new()
		style.bg_color=Color(.71,.47,.20,.17)
		style.border_color=Color(.71,.47,.20,.35)
		style.set_border_width_all(1)
		style.set_corner_radius_all(4)
		badge.add_theme_stylebox_override("panel",style)
		title(badge,"%02d"%(index+1),Rect2(Vector2.ZERO,badge.size),24,Color("683b19"))
		var sentence := RichTextLabel.new()
		panel.add_child(sentence)
		sentence.position=Vector2(106,y)
		sentence.size=Vector2(1144,50)
		sentence.bbcode_enabled=true
		sentence.scroll_active=false
		sentence.mouse_filter=Control.MOUSE_FILTER_IGNORE
		sentence.add_theme_font_override("normal_font",regular_font)
		sentence.add_theme_font_override("bold_font",bold_font)
		sentence.add_theme_font_size_override("normal_font_size",36)
		sentence.add_theme_font_size_override("bold_font_size",36)
		sentence.add_theme_color_override("default_color",Color("472916"))
		sentence.text=statements[index]

func art(parent: Control, asset: String, rect: Rect2) -> TextureRect:
	var picture: TextureRect = app.picture(parent,load(FINAL_ART+asset),rect)
	picture.stretch_mode=TextureRect.STRETCH_SCALE
	return picture

func title(parent: Control, value: String, rect: Rect2, font_size: int, color := Color("fff1cd"), font: Font = null) -> Label:
	return FigmaArt.text(parent,value,rect,font_size,bold_font if font == null else font,color)


func action(parent: Control, rect: Rect2, callback: Callable) -> DemoButton:
	var button: DemoButton=app.button(parent,"",callback if callback.is_valid() else func():pass)
	button.custom_minimum_size=Vector2.ZERO
	button.position=rect.position
	button.size=rect.size
	for state in ["normal","hover","pressed","disabled","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	return button
