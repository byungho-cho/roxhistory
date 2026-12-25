extends Control

const FINAL_ART := "res://assets/ui/hero-level-up/s40700-00124/"
const HUD_ART := preload("res://scripts/hero_level_up_art.gd")
const ART := "res://assets/ui/hero-level-up/"
const TOUCH_VOICES := [
	preload("res://assets/audio/hero-level-up-voices/han.ogg"),
	preload("res://assets/audio/hero-level-up-voices/uram.ogg"),
	preload("res://assets/audio/hero-level-up-voices/saebom.ogg"),
	preload("res://assets/audio/hero-level-up-voices/gahui.ogg"),
	preload("res://assets/audio/hero-level-up-voices/bau.ogg"),
]
const DESIGN := Vector2(1670, 941)
const CREAM := Color("f8e2ad")
const GOLD := Color("ffd283")
const DARK := Color(0.16, 0.14, 0.10, 0.82)
const REPEAT_SECONDS := 0.25
const FEED_RAMP_SECONDS := 1.5
const FEED_TOP_SPEED := 2.5
const NONE := -2
const HERO_INTERACTION := Rect2(679, 100, 413, 560)
const SWIPE_SLOP := 20.0
const SWIPE_PREVIEW_SLOP := 5.0
const HERO_SWIPE_PREVIEW_SLOP := 14.0
const HERO_TAP_RELEASE_SLOP := 32.0
const HERO_TAP_EXCURSION_LIMIT := 44.0
const SWIPE_COMMIT := 70.0
const MOTION_SIZE := Vector2(1280, 720)
const PANEL_HEIGHT := 520.0
const GROWTH_WIDTH := 363.0
const PANEL_OUTER_MARGIN := 48.0
const BAG_ICON_SIDE := 96.0 # Preserve the shared bag art, including its transparent margins.
const BAG_VISIBLE_XY := Vector2(36.0, 30.0) * (BAG_ICON_SIDE / 256.0)
const BAG_VISIBLE_SIZE := Vector2(184.0, 193.0) * (BAG_ICON_SIDE / 256.0)
const BAG_TOUCH_SLOP := 10.0
const ROSTER_WIDTH := 280.0
const ROSTER_X := 1342.0
const GOLD_LOCK := preload("res://assets/ui/v0158/lock.png")
const VALLEY_ART := ART + "valley/"
const MOTION_ART := ART + "casual-00122/"
const LEVEL_UP_CLIPS := [
	[
		preload(MOTION_ART+"han-levelup-idle.ogv"),
		preload(MOTION_ART+"han-action.ogv"),
	],
	[
		preload(MOTION_ART+"uram-levelup-idle.ogv"),
		preload(MOTION_ART+"uram-action.ogv"),
	],
	[
		preload(MOTION_ART+"saebom-levelup-idle.ogv"),
		preload(MOTION_ART+"saebom-action.ogv"),
	],
	[
		preload(MOTION_ART+"gahui-levelup-idle.ogv"),
		preload(MOTION_ART+"gahui-action.ogv"),
	],
	[
		preload(MOTION_ART+"bau-levelup-idle.ogv"),
		preload(MOTION_ART+"bau-action.ogv"),
	],
]
const CLIP_STARTS := [
	[preload(MOTION_ART+"han-idle-start.png"),preload(MOTION_ART+"han-action-start.png")],
	[preload(MOTION_ART+"uram-idle-start.png"),preload(MOTION_ART+"uram-action-start.png")],
	[preload(MOTION_ART+"saebom-idle-start.png"),preload(MOTION_ART+"saebom-action-start.png")],
	[preload(MOTION_ART+"gahui-idle-start.png"),preload(MOTION_ART+"gahui-action-start.png")],
	[preload(MOTION_ART+"bau-idle-start.png"),preload(MOTION_ART+"bau-action-start.png")],
]
const VALLEY_TERRAIN := preload("res://assets/ui/hero-level-up/valley/valley.jpg")
const VALLEY_MIST := preload("res://assets/ui/hero-level-up/valley/mist.png")
const VALLEY_PACKED_SHADER := preload("res://shaders/packed_alpha_cutin.gdshader")
const CLIP_SOURCE_SIZE := Vector2(960,960)
const CLIP_FOOT := Vector2(480,880)
const CLIP_BODY_HEIGHT := 600.0
const DISPLAY_BODY_HEIGHT := 512.0
# Padding moves pixels by (120,200); retain Han's existing on-screen tap footprint.
const HAN_TAP_AREA := Rect2(
	CLIP_FOOT + (Vector2(385, 64) - Vector2(670, 973)) * (600.0 / 888.0),
	Vector2(500, 925) * (600.0 / 888.0))
const VALLEY_SPAN_RATIO := 366.0 / 960.0
const HEROES_PER_PANORAMA := 3
const LEVEL_UP_AURA := preload("res://scripts/village_upgrade_feedback.gd")
const VALLEY_PANORAMAS := [VALLEY_TERRAIN, preload("res://assets/ui/hero-level-up/valley/riverbend.jpg")]
const DATA := preload("res://scripts/hero_presentation_data.gd").DATA
const ROSTER_PORTRAITS := [HUD_ART.PORTRAITS.hangyeol,HUD_ART.PORTRAITS.uram,HUD_ART.PORTRAITS.saebom,HUD_ART.PORTRAITS.gahui,HUD_ART.PORTRAITS.bau]
const PREVIEW_SKILLS := {
	3: [
		[HUD_ART.ORDINARY.gahui, "물화살 연타"],
		[HUD_ART.LINKED.gahui, "생명의 샘"],
	],
	4: [
		[HUD_ART.ORDINARY.bau, "낙인 불기둥"],
		[HUD_ART.LINKED.bau, "화염 문양"],
	],
}
const BACK := preload("res://assets/ui/combat-stone-00119/back.png")
const SILVER_LOCK := preload(FINAL_ART+"lock-silver.png")
const Readiness := preload("res://scripts/hunt_readiness_art.gd")

var app
var break_page
var meat_icon
var board: Control
var world_view: Control
var active_scene: Control
var active_background: TextureRect
var active_foreground: Control
var back_button: Button
var bag_button: Button
var bag_icon: TextureRect
var screen_title: Label
var hero_video: VideoStreamPlayer
var hero_frame: TextureRect
var hero_ground: TextureRect
var roster_content: Control
var roster_divider: Panel
var roster_ramps:Array[Texture2D]=[]
var motion_generation := 0
var outgoing_scene: Control
var slide: Tween
var celebration: Tween
var return_action:Callable
var selected := 0
var navigable: Array[int] = []
var roster: Array[Button] = []
var locks: Array[TextureRect] = []
var growth_panel: Control
var level_text: Label
var xp_text: Label
var remaining_text: Label
var meat_text: Label
var growth_hint:Label
var roster_count:Label
var status_plate:Panel
var cta_label:Label
var xp_fill: Panel
var before_text: Array[Label] = []
var growth_stat_names: Array[Label] = []
var after_text: Array[Label] = []
var upgrade: Button
var debug_growth_reset: Button
var previous: Button
var forward: Button
var arrow_fade: Tween
var nav_opacity := 1.0
var previous_arrow: TextureRect
var forward_arrow: TextureRect
var swipe_card_hint: Panel
var hero_name: Label
var role_name: Label
var role_art: TextureRect
var skills: Control
var hero_details: Control
var roster_roles: Array[TextureRect] = []
var skill_art: Array[TextureRect] = []
var skill_value: Array[Label] = []
var skill_frame: Array[Panel] = []
var skill_back: Array[Panel] = []
var skill_trim: Array[Panel] = []
var chain_lock: TextureRect
var celebration_caption: Control
var celebration_text: Label
var celebration_stats: Label
var celebration_effect: Node2D
var celebration_lift := 0.0
var held := NONE
var swipe := NONE
var swipe_start := Vector2.ZERO
var swipe_moved := false
var swipe_can_activate := false
# Accept one clean hero tap while the valley tween owns presentation. Never
# send it to the disappearing hero or disturb the scenery's timing.
var transition_tap_pointer := NONE
var transition_tap_origin := Vector2.ZERO
var transition_tap_dragged := false
var transition_tap_pending := false
var gear:=preload("res://scripts/hero_gear_audio.gd").new()
var touch_voice := AudioStreamPlayer.new()
var auto_voice_pending := false
var valley_waiting_for_hero := false
var roster_frame: NinePatchRect
var roster_scroll: ScrollContainer
var roster_touch := NONE
var roster_touch_start := Vector2.ZERO
var roster_scroll_start := 0
var roster_dragging := false
var swipe_follow_hero := true
var swipe_scene_tween: Tween
var valley_view: Control
var valley_terrain: TextureRect
var valley_mist: TextureRect
var valley_viewport := Rect2()
var valley_camera := 0.0
var valley_mist_phase := -1.0
var valley_group := 0
var valley_departing: TextureRect
var valley_anim: Tween

var repeats_in := REPEAT_SECONDS
var hold_seconds := 0.0
var bold := FontVariation.new()

var gallery
func _ready() -> void:
	name = "HeroLevelUp"
	touch_voice.name = "HeroTouchVoice"
	touch_voice.bus = &"SFX"
	add_child(touch_voice)
	add_child(gear)
	bold.base_font = FigmaArt.NOTO
	bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	mouse_filter = Control.MOUSE_FILTER_STOP
	board = Control.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.size = DESIGN
	add_child(board)
	world_view = Control.new()
	world_view.name = "MovingHeroScene"
	world_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(world_view)
	make_valley()
	make_scene()
	make_celebration_caption()
	make_header()
	make_bag_button()
	make_growth()
	make_hero_details()
	make_roster()
	gallery=preload("res://scripts/gallery272.gd").new()
	gallery.build(self)
	app.model.changed.connect(refresh)
	resized.connect(fit)
	fit()
	refresh()
	show_nav_hints()

func fit() -> void:
	if size.x < 1 or size.y < 1: return
	var safe: Vector2 = app.safe
	# Inset only when a design control would cross the physical safe area.
	var factor := maxf(0.01, minf(size.x / DESIGN.x, size.y / DESIGN.y))
	board.scale = Vector2.ONE * factor
	board.position = (size - DESIGN * factor) * 0.5
	var bleed := -board.position / factor
	var viewport := Rect2(bleed, size / factor)
	growth_panel.position = Vector2(viewport.position.x+maxf(57.,safe.x/factor),viewport.get_center().y-PANEL_HEIGHT*.5)
	roster_frame.position=Vector2(viewport.end.x-maxf(48.,safe.x/factor)-ROSTER_WIDTH,growth_panel.position.y)
	roster_scroll.position=roster_frame.position+Vector2(26,55)

	active_background.position = viewport.position
	active_background.size = viewport.size
	valley_viewport = viewport
	fit_valley()
	skills.position.y = viewport.end.y - DESIGN.y - maxf(0.0, safe.y / factor - 48.0)
	hero_details.position.y = skills.position.y
	if gallery:gallery.layout()
	debug_growth_reset.position.y = 849.0 + skills.position.y
	var hud_margin := Vector2(maxf(48.0 * factor, safe.x), maxf(48.0 * factor, safe.y))
	back_button.position = (hud_margin - board.position) / factor
	screen_title.position = back_button.position + Vector2(96, (back_button.size.y - screen_title.size.y) * 0.5)
	fit_bag_button(viewport, safe / factor)
	if is_instance_valid(hero_video):
		fit_hero_motion(viewport)
	fit_celebration()
	if is_instance_valid(outgoing_scene):
		var background := outgoing_scene.get_child(0) as TextureRect
		background.position = viewport.position
		background.size = viewport.size

func fit_hero_motion(viewport: Rect2) -> void:
	var factor := DISPLAY_BODY_HEIGHT / CLIP_BODY_HEIGHT * (1.1 if selected == 2 else 1.0)
	hero_video.size = CLIP_SOURCE_SIZE * factor
	hero_video.position = hero_footline(viewport) - CLIP_FOOT * factor
	hero_frame.position = hero_video.position
	hero_frame.size = hero_video.size
	var foot:=hero_footline(viewport)
	if is_instance_valid(hero_ground):
		hero_ground.size=Vector2(466 if selected==1 else 446,88)
		hero_ground.position=foot-Vector2(hero_ground.size.x*.5,53)

func make_valley() -> void:
	valley_view = Control.new()
	valley_view.name = "ContinuousValleyViewport"
	valley_view.clip_contents = true
	valley_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world_view.add_child(valley_view)
	valley_terrain = TextureRect.new()
	valley_terrain.name = "ContinuousValleyPanorama"
	valley_terrain.texture = VALLEY_TERRAIN
	valley_terrain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	valley_terrain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	valley_view.add_child(valley_terrain)
	valley_mist = TextureRect.new()
	valley_mist.name = "ContinuousValleyMist"
	valley_mist.texture = VALLEY_MIST
	valley_mist.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	valley_mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	valley_view.add_child(valley_mist)
	valley_view.hide()

func fit_valley() -> void:
	if not is_instance_valid(valley_view): return
	valley_view.visible = swipe_follow_hero
	if not swipe_follow_hero: return
	var area := valley_viewport
	valley_view.position = area.position
	valley_view.size = area.size
	var first := valley_group * HEROES_PER_PANORAMA
	var last := mini(first + HEROES_PER_PANORAMA - 1, DATA.size() - 1)
	# Each section needs room beyond its first and last hero for drag and wrap.
	var low := -1.0
	var high := float(last - first) + 1.0
	var span_slots := maxf(1.0, high - low)
	var scene_art := VALLEY_PANORAMAS[mini(valley_group, VALLEY_PANORAMAS.size()-1)] as Texture2D
	if valley_terrain.texture != scene_art: valley_terrain.texture = scene_art
	var native := scene_art.get_size()
	var fit_ratio := maxf(area.size.y / native.y, area.size.x / native.x)
	var target_step := area.size.x * VALLEY_SPAN_RATIO
	var max_zoom := fit_ratio * (1.32 if valley_group == 0 else 1.24)
	var scale_fit := minf(maxf(fit_ratio, (area.size.x + target_step * span_slots + 20.0) / native.x), max_zoom)
	valley_terrain.size = native * scale_fit
	var step := minf(target_step, maxf(0.0, valley_terrain.size.x - area.size.x - 20.0) / span_slots)
	var lead := (valley_terrain.size.x - area.size.x - step * span_slots) * 0.5
	var x := (clampf(valley_camera - float(first), low, high) - low) * step
	valley_terrain.position = Vector2(-lead - x, (area.size.y - valley_terrain.size.y) * 0.5)
	# Fog is common to every section. Do not reset its offset at a landscape change.
	var mist_travel := area.size.x * 0.34
	valley_mist.size = Vector2(area.size.x + mist_travel + 30.0, area.size.y * (370.0 / 720.0))
	var phase := valley_mist_phase if valley_mist_phase >= 0.0 else clampf(valley_camera, 0.0, float(DATA.size()-1))
	valley_mist.position = Vector2(-15.0 - mist_travel * phase / maxf(1.0, float(DATA.size()-1)), area.size.y - valley_mist.size.y)

func clear_valley_departure() -> void:
	if is_instance_valid(valley_departing):
		valley_departing.hide()
		valley_departing.queue_free()
	valley_departing = null

func capture_valley_departure() -> void:
	clear_valley_departure()
	valley_departing = TextureRect.new()
	valley_departing.texture = valley_terrain.texture
	valley_departing.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	valley_departing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	valley_view.add_child(valley_departing)
	valley_view.move_child(valley_departing, valley_mist.get_index())
	valley_departing.position = valley_terrain.position
	valley_departing.size = valley_terrain.size

func valley_group_for(index: int) -> int:
	return floori(float(index) / HEROES_PER_PANORAMA)


func set_valley_camera(value: float) -> void:
	valley_camera = value
	fit_valley()

func make_scene() -> void:
	active_scene = Control.new()
	active_scene.name = "HeroAndLandscape"
	active_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world_view.add_child(active_scene)
	active_background = picture(active_scene, "background-landscape-reconstructed.png", Rect2(Vector2.ZERO, DESIGN), TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	active_background.visible = not swipe_follow_hero
	active_foreground = Control.new()
	active_foreground.name = "HeroForeground"
	active_foreground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	active_scene.add_child(active_foreground)
	hero_ground=app.picture(active_foreground,load(FINAL_ART+("uram-ground.png" if selected==1 else "han-ground.png")),Rect2())
	hero_ground.name="HeroGroundArtwork"
	make_hero_motion()

func make_hero_motion() -> void:
	var packed_alpha := ShaderMaterial.new()
	packed_alpha.shader = VALLEY_PACKED_SHADER
	hero_video = VideoStreamPlayer.new()
	hero_video.name = "HeroLevelUpMotion"
	hero_video.expand = true
	hero_video.volume_db = -80.0
	hero_video.material = packed_alpha
	hero_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_video.finished.connect(_finish_hero_motion.bind(hero_video))
	active_foreground.add_child(hero_video)
	hero_frame = TextureRect.new()
	hero_frame.name = "HeroTransitionFrame"
	hero_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_frame.material = packed_alpha
	hero_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_frame.hide()
	active_foreground.add_child(hero_frame)
	# Entry, roster selection and committed carousel swipes share this path.
	# Play the approved action once, then return to idle like a direct hero tap.
	play_hero_motion(true, true)

func activate_hero_motion() -> void:
	if not is_instance_valid(hero_video): return
	play_hero_voice()
	play_hero_motion(true)


func play_hero_voice() -> void:
	touch_voice.stop()
	touch_voice.stream = TOUCH_VOICES[selected]
	touch_voice.volume_db=gear.VOICE[HeroGrowth.HEROES[selected]]
	touch_voice.play()

func play_hero_motion(action: bool, automatic := false) -> void:
	gear.arm(HeroGrowth.HEROES[selected],app.audio,hero_video,action)
	auto_voice_pending = automatic
	var player := hero_video
	var clips: Array = LEVEL_UP_CLIPS[selected]
	var stream: VideoStream = clips[0]
	if action:
		stream = clips[1]
	motion_generation += 1
	# Keep the last decoded pose during the stream swap without a separate art layer.
	freeze_hero_frame()
	if not hero_frame.visible:
		hero_frame.texture=CLIP_STARTS[selected][1 if action else 0]
		hero_frame.material=null # Supplied start stills have native RGBA, not packed alpha.
		hero_frame.show()
	player.stop()
	if player.stream != stream:
		player.stream = stream
	player.loop = not action
	player.hide()
	player.play()
	player.paused = not hero_video_can_play()
	show_hero_when_ready(player, motion_generation)

func show_hero_when_ready(player: VideoStreamPlayer, generation: int) -> void:
	while is_instance_valid(player) and player == hero_video and generation == motion_generation:
		if player.stream_position >= 1.0 / 24.0 and has_decoded_hero_frame(player):
			player.show()
			hero_frame.hide()
			hero_frame.texture = null
			if auto_voice_pending:
				auto_voice_pending = false
				play_hero_voice()
			return
		await get_tree().process_frame

func has_decoded_hero_frame(player:VideoStreamPlayer)->bool:
	# Do not retain a decoder texture across await when a result shortcut closes early.
	var texture:=player.get_video_texture()
	return texture!=null and texture.get_width()>0

func freeze_hero_frame() -> void:
	if not hero_video.visible: return
	var video_texture := hero_video.get_video_texture()
	if video_texture == null: return
	var pixels := video_texture.get_image()
	if pixels == null or pixels.is_empty(): return
	hero_frame.texture = ImageTexture.create_from_image(pixels)
	hero_frame.material = gear.plain
	hero_frame.show()

func _finish_hero_motion(player: VideoStreamPlayer) -> void:
	if player == hero_video and not player.loop:
		_resume_hero_idle.call_deferred(player, motion_generation)

func _resume_hero_idle(player: VideoStreamPlayer, generation: int) -> void:
	if player == hero_video and generation == motion_generation:
		play_hero_motion(false)

func stop_hero_motion() -> void:
	gear.cancel()
	auto_voice_pending = false
	touch_voice.stop()
	motion_generation += 1
	if is_instance_valid(hero_video):
		hero_video.stop()
		hero_video.stream = null
		hero_video.hide()
	hero_video = null
	hero_frame = null
	hero_ground=null

func _exit_tree() -> void:
	stop_hero_motion()

func make_header() -> void:
	back_button = action(board, Rect2(48, 48, 74, 74), "Back", return_action if return_action.is_valid() else app.go_back)
	app.picture(back_button, BACK, Rect2(0, 0, 74, 74))
	screen_title = text_at(board, "영웅 레벨업", Rect2(153, 55, 333, 66), 46, Color("ffe2a7"), HORIZONTAL_ALIGNMENT_LEFT, true)

	screen_title.add_theme_color_override("font_outline_color",Color("1c2229cc"))
	screen_title.add_theme_constant_override("outline_size",5)

func make_bag_button() -> void:
	bag_button = action(board, Rect2(), "HeroBagButton", app.inventory_summary)
	bag_button.accessibility_name = "가방"
	bag_icon = app.picture(bag_button, DemoArt.play_icon("bag"), Rect2(Vector2.ZERO, Vector2.ONE * BAG_ICON_SIDE))
	bag_icon.name = "HeroBagArtwork"

func fit_bag_button(viewport: Rect2, safe: Vector2) -> void:
	# Anchor actual art rather than its square PNG, which has transparent edges.
	var margin := Vector2(maxf(PANEL_OUTER_MARGIN, safe.x), maxf(PANEL_OUTER_MARGIN, safe.y))
	var visible := Rect2(Vector2(viewport.end.x - margin.x - BAG_VISIBLE_SIZE.x, viewport.end.y - margin.y - BAG_VISIBLE_SIZE.y), BAG_VISIBLE_SIZE)
	var safe_view := Rect2(viewport.position + safe, viewport.size - 2.0 * safe)
	var touch := visible.grow(BAG_TOUCH_SLOP).intersection(safe_view)
	bag_button.position = touch.position
	bag_button.size = touch.size
	bag_icon.position = visible.position - BAG_VISIBLE_XY - bag_button.position

func make_growth() -> void:
	growth_panel=Control.new();growth_panel.name="GrowthPanel";growth_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(board,growth_panel,Rect2(57,210.5,GROWTH_WIDTH,PANEL_HEIGHT))
	app.picture(growth_panel,preload(FINAL_ART+"panel-left-silver.png"),Rect2(0,0,363,520)).name="SilverPanel"
	hero_name=text_at(growth_panel,"",Rect2(26,30,244,68),48,Color("fff1d4"),HORIZONTAL_ALIGNMENT_LEFT,true)
	panel_at(growth_panel,Rect2(277,30,60,60),Color("2e4856"),Color("a0b8b0a8"),1,10)
	role_art=app.picture(growth_panel,null,Rect2(281,32,52,52))
	panel_at(growth_panel,Rect2(280,67,54,20),Color("111c26e0"),Color.TRANSPARENT,0,4)
	role_name=text_at(growth_panel,"",Rect2(280,67,54,20),15,Color("e3ead6"),HORIZONTAL_ALIGNMENT_CENTER,true)
	level_text=text_at(growth_panel,"",Rect2(26,121,190,40),27,Color("f5ce7e"),HORIZONTAL_ALIGNMENT_LEFT,true)
	xp_text=text_at(growth_panel,"",Rect2(212,128,125,28),18,Color("c6d6cf"),HORIZONTAL_ALIGNMENT_RIGHT)
	remaining_text=text_at(growth_panel,"",Rect2(212,128,125,28),18,Color("c6d6cf"),HORIZONTAL_ALIGNMENT_RIGHT)
	panel_at(growth_panel,Rect2(26,166,311,11),Color("13242b"),Color("789797bf"),1,5)
	xp_fill=panel_at(growth_panel,Rect2(28,168,0,7),Color("e9ba66"),Color("ffe6aa"),0,3)
	for i in 3:
		var y:=191.+48*i
		growth_stat_names.append(text_at(growth_panel,["체력","공격","스킬"][i],Rect2(26,y,120,30),19,Color("dfe7d8")))
		before_text.append(text_at(growth_panel,"",Rect2(158,y,62,30),21,Color("f7ebd3"),HORIZONTAL_ALIGNMENT_RIGHT,true))
		text_at(growth_panel,"→",Rect2(230,y,30,30),18,Color("a8bdb8"),HORIZONTAL_ALIGNMENT_CENTER)
		after_text.append(text_at(growth_panel,"",Rect2(267,y,70,30),21,Color("c1e0a3"),HORIZONTAL_ALIGNMENT_RIGHT,true))
		panel_at(growth_panel,Rect2(26,y+38,311,1),Color("b7c9ca40"))
	meat_icon=app.picture(growth_panel,DemoArt.icon("meat"),Rect2(26,342,37,35))
	meat_text=text_at(growth_panel,"",Rect2(167,345,170,30),20,Color("f1d6a1"),HORIZONTAL_ALIGNMENT_RIGHT,true)
	upgrade=action(growth_panel,Rect2(26,422,311,68),"FeedHero",Callable())
	growth_hint=text_at(growth_panel,"",Rect2(14,377,335,36),20,Color("dbe9e7"),HORIZONTAL_ALIGNMENT_CENTER)
	app.picture(upgrade,preload(FINAL_ART+"cta-levelup-gold.png"),Rect2(Vector2.ZERO,upgrade.size)).name="ApprovedCTA"
	status_plate=panel_at(upgrade,Rect2(Vector2.ZERO,upgrade.size),Color("172930e5"),Color("899995"),2,11)
	add_gradient(status_plate,Rect2(3,3,305,62),make_ramp([Color("476272"),Color("213847"),Color("132833")],[0.,.28,1.]),9.)
	panel_at(status_plate,Rect2(6,6,299,56),Color.TRANSPARENT,Color("c2d9e542"),1,7)
	cta_label=text_at(upgrade,"",Rect2(Vector2.ZERO,upgrade.size),30,CREAM,HORIZONTAL_ALIGNMENT_CENTER,true)
	upgrade.focus_mode=Control.FOCUS_NONE
	debug_growth_reset=action(board,Rect2(48,849,122,44),"HeroGrowthResetShortcut",app.confirm_hero_growth_reset.bind(app.close_modal))
	panel_at(debug_growth_reset,Rect2(0,0,122,44),Color("1c3340ec"),Color("ccb079"),2,12)
	text_at(debug_growth_reset,"초기화",Rect2(0,0,122,44),20,CREAM,HORIZONTAL_ALIGNMENT_CENTER,true)



func make_celebration_caption() -> void:
	celebration_caption = Control.new()
	celebration_caption.name = "HeroLevelUpCaption"
	celebration_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(board, celebration_caption, Rect2(0, 0, 350, 67))
	celebration_text = text_at(celebration_caption, "", Rect2(0, 0, 350, 34), 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER, true)
	celebration_text.name = "LevelUpCelebration"
	celebration_stats = text_at(celebration_caption, "", Rect2(0, 35, 350, 26), 21, CREAM, HORIZONTAL_ALIGNMENT_CENTER, true)
	for label in [celebration_text, celebration_stats]:
		label.add_theme_color_override("font_outline_color", Color("271908f0"))
		label.add_theme_constant_override("outline_size", 6)
	celebration_caption.hide()

func hero_footline(viewport: Rect2) -> Vector2:
	return viewport.get_center()+Vector2(40.5,256.5)

func fit_celebration() -> void:
	if not is_instance_valid(celebration_caption) or not celebration_caption.visible: return
	var feet := hero_footline(valley_viewport)
	if gallery and gallery.current>=0: feet = gallery.actor.position
	elif is_instance_valid(active_foreground): feet.x += active_foreground.position.x
	var unit := valley_viewport.size.y / MOTION_SIZE.y
	# The firework starts above the character's crown, not at the spiral tip.
	var offset := Vector2(0.0, -DISPLAY_BODY_HEIGHT-48.0)
	var origin := feet + offset
	var left := clampf(origin.x - 175.0, valley_viewport.position.x + 48.0, valley_viewport.end.x - 398.0)
	var top := maxf(valley_viewport.position.y + 50.0, origin.y - 89.0)
	celebration_caption.position = Vector2(left, top)
	if is_instance_valid(celebration_effect):
		celebration_effect.position = feet
		celebration_effect.scale = Vector2.ONE * unit
		celebration_effect.hero_burst_offset = offset / unit

func rise_celebration(value: float) -> void:
	celebration_lift = value
	celebration_text.position.y = -value

func apply_skill_outline(label: Label) -> void:
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)

func make_hero_details() -> void:
	previous = action(board, Rect2(397, 377, 60, 81), "PreviousHero", cycle.bind(-1))
	forward = action(board, Rect2(1262, 377, 60, 81), "NextHero", cycle.bind(1))
	previous_arrow = picture(previous, "carousel-left.svg", Rect2(12, 11, 36, 59))
	forward_arrow = picture(forward, "carousel-right.svg", Rect2(12, 11, 36, 59))
	hero_details = Control.new()
	hero_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(hero_details)
	hero_details.hide()
	skills = Control.new()
	skills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(skills)
	for i in 2:
		var x: float = [762.4, 892.8][i]
		var width: float = [102.4, 108.8][i]
		var card := Control.new()
		card.name = "HeroSkillCard%d" % (i + 2)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		place(skills, card, Rect2(x, 796.2, width, 96.8))
		var bounds := Rect2(Vector2.ZERO, card.size)
		var lip := 3.0 if i == 0 else 4.0
		var radius := 12 if i == 0 else 16
		var backing:=panel_at(card,bounds,Color.TRANSPARENT,Color.TRANSPARENT,0,radius)
		var ramp:=make_ramp([Color("3a5662cc"),Color("2e4856cc"),Color("172d3acc")],[0.,.12,1.])
		add_gradient(backing,bounds,ramp,float(radius))
		skill_back.append(backing)
		var content := Control.new()
		content.name = "SkillContentClip"
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.clip_contents = true
		place(card, content, bounds.grow(-lip))
		skill_art.append(app.picture(content, null, Rect2(Vector2.ZERO, content.size)))
		skill_art[i].stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		# Inset the strip at the rounded lower corners; the frame covers the lip.
		var band := Rect2(5.0, content.size.y - 23.0, content.size.x - 10.0, 22.0)
		panel_at(content, band, Color(0, 0, 0, 0.5), Color.TRANSPARENT, 0, 5).name = "SkillValueBacking"
		var sp := text_at(content, "%dSP" % (i + 2), Rect2(content.size.x - 55, 0.0, 53, 27), 17, Color("fff0d2"), HORIZONTAL_ALIGNMENT_RIGHT, true)
		apply_skill_outline(sp)
		var value := text_at(content, "", band, 16, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		apply_skill_outline(value)
		skill_value.append(value)
		if i == 1:
			chain_lock = picture(content, "s40700-00124/lock-silver.png", Rect2(content.size.x - 23.0, 41.6, 19, 24))
		var frame := panel_at(card, bounds, Color.TRANSPARENT, Color("c6cdb1d1"), 1, radius)
		frame.name = "SkillBorderOverlay"
		skill_frame.append(frame)
		var trim := panel_at(frame, bounds.grow(-1.0), Color.TRANSPARENT, Color("e5bb77"), 2, radius - 1)
		trim.name = "SkillGoldTrim"
		trim.hide()
		skill_trim.append(trim)

func make_roster() -> void:
	roster_ramps.assign([
		make_ramp([Color("70604ae6"),Color("625744e6"),Color("39444ae6"),Color("263744e6")],[0.,.1,.55,1.]),
		make_ramp([Color("3a5662e6"),Color("2e4856e6"),Color("172d3ae6")],[0.,.12,1.]),
		make_ramp([Color("2e4047e6"),Color("293c45e6"),Color("1a2a32e6")],[0.,.15,1.])])
	roster_frame=NinePatchRect.new();roster_frame.texture=preload(FINAL_ART+"panel-right-silver.png");roster_frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(board,roster_frame,Rect2(ROSTER_X,210.5,280,520));roster_frame.name="HeroRosterFrame"
	roster_scroll=ScrollContainer.new();roster_scroll.name="HeroRoster";roster_scroll.clip_contents=true
	roster_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;roster_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	place(board,roster_scroll,Rect2(ROSTER_X+26,265.5,228,348))
	roster_content=Control.new();roster_content.mouse_filter=Control.MOUSE_FILTER_IGNORE;roster_content.custom_minimum_size=Vector2(228,364);roster_scroll.add_child(roster_content)
	var foot:=action(roster_frame,Rect2(18,413,244,86),"AllHeroes",func():gallery.list_all())
	roster_count=text_at(roster_frame,"",Rect2(10,10,260,46),23,Color("f3d899"),HORIZONTAL_ALIGNMENT_CENTER,true)
	roster_divider=panel_at(roster_content,Rect2(0,228,228,2),Color("9bb4b082"))
	for i in DATA.size():
		var card:=action(roster_content,Rect2(0,0,102,102),"HeroCard"+str(i),choose.bind(i))
		card.set_meta("semantic_text",DATA[i][0]);roster.append(card);navigable.append(i)
		add_gradient(card,Rect2(1,1,100,100),roster_ramps[1],10.).name="CardGradient"
		var portrait:TextureRect=app.picture(card,ROSTER_PORTRAITS[i],Rect2(4.5,4.5,93,93));portrait.name="Portrait"
		var band:=panel_at(card,Rect2(4.5,70.5,93,27),Color("152a35e6"),Color.TRANSPARENT,0,5);band.name="NameBand"
		text_at(band,DATA[i][0],Rect2(0,0,93,27),20,Color("f9e6c3"),HORIZONTAL_ALIGNMENT_CENTER,true)
		panel_at(card,Rect2(7.5,7.5,26,26),Color("2e4856e6"),Color("a0b8b0a8"),1,5).name="RoleBadgeRim"
		var badge:TextureRect=app.picture(card,Readiness.role_texture(DATA[i][3]),Rect2(9.5,9.5,22,22));badge.name="RoleBadge";roster_roles.append(badge)
		var lock:TextureRect=app.picture(card,SILVER_LOCK,Rect2(72.8,9.5,17.4,22));locks.append(lock)
		var mark=Control.new()
		mark.name="Ascended"
		mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.add_child(mark)
		mark.position=Vector2(83,18)
		mark.draw.connect(draw_awakened.bind(mark))
	swipe_card_hint=panel_at(roster_content,Rect2(0,0,102,102),Color.TRANSPARENT,GOLD,3,11);swipe_card_hint.hide()

func layout_roster()->void:
	var owned:Array[int]=[];var locked:Array[int]=[]
	for i in roster.size():
		if HeroGrowth.owns(app.model.state,HeroGrowth.HEROES[i]):owned.append(i)
		else:locked.append(i)
	var owned_end:=ceili(owned.size()/2.)*110.-8. if not owned.is_empty() else 0.
	roster_divider.visible=not owned.is_empty() and not locked.is_empty();roster_divider.position.y=owned_end+11.
	var bottom:=0.
	for group in [owned,locked]:
		var top:=owned_end+22. if group==locked and not owned.is_empty() else 0.
		for j in group.size():
			roster[group[j]].position=Vector2((j%2)*126.,top+floori(j/2.)*110.)
			bottom=maxf(bottom,roster[group[j]].position.y+102.)
	gallery.rare_layer.position.y=bottom+25.
	roster_content.custom_minimum_size=Vector2(228,bottom+25.+gallery.rows()*110.)

func refresh() -> void:
	var state: Dictionary = app.model.state
	for i in roster.size():
		var unlocked := HeroGrowth.owns(state, HeroGrowth.HEROES[i])
		var active:bool = i == selected and gallery.current<0
		var emblem=roster[i].get_node_or_null("Ascended")
		if emblem:emblem.visible=unlocked and HeroGrowth.has_breakthrough(state,HeroGrowth.HEROES[i])
		var card := roster[i]
		card.get_node("Portrait").modulate.a = 1.0 if unlocked else 0.48 if i >= 3 else 0.75
		locks[i].visible = not unlocked
		var edge := style(Color.TRANSPARENT, Color("eac676f2") if active else Color("aec0b8ba") if unlocked else Color("7f9290ba"), 3 if active else 1, 11)
		var shade:ColorRect=card.get_node("CardGradient")
		var lip:=3. if active else 1.
		shade.position=Vector2.ONE*lip;shade.size=Vector2.ONE*(102.-2.*lip)
		shade.material.set_shader_parameter("rect_size",shade.size);shade.material.set_shader_parameter("radius",11.-lip)
		shade.material.set_shader_parameter("ramp",roster_ramps[0 if active else 1 if unlocked else 2])
		if active:
			edge.shadow_color = Color("f6a345b2")
			edge.shadow_size = 0
		for button_state in ["normal", "hover", "pressed", "disabled"]:
			card.add_theme_stylebox_override(button_state, edge)
	layout_roster()
	previous.disabled = navigable.size() < 2
	forward.disabled = previous.disabled
	set_nav_opacity(nav_opacity)

	var id: String = HeroGrowth.HEROES[selected]
	var preview_only := not HeroGrowth.owns(state, id)
	var progress := {"level": 1, "xp": 0} if preview_only else HeroGrowth.read(state, id)
	var limit := HeroGrowth.cap(state,id)
	var has_next: bool = int(progress.level) < limit
	var need := HeroGrowth.needed_at(progress.level) if has_next else 0
	var stats := HeroGrowth.equipped(state, id, progress.level)
	var next_stats := HeroGrowth.equipped(state, id, progress.level + 1) if has_next else stats
	level_text.text = "Lv. %d / %d" % [progress.level, limit]
	xp_text.text = "%d / %d XP" % [progress.xp, need] if need > 0 else ""
	remaining_text.text="최대 레벨"
	remaining_text.visible=need==0
	var fraction := clampf(float(progress.xp) / need, 0.0, 1.0) if need > 0 else 1.0
	xp_fill.size.x = 307 * fraction
	xp_fill.visible = fraction > 0.0
	meat_text.text = "보유 %d" % int(state.get("meat", 0))
	for i in 3:
		var key: String = HeroGrowth.STATS[i]
		var counter_row := id == "uram" and i == 2
		growth_stat_names[i].text = "반격" if counter_row else ["체력", "공격", "스킬"][i]
		before_text[i].text = str(stats.chain if counter_row else stats[key])
		after_text[i].text = str(next_stats.get("chain" if counter_row else key, "—"))
		after_text[i].add_theme_color_override("font_color", Color("c1e0a3") if has_next else Color("f7ebd3"))
	upgrade.disabled = not HeroGrowth.can_feed(state, id)
	status_plate.visible=upgrade.disabled
	upgrade.get_node("ApprovedCTA").visible=not upgrade.disabled
	var at_limit:bool=not has_next
	var missing:=int(state.get("meat",0))<=0
	cta_label.text="미영입" if preview_only else "레벨 한도 도달" if at_limit else "고기 부족" if missing else "레벨업"
	upgrade.accessibility_name=cta_label.text
	cta_label.add_theme_color_override("font_color",Color("e3e9e5") if upgrade.disabled else Color("352313"))
	growth_hint.text="영입 후에 성장할 수 있어요" if preview_only else ("다음 장에서 한도가 올라요" if limit<20 else "최고 레벨에 도달했어요") if at_limit else "사냥에서 고기를 얻어요" if missing else "길게 눌러 연속 사용"
	var owned_count:=0
	for key in HeroGrowth.HEROES:
		if HeroGrowth.owns(state,key):owned_count+=1
	roster_count.text="보유 영웅   %d / %d"%[owned_count+gallery.bonus_owned(),HeroGrowth.HEROES.size()+gallery.RARE.size()]

	var hero: Array = DATA[selected]
	hero_name.text = hero[0]
	role_name.text = hero[2]
	role_art.texture = Readiness.role_texture(hero[3])
	var icon_key:="hangyeol" if id=="han" else id
	skill_art[0].texture=HUD_ART.ORDINARY[icon_key];skill_art[1].texture=HUD_ART.LINKED[icon_key]
	skill_art[0].modulate.a=1.;skill_value[0].modulate.a=1.
	skill_value[0].text="도발 · 피해 %d"%int(stats.get("taunt",roundi(stats.skill*.5))) if id=="uram" else "피해 %d"%int(stats.skill)
	skill_value[1].text="반격 피해 %d"%int(stats.chain) if id=="uram" else "공격 +20% · 5초" if id=="saebom" else "피해 %d"%int(stats.get("chain",stats.skill))
	if id=="gahui":
		growth_stat_names[2].text="치유"
		before_text[2].text=str(HeroGrowth.gahui_heal(stats.hp,progress.level))
		after_text[2].text=str(HeroGrowth.gahui_heal(next_stats.hp,progress.level+int(has_next)))
	if PREVIEW_SKILLS.has(selected):
		for i in 2:skill_value[i].text=PREVIEW_SKILLS[selected][i][1]
	var chain_available: bool = selected != 0 or app.chapter_one_story_completions().get("ch1-01", false)
	chain_lock.visible = not chain_available
	style_chain_skill(chain_available)
	skill_art[1].modulate.a = 1.0 if chain_available else 0.78
	skill_value[1].modulate.a = skill_art[1].modulate.a
	if upgrade.disabled: stop_hold()
	meat_icon.visible=true
	if HeroGrowth.can_breakthrough(state,id):
		upgrade.disabled=false
		upgrade.get_node("ApprovedCTA").show()
		status_plate.hide()
		cta_label.text="한계 돌파"
		cta_label.add_theme_color_override("font_color",Color("352313"))
		upgrade.accessibility_name=cta_label.text
		remaining_text.text="돌파 가능"
		growth_hint.text="돌파하면 Lv.30까지 성장해요"
		meat_icon.hide()
		var manual_name=HeroGrowth.Manuals.key(id)
		meat_text.text="%s 비기  %d / 3권"%[manual_name,state.dungeon_books[manual_name]]
		var improved=HeroGrowth.preview_breakthrough(state,id)
		for k in 3:
			after_text[k].text=str(improved[HeroGrowth.STATS[k]])
			after_text[k].add_theme_color_override("font_color",GOLD)

		if id=="gahui":after_text[2].text=str(HeroGrowth.gahui_heal(improved.hp,20))
	elif HeroGrowth.Manuals.eligible(id) and limit==20 and not preview_only and progress.level==20 and GameState.gate_ready(state):
		var manual_name=HeroGrowth.Manuals.key(id)
		meat_icon.hide()
		meat_text.text="%s 비기  %d / 3권"%[manual_name,state.get("dungeon_books",{}).get(manual_name,0)]
		growth_hint.text="반구대에서 비기를 모으세요"
		cta_label.text="비기 부족"
		upgrade.accessibility_name=cta_label.text

	gallery.sync()

func style_chain_skill(available: bool) -> void:
	skill_back[1].add_theme_stylebox_override("panel",style(Color.TRANSPARENT,Color.TRANSPARENT,0,14))
	skill_frame[1].add_theme_stylebox_override("panel",style(Color.TRANSPARENT,Color("c6cdb1d1"),1,14))
	skill_trim[1].hide()

func set_nav_opacity(value: float) -> void:
	nav_opacity = value
	previous.modulate.a = value * (0.4 if previous.disabled else 1.0)
	forward.modulate.a = value * (0.4 if forward.disabled else 1.0)

func show_nav_hints() -> void:
	if arrow_fade: arrow_fade.kill()
	set_nav_opacity(1.0)
	arrow_fade = create_tween()
	arrow_fade.tween_interval(2.0)
	arrow_fade.tween_method(set_nav_opacity, 1.0, 0.12, 0.26)

func cycle(direction: int, fixed_forest := false) -> void:
	if navigable.size() < 2: return
	show_nav_hints()
	var current := navigable.find(selected)
	choose(navigable[posmod(current + direction, navigable.size())], direction, fixed_forest)

func choose(index: int, direction := 0, fixed_forest := false) -> void:
	if index not in navigable: return
	gallery.leave_motion()
	if index == selected: return
	if swipe_follow_hero and valley_anim and valley_anim.is_running():return
	app.audio.cue("hero_shift")
	if swipe_follow_hero:
		choose_valley(index, direction)
		return
	stop_hold()
	reset_swipe()
	stop_hero_motion()
	active_foreground.hide()
	cancel_celebration()
	if slide:
		slide.kill()
		active_scene.position.x = 0.0
	if is_instance_valid(outgoing_scene): outgoing_scene.queue_free()
	outgoing_scene = active_scene
	var sign_dir := signi(index - selected) if direction == 0 else direction
	selected = index
	make_scene()
	fit()
	refresh()
	if fixed_forest:
		outgoing_scene.hide()
		outgoing_scene.queue_free()
		var entry := Vector2(sign_dir * 155.0, 0.0)
		present_swipe_actor(entry.x, 0.0)
		swipe_scene_tween = create_tween()
		swipe_scene_tween.tween_method(animate_swipe_actor.bind(entry.x), 0.0, 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		return
	var span := size.x / board.scale.x
	active_scene.position.x = sign_dir * span
	var departing := outgoing_scene
	slide = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	slide.tween_property(departing, "position:x", -sign_dir * span, 0.28)
	slide.tween_property(active_scene, "position:x", 0.0, 0.28)
	slide.chain().tween_callback(departing.queue_free)

func valley_wrapping(index: int, direction: int) -> bool:
	return (direction < 0 and selected == navigable.front() and index == navigable.back()) or (direction > 0 and selected == navigable.back() and index == navigable.front())

func valley_shift_target(index: int, direction: int) -> float:
	return float(selected + direction) if valley_wrapping(index, direction) else float(index)

func set_valley_mist_phase(value: float) -> void:
	valley_mist_phase = value
	fit_valley()

func choose_valley(index: int, direction: int) -> void:
	if valley_anim and valley_anim.is_running(): return
	auto_voice_pending = false
	touch_voice.stop()
	gear.cancel()
	clear_transition_tap()
	valley_waiting_for_hero = true
	stop_hold()
	swipe = NONE
	swipe_moved = false
	if valley_anim: valley_anim.kill()
	clear_valley_departure()
	var sign_dir := signi(index - selected) if direction == 0 else direction
	if not is_instance_valid(active_foreground) or not active_foreground.visible:
		finish_valley_switch(index, sign_dir)
		return
	# A brief exit also handles fast swipes, arrows, and direct roster selection.
	var exit := active_foreground.position.x - sign_dir * valley_viewport.size.x * 0.15
	var initial := active_foreground.position.x
	var opacity := active_foreground.modulate.a
	valley_anim = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	valley_anim.tween_method(func(t: float): present_swipe_actor(lerpf(initial, exit, t), lerpf(opacity, 0.0, t)), 0.0, 1.0, 0.14)
	valley_anim.tween_method(set_valley_camera, valley_camera, lerpf(valley_camera, valley_shift_target(index, sign_dir), 0.55), 0.14)
	valley_anim.chain().tween_callback(finish_valley_switch.bind(index, sign_dir))

func finish_valley_switch(index: int, direction: int) -> void:
	# There is only one hero node. The old one is hidden before the new one exists.
	stop_hero_motion()
	active_scene.hide()
	active_scene.queue_free()
	cancel_celebration()
	var wrapping := valley_wrapping(index, direction)
	if wrapping: valley_mist_phase = clampf(valley_camera, 0.0, float(DATA.size()-1))
	selected = index
	var next_group := valley_group_for(selected)
	if next_group != valley_group:
		# Old hero is gone; change sections before revealing the next hero.
		capture_valley_departure()
		valley_group = next_group
		valley_camera = float(index) - float(direction) * 0.10
	make_scene()
	fit()
	refresh()
	var entry := direction * valley_viewport.size.x * 0.21
	present_swipe_actor(entry, 0.0)
	valley_anim = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if is_instance_valid(valley_departing):
		# The only region dissolve happens following a committed gesture, on an empty scene.
		valley_anim.tween_property(valley_departing, "modulate:a", 0.0, 0.30)
		if wrapping: valley_anim.parallel().tween_method(set_valley_mist_phase, valley_mist_phase, float(index), 0.30)
		valley_anim.tween_callback(clear_valley_departure)
	if wrapping: valley_anim.tween_callback(set_valley_mist_phase.bind(-1.0))
	valley_anim.tween_method(animate_swipe_actor.bind(entry), 0.0, 1.0, 0.42)
	valley_anim.parallel().tween_method(set_valley_camera, valley_camera, float(index), 0.42)

func valley_neighbor(direction: int) -> int:
	var current := navigable.find(selected)
	if current < 0 or navigable.size() < 2: return -1
	return navigable[posmod(current + direction, navigable.size())]

func valley_drag(movement: Vector2) -> void:
	var direction := 1 if movement.x < 0 else -1
	var target := valley_neighbor(direction)
	if not is_horizontal_swipe(movement) or target < 0:
		set_valley_camera(float(selected))
		present_swipe_actor(0.0, 1.0)
		return
	var w := maxf(1.0, valley_viewport.size.x)
	var distance := clampf(absf(movement.x) / w, 0.0, 0.5)
	set_valley_camera(lerpf(float(selected), valley_shift_target(target, direction), 0.9 * minf(1.0, distance / 0.46)))
	# The hero follows faster than the valley; the rest of the UI never moves.
	present_swipe_actor(clampf(movement.x * 1.28, -w * 0.62, w * 0.62), 1.0 - smoothstep(0.22, 0.43, distance))

func cancel_valley_drag() -> void:
	if nav_opacity == 1.0: show_nav_hints()
	if valley_anim: valley_anim.kill()
	if not is_instance_valid(active_foreground): return
	var initial := active_foreground.position.x
	var opacity := active_foreground.modulate.a
	valley_anim = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	valley_anim.tween_method(func(t: float): present_swipe_actor(lerpf(initial, 0.0, t), lerpf(opacity, 1.0, t)), 0.0, 1.0, 0.24)
	valley_anim.tween_method(set_valley_camera, valley_camera, float(selected), 0.24)
	valley_anim.chain().tween_callback(flush_transition_tap)

func _input(event: InputEvent) -> void:
	if is_instance_valid(break_page):
		if event.is_action_pressed("ui_cancel"):
			break_page.dismiss()
			get_viewport().set_input_as_handled()
		return
	if not is_visible_in_tree() or not app.application_active or app.modal:
		clear_transition_tap()
		return
	if gallery and gallery.sheet:
		if event.is_action_pressed("ui_cancel"):
			gallery.dismiss()
			get_viewport().set_input_as_handled()
		return
	if gallery and gallery.take(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if handle_roster_touch(event): return
		if event.canceled:
			if gallery.actor_pointer == event.index: gallery.actor_pointer = -99
			if transition_tap_pointer == event.index: clear_transition_tap()
			if held == event.index: stop_hold()
			if swipe == event.index:
				if swipe_follow_hero:
					swipe = NONE
					swipe_moved = false
					cancel_valley_drag()
				else:
					reset_swipe()
			return
		pointer(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		if handle_roster_drag(event): return
		pointer_drag(event.index, event.position)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		pointer_drag(-1, event.position)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		pointer(-1, event.position, event.pressed)

func handle_roster_touch(event: InputEventScreenTouch) -> bool:
	if event.pressed and roster_touch == NONE and roster_scroll.get_global_rect().has_point(event.position):
		roster_touch = event.index
		roster_touch_start = event.position
		roster_scroll_start = roster_scroll.scroll_vertical
		roster_dragging = false
	elif not event.pressed and event.index == roster_touch:
		var consumed := roster_dragging or event.canceled
		roster_touch = NONE
		roster_dragging = false
		if consumed:
			for card in roster: card.clear()
			for card in gallery.added:card.clear()
			get_viewport().set_input_as_handled()
		return consumed
	return false

func handle_roster_drag(event: InputEventScreenDrag) -> bool:
	if event.index != roster_touch: return false
	var delta := (event.position - roster_touch_start) / board.scale.x
	if not roster_dragging and absf(delta.y) >= 14.0 and absf(delta.y) >= absf(delta.x):
		roster_dragging = true
		touch_voice.stop()
		for card in roster: card.clear()
	if not roster_dragging: return false
	roster_scroll.scroll_vertical = roster_scroll_start - roundi(delta.y)
	get_viewport().set_input_as_handled()
	return true

func capture_transition_hero_tap(index: int, point: Vector2, pressed: bool) -> bool:
	if not swipe_follow_hero: return false
	if not pressed and transition_tap_pointer == index:
		var distance := (point - transition_tap_origin).length() / board.scale.x
		var clean := not transition_tap_dragged and distance < HERO_TAP_RELEASE_SLOP
		transition_tap_pointer = NONE
		transition_tap_dragged = false
		if clean and is_hero_action_point(point) and is_swipe_origin(point):
			transition_tap_pending = true
			flush_transition_tap()
		return true
	if not pressed or swipe != NONE or transition_tap_pointer != NONE: return false
	if not valley_anim or not valley_anim.is_running(): return false
	if not is_hero_action_point(point) or not is_swipe_origin(point): return false
	transition_tap_pointer = index
	transition_tap_origin = point
	transition_tap_dragged = false
	return true

func clear_transition_tap() -> void:
	transition_tap_pointer = NONE
	transition_tap_dragged = false
	transition_tap_pending = false

func flush_transition_tap() -> void:
	if not transition_tap_pending: return
	if app.modal or not app.application_active or not is_visible_in_tree():
		clear_transition_tap()
		return
	if valley_waiting_for_hero or not is_instance_valid(active_foreground) or not active_foreground.visible: return
	transition_tap_pending = false
	activate_hero_motion()

func pointer(index: int, point: Vector2, pressed: bool) -> void:
	if gallery.current>=0:
		if gallery.motion_pointer(index,point,pressed):get_viewport().set_input_as_handled()
		return
	if capture_transition_hero_tap(index, point, pressed):
		get_viewport().set_input_as_handled()
		return
	if pressed and upgrade.get_global_rect().has_point(point):
		if not is_instance_valid(break_page) and HeroGrowth.can_breakthrough(app.model.state,HeroGrowth.HEROES[selected]):
			stop_hold()
			break_page=preload("res://scripts/awakening87/ritual.gd").new()
			break_page.host=self
			board.add_child(break_page)
			break_page.z_index=60
			get_viewport().set_input_as_handled()
			return
		if held == NONE and not upgrade.disabled:
			held = index
			hold_seconds = 0.0
			repeats_in = REPEAT_SECONDS
			feed()
		get_viewport().set_input_as_handled()
	elif not pressed and held == index:
		stop_hold()
		get_viewport().set_input_as_handled()
	elif pressed and swipe == NONE and is_swipe_origin(point):
		if swipe_follow_hero and valley_anim and valley_anim.is_running(): return
		swipe = index
		swipe_start = point
		swipe_can_activate = is_hero_action_point(point)
		swipe_moved = false
		get_viewport().set_input_as_handled()
	elif not pressed and swipe == index:
		var movement := swipe_delta(point)
		var was_drag := swipe_moved
		if nav_opacity == 1.0: show_nav_hints()
		if swipe_follow_hero:
			swipe = NONE
			swipe_moved = false
			var direction := 1 if movement.x < 0 else -1
			var target := valley_neighbor(direction)
			if target >= 0 and absf(movement.x) > maxf(SWIPE_COMMIT, valley_viewport.size.x * 0.09) and is_horizontal_swipe(movement):
				choose(target, direction)
			elif swipe_can_activate and not was_drag and movement.length() < HERO_TAP_RELEASE_SLOP:
				set_valley_camera(float(selected))
				present_swipe_actor(0.0, 1.0)
				activate_hero_motion()
			else:
				cancel_valley_drag()
			get_viewport().set_input_as_handled()
			return
		reset_swipe()
		if absf(movement.x) > SWIPE_COMMIT and is_horizontal_swipe(movement):
			cycle(1 if movement.x < 0 else -1, swipe_follow_hero)
		elif swipe_can_activate and not was_drag and movement.length() < SWIPE_SLOP and is_instance_valid(hero_video):
			activate_hero_motion()
		get_viewport().set_input_as_handled()

func is_hero_action_point(point: Vector2) -> bool:
	if HERO_INTERACTION.has_point(board.get_global_transform().affine_inverse() * point):
		return true
	if selected != 0 or not is_instance_valid(hero_video) or hero_video.size.x <= 0.0:
		return false
	var source_point := (hero_video.get_global_transform().affine_inverse() * point) * (CLIP_SOURCE_SIZE / hero_video.size)
	return HAN_TAP_AREA.has_point(source_point)

func is_swipe_origin(point: Vector2) -> bool:
	var local := board.get_global_transform().affine_inverse() * point
	if not valley_viewport.has_point(local): return false
	# Native scrolling and click targets must see the initial pointer event.
	if roster_frame.get_global_rect().has_point(point): return false
	for button in [back_button, previous, forward, debug_growth_reset, bag_button]:
		if button.is_visible_in_tree() and button.get_global_rect().has_point(point): return false
	return true

func swipe_delta(point: Vector2) -> Vector2:
	return (point - swipe_start) / board.scale.x

func is_horizontal_swipe(movement: Vector2) -> bool:
	return absf(movement.x) > absf(movement.y) * 1.2

func pointer_drag(index: int, point: Vector2) -> void:
	if transition_tap_pointer == index:
		transition_tap_dragged = transition_tap_dragged or (point - transition_tap_origin).length() / board.scale.x >= HERO_TAP_EXCURSION_LIMIT
		get_viewport().set_input_as_handled()
		return
	if swipe != index: return
	var movement := swipe_delta(point)
	var excursion_limit := HERO_TAP_EXCURSION_LIMIT if swipe_follow_hero and swipe_can_activate else SWIPE_SLOP
	swipe_moved = swipe_moved or movement.length() >= excursion_limit
	if swipe_follow_hero:
		var preview_slop := HERO_SWIPE_PREVIEW_SLOP if swipe_can_activate else SWIPE_PREVIEW_SLOP
		if absf(movement.x) >= preview_slop:
			if is_horizontal_swipe(movement):
				touch_voice.stop()
				if arrow_fade: arrow_fade.kill()
				set_nav_opacity(1.0)
			valley_drag(movement)
		else:
			set_valley_camera(float(selected))
			present_swipe_actor(0.0, 1.0)
		get_viewport().set_input_as_handled()
		return
	clear_swipe_hint()
	if navigable.size() > 1 and absf(movement.x) > SWIPE_SLOP and is_horizontal_swipe(movement):
		var direction := 1 if movement.x < 0 else -1
		if swipe_follow_hero:
			var shift := clampf(movement.x, -205.0, 205.0)
			var opacity := 1.0 - smoothstep(38.0, 175.0, absf(shift))
			present_swipe_actor(shift, opacity)
			get_viewport().set_input_as_handled()
			return
		var arrow := forward_arrow if direction > 0 else previous_arrow
		var progress := clampf((absf(movement.x) - SWIPE_SLOP) / (SWIPE_COMMIT - SWIPE_SLOP), 0.0, 1.0)
		arrow.position.x = 12.0 + signf(movement.x) * 12.0 * progress
		arrow.modulate = Color.WHITE.lerp(GOLD,progress)
		var candidate := navigable[posmod(navigable.find(selected) + direction, navigable.size())]
		swipe_card_hint.position = roster[candidate].position
		swipe_card_hint.modulate.a = 0.30 + 0.70 * progress
		swipe_card_hint.show()
	get_viewport().set_input_as_handled()

func present_swipe_actor(offset: float, opacity: float) -> void:
	if not is_instance_valid(active_foreground): return
	active_foreground.position.x = offset
	fit_celebration()
	active_foreground.modulate.a = opacity
	active_foreground.visible = opacity > 0.001

func animate_swipe_actor(progress: float, start_x: float) -> void:
	present_swipe_actor(lerpf(start_x, 0.0, progress), progress)
	if progress > 0.001:
		valley_waiting_for_hero = false
		flush_transition_tap()

func clear_swipe_hint() -> void:
	if swipe_follow_hero:
		valley_waiting_for_hero = false
		if swipe_scene_tween and swipe_scene_tween.is_running(): swipe_scene_tween.kill()
		if valley_anim: valley_anim.kill()
		clear_valley_departure()
		valley_mist_phase = -1.0
		set_valley_camera(float(selected))
		present_swipe_actor(0.0, 1.0)
	for arrow in [previous_arrow, forward_arrow]:
		if is_instance_valid(arrow):
			arrow.position.x = 12.0
			arrow.modulate = Color.WHITE
	if is_instance_valid(swipe_card_hint): swipe_card_hint.hide()

func reset_swipe() -> void:
	clear_transition_tap()
	valley_waiting_for_hero = false
	swipe = NONE
	swipe_moved = false
	clear_swipe_hint()

func hero_motion_can_play() -> bool:
	return (not gallery or not gallery.sheet) and app.application_active and is_visible_in_tree() and not app.modal

func hero_video_can_play() -> bool:
	return hero_motion_can_play() and (not auto_voice_pending or active_foreground.modulate.a > .03)


func _process(delta: float) -> void:
	var can_play := hero_motion_can_play()
	if gallery.current>=0:
		gallery.actor.pause_playback(not can_play)
		if not can_play:gallery.actor_pointer=-99
		return
	gear.follow(hero_video,can_play)
	touch_voice.stream_paused=not can_play
	if is_instance_valid(hero_video):
		hero_video.paused = not hero_video_can_play()
	if held == NONE: return
	if not can_play:
		stop_hold()
		return
	hold_seconds = minf(hold_seconds + delta, FEED_RAMP_SECONDS)
	repeats_in -= delta
	if repeats_in <= 0.00001:
		var ramp := smoothstep(0.0, 1.0, hold_seconds / FEED_RAMP_SECONDS)
		var interval := REPEAT_SECONDS / lerpf(1.0, FEED_TOP_SPEED, ramp)
		# Preserve sub-frame timing, but never burst multiple charges after a stalled frame.
		repeats_in = maxf(interval * 0.5, repeats_in + interval)
		var progress := HeroGrowth.read(app.model.state, HeroGrowth.HEROES[selected])
		var amount := roundi(lerpf(1.0, float(HeroGrowth.fast_feed_cap(progress.level)), ramp))
		feed(amount)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_EXIT_TREE]:
		if is_instance_valid(touch_voice):
			if what==NOTIFICATION_EXIT_TREE:touch_voice.stop()
			else:touch_voice.stream_paused=true
		if is_instance_valid(gear):gear.suspend()
		if is_instance_valid(gallery) and is_instance_valid(gallery.actor):
			gallery.actor_pointer=-99
			gallery.actor.pause_playback(true)
		reset_swipe()
		roster_touch = NONE
		roster_dragging = false
		for card in roster: card.clear()
		stop_hold()
		if is_instance_valid(hero_video): hero_video.paused = true
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		if is_instance_valid(hero_video) and (not gallery or gallery.current<0): hero_video.paused = false

func stop_hold() -> void:
	held = NONE
	hold_seconds = 0.0

func feed(amount: int = 1) -> void:
	if gallery.current>=0:return
	var result: Dictionary = app.model.feed_hero(HeroGrowth.HEROES[selected], amount)
	if result.is_empty():
		stop_hold()
		return
	if result.after.level > result.before.level:
		var id: String = HeroGrowth.HEROES[selected]
		var from := HeroGrowth.equipped(app.model.state,id,result.before.level)
		var to := HeroGrowth.equipped(app.model.state,id,result.after.level)
		var counter_stat := id == "uram"
		var changes:String = ("체력 %+d · 공격 %+d · 반격 %+d" if counter_stat else "체력 %+d · 공격 %+d · 스킬 %+d") % [to.hp - from.hp, to.attack - from.attack, (to.chain - from.chain) if counter_stat else (to.skill - from.skill)]
		play_level_rise(int(result.after.level),changes)

func play_level_rise(level:int,changes:String) -> void:
	app.audio.cue("hero_rise")
	cancel_celebration()
	celebration_text.text = "Lv. %d 달성!" % level
	celebration_stats.text = changes
	celebration_effect = LEVEL_UP_AURA.new(Vector2.ZERO, level, Callable(), true)
	celebration_effect.name = "HeroGroundGoldAura"
	celebration_effect.z_index = 0
	board.add_child(celebration_effect)
	board.move_child(celebration_effect, celebration_caption.get_index())
	celebration_text.modulate.a = 0.0
	celebration_stats.modulate.a = 0.0
	celebration_stats.position.y = 35.0
	celebration_caption.show()
	rise_celebration(0.0)
	fit_celebration()
	var burst_delay: float = LEVEL_UP_AURA.HERO_BURST_AT
	celebration = create_tween().set_parallel(true)
	celebration.tween_callback(func(): celebration_text.modulate.a = 0.26).set_delay(burst_delay)
	celebration.tween_property(celebration_text, "modulate:a", 1.0, 0.13).set_delay(burst_delay)
	celebration.tween_method(rise_celebration, 0.0, 48.0, 1.95).set_delay(burst_delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	celebration.tween_property(celebration_text, "modulate:a", 0.0, 0.42).set_delay(burst_delay + 1.58)
	celebration.tween_property(celebration_stats, "modulate:a", 1.0, 0.15).set_delay(burst_delay + 0.24)
	celebration.tween_property(celebration_stats, "position:y", -13.0, 1.76).set_delay(burst_delay + 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	celebration.tween_property(celebration_stats, "modulate:a", 0.0, 0.40).set_delay(burst_delay + 1.60)
	celebration.chain().tween_callback(celebration_caption.hide)

func cancel_celebration() -> void:
	if celebration: celebration.kill()
	celebration_caption.hide()
	if is_instance_valid(celebration_effect):
		celebration_effect.hide()
		celebration_effect.queue_free()
		celebration_effect = null

func place(parent: Control, node: Control, rect: Rect2) -> void:
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size

func picture(parent: Control, file: String, rect: Rect2, stretch := TextureRect.STRETCH_KEEP_ASPECT_CENTERED) -> TextureRect:
	var node: TextureRect = app.picture(parent, load(ART + file), rect)
	node.stretch_mode = stretch
	return node

func text_at(parent: Control, value: String, rect: Rect2, font_size: int, color := CREAM, alignment := HORIZONTAL_ALIGNMENT_LEFT, heavy := false) -> Label:
	var label := FigmaArt.text(parent, value, rect, font_size, bold if heavy else FigmaArt.NOTO, color, false)
	label.horizontal_alignment = alignment
	return label

func style(fill: Color, edge: Color, border: int, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(border)
	box.set_corner_radius_all(radius)
	return box

func make_ramp(colors:Array,offsets:Array)->Texture2D:
	var gradient:=Gradient.new();gradient.colors=PackedColorArray(colors);gradient.offsets=PackedFloat32Array(offsets)
	var texture:=GradientTexture2D.new();texture.gradient=gradient;texture.width=1;texture.height=128
	texture.fill_from=Vector2(.5,0);texture.fill_to=Vector2(.5,1);return texture

func add_gradient(parent:Control,rect:Rect2,ramp:Texture2D,radius:float)->ColorRect:
	var shade:=ColorRect.new();shade.mouse_filter=Control.MOUSE_FILTER_IGNORE;place(parent,shade,rect)
	var mat:=ShaderMaterial.new();mat.shader=preload("res://shaders/levelup_panel_gradient.gdshader")
	mat.set_shader_parameter("ramp",ramp);mat.set_shader_parameter("rect_size",rect.size);mat.set_shader_parameter("radius",radius);shade.material=mat
	return shade

func panel_at(parent: Control, rect: Rect2, fill: Color, edge := Color.TRANSPARENT, border := 0, radius := 0) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", style(fill, edge, border, radius))
	place(parent, panel, rect)
	return panel

func action(parent: Control, rect: Rect2, key: String, callback: Callable) -> Button:
	var button := DemoButton.new()
	button.name = key
	button.custom_minimum_size = Vector2.ZERO
	for button_state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(button_state, StyleBoxEmpty.new())
	if callback.is_valid(): button.pressed.connect(callback)
	place(parent, button, rect)
	return button

func draw_awakened(m):
	var gold=Color("ffdb82")
	m.draw_circle(Vector2.ZERO,13,Color("102033"),true,-1,true)
	m.draw_arc(Vector2.ZERO,12,0,TAU,36,gold,1.6,true)
	m.draw_colored_polygon([Vector2.UP*9,Vector2.RIGHT*5,Vector2.DOWN*9,Vector2.LEFT*5],gold)
	m.draw_polyline([Vector2(-8,0),Vector2(0,7),Vector2(8,0)],Color("ffe4ad"),1.2,true)
