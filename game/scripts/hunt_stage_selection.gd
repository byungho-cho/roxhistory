extends Control

## Visual slots are separate from the six playable encounters in each saved chapter.
const STAGES_PER_CHAPTER := 6
const HUNT_CHAPTER_ONE := preload("res://scripts/hunt_chapter_one_catalog.gd")
const CHAPTERS := ["초원","숲"]
const TOTAL_STAGES := STAGES_PER_CHAPTER*2
const ART := "res://assets/ui/d0024/"
const FINAL_ART := "res://assets/ui/hunt-selection-01-final/"
const DESIGN := Vector2(1672,941)
const PREPARE_ORIGINAL_Y := 769.0
const PREPARE_VISIBLE_HEIGHT := 92.0
const MEADOW := Vector2(1280,720)
const FINAL_FIELD := preload(FINAL_ART + "background.png")
const STILL_BOAR := preload("res://assets/ui/d0097/figma-final/boar-approved.png")
const SERIF := preload(FINAL_ART + "NotoSerifKR-Black.ttf")
const AUTO_HUNT_FONT := preload(FINAL_ART + "auto-hunt-NotoSerifKR-Black.ttf")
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
const REVEAL_AUDIO := preload("res://assets/ui/d0024/07-sfx-parchment-swipe.wav")
const BOAR_HOOF_GAIN := .50 * preload("res://scripts/hunt_audio.gd").HUNT_GAIN
const BOAR_HOOF_START_GAIN := .32
const BOAR_HOOF_RAMP_START := .41
const BOAR_HOOF_RAMP_END := 1.48
const BOAR_HOOF_TAIL_END := 1.93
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
const D0097 := "res://assets/ui/d0097/"
const NUMBER_SIZE := 42
const NUMBER_BOX := Vector2(110, 88)
const DIGIT_CAP_HEIGHT := .733
const SELECTION_SECONDS := .23
const ORBIT_DELAY := .12
const STONE_ART := [
	"stage-01-selected.png", "stage-02-cleared.png", "stage-03-next.png", "stage-04-base.png",
	"stage-05-base.png", "stage-06-base.png", "stage-07-base.png", "stage-08-base.png",
	"stage-09-base.png", "stage-10-base.png",
]
const ORBIT_GLOW := """
shader_type canvas_item;
varying vec4 tint;
uniform float pulse = 0.0;

void vertex() { tint = COLOR; }

void fragment() {
	vec4 stone_glow = texture(TEXTURE, UV);
	vec2 spot = (UV - vec2(.835, .835)) * vec2(9.0, 11.0);
	float flash = exp(-dot(spot, spot)) * pulse;
	COLOR = vec4(mix(stone_glow.rgb, vec3(1.0, .90, .62), flash),
		max(stone_glow.a, .42 * flash)) * tint;
}
"""
const STONE_BLEND := """
shader_type canvas_item;
varying vec4 tint;
uniform sampler2D selected_texture : source_color, filter_linear;
uniform float selection = 0.0;

void vertex() { tint = COLOR; }

void fragment() {
	vec4 idle = texture(TEXTURE, UV);
	vec4 selected = texture(selected_texture, UV);
	float alpha = mix(idle.a, selected.a, selection);
	vec3 rgb = mix(idle.rgb * idle.a, selected.rgb * selected.a, selection);
	COLOR = vec4(rgb / max(alpha, .0001), alpha) * tint;
}
"""

class StageAppearance:
	var tile: DemoButton
	var rock: TextureRect
	var number: Label
	var orbit: TextureRect
	var halo: TextureRect
	var marker: TextureRect
	var dim := Color.WHITE
	var number_color: Color
	var shadow_color: Color
	var selection := 0.0
	var pulse := 0.0
	var transition: Tween

	func paint(weight: float) -> void:
		selection = weight
		if halo != null: halo.modulate.a = weight
		rock.modulate = dim
		if rock.material != null and not rock.has_meta("next_sheen"):
			rock.material.set_shader_parameter("selection", weight)
		number.scale = Vector2.ONE
		number.add_theme_color_override("font_color", number_color)
		number.add_theme_color_override("font_shadow_color", shadow_color)

	func paint_pulse(value: float) -> void:
		pulse = value
		orbit.material.set_shader_parameter("pulse", value)

	func show_selection(selected: bool, animate: bool) -> void:
		var target := 1.0 if selected else 0.0
		if transition != null: transition.kill()
		if not animate:
			paint(target)
			if orbit != null: orbit.modulate.a = target
			if marker != null: marker.modulate.a = 1.0 - target
			return
		# The chosen stone changes immediately; only its light pulses.
		if selected: paint(target)
		transition = tile.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		transition.tween_method(paint, selection, target, SELECTION_SECONDS)
		if marker != null:
			transition.tween_property(marker, "modulate:a", 1.0 - target, .18)
		if orbit == null: return
		if selected:
			transition.tween_property(orbit, "modulate:a", 1.0, .11).set_delay(ORBIT_DELAY)
			transition.tween_method(paint_pulse, pulse, 1.0, .11).set_delay(ORBIT_DELAY)
			transition.chain().tween_method(paint_pulse, 1.0, 0.0, .21)
		else:
			transition.tween_property(orbit, "modulate:a", 0.0, .15)
			transition.tween_method(paint_pulse, pulse, 0.0, .15)

var app: Node
var page: Control
var top_group: Control
var footer: Control
var chapter_title: Label
var chapter_number: Label
var stage_appearances: Dictionary[int, StageAppearance] = {}
var prepare_button: DemoButton
var auto_hunt_button: DemoButton
var orbit_shader := Shader.new()
var selection_halo: GradientTexture2D
var stone_blend_shader := Shader.new()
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
var reveal_audio := AudioStreamPlayer.new()
var reveal_played := false
var skip_hint: Label
var skip_mouse := false
var skip_touch := -1
var skip_entrance := false
var entry_finished := false
var idle_elapsed := 0.0
var idle_frames: Array[AtlasTexture] = []
var idle_origin := Vector2(207,228)
var idle_extent := Vector2(281,176)
var idle_fps := 24.0
var regular_font := FontVariation.new()
var bold_font := FontVariation.new()
var enemy_info: Panel
var information_stage := -1
const INFORMATION_DELAY := .5
const INFORMATION_ENTRY_SECONDS := .24
var information_wait := -1.0
var information_revealed := false
var information_entry: Tween
var information_stone:TextureRect
var information_loading:=false
const INFORMATION_STONE_GAP:=80.0
var sparrow:TextureRect
var sparrow_flight:Tween
var next_shine_age:=0.0

func _ready() -> void:
	orbit_shader.code = ORBIT_GLOW
	stone_blend_shader.code = STONE_BLEND
	var halo_stops := Gradient.new()
	halo_stops.offsets = PackedFloat32Array([0.0, .42, 1.0])
	halo_stops.colors = PackedColorArray([Color(1.0, .79, .29, .60), Color(1.0, .75, .24, .23), Color(1.0, .73, .22, 0.0)])
	selection_halo = GradientTexture2D.new()
	selection_halo.gradient = halo_stops
	selection_halo.width = 256
	selection_halo.height = 256
	selection_halo.fill = GradientTexture2D.FILL_RADIAL
	selection_halo.fill_from = Vector2(.5, .5)
	selection_halo.fill_to = Vector2(1.0, .5)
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
	voice.volume_db = linear_to_db(BOAR_HOOF_GAIN * BOAR_HOOF_START_GAIN)
	add_child(voice)
	reveal_audio.bus = &"SFX"
	reveal_audio.stream = REVEAL_AUDIO
	reveal_audio.volume_db = -20.0 + linear_to_db(.5)
	add_child(reveal_audio)
	skip_hint=title(self,"스킵",Rect2(),23)
	skip_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	skip_hint.add_theme_color_override("font_outline_color",Color("432e1c"))
	skip_hint.add_theme_constant_override("outline_size",4)
	static_motion=reduce_motion()
	if static_motion or skip_entrance:
		entry_finished = true
		elapsed = ENTRY_END
		information_stage = -1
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
	if app.application_active:
		next_shine_age+=delta
		for appearance in stage_appearances.values():
			if appearance.rock.has_meta("next_sheen"):
				var faces:Array=appearance.rock.get_meta("next_faces")
				for i in faces.size():faces[i].modulate.a=next_face_alpha(next_shine_age,i)
	advance_information(delta)
	if is_instance_valid(camp_idle):camp_idle.paused=not app.application_active
	reveal_audio.stream_paused = not app.application_active
	if entry_finished:
		return
	if not entry_presented:return
	if not app.application_active:
		voice.stream_paused=true
		reveal_audio.stream_paused=true
		return
	voice.stream_paused=false
	reveal_audio.stream_paused=false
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
		# Shape the three hoof beats and mute both baked swipes before the separate UI cue.
		var ramp := smoothstep(BOAR_HOOF_RAMP_START, BOAR_HOOF_RAMP_END, mixed_position)
		var tail := 1.0 - smoothstep(BOAR_HOOF_TAIL_END - .08, BOAR_HOOF_TAIL_END, mixed_position)
		var gain := BOAR_HOOF_GAIN * lerpf(BOAR_HOOF_START_GAIN, 1.0, ramp) * tail
		voice.volume_db = linear_to_db(maxf(.0001, gain))
		elapsed=maxf(elapsed,audible_position-ENTRY_AUDIO_LEAD)
	else:
		if audio_clock_active:
			# The playback cursor resets at EOF while the queued tail still drains.
			audio_clock_active = false
			elapsed = maxf(elapsed,ENTRY_AUDIO.get_length()-AudioServer.get_output_latency()-ENTRY_AUDIO_LEAD)
		elapsed+=delta
	layout_boar()
	update_groups()
	if elapsed >= FOOTER_ENTRY + .10:
		play_reveal()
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
	play_reveal()
	_update_enemy_info()


func play_reveal() -> void:
	if reveal_played:
		return
	reveal_played = true
	reveal_audio.play()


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
	if chapter == 0 and (static_motion or entry_finished):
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
	# Preserve the approved reference coordinates; extend edge anchors for other ratios.
	var extra := page.position / page.scale
	var header_top := -extra.y
	move_group(top_group,TOP_ENTRY,-18.0,header_top)
	var footer_shift := extra.y
	move_group(footer,FOOTER_ENTRY,20.0,footer_shift)
	if footer.visible and chapter == 0 and information_wait < 0.0 and not information_revealed:
		information_stage = int(app.hunt_stage)
		information_wait = INFORMATION_DELAY
	if is_instance_valid(enemy_info) and (information_entry==null or not information_entry.is_running()):
		enemy_info.position=information_position()

func move_group(group: Control, start: float, shift: float, settled_y := 0.0) -> void:
	group.visible=elapsed>=start
	var phase := 1.0 if entry_finished else clampf((elapsed-start)/.30,0,1)
	group.modulate.a=smoothstep(0,.32,phase)
	group.position.y=settled_y+shift*(1.0-Tween.interpolate_value(0.0,1.0,phase,1.0,Tween.TRANS_BACK,Tween.EASE_OUT))
	group.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_ENABLED if phase>=.32 else Control.MOUSE_BEHAVIOR_DISABLED

func progress() -> int:
	return int(app.model.state.get("hunt_cleared",0))

func layer(parent: Control) -> Control:
	var group := Control.new()
	group.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(group)
	return group

func screen_margin() -> float:
	return 48.0 / get_viewport().get_stretch_transform().get_scale().y

func draw_page() -> void:
	if size.x <= 0 or size.y <= 0: return
	if information_entry != null: information_entry.kill()
	backdrop.texture=FINAL_FIELD if chapter == 0 else FIELD
	backdrop.size=size
	sync_camp_idle()
	layout_boar()
	if is_instance_valid(page):
		remove_child(page)
		page.queue_free()
	stage_appearances.clear()
	information_stone=null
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
	# Stable centered title: no cloud, no moving sibling when previous is absent.
	chapter_number=title(top_group,"제1장",Rect2(690,48,118,54),26,Color("f5e8ce"),SERIF)
	chapter_title = title(top_group,"",Rect2(808,44,182,60),35,Color("f5e8ce"),SERIF)
	chapter_title.name = "HuntStageTitle"
	var title_line:=HBoxContainer.new()
	title_line.name="CenteredChapterTitle"
	title_line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title_line.alignment=BoxContainer.ALIGNMENT_CENTER
	title_line.add_theme_constant_override("separation",14)
	title_line.position=Vector2((DESIGN.x-540.)*.5,42)
	title_line.size=Vector2(540,60)
	top_group.add_child(title_line)
	chapter_number.reparent(title_line)
	chapter_title.reparent(title_line)
	chapter_title.add_theme_color_override("font_shadow_color",Color(.07,.13,.22,.72))
	chapter_title.add_theme_constant_override("shadow_offset_y",2)
	var divider:=ColorRect.new();divider.color=Color("d6bd80");divider.mouse_filter=Control.MOUSE_FILTER_IGNORE
	divider.position=Vector2((DESIGN.x-540.)*.5,114);divider.size=Vector2(540,1);top_group.add_child(divider)
	chapter_arrow(-1,Rect2(650,57,36,36),"chapter-prev.png")
	chapter_arrow(1,Rect2(986,57,36,36),"chapter-next.png")
	var back := action(top_group,Rect2(30-margin.x,50,65,64),exit_selection)
	back.name="HuntSelectionBack"
	back.accessibility_name="뒤로"
	app.picture(back,preload("res://assets/ui/combat-stone-00119/back.png"),Rect2(Vector2.ZERO,back.size))
	var reset := action(page,Rect2(46-margin.x,851+margin.y,175,44),confirm_progress_reset)
	reset.name="HuntSelectionReset"
	reset.accessibility_name="사냥 초기화"
	app.picture(reset,preload(D0097+"figma-final/reset-silver.png"),Rect2(Vector2.ZERO,reset.size)).stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	engraved_title(reset,"사냥 초기화",Rect2(Vector2.ZERO,reset.size),20,Color("171411"),Color("bcaA90"))
	var rules := action(top_group,Rect2(1479+margin.x,61,147,55),open_rules)
	rules.name="HuntSelectionRules"
	rules.accessibility_name="사냥 규칙"
	app.picture(rules,preload("res://assets/ui/hunt-selection-00120/rules_stone_plate.png"),Rect2(Vector2.ZERO,rules.size))
	title(rules,"규칙",Rect2(Vector2.ZERO,rules.size),28,Color("fff1d1"))
	for slot in 10:
		add_stage(slot)
	prepare_button = action(footer,Rect2(830.5,PREPARE_ORIGINAL_Y,286,94),app.prepare_selected_hunt)
	prepare_button.name="PrepareHunt"
	prepare_button.accessibility_name="전투 준비"
	art(prepare_button,"prepare-shadow.png",Rect2(6,75,263,17))
	app.picture(prepare_button,preload(D0097+"figma-final/prepare-plate.png"),Rect2(0,0,286,90)).name = "FooterPlate"
	engraved_title(prepare_button,"전투 준비",Rect2(91,19,164,50),32,Color("2a1408"),Color("ffd183"))
	auto_hunt_button = action(footer, Rect2(555.5, PREPARE_ORIGINAL_Y, 247, 94), app.open_hunt_power_settings)
	auto_hunt_button.name = "ConfigureAutoHunt"
	auto_hunt_button.accessibility_name = "자동 전투"
	app.picture(auto_hunt_button, preload("res://assets/ui/hunt-prep-02e/quick-shadow.svg"), Rect2(3, 75, 241, 17))
	var auto_plate: TextureRect = app.picture(auto_hunt_button, preload(D0097+"figma-final/auto-plate.png"), Rect2(0, 0, 247, 90))
	auto_plate.name = "FooterPlate"
	auto_plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	engraved_title(auto_hunt_button,"자동 전투",Rect2(60,0,163,90),32,Color("0c1319"),Color("97afbe"))
	for disabled_button in [prepare_button,auto_hunt_button]:
		for connection in disabled_button.unavailable.get_connections():disabled_button.unavailable.disconnect(connection.callable)
		disabled_button.unavailable.connect(func(_reason):_locked_stage_feedback(disabled_button))
	update_prepare_button()
	_place_sparrow(false)
	update_groups()

func update_prepare_button() -> void:
	chapter_number.text="제%d장"%(chapter+1)
	_update_enemy_info()
	var stage: int = app.hunt_stage
	var story_number := int(app.chapter_one_story_number(stage))
	var selected_chapter := 0 if story_number > 0 else stage / STAGES_PER_CHAPTER
	if selected_chapter == chapter:
		chapter_title.text = "초원" if chapter==0 else "숲"
	else:
		chapter_title.text = CHAPTERS[chapter]
	prepare_button.disabled = selected_chapter != chapter or not app.hunt_stage_is_unlocked(stage)

	auto_hunt_button.disabled = prepare_button.disabled or not bool(app.chapter_one_story_completions().get(app._hunt_auto_stage_key(stage), false))
	for button in [prepare_button, auto_hunt_button]:
		button.get_node("FooterPlate").texture = load(D0097+"buttons/"+("auto_" if button==auto_hunt_button else "prep_")+"disabled.png") if button.disabled else load(D0097+"figma-final/"+("auto-plate.png" if button==auto_hunt_button else "prepare-plate.png"))
		button.get_node("FooterPlate").self_modulate = Color.WHITE
		for label in ["FooterText","EngravedDepth","EngravedLight"]:button.get_node(label).visible=not button.disabled

static func stage_title(stage: int, story_number: int) -> String:
	var chapter_index := 0 if story_number > 0 else stage / STAGES_PER_CHAPTER
	var slot := stage % STAGES_PER_CHAPTER
	var number := story_number if story_number > 0 else (10 if slot == STAGES_PER_CHAPTER - 1 else slot + 1)
	return "%d-%d. %s" % [chapter_index + 1, number, CHAPTERS[chapter_index]]

func chapter_arrow(direction: int, rect: Rect2, asset: String) -> void:
	var button := action(top_group,rect.grow(10),Callable())
	button.pressed.connect(func():
		if chapter+direction==1 and not app.hunt_stage_is_unlocked(STAGES_PER_CHAPTER):_locked_stage_feedback(button)
		else:change_chapter(direction)
	)
	button.disabled=chapter+direction<0 or chapter+direction>=CHAPTERS.size()
	button.accessibility_name="이전 장" if direction<0 else "다음 장"
	button.visible=not (direction<0 and chapter==0)
	button.focus_mode=Control.FOCUS_NONE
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
	if not unlocked:
		for connection in tile.unavailable.get_connections():
			tile.unavailable.disconnect(connection.callable)
		tile.unavailable.connect(func(_reason): _locked_stage_feedback(tile))
	tile.accessibility_name="%d단계%s"%[slot+1," 잠김" if not unlocked else ""]
	var appearance := StageAppearance.new()
	appearance.tile = tile
	if unlocked:
		var spread := Vector2(22, 13) * (stone.size.x / 110.0)
		var halo_rect := Rect2(stone.position - tile.position - spread, stone.size + 2.0 * spread)
		appearance.halo = app.picture(tile, selection_halo, halo_rect)
		appearance.halo.name = "StageSelectedHalo"
	if boss or midboss:
		if appearance.halo!=null:appearance.halo.modulate=Color(1,.12,.08,1)
	var state:="cleared" if done else "next" if current else "locked"
	var skin:="boss_final_10.png" if boss else "boss_mid_05.png" if midboss else "%s_%02d.png"%[state,slot+1]
	var extent:=Vector2(164,134)*stone.size.x/118.*(.82 if midboss else 1.)
	var texture:Texture2D=load(D0097+"stages/"+skin)
	var ink:=Rect2(texture.get_image().get_used_rect())
	var factor:=extent/texture.get_size()
	var at:=Vector2(stone.get_center().x-ink.get_center().x*factor.x,stone.end.y-ink.end.y*factor.y)
	appearance.rock=app.picture(tile,load(D0097+"stages/"+skin),Rect2(at-tile.position,extent))
	appearance.rock.name="StageStone"
	if slot==4:
		information_stone=appearance.rock
		information_stone.set_meta("ink_top",ink.position.y*factor.y)
	appearance.rock.set_meta("state",state)
	if current and not boss and not midboss:
		var faces:Array=[]
		for i in 3:
			var face:TextureRect=app.picture(tile,load(D0097+"figma-final/next-face-%d.svg"%(i+1)),Rect2(stone.position-tile.position+Vector2(-.3,2),Vector2(110,76)))
			face.name="NextFace%d"%i;face.scale=Vector2.ONE*stone.size.x/110.;face.modulate.a=.08;faces.append(face)
		appearance.rock.set_meta("next_sheen",true);appearance.rock.set_meta("next_faces",faces)
	if unlocked and not boss and not midboss:
		var orbit_size := Vector2(146,122)*stone.size.x/110.0
		var orbit_position := Vector2(stone.get_center().x-orbit_size.x*.5,stone.end.y-orbit_size.y*.90)
		appearance.orbit = art(tile,"selected-orbit.png" if static_motion else "selected-orbit.svg",Rect2(orbit_position-tile.position,orbit_size))
		appearance.orbit.name = "StageSelectedOrbit"
		if not static_motion:
			var material := ShaderMaterial.new()
			material.shader = orbit_shader
			material.set_shader_parameter("pulse", 0.0)
			appearance.orbit.material = material
	# Scale around the center of the digits' ink. The full line box includes
	# extra space below the baseline and must not move when the font grows.
	var ink_offset := (bold_font.get_ascent(NUMBER_SIZE) - bold_font.get_descent(NUMBER_SIZE) - NUMBER_SIZE * DIGIT_CAP_HEIGHT) * .5
	var number_pivot := NUMBER_BOX * .5 + Vector2(0, ink_offset)
	var number_at := stone.get_center() - tile.position
	appearance.number_color = Color("a19f9a") if done else Color("131211")
	appearance.shadow_color = Color(.16,.10,.06,.72) if done else Color(.58,.53,.47,.55)
	appearance.number = title(tile, "", Rect2(number_at - number_pivot, NUMBER_BOX), NUMBER_SIZE)
	appearance.number.name = "StageNumber"
	appearance.number.pivot_offset = number_pivot
	appearance.number.add_theme_constant_override("shadow_offset_y",1)
	appearance.show_selection(selected, false)
	if unlocked: stage_appearances[stage_id] = appearance
	if not unlocked:
		var lock_size := 40.3 if boss else 39.0 if midboss else 35.1
		var lock_art := ""
		var lock_origin := Vector2(stone.get_center().x-lock_size*.5,stone.position.y-17.5)-tile.position
		app.picture(tile,preload(D0097+"selector/lock_silver.png"),Rect2(lock_origin,Vector2.ONE*lock_size)).name="StageLockedIcon"


func choose(stage_id: int) -> void:
	var upcoming: StageAppearance = stage_appearances.get(stage_id)
	if not entry_finished or upcoming == null or not app.hunt_stage_is_unlocked(stage_id): return
	var previous: StageAppearance = stage_appearances.get(int(app.hunt_stage))
	var changed := stage_id != int(app.hunt_stage)
	app.hunt_stage=stage_id
	if previous != null: previous.show_selection(false, false)
	upcoming.show_selection(true, not static_motion)
	information_stage = stage_id
	update_prepare_button()
	_place_sparrow(changed and not static_motion)
	if changed: app.warm_hunt_resources(stage_id)

func _place_sparrow(animate:bool)->void:
	var selected:StageAppearance=stage_appearances.get(int(app.hunt_stage))
	if selected==null:return
	var rock_ink:=Rect2(selected.rock.texture.get_image().get_used_rect())
	var rock_factor:=selected.rock.size/selected.rock.texture.get_size()
	var bird:Texture2D=preload(D0097+"selector/sparrow_source_rgba.png")
	var bird_ink:=Rect2(bird.get_image().get_used_rect())
	var bird_factor:=Vector2(60,44)/bird.get_size()
	var goal:=selected.tile.position+selected.rock.position+Vector2(rock_ink.get_center().x*rock_factor.x,rock_ink.position.y*rock_factor.y)-Vector2(bird_ink.get_center().x*bird_factor.x,bird_ink.end.y*bird_factor.y)+Vector2(0,6)
	if not is_instance_valid(sparrow) or sparrow.get_parent()!=footer:
		sparrow=app.picture(footer,preload(D0097+"selector/sparrow_source_rgba.png"),Rect2(goal,Vector2(60,44)))
		sparrow.name="SelectedStageSparrow"
	if sparrow_flight!=null:sparrow_flight.kill()
	if not animate:sparrow.position=goal;return
	sparrow_flight=sparrow.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	sparrow_flight.tween_property(sparrow,"position",(sparrow.position+goal)*.5-Vector2(0,24),.12)
	sparrow_flight.tween_property(sparrow,"position",goal,.16)

func _locked_stage_feedback(tile: Control) -> void:
	var now := Time.get_ticks_msec()
	if now-int(tile.get_meta("warning_at",-1000)) < 200: return
	tile.set_meta("warning_at",now)
	var origin: Vector2 = tile.get_meta("stone_origin",tile.position)
	tile.set_meta("stone_origin",origin)
	var previous: Tween = tile.get_meta("stone_shake") if tile.has_meta("stone_shake") else null
	if previous != null and previous.is_valid(): previous.kill()
	tile.position = origin
	var shake := tile.create_tween()
	tile.set_meta("stone_shake",shake)
	for offset in [7.0,-7.0,4.0,-4.0,0.0]:
		shake.tween_property(tile,"position:x",origin.x+offset,.045)
	if bool(app.settings.get_value("app","sound",true)):
		app.audio.cue("upgrade_insufficient")

func change_chapter(direction: int) -> void:
	information_stage = -1
	information_wait = -1.0
	information_revealed = false
	chapter=clampi(chapter+direction,0,CHAPTERS.size()-1)
	draw_page()
	sync_camp_idle()

func exit_selection() -> void:
	app.show_screen("play")

func confirm_progress_reset() -> void:
	app.confirm_hunt_progress_reset(refresh_after_reset)

func refresh_after_reset() -> void:
	chapter = 0
	app.warm_hunt_resources(app.hunt_stage)
	draw_page()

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
	var heading := title(panel,"사냥 규칙",Rect2(48,30,320,58),48,Color("3a2112"),SERIF)
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	art(panel,"rules-panel-divider.png",Rect2(30,112,1220,1))
	var close := action(panel,Rect2(1168,27,64,64),app.close_modal)
	close.name="HuntRulesClose"
	close.accessibility_name="사냥 규칙 닫기"
	art(close,"rules-panel-close.png",Rect2(Vector2.ZERO,close.size))
	var statements := [
		"[b]전장 선택[/b]에서 전장을 고른 뒤 [b]전투 준비[/b]에서 출전할 동료를 배치하세요.",
		"전장을 클리어하면 다음 전장이 열리고, 클리어한 전장에는 다시 도전할 수 있습니다.",
		"초원 [b]1-5[/b]에는 강적, [b]1-10[/b]에는 최종 보스가 기다립니다.",
		"[b]1-1~1-4 첫 도전[/b]은 이야기와 정해진 편성으로 진행됩니다.",
		"클리어한 전장과 1-4 완료 후의 전장은 보유 동료 [b]1~3명[/b]을 자유롭게 편성합니다.",
		"[b]패링에 성공[/b]하면 기존 규칙에서 열린 시간 안에 다음 동료의 연계를 입력하세요.",
	]
	for index in statements.size():
		var y := 150.0+index*88.0
		var badge := Panel.new()
		panel.add_child(badge)
		badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
		badge.position=Vector2(48,y)
		badge.size=Vector2(54,44)
		var style := StyleBoxFlat.new()
		style.bg_color=Color(.71,.47,.20,.17)
		style.border_color=Color(.71,.47,.20,.35)
		style.set_border_width_all(1)
		style.set_corner_radius_all(4)
		badge.add_theme_stylebox_override("panel",style)
		title(badge,"%02d"%(index+1),Rect2(Vector2.ZERO,badge.size),24,Color("683b19"))
		var sentence := RichTextLabel.new()
		sentence.name = "HuntRule%d"%(index+1)
		panel.add_child(sentence)
		sentence.position=Vector2(124,y)
		sentence.size=Vector2(1108,80)
		sentence.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		sentence.fit_content=true
		sentence.bbcode_enabled=true
		sentence.scroll_active=false
		sentence.mouse_filter=Control.MOUSE_FILTER_IGNORE
		sentence.add_theme_font_override("normal_font",regular_font)
		sentence.add_theme_font_override("bold_font",bold_font)
		sentence.add_theme_font_size_override("normal_font_size",28)
		sentence.add_theme_font_size_override("bold_font_size",28)
		sentence.add_theme_color_override("default_color",Color("472916"))
		sentence.text=statements[index]

func art(parent: Control, asset: String, rect: Rect2) -> TextureRect:
	var picture: TextureRect = app.picture(parent,load(FINAL_ART+asset),rect)
	picture.stretch_mode=TextureRect.STRETCH_SCALE
	return picture

func title(parent: Control, value: String, rect: Rect2, font_size: int, color := Color("fff1cd"), font: Font = null) -> Label:
	return FigmaArt.text(parent,value,rect,font_size,bold_font if font == null else font,color)

func engraved_title(parent:Control,value:String,rect:Rect2,px:int,ink:Color,highlight:Color)->Label:
	# Three native text layers reproduce the approved inset lettering; no baked UI text.
	for spec in [["EngravedDepth",-.75,Color(.067,.059,.047,.77)],["EngravedLight",1.25,Color(highlight,.78)],["FooterText",0.,ink]]:
		var label:=title(parent,value,Rect2(rect.position+Vector2(0,spec[1]),rect.size),px,spec[2])
		label.name=spec[0];label.add_theme_constant_override("outline_size",0)
		label.add_theme_constant_override("shadow_offset_x",0);label.add_theme_constant_override("shadow_offset_y",0)
	return parent.get_node("FooterText")

static func next_face_alpha(age:float,index:int)->float:
	# Figma 5346:931/933/935: one shared eight-second timeline, staggered faces.
	var offset:float=[0.,.12,.24][index]
	var t:=fposmod(age,8.)-offset
	for start in [1.2,6.7]:
		if t>=start and t<=start+.15:return lerpf(.08,.83,(t-start)/.15)
		if t>start+.15 and t<=start+.37:return lerpf(.83,.08,(t-start-.15)/.22)
	return .08


func action(parent: Control, rect: Rect2, callback: Callable) -> DemoButton:
	var button: DemoButton=app.button(parent,"",callback if callback.is_valid() else func():pass)
	button.custom_minimum_size=Vector2.ZERO
	button.position=rect.position
	button.size=rect.size
	for state in ["normal","hover","pressed","disabled","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	return button

const StageInformation := preload("res://scripts/hunt_stage_information.gd")

func information_position()->Vector2:
	var top:=STONE_RECTS[4].position.y+footer.position.y
	if is_instance_valid(information_stone):
		var global_top:=information_stone.get_global_transform()*Vector2(0,float(information_stone.get_meta("ink_top",0.)))
		top=(page.get_global_transform().affine_inverse()*global_top).y
	return Vector2((size.x*.5-page.position.x)/page.scale.x-StageInformation.PANEL_SIZE.x*.5,top-INFORMATION_STONE_GAP-StageInformation.PANEL_SIZE.y)

func set_information_loading(active:bool)->void:
	information_loading=active
	if active:
		if information_entry!=null:information_entry.kill()
		if is_instance_valid(enemy_info):enemy_info.hide()
	else:_update_enemy_info()

func _update_enemy_info() -> void:
	if information_loading or not entry_finished or information_stage != int(app.hunt_stage) or chapter != 0 or information_wait > 0.0:
		if is_instance_valid(enemy_info):enemy_info.hide()
		return
	var number:=int(app.chapter_one_story_number(information_stage))
	if number<1:return
	if is_instance_valid(enemy_info) and enemy_info.get_parent()!=page:enemy_info=null
	if not is_instance_valid(enemy_info):
		enemy_info=StageInformation.new()
		# Relative to the visible top of stone5, even when it is locked.
		enemy_info.position=information_position()
		page.add_child(enemy_info)
	enemy_info.show()
	enemy_info.present(number, information_revealed and not static_motion)
	if not information_revealed:
		information_revealed = true
		information_wait = -1.0
		if not static_motion:
			var target := enemy_info.position.y
			enemy_info.position.y -= 28.0
			information_entry = enemy_info.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			information_entry.tween_property(enemy_info,"position:y",target,INFORMATION_ENTRY_SECONDS)

func advance_information(delta: float) -> void:
	if not app.application_active or not is_visible_in_tree() or information_wait < 0.0: return
	information_wait = maxf(0.0, information_wait-delta)
	if information_wait == 0.0 and entry_finished: _update_enemy_info()

func _exit_tree() -> void:
	information_wait = -1.0
	if information_entry != null: information_entry.kill()
