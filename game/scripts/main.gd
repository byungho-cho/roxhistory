extends Node
const Skin201=preload("res://scripts/village_ui.gd")

const ViewportLayout = preload("res://scripts/runtime_viewport_layout.gd")

var model: GameState
var world: DemoWorld
var canvas: CanvasLayer
var ui: Control
var stage: Control
var overlay: Control
var joystick: DemoJoystick
var objective: Label
var quest_hud: QuestHud
var craft_button: DemoButton
var build_button: DemoButton
var build_lock_icon: TextureRect
var build_return_badge: TextureRect
var build_visual: ActionVisual
var tutorial: IntroTutorial
var village_alerts: AndroidVillageNotifications
var performance_diagnostics := PerformanceDiagnostics.new()
const PERFORMANCE_HUD:=preload("res://scripts/performance_hud.gd")
var performance_hud:PanelContainer
var debug_shortcut:DemoButton
var debug_shortcut_icon:TextureRect
const HUNT_SELECTION_PATH := "res://scripts/hunt_stage_selection.gd"
const HERO_LEVEL_UP_PATH := "res://scripts/hero_level_up_screen.gd"
var hunt_stage := 0
# One transient UI hint. Never write a battle result to the save for this.
var hunt_retry_route := -1

func note_hunt_result(route:int,outcome:String,automatic:bool,story_replay:bool)->void:
	if story_replay or chapter_one_story_number(route)<1:return
	if outcome=="win" and hunt_retry_route==route:
		hunt_retry_route=-1
	elif outcome=="loss" and not automatic:
		hunt_retry_route=route

func hunt_retry_visible(route:int)->bool:
	return route==hunt_retry_route and hunt_stage_is_unlocked(route)

const HUNT_CHAPTER_ONE := preload("res://scripts/hunt_chapter_one_catalog.gd")
# Candidate-only route: disable to restore original deer for every saved stage.
const HUNT_PREY_PROFILE := preload("res://scripts/hunt_production_prey_profile.gd")
var hunt_prey_id := "forest"
const HUNT_SCREEN_PATH := "res://scripts/deer_hunt_screen.gd"
const HUNT_AUTOMATION := preload("res://scripts/hunt_automation.gd")
const HUNT_POWER_LOCK := preload("res://scripts/hunt_power_lock.gd")
var hunt_auto := HUNT_AUTOMATION.new()
var hunt_power_ui: HUNT_POWER_LOCK
const INTRO_VIDEO_PATH := "res://tests/fixtures/d0070/intro-visual.ogv"
const IntroStems := preload("res://scripts/intro_audio_timeline.gd")
const INTRO_BGM_PATHS := ["res://tests/fixtures/d0070/intro-bgm-01.wav","res://tests/fixtures/d0070/intro-bgm-02.wav"]
const INTRO_SFX_PATH := "res://tests/fixtures/d0070/intro-sfx.wav"
var hunt
var hunt_preparing := false
const HUNT_GUEST := preload("res://scripts/hunt_guest_actor.gd")
const HUNT_FORMATION := preload("res://scripts/hunt_formation_policy.gd")
const HUNT_PRELOADER := preload("res://scripts/hunt_resource_preload.gd")
const HUNT_READINESS_ART := preload("res://scripts/hunt_readiness_art.gd")
# Both resources pin the same large donor textures. Warm together on selector entry.
const HAN_DRIVER := HUNT_PRELOADER.HAN_DRIVER
const HUNT_PREP_MODELS := {
	"han": [
		"res://scripts/han137/combat.scn",
		"res://scripts/han137/adapter.gd",
		"res://scripts/han_res070/guardian.png",
		"res://scripts/han_res070/ultimate/backswing.png",
		HAN_DRIVER,
		"res://battlefield_reset/han_motion/han-action-library.res",
		"res://battlefield_reset/han_motion/han-approved-stoneblade.glb",
		"res://assets/runtime/combat470/han-pose.res",
	],
	"uram": [
		"res://assets/runtime/combat470/uram-pose.res",
		"res://scripts/uram146/uram.scn",
	],
	"saebom": [
		"res://assets/runtime/combat470/saebom-pose.res",
		"res://scripts/saebom83/Saebom-Combat-76.glb",
		"res://scripts/saebom83/Saebom-Approved-Gold-Dagger-Separate.glb",
	],
}
const HUNT_PREP_WAIT_SECONDS := 10.0
var hunt_preloader := HUNT_PRELOADER.new()
var map_preloader := HUNT_PRELOADER.new()
var hunt_loading:Control
var hunt_preparation_input:Control
const HUNT_LOADING_SHOW_DELAY:=.15
const HUNT_LOADING_UI=preload("res://scripts/hunt_loading_overlay.gd")
const HUNT_BACKGROUND_DELAY:=0.4
const HUNT_RETURN_GRACE:=10.0
const HUNT_LAST_STAGE_KEY := "hunt_last_stage"
var hunt_background_age:=0.
var hunt_background_suppressed:=false

var hunt_preparation_cancelled := false
var intro_music: Array[AudioStreamPlayer] = []
var intro_audio: IntroStems
var intro_music_choice: DemoButton
var intro_playback_failed := false
var hunt_intro_pending := false
const CHAPTER_RECORD_PLAYBACK := preload("res://scripts/chapter_record_playback.gd")
var hunt_record: CHAPTER_RECORD_PLAYBACK
var prepared_record_hunt
const RECORD_HUNT_WARM_AT := 132.0
const RecordCredits := preload("res://scripts/record_credits.gd")
var record_credits: RecordCredits

func show_record_credits(chapter: int, finale := false) -> RecordCredits:
	record_credits = RecordCredits.new()
	record_credits.open(self, chapter, finale)
	record_credits.dismissed.connect(func():
		record_credits = null
		sync_audio()
	)
	return record_credits
var intro_sound: DemoButton
const RELIC_CODEX := preload("res://scripts/relic_codex.gd")
const VILLAGE_ACTIONS := [["도감",""],["사냥","spear"],["제작",""],["영웅","hero"],["가방","bag"],["건설","hut"]]
var relic_codex: RELIC_CODEX
var return_village_button: DemoButton
var return_village_icon: TextureRect
var focus_han_icon: TextureRect
const VILLAGE_CENTER_TOLERANCE := 2.0
const RETURN_VILLAGE_SHOW := 460.0
const RETURN_VILLAGE_HIDE := 300.0
var intro_player: VideoStreamPlayer
var intro_stream: VideoStream
var intro_position := -1.0
var intro_stall := 0.0
var intro_preparing := false
var intro_leaving := false
var intro_cloud_layer: CanvasLayer
var intro_cloud: ColorRect
signal intro_world_prepared
var prepared_intro_world: DemoWorld
var preparing_intro_world := false
var intro_preload_paths: Array[String] = []
var intro_preloaded: Array[Resource] = []
var intro_preload_started := false
var title_load_generation := 0
var intro_loading: Label
var intro_probe := OS.is_debug_build() and OS.has_feature("android")
var intro_cloud_tween: Tween
var transition_started_at := 0
var transition_prepare_ms := 0.0
var first_village_loading := false
var title_update_at := -60000
var tutorial_choice_made := false
var skip_tutorial := false
var opening: VideoStreamPlayer
const OPENING_TITLE_COMPLETE := 4.0
const OPENING_UPDATE_GATE := 4.8
var opening_poster: TextureRect
var opening_brush_seen := false
var opening_seen_finished := false
var launch_opening_position := 0.0
var title_check_attempted := false
var title_update_released := false
var title_wait_for_start := false
var title_restart_requested := false
var early_launch := false
var early_opening: VideoStreamPlayer
var early_video_layer: Node
var opening_external := false
var early_resume_finished := false
var early_resume_position := 0.0
var opening_reveal: DemoButton
var opening_skip: DemoButton
var opening_skip_content: HBoxContainer
var opening_skip_label: Label
var opening_skip_arrow: TextureRect
var opening_finished := false
var opening_stall := 0.0
var opening_position := 0.0
var launch_resume_finished := false
var launch_settings_open := false
var title_initial_update_done := false
var mounted_notes_checked := false
const PATCH_NOTES := preload("res://patch_test/patch_notes.gd")
var title_update_in_flight := false
var task_bar: ProgressBar
var toast_label: Label
var toast_time := 0.0
var screen := ""
var modal := false
const Dawn158=preload("res://scripts/dawn158.gd")
var dawn158=Dawn158.new()
var era_view
var packs=preload("res://scripts/content650.gd").new()
var ayun=preload("res://scripts/ayun650.gd").new()
var history_view
var history_state:Dictionary={}

func open_history():
	if is_instance_valid(history_view) or (modal and not is_instance_valid(era_view)):return
	history_view=preload("res://scripts/haedong_history.gd").new()
	history_view.open(self)

var intro_to_selection=false

func show_clips(ids:Array):
	if is_instance_valid(era_view) or ids.is_empty():return false
	var screen158=preload("res://scripts/era253.gd").new()
	screen158.sequence=ids.duplicate()
	screen158.open(self,"sequence",-1)
	await screen158.returned
	return not screen158.clipped

func recap158(n:int):
	if not packs.ready_for(n):
		if packs.failed!=n and not is_instance_valid(packs.popup):
			packs.failed=n
			packs.ask(n,recap158.bind(n))
		return
	if is_instance_valid(era_view):return
	await show_clips(Dawn158.endings(n))
	var key="end"+str(n)
	if not Dawn158.mark(model,key):dawn158.pending=key

var era_wave_requested=false
var era_offered=false
var era_button:Button

func show_era(mode:String,index:int=-1):
	if modal or is_instance_valid(era_view):return
	if mode=="intro" and not packs.ready_for(packs.GOJOSEON):
		packs.ask(packs.GOJOSEON,show_era.bind(mode,index))
		return
	preload("res://scripts/era253.gd").new().open(self,mode,index)

func tick_era():
	if model.state.has("dawn158_due"):
		if not modal and application_active and not world_map_open and not map_transition_active and not village_entry_active() and not tutorial.active() and not choosing_plot and dawn158.pending=="":
			recap158(int(str(model.state.dawn158_due).right(1)))
		return
	var phase=model.era_phase()
	if phase not in ["cards","intro"]:
		if is_instance_valid(era_button):era_button.hide()
		era_offered=false
		return
	var allowed=not tutorial.active() and relocating_key.is_empty() and task=="" and gestures.moving_key.is_empty() and not (is_instance_valid(build_side) and build_side.visible) and not is_instance_valid(craft_menu) and application_active and not (modal or world_map_open or map_transition_active or choosing_plot or village_entry_active() or model.busy or is_instance_valid(intro_cloud) or is_instance_valid(gate)) and is_instance_valid(world.player)
	if is_instance_valid(era_button):era_button.visible=allowed
	if not allowed:return
	if model.era_ready() and not model.state.get("era_deferred158",false) and not era_offered and not (is_instance_valid(building_menu) and building_menu.visible):
		era_offered=true
		show_era(phase)
		return
	var hut=world.building_sprite("chief")
	if not is_instance_valid(hut):return
	if not is_instance_valid(era_button):
		era_button=button(stage,"새 시대",func():
			if model.era_ready():show_era(model.era_phase())
			else:toast(model.era_lock()),true)
		era_button.name="OpenEra"
		era_button.size=Vector2(166,56)
	era_button.text="고조선 개막" if model.era_ready() else "4-10 승리 필요"
	var center=stage.get_global_transform_with_canvas().affine_inverse()*hut.get_global_transform_with_canvas().origin
	era_button.position=center-Vector2(83,142)

var task := ""
const GATHER_SEARCH_RADIUS := 650.0
var pending_action:Dictionary={}
var dispatching_reserved_action:=false
var queued_action_indicator:QueuedActionIndicator
var build_kind:="hut"
var task_build_kind:="hut"
var choosing_plot:=false
var build_preview:BuildPreview
var menu_expanded:=true
var build_side:BuildSideMenu
const FirstBook=preload("res://scripts/first_hut_book.gd")
var first_book:FirstBook
var menu_toggle:DemoButton
var menu_backdrop:Panel
var menu_tween:Tween
var menu_animating:=false
var atlas:Node2D
var map_transition:ColorRect
var map_tween:Tween
var map_transition_active:=false
var village_entry:VillageEntry
var task_target := ""
var task_site := -1
var gather_approach:=false
var danger_move_bubble: Control
var application_active := true
var hero_level_up
const CraftRules=preload("res://scripts/craft_rules.gd")
var craft_menu:Control
var task_remaining := 0.0
var task_total := 0.0
var autosave := 0.0
var settings := ConfigFile.new()
var prefs_path := "user://preferences.cfg"
var test_mode := false
const WINDOWS_IDLE_EXIT_MS := 600000
const WINDOWS_IDLE_WARNING_MS := 10000
var windows_unfocused_since := -1
var windows_idle_layer: CanvasLayer
var windows_idle_label: Label
var windows_idle_save_failed := false
var windows_idle_focused := true
var windows_idle_warning_deadline := -1
var windows_idle_confirm: Button
var safe := Vector2(24,18)
var w := 960.0
var h := 540.0
var rebuilding := false
var audio: DemoSoundscape
var toast_panel: PanelContainer
var gestures: WorldGestures
var chrome: PlayChrome
var region_selection: RegionSelection
var region_snapshot := {}
var navigation: AutoTravel
var action_row: Control
var quest_preview_enabled := false
var demolition_key:=""
var relocating_key:=""
var world_map:VillageWorldMap
var world_map_open:=false
var map_toggle:DemoButton
var family:FamilyArrival
var building_work_audio:BuildingWorkAudio
var building_workflow:BuildingWorkflow
var building_menu:BuildingMenu
var farm_tick:=0.0
var resident_panel:ResidentPanel

var town_anchors:Dictionary={}
var town_refresh:=0.
func refresh_town_audio(delta:float)->void:
	town_refresh-=delta
	if town_refresh<=0.:
		town_refresh=.5
		town_anchors={"home":[DemoConfig.CHIEF_POSITION],"fire":[],"leaves":[]}
		for i in model.built_count():
			town_anchors.home.append(model.home_position(i))
		for facility in model.facilities():
			if facility.kind=="hearth":
				town_anchors.fire.append(model.building_position("hearth:"+str(facility.uid)))
		for resource in model.nodes():
			if resource.kind=="wood":
				town_anchors.leaves.append(DemoConfig.point(resource.position))
	audio.position_town(world.player.camera,town_anchors)

func camera_modal()->bool:
	return modal and is_instance_valid(overlay) and overlay.name=="CompactUpgradeOverlay"

var popup_sound_revision := 0
var quest_reward_count:Label
var journal_count:Label

func update_quest()->void:
	QuestRewards.refresh_journal(self)
	if is_instance_valid(quest_hud):quest_hud.refresh()
	if is_instance_valid(quest_reward_count):
		var pending:=FirstQuests.pending(model.state).size()
		quest_reward_count.text=str(pending)
		quest_reward_count.get_parent().visible=pending>0
		quest_reward_count.get_parent().get_parent().visible=not world_map_open and not (is_instance_valid(tutorial) and tutorial.focused) and (pending>0 if FirstQuests.on_path(model.state) and not review_all_menus else not model.state.get("quests_done",[]).is_empty())


func has_pending_rewards()->bool:
	for i in model.built_count():
		if model.reward_pending(i):return true
	return false

func _ready() -> void:
	clear_first_story()
	add_child(dawn158)
	install_patch_overlay()
	AudioServer.set_bus_layout(preload("res://default_bus_layout.tres"))
	if OS.has_feature("android"):Engine.max_fps=60
	add_child(packs)
	add_child(ayun)
	gestures=WorldGestures.new(self);add_child(gestures)
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	test_mode = "--test-ui" in OS.get_cmdline_user_args()
	if test_mode:
		prefs_path = "user://tests/preferences.cfg"
		performance_diagnostics.path = "user://tests/performance-diagnostics.jsonl"
	settings.load(prefs_path)
	preload("res://scripts/hunt_model_selection.gd").configure(settings)
	quest_preview_enabled = bool(settings.get_value("development","quest_hold_preview",test_mode))
	audio = DemoSoundscape.new()
	add_child(audio)
	# Full reset starts a fresh progress namespace; legacy data stays available to the previous build.
	var save_directory:="user://tests/session" if test_mode else "user://progress-main-reset-v339"
	if preload("res://scripts/hunt_formation_policy.gd").review_enabled():
		save_directory = "user://formation-review/session"
	model = GameState.new(SaveStore.new(save_directory),true)
	if not test_mode:village_alerts=AndroidVillageNotifications.new(model)
	model.notification_requested.connect(_guide_completion)
	model.finish_loaded_jobs()
	model.changed.connect(update_hud)
	model.failed.connect(show_error)
	canvas = CanvasLayer.new()
	add_child(canvas)
	ui = Control.new()
	ui.theme = DemoArt.theme()
	canvas.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(queue_layout)
	var updates := get_node("/root/PatchBootstrap/Overlay")
	updates.defer_title_update = true
	launch_resume_finished = updates.configure_launch(self)
	launch_opening_position = updates.resume_opening_position
	if early_launch:
		launch_resume_finished = early_resume_finished
		launch_opening_position = early_resume_position
	updates.request.request_completed.connect(update_title_patch_action)
	updates.manifest_check_failed_to_start.connect(finish_title_update_check)
	show_screen("title")

func install_patch_overlay() -> void:
	preload("res://scripts/launch_patch_runtime.gd").install(get_tree())

func queue_layout() -> void:
	if rebuilding or screen in ["hunt","intro"] or intro_leaving or village_entry_active():
		return
	rebuilding = true
	call_deferred("relayout")

func relayout() -> void:
	var view:=get_viewport().get_visible_rect().size
	if view.x<96. or view.y<96.:
		rebuilding=false
		return
	if screen=="region" and is_instance_valid(region_selection):
		update_window_layout()
		refresh_viewport_metrics()
		region_selection.cancel_input()
		region_selection.refit()
		rebuilding=false
		return
	if screen in ["hunt","intro","title"]:
		if screen == "title":
			update_window_layout()
			refresh_viewport_metrics()
			fit_opening_skip()
		rebuilding = false
		return
	if screen in ["hunt_select","hero_level_up","relic_codex","forge","refine","dismantle"]:
		update_window_layout()
		refresh_viewport_metrics()
		if screen == "hero_level_up" and is_instance_valid(hero_level_up): hero_level_up.fit()
		rebuilding=false
		return
	var overview_state:Dictionary={}
	if screen=="play" and world_map_open and is_instance_valid(world_map) and world_map.country_ready():
		overview_state=world_map.overview.snapshot()
		overview_state["pin"]=world_map.overview.markers.selected
	var history_version: String = overlay.get_meta("update_history_version","") if is_instance_valid(overlay) else ""
	var history_scroll := 0
	var history_after_update := false
	if not history_version.is_empty():
		var reading := overlay.find_child("UpdateHistoryScroll",true,false) as ScrollContainer
		if reading:history_scroll = reading.scroll_vertical
		history_after_update = overlay.get_meta("update_history_after_update",false)
	var guide_pages:Array[Dictionary]=[]
	var guide_actions:Array[Callable]=[]
	if overlay is CharacterGuide:
		guide_pages=overlay.remaining_pages()
		guide_actions=overlay.completions.duplicate()
	if gestures: gestures.clear()
	rebuilding = false
	if modal:
		close_modal(guide_pages.is_empty())
	cancel_task()
	show_screen(screen)
	if not overview_state.is_empty() and screen=="play" and not world_map_open:
		switch_map_scene()
		atlas.local_visibility(true)
		world_map.zoom=world_map.FAR
		world_map.update_overview()
		var map=world_map.overview.markers
		map.start_at(overview_state.era263)
		if overview_state.pin>=0:
			var owner=world_map.overview
			owner.suppress_story=true
			map.select_site(overview_state.pin)
			owner.suppress_story=false
			map.cancel_input()
		map.set_camera(overview_state.camera263)
	if not guide_pages.is_empty():
		show_character_guide(guide_pages[0].title,guide_pages[0].body,Callable(),false,guide_pages[0].get("village_step",-2))
		overlay.pages.assign(guide_pages.slice(1))
		overlay.completions=guide_actions
	elif not history_version.is_empty():
		show_version_notes(history_version,history_after_update)
		var history := overlay.find_child("UpdateHistoryScroll",true,false) as ScrollContainer
		if history:history.set_deferred("scroll_vertical",history_scroll)

func clear_children(node: Node, keep:Node=null) -> void:
	for child in node.get_children():
		if child==keep:continue
		node.remove_child(child)
		child.queue_free()

func update_window_layout() -> void:
	var layout_size:=Vector2i(540,960) if get_window().size.x<get_window().size.y else Vector2i(960,540)
	if get_window().content_scale_size!=layout_size:get_window().content_scale_size=layout_size

func refresh_viewport_metrics() -> void:
	w = get_viewport().get_visible_rect().size.x
	h = get_viewport().get_visible_rect().size.y
	var bounds := ViewportLayout.content_rect(Vector2(w, h))
	safe = Vector2(maxf(24.0, maxf(bounds.position.x, w - bounds.end.x)),
		maxf(18.0, maxf(bounds.position.y, h - bounds.end.y)))

func show_screen(next: String,spread_hud:=false,from_chapter_record:=false,chapter_record_reward:=false, replay_view:Control=null) -> void:
	if next!=screen:ayun.clear()
	if next in ["intro","play"] and not test_mode and not packs.failed:packs.prefetch(2)
	if next != screen and not from_chapter_record and (screen == "hunt_select" or (screen == "hunt" and is_instance_valid(hunt))):
		if not remember_hunt_setup(): return
	if next=="title":hunt_background_suppressed=false;hunt_background_age=0.
	if screen=="title" and next!="title" and is_instance_valid(early_video_layer):
		early_video_layer.queue_free()
		early_video_layer=null
		opening_external=false
	if next != "hunt" and hunt_power_input_covered(): unlock_hunt_power_lock()
	# Retain only the current hunting manifest through the village, not all stages.
	if next not in ["hunt","hunt_select","play"] and not (next == "intro" and hunt_intro_pending):
		hunt_preloader.set_paths(PackedStringArray())
		hunt_background_age=0.
	if is_instance_valid(world) and is_instance_valid(world.player):
		world.player.settle_pan(false)
	if screen=="title" and next!="title":
		get_node("/root/PatchBootstrap/Overlay").leave_title()
		restore_launch_settings()
	finish_village_entry()
	if menu_tween:menu_tween.kill()
	menu_animating=false
	if map_tween:map_tween.kill()
	if map_transition_active and is_instance_valid(atlas):atlas.finish(world_map_open)
	map_transition_active=false
	world_map_open=false
	cancel_build_preview()
	# The preview lives under the persistent world, but its buttons belong to this HUD.
	if is_instance_valid(build_preview):
		build_preview.queue_free()
		build_preview = null
	update_window_layout()
	var previous := screen
	if previous=="chapter" and next=="title":title_wait_for_start=true
	if next=="play" and previous in ["hunt_select","hunt"]:
		hunt_background_age=0.
	region_snapshot=region_selection.snapshot() if next=="region" and screen=="region" and is_instance_valid(region_selection) else {}
	if is_instance_valid(joystick):
		joystick.clear()
	if is_instance_valid(intro_audio):intro_audio.stop()
	intro_audio=null
	intro_music.clear()
	# Keep the warmed stage attached: reparent would invoke _exit_tree on
	# both the live Han rig and the sound bank without a new _ready.
	var pending = prepared_record_hunt if from_chapter_record else replay_view
	var warmed: Control = pending.get_parent() if next=="hunt" and is_instance_valid(pending) else null
	if warmed == null:prepared_record_hunt=null
	clear_children(ui,warmed)
	overlay = null
	modal = false
	if next=="play":town_refresh=0.
	screen = next
	refresh_viewport_metrics()
	stage = warmed if warmed!=null else Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if warmed==null:ui.add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if is_instance_valid(world):
		if next != "play": world.feedback.clear_transients()
		world.visible = screen == "play"
		world.set_process_mode(Node.PROCESS_MODE_INHERIT if screen == "play" else Node.PROCESS_MODE_DISABLED)
	if screen not in ["play","region","title","hunt","hunt_select","intro","hero_level_up","relic_codex","forge","refine","dismantle"]:
		menu_background()
	match screen:
		"onboarding": onboarding()
		"title": title_screen()
		"intro": intro_screen()
		"region": region_screen()
		"chapter": ChapterSelection.new(self).open()
		"play": await play_hud(spread_hud)
		"refine","dismantle":
			var workbench:=preload("res://scripts/craft_screen.gd").new()
			workbench.app=self
			workbench.mode=screen
			stage.add_child(workbench)
			workbench.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		"forge":
			var forge:=preload("res://scripts/equipment_forge.gd").new()
			forge.app=self
			stage.add_child(forge)
			forge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		"hero_level_up":
			# Screen-owned art and clips must not be pinned by Main while in town.
			hero_level_up = load(HERO_LEVEL_UP_PATH).new()
			hero_level_up.app = self
			stage.add_child(hero_level_up)
			hero_level_up.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		"relic_codex":
			relic_codex = RELIC_CODEX.new()
			relic_codex.app = self
			stage.add_child(relic_codex)
			relic_codex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		"hunt_select":
			var selection: Control = load(HUNT_SELECTION_PATH).new()
			selection.name="HuntStageSelection"
			selection.app = self
			selection.skip_entrance = previous == "hunt"
			stage.add_child(selection)
			selection.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		"hunt":
			if warmed != null:
				hunt = pending
				prepared_record_hunt = null
				hunt.process_mode = Node.PROCESS_MODE_INHERIT
				hunt.show()
			else:
				hunt = load(HUNT_SCREEN_PATH).new()
				hunt.app = self
				stage.add_child(hunt)
			hunt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			if from_chapter_record: hunt.begin_chapter_record_entry(chapter_record_reward)
	toast_panel=PanelContainer.new();toast_panel.z_index=45;stage.add_child(toast_panel)
	toast_panel.position=Vector2(w*.5-120,safe.y+(190 if w<h else 118) if screen=="play" else safe.y+8);toast_panel.size=Vector2(240,38)
	var toast_style:=StyleBoxFlat.new();toast_style.bg_color=Color(.13,.10,.07,.87);toast_style.set_corner_radius_all(19);toast_style.set_content_margin_all(8)
	toast_panel.add_theme_stylebox_override("panel",toast_style)
	toast_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	toast_label=label(toast_panel,"",15,Color("fff0d0"));toast_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	toast_panel.visible=false
	if screen == "onboarding":
		var info:=label(stage,"버전 "+str(ProjectSettings.get_setting("application/config/version"))+" · 생성일자 "+str(ProjectSettings.get_setting("application/config/build_date","")),12,Color("fff0d0"))
		info.position=Vector2(safe.x,h-safe.y-15);info.add_theme_constant_override("outline_size",3);info.add_theme_color_override("font_outline_color",Color("30271b"))
	sync_audio()
	if (previous=="play" and next=="hunt_select") or (previous in ["hunt","hunt_select"] and next=="play"):
		audio.cue("journey")
	if previous=="chapter" and next=="region" and not is_instance_valid(intro_cloud):
		region_selection.first_look()
	elif next != previous and next != "title" and not from_chapter_record and not is_instance_valid(intro_cloud):
		var fade := ColorRect.new()
		fade.color = Color("302d26")
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(fade); fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fade.modulate.a = 0.45
		var transition := create_tween()
		transition.tween_property(fade,"modulate:a",0.0,0.28)
		transition.tween_callback(fade.queue_free)
	if screen == "title" and not model.store.message.is_empty():
		toast(model.store.message,8)

func box(parent: Node, rect: Rect2, dark: bool = true) -> FigmaPanelContainer:
	var p := FigmaPanelContainer.new()
	parent.add_child(p)
	p.position = rect.position
	p.size = rect.size
	return p

func column(parent: Node, spacing: int = 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",spacing)
	parent.add_child(v)
	return v

func label(parent: Node, text: String, font_size: int = 20, color: Color = Color("49321e")) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func paragraph(parent: Node, text: String, font_size: int = 19, color: Color = Color("47240e")) -> Label:
	var l := label(parent,text,font_size,color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func button(parent: Node, text: String, callback: Callable, primary: bool = false, icon_key: String = "", click_cue: String = "ui") -> DemoButton:
	var b := DemoButton.new()
	b.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.text = text
	b.custom_minimum_size = Vector2(80,68)
	b.focus_mode = Control.FOCUS_NONE
	if primary:
		b.add_theme_stylebox_override("normal",DemoArt.button_style(true))
	if not icon_key.is_empty():
		b.icon = DemoArt.icon(icon_key)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width",42)
		b.add_theme_constant_override("h_separation",8)
	b.pressed.connect(func():
		var popup_before := popup_sound_revision
		callback.call()
		if not click_cue.is_empty() and popup_before == popup_sound_revision:
			audio.cue(click_cue))
	b.unavailable.connect(func(reason: String): toast(reason,2.5))
	parent.add_child(b)
	return b

func back_button(callback: Callable) -> DemoButton:
	var b := button(stage,"",callback)
	b.position = safe
	b.custom_minimum_size = Vector2(56,56)
	b.size = Vector2(56,56)
	var style := DemoArt.panel(true)
	style.bg_color = Color(0.15,0.15,0.15,0.8)
	style.set_corner_radius_all(28)
	style.set_content_margin_all(8)
	for state in ["normal","hover","pressed","disabled","focus"]:b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	b.icon = FigmaArt.texture("back")
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width",56)
	return b

func picture(parent: Node, texture: Texture2D, rect: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	t.position = rect.position
	t.size = rect.size
	return t

func menu_background(map: bool = false) -> void:
	var b := picture(stage,preload("res://assets/figma/3eebe.png") if map else preload("res://assets/figma/98398.png"),Rect2(0,0,w,h))
	b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var shade := ColorRect.new()
	shade.color = Color(0,0,0,0.22)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(shade)
	shade.size = Vector2(w,h)

func design_rect(x: float,y: float,width: float,height: float) -> Rect2:
	var factor:=minf(w/1600.0,h/900.0)
	return Rect2((Vector2(w,h)-Vector2(1600,900)*factor)/2+Vector2(x,y)*factor,Vector2(width,height)*factor)

func design_label(parent: Node,text: String,rect: Rect2,font_size: int,color:=Color("eeeeee"),center:=false) -> Label:
	var l:=label(parent,text,font_size,color)
	l.position=rect.position;l.size=rect.size
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return l

func design_button(parent: Node,text: String,rect: Rect2,callback: Callable,primary:=false,key:="") -> DemoButton:
	var b:=button(parent,text,callback,primary,key)
	b.custom_minimum_size=Vector2.ZERO;b.position=rect.position;b.size=rect.size
	for state in ["normal","hover","pressed","disabled","focus"]:b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var skin:=FigmaSlice.new("gold",minf(w/1600,h/900)*72)
	skin.name="FigmaSkin";skin.show_behind_parent=true;b.add_child(skin);b.move_child(skin,0);skin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_theme_font_override("font",FigmaArt.BODY)
	b.add_theme_color_override("font_color",Color("49321e"))
	b.add_theme_color_override("font_hover_color",Color("49321e"))
	b.add_theme_color_override("font_pressed_color",Color("49321e"))
	b.add_theme_color_override("font_disabled_color",Color("49321e"))
	b.add_theme_font_size_override("font_size",maxi(14,int(rect.size.y*.28)))
	b.add_theme_constant_override("icon_max_width",int(rect.size.y*.58))
	b.expand_icon=false
	if not key.is_empty():
		var tex:=b.icon
		b.icon=null
		var font_color:=Color("49321e")
		var font:Font=FigmaArt.BODY
		var fs:=maxi(14,int(rect.size.y*.28))
		var iw:=rect.size.y*.54
		var tw:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
		var x: float=(rect.size.x-iw-(8+tw if text!="" else 0))/2
		picture(b,tex,Rect2(x,(rect.size.y-iw)/2,iw,iw))
		if text!="":
			b.add_theme_color_override("font_color",Color.TRANSPARENT)
			b.add_theme_color_override("font_hover_color",Color.TRANSPARENT)
			b.add_theme_color_override("font_pressed_color",Color.TRANSPARENT)
			b.add_theme_color_override("font_disabled_color",Color.TRANSPARENT)
			var caption:=design_label(b,text,Rect2(x+iw+8,0,tw,rect.size.y),fs,font_color)
			caption.add_theme_font_override("font",FigmaArt.BODY)
	return b

func design_panel(rect: Rect2,dark:=true) -> Control:
	var p:=Panel.new();stage.add_child(p);p.position=rect.position;p.size=rect.size
	p.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var skin:=FigmaSlice.new("paper",24*minf(w/1600,h/900));p.add_child(skin);skin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return p

func onboarding() -> void:
	var k:=minf(w/1600,h/900)
	design_label(stage,"RoxHistory",design_rect(54,28,400,64),int(48*k),Color("fff0d2"))
	var panel:=design_panel(design_rect(300,154,1000,626));panel.clip_contents=true
	picture(stage,DemoArt.icon("hut"),design_rect(747,196,106,97))
	design_label(stage,"나의 첫 역사",design_rect(342,309,916,32),int(21*k),Color("47240e"),true)
	var welcome_title:=design_label(stage,"당신의 여정이 시작됩니다",design_rect(342,357,916,64),int(44*k),Color("47240e"),true)
	welcome_title.add_theme_font_override("font",FigmaArt.TITLE)
	design_label(stage,"강가의 작은 터전에서\n나만의 이야기를 만들어 보세요.",design_rect(342,437,916,80),int(26*k),Color("47240e"),true)
	design_label(stage,"어떤 소리로 시작할까요?",design_rect(342,550,916,32),int(21*k),Color("47240e"),true)
	design_button(stage,"소리 없이 시작",design_rect(342,598,448,88),func():welcome(false),false,"horn")
	design_button(stage,"소리 켜고 시작",design_rect(810,598,448,88),func():welcome(true),true,"horn")
	design_label(stage,"소리 설정은 게임 안에서 언제든 바꿀 수 있습니다.",design_rect(342,702,916,32),int(21*k),Color("47240e"),true)

func welcome(sound: bool) -> void:
	settings.set_value("app","welcomed",true)
	settings.set_value("app","sound",sound)
	if settings.save(prefs_path) != OK:
		show_error("첫 실행 설정을 저장하지 못했습니다. 저장 공간을 확인해 주세요.")
		return
	show_screen("title")

func title_screen() -> void:
	opening_poster = picture(stage, preload("res://assets/ui/haedongrok-launch/opening-first.png"), Rect2())
	opening_poster.stretch_mode = TextureRect.STRETCH_SCALE
	opening_poster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	opening_finished = launch_resume_finished or opening_seen_finished
	opening_brush_seen = opening_brush_seen or opening_finished or launch_opening_position >= OPENING_UPDATE_GATE
	if opening_brush_seen: opening_poster.texture = preload("res://assets/ui/haedongrok-launch/opening-complete.png")
	launch_resume_finished = false
	opening_stall = 0.0
	opening_position = 0.0
	title_update_released = false
	get_node("/root/PatchBootstrap/Overlay").defer_title_update = true
	call_deferred("check_title_update")
	if title_wait_for_start:
		var start := button(stage,"터치하여 게임 시작",resume_from_title,true)
		style_start_prompt(start)
		return
	if opening_finished: return
	var adopting := is_instance_valid(early_opening)
	opening_external=adopting
	opening = early_opening if adopting else VideoStreamPlayer.new()
	opening.name = "HaedongrokOpening"
	opening.expand = true
	opening.bus = &"SFX"
	opening.volume_db = -2.0
	opening.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not adopting:stage.add_child(opening)
	else:opening_poster.hide()
	opening.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not adopting:opening.stream = load("res://assets/ui/haedongrok-launch/opening.ogv") as VideoStream
	opening.finished.connect(finish_opening)
	if not adopting:opening.play()
	if opening_brush_seen and not adopting:
		opening.stream_position = maxf(OPENING_UPDATE_GATE, launch_opening_position)
	early_opening=null
	launch_opening_position = 0.0
	opening_reveal = DemoButton.new()
	opening_reveal.name = "OpeningReveal"
	opening_reveal.accessibility_name = "제목 글자 모두 표시"
	opening_reveal.focus_mode = Control.FOCUS_NONE
	opening_reveal.set_process(false)
	for state in ["normal", "hover", "pressed", "focus"]:
		opening_reveal.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	stage.add_child(opening_reveal)
	opening_reveal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	opening_reveal.pressed.connect(reveal_opening_title)
	opening_reveal.hide()
	opening_skip = DemoButton.new()
	opening_skip.name = "OpeningSkip"
	opening_skip.accessibility_name = "스킵"
	opening_skip.focus_mode = Control.FOCUS_NONE
	for state in ["normal","hover","pressed","focus"]:
		opening_skip.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	opening_skip.pressed.connect(finish_opening)
	stage.add_child(opening_skip)
	var skip_center := CenterContainer.new()
	skip_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	opening_skip.add_child(skip_center)
	skip_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	opening_skip_content = HBoxContainer.new()
	opening_skip_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skip_center.add_child(opening_skip_content)
	opening_skip_label = FigmaArt.text(opening_skip_content, "스킵", Rect2(), 33, FigmaArt.BODY, Color("fff1d2"))
	opening_skip_label.add_theme_constant_override("outline_size", 3)
	opening_skip_label.add_theme_color_override("font_outline_color", Color("21170c"))
	opening_skip_arrow = picture(opening_skip_content, preload("res://assets/ui/village-guidance/guide-next.svg"), Rect2())
	opening_skip_arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fit_opening_skip()
	opening_skip.show()
	warm_first_guide()


func style_start_prompt(start: DemoButton) -> void:
	start.name="StartGame";start.custom_minimum_size=Vector2.ZERO
	start.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	start.anchor_top = 0.917
	start.anchor_bottom = 0.917
	start.offset_left=-180
	start.offset_right=180
	var center_offset := minf(0.0,h*.083-safe.y-32)
	start.offset_top=center_offset-32
	start.offset_bottom=center_offset+32
	for state in ["normal","hover","pressed","focus"]:start.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	start.add_theme_font_size_override("font_size",24)
	start.add_theme_color_override("font_color",Color("fff0d0"))
	start.add_theme_color_override("font_outline_color",Color("49321e"));start.add_theme_constant_override("outline_size",3)

func fit_opening_skip() -> void:
	if not is_instance_valid(opening_skip): return
	var bounds := ViewportLayout.startup_controls_rect(Vector2(w,h))
	var ratio := minf(bounds.size.x / 1280.0, bounds.size.y / 720.0)
	opening_skip_label.add_theme_font_size_override("font_size", maxi(21, roundi(33.0 * ratio)))
	opening_skip_content.add_theme_constant_override("separation", maxi(6, roundi(9.0 * ratio)))
	opening_skip_arrow.custom_minimum_size = Vector2.ONE * maxf(18.0, roundf(28.0 * ratio))
	opening_skip.size = Vector2(141, 93) * ratio
	opening_skip.position = bounds.end - Vector2(opening_skip.size.x + 18.*ratio, opening_skip.size.y*.5 + 48.0*ratio)


func reveal_opening_title() -> void:
	if (screen != "title" or opening_finished or modal or not application_active
			or not opening.is_playing() or opening.paused or opening.stream_position >= OPENING_TITLE_COMPLETE):
		return
	# The calligraphy is part of the video. Resume from the complete title, before the paper burns away.
	opening.stream_position = OPENING_TITLE_COMPLETE
	opening_stall = 0.0
	opening_reveal.hide()


func finish_opening() -> void:
	if opening_finished or screen != "title": return

	opening_finished = true
	opening_seen_finished = true
	opening_brush_seen = true
	if is_instance_valid(opening_poster): opening_poster.texture = preload("res://assets/ui/haedongrok-launch/opening-complete.png")
	if is_instance_valid(opening):
		opening.stop()
		opening.hide()
	if is_instance_valid(opening_reveal): opening_reveal.hide()
	if is_instance_valid(opening_skip): opening_skip.hide()


func opening_resume_position() -> float:
	if not opening_brush_seen: return 0.0
	return maxf(OPENING_UPDATE_GATE, opening.stream_position if is_instance_valid(opening) else 0.0)


func check_title_update() -> void:
	if screen != "title" or not application_active or title_update_in_flight or title_check_attempted: return
	var updates := get_node("/root/PatchBootstrap/Overlay")
	if updates.has_title_update():
		title_check_attempted = true
		title_initial_update_done = true
		return
	if updates.popup.visible or updates.restart_pending: return
	if not bool(ProjectSettings.get_setting("roxhistory/distribution/reset_patch_channel_enabled",false)) or test_mode:
		title_check_attempted = true
		title_initial_update_done = true
		return
	var now := Time.get_ticks_msec()
	if title_initial_update_done and now-title_update_at < 60000: return
	title_update_at = now
	title_check_attempted = true
	title_update_in_flight = true
	updates.title_active = true
	updates.checked_title = true
	if not updates.begin_manifest_check(updates.channel_root + "latest.json?check=" + str(Time.get_unix_time_from_system())):
		finish_title_update_check()


func update_title_patch_action(_result: int, _code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	var updates := get_node("/root/PatchBootstrap/Overlay")
	if title_update_in_flight and not updates.is_manifest_check_pending(): finish_title_update_check()


func finish_title_update_check() -> void:
	title_update_in_flight = false
	title_initial_update_done = true


func open_launch_settings() -> void:
	if screen != "title" or modal: return
	launch_settings_open = true
	canvas.layer = 110
	stage.hide()
	show_game_settings()


func restore_launch_settings() -> void:
	if not launch_settings_open: return
	launch_settings_open = false
	canvas.layer = 1
	stage.show()


func advance_opening(delta: float) -> void:
	poll_first_guide()
	var updates := get_node("/root/PatchBootstrap/Overlay")
	if launch_settings_open and not modal: restore_launch_settings()
	if application_active: check_title_update()
	if is_instance_valid(opening) and opening.stream_position >= OPENING_UPDATE_GATE:
		if opening.volume_db != 0.0:opening.volume_db = 0.0
		opening_brush_seen = true
	var pending := not title_initial_update_done or title_update_in_flight
	if opening_brush_seen and not pending and not title_update_released and application_active:
		title_update_released = true
		updates.release_title_update()
	var updating: bool = updates.popup.visible
	if not updating and is_instance_valid(updates.launch_view): updates.launch_view.hide()
	var waiting: bool = opening_brush_seen and (pending or updating)
	if not opening_finished and is_instance_valid(opening):
		opening.paused = not application_active or modal or waiting
		opening.visible = not updating and not waiting
		if opening_external:opening_poster.visible=not opening.visible
		if waiting:
			opening_poster.texture = preload("res://assets/ui/haedongrok-launch/opening-complete.png")
			if opening.stream_position > OPENING_UPDATE_GATE: opening.stream_position = OPENING_UPDATE_GATE
			opening_stall = 0.0
		opening_skip.visible = application_active and not modal and not updating
		opening_reveal.visible = not opening.paused and opening.stream_position < OPENING_TITLE_COMPLETE
		if not opening.paused:
			if not opening.is_playing():
				opening.play()
			var position := opening.stream_position
			opening_stall = opening_stall + delta if is_equal_approx(position, opening_position) else 0.0
			opening_position = position
			if opening_stall >= 3.0: finish_opening()
	if not application_active or modal or updating or pending: return
	preload_intro_assets()
	# Avoid constructing the village while the manifest response is still being processed.
	if title_initial_update_done and intro_preload_paths.is_empty(): prepare_intro_world()
	if opening_finished and title_initial_update_done and not title_update_in_flight:
		start_or_continue()


func show_version_notes(version: String, after_update := false) -> void:
	if not after_update:
		preload("res://scripts/village_details.gd").updates(self,version)
		return
	var placeholder := show_modal("","",[],false,true,false,Vector2.ZERO,false,true,"prompt_page")
	var panel := placeholder.get_parent().get_parent()
	overlay.remove_child(panel)
	panel.queue_free()
	overlay.set_meta("prompt_card",true)
	overlay.set_meta("update_history_version",version)
	overlay.set_meta("update_history_after_update",after_update)
	overlay.add_child(preload("res://patch_test/patch_history.gd").new(version,close_modal))

func show_mounted_patch_notes() -> void:
	if test_mode or mounted_notes_checked or modal or not application_active or screen != "play":
		return
	mounted_notes_checked = true
	var updates := get_node("/root/PatchBootstrap/Overlay")
	preload("res://scripts/android_patch_retention.gd").retire_554(self,updates)
	var installed: Dictionary = updates.cached
	var version := str(ProjectSettings.get_setting("application/config/version"))
	var commit := str(ProjectSettings.get_setting("roxhistory/update/source_commit",""))
	if installed.is_empty() or installed.get("version") != version or installed.get("commit") != commit:
		return
	if updates.version_number(version) <= updates.version_number(updates.embedded_version) or PATCH_NOTES.rows(version).is_empty():
		return
	preload("res://scripts/android_patch_retention.gd").after_village(self,updates)
	var receipt_path := prefs_path.get_basename()+"-patch-notes.cfg"
	var receipt := ConfigFile.new()
	receipt.load(receipt_path)
	var highest := str(receipt.get_value("displayed","highest","0.0.0"))
	if receipt.has_section_key("versions",version) or updates.version_number(version)<=updates.version_number(highest):
		return
	show_version_notes(version,true)
	show_modal_immediately()
	RenderingServer.frame_post_draw.connect(func():
		if not is_instance_valid(overlay) or not overlay.is_visible_in_tree() or (
			not overlay.get_meta("update_history_after_update",false)
			or overlay.get_meta("update_history_version","") != version):
			mounted_notes_checked = false
			return
		receipt.set_value("versions",version,true)
		receipt.set_value("displayed","highest",version)
		if receipt.save(receipt_path) != OK: push_warning("Unable to save patch note receipt.")
	,CONNECT_ONE_SHOT)

const FIRST_GUIDE_ART := "res://tutorial_art/first-light.png"
var first_guide_art: Texture2D
var guide_art_pending := false

func warm_first_guide() -> void:
	if model.state.is_empty() and not test_mode and not tutorial_choice_made and not guide_art_pending and not first_guide_art:
		if ResourceLoader.exists(FIRST_GUIDE_ART) and FileAccess.file_exists(FIRST_GUIDE_ART+".import"):
			guide_art_pending = ResourceLoader.load_threaded_request(FIRST_GUIDE_ART,"Texture2D")==OK

func poll_first_guide() -> void:
	if not guide_art_pending:return
	var status := ResourceLoader.load_threaded_get_status(FIRST_GUIDE_ART)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	guide_art_pending=false
	if status!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		first_guide_art=ResourceLoader.load_threaded_get(FIRST_GUIDE_ART) as Texture2D

func show_tutorial_choice() -> void:
	if not model.state.get("tutorial_choice_pending",false) or modal or screen!="play" or not application_active:return
	preload("res://scripts/first_guide.gd").prepare_audio(audio)
	_open_modal_layer(close_modal,false,true,"","")
	overlay.get_node("ModalBackdrop").dismiss = Callable()
	var guide:=preload("res://scripts/first_guide.gd").new()
	overlay.add_child(guide)
	guide.setup(self)

	first_guide_art=null
	# Do not start the welcome sound during the initial texture upload.
	var revision := popup_sound_revision
	await RenderingServer.frame_post_draw
	if is_instance_valid(guide) and guide.is_visible_in_tree() and modal and application_active and revision==popup_sound_revision and not tutorial_choice_made:

		audio.cue("first_light")


func choose_tutorial(skip: bool) -> void:
	if tutorial_choice_made or not modal or screen!="play":return
	if not model.resolve_tutorial_choice(skip):
		toast("선택을 저장하지 못했어요. 다시 눌러 주세요.")
		return
	tutorial_choice_made=true
	audio.cue("skip_step" if skip else "first_step")
	close_modal()
	update_hud()

func start_or_continue() -> void:
	if title_wait_for_start: return
	if screen != "title" or not application_active or not opening_finished or modal or is_instance_valid(intro_cloud): return
	var updates := get_node("/root/PatchBootstrap/Overlay")
	if updates.popup.visible or not title_initial_update_done or title_update_in_flight: return
	if not model.state.is_empty() and not is_instance_valid(world):
		if not is_instance_valid(prepared_intro_world): return
		adopt_prepared_world()
	cover_intro(enter_opening_destination, true)


func enter_opening_destination() -> void:
	await continue_to_village()
	reveal_intro_destination()


# Android's compressed APK entry is expensive to seek when Theora opens it.
# Stream into one disposable file off the render thread during the mist.
var story_copy: Thread
var story_audio_pending := false
var story_mix: Resource
const STORY_TEMP := "user://first-story-preview.ogv"

static func stage_first_story() -> bool:
	var dir := DirAccess.open("user://")
	if not dir or dir.get_space_left() < 256 * 1024 * 1024:return false
	var src := FileAccess.open(HUNT_CHAPTER_ONE.INTRO_VIDEO_PATH, FileAccess.READ)
	if not src:return false
	var dest := FileAccess.open(STORY_TEMP, FileAccess.WRITE)
	if not dest:return false
	var left := src.get_length()
	if left <= 0:return false
	while left > 0:
		var count := mini(left, 1024 * 1024)
		var block := src.get_buffer(count)
		if block.size() != count or not dest.store_buffer(block):return false
		left -= count
	dest.flush()
	return dest.get_error() == OK and dest.get_length() == src.get_length()

func clear_first_story() -> void:
	story_mix = null
	if story_copy != null or not OS.has_feature("android"):return
	if FileAccess.file_exists(STORY_TEMP):DirAccess.remove_absolute(ProjectSettings.globalize_path(STORY_TEMP))

func prepare_intro() -> void:
	if not hunt_intro_pending and not ResourceLoader.exists(INTRO_VIDEO_PATH):return
	var path := HUNT_CHAPTER_ONE.INTRO_VIDEO_PATH if hunt_intro_pending else INTRO_VIDEO_PATH
	if story_copy != null:
		while story_copy != null and story_copy.is_alive():
			await get_tree().process_frame
		if story_copy == null:return
		var staged := bool(story_copy.wait_to_finish())
		story_copy = null
		var mix_path := CHAPTER_RECORD_PLAYBACK.chapter_mix_path(1)
		if story_audio_pending:
			while ResourceLoader.load_threaded_get_status(mix_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await get_tree().process_frame
			story_mix = ResourceLoader.load_threaded_get(mix_path)
			story_audio_pending = false
		if not hunt_intro_pending or not is_instance_valid(intro_cloud):
			clear_first_story()
			return
		if staged and FileAccess.file_exists(STORY_TEMP):
			var film := VideoStreamTheora.new()
			film.file = STORY_TEMP
			intro_stream = film
		else:
			intro_stream = load(path) as VideoStream
	else:
		intro_stream = load(path) as VideoStream if ResourceLoader.exists(path, "VideoStream") else null
	intro_preparing = true
	show_screen("intro")
	story_mix = null

func cover_intro(covered: Callable, thin_mist := false) -> void:
	if OS.has_feature("android") and hunt_intro_pending and covered == prepare_intro and story_copy == null:
		story_copy = Thread.new()
		if story_copy.start(stage_first_story) != OK:
			story_copy = null
		else:
			story_audio_pending = ResourceLoader.load_threaded_request(CHAPTER_RECORD_PLAYBACK.chapter_mix_path(1)) == OK
	if not is_instance_valid(intro_cloud):
		intro_cloud_layer = CanvasLayer.new()
		intro_cloud_layer.layer = 90
		add_child(intro_cloud_layer)
		intro_cloud = ColorRect.new()
		intro_cloud.name = "IntroCloudTransition"
		var clouds := ShaderMaterial.new()
		clouds.shader = preload("res://shaders/intro_transition_mist.gdshader") if thin_mist else preload("res://shaders/cloud_transition.gdshader")
		clouds.set_shader_parameter("coverage",0.0)
		if not thin_mist:
			clouds.set_shader_parameter("textured",true)
			clouds.set_shader_parameter("cloud_bank",VillageEntry.BANK_A)
		intro_cloud.material = clouds
		intro_cloud_layer.add_child(intro_cloud)
		intro_cloud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		intro_cloud.resized.connect(fit_intro_cloud)
		fit_intro_cloud()
		intro_loading = label(intro_cloud,"인트로 준비 중…",24,Color("49321e"))
		intro_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		intro_loading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		intro_loading.mouse_filter = Control.MOUSE_FILTER_IGNORE
		intro_loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		intro_loading.hide()
	intro_cloud.mouse_filter = Control.MOUSE_FILTER_STOP
	transition_prepare_ms = 0.0
	animate_intro_cloud(1.0,.36,func():
		transition_started_at = Time.get_ticks_usec()
		covered.call())

func show_delayed_village_spinner() -> void:
	var cloud := intro_cloud
	if not is_instance_valid(cloud):return
	var spinner := label(cloud,"◌",23,Color("665846"))
	spinner.hide()
	spinner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spinner.size = Vector2(28,28)
	spinner.position = (cloud.size-spinner.size)*.5
	spinner.pivot_offset = spinner.size*.5
	spinner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spinner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var remove_spinner := func(): spinner.queue_free()
	intro_world_prepared.connect(remove_spinner,CONNECT_ONE_SHOT)
	await get_tree().create_timer(.45).timeout
	if not is_instance_valid(spinner) or spinner.is_queued_for_deletion(): return
	spinner.show()
	spinner.create_tween().set_loops().tween_property(spinner,"rotation",TAU,1.3).from(0.0)

func fit_intro_cloud() -> void:
	(intro_cloud.material as ShaderMaterial).set_shader_parameter(
		"aspect", intro_cloud.size.x / maxf(1.0,intro_cloud.size.y))

func animate_intro_cloud(target: float, duration: float, completed: Callable) -> void:
	if intro_cloud_tween:intro_cloud_tween.kill()
	var clouds := intro_cloud.material as ShaderMaterial
	var coverage := float(clouds.get_shader_parameter("coverage"))
	intro_cloud_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if screen=="region" and target==1.0 and first_village_loading:intro_cloud_tween.tween_interval(.24)
	intro_cloud_tween.tween_method(func(value: float):clouds.set_shader_parameter("coverage",value),
		coverage,target,duration*absf(target-coverage))
	intro_cloud_tween.tween_callback(completed)
	if not application_active:intro_cloud_tween.pause()

func reveal_intro_destination(on_revealed: Callable = Callable()) -> void:
	transition_prepare_ms = (Time.get_ticks_usec()-transition_started_at)/1000.0
	intro_loading.hide()
	if screen=="intro":
		intro_cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	animate_intro_cloud(0.0,.44,func():
		intro_cloud_layer.queue_free()
		intro_cloud = null
		intro_leaving = false
		first_village_loading = false
		if screen=="play" and get_viewport().get_visible_rect().size!=Vector2(w,h):queue_layout()
		if on_revealed.is_valid(): on_revealed.call())

func intro_screen() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color.BLACK if hunt_intro_pending else Color("141710")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not hunt_intro_pending:
		# A real GUI hit target behind the existing controls handles touch/mouse
		# once on release. The transition cover then captures subsequent input.
		var background_skip:=DemoButton.new()
		background_skip.name="IntroBackgroundSkip"
		background_skip.focus_mode=Control.FOCUS_NONE
		background_skip.set_process(false)
		for state in ["normal","hover","pressed","focus"]:
			background_skip.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		stage.add_child(background_skip)
		background_skip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		background_skip.pressed.connect(func():
			if not application_active or screen!="intro" or intro_leaving:return
			background_skip.disabled=true
			finish_intro())
	intro_player = VideoStreamPlayer.new()
	intro_player.stream = intro_stream
	intro_player.expand = true
	intro_player.loop = not hunt_intro_pending
	intro_playback_failed = false
	intro_player.bus = &"SFX"
	intro_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(intro_player)
	stage.resized.connect(fit_intro_video)
	intro_sound = button(stage,"",toggle_sound)
	intro_sound.name = "IntroSound"
	intro_sound.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	intro_sound.offset_left = -74
	intro_sound.offset_right = -18
	intro_sound.offset_top = 10
	intro_sound.offset_bottom = 66
	intro_sound.custom_minimum_size = Vector2.ZERO
	install_speaker_icon(intro_sound, hunt_intro_pending)
	for state in ["normal","hover","pressed","focus"]:
		intro_sound.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	update_title_sound()
	if not hunt_intro_pending:
		intro_audio=IntroStems.new();intro_audio.name="IntroStemTimeline";stage.add_child(intro_audio)
		intro_audio.configure(load(INTRO_BGM_PATHS[intro_track_index()]),load(INTRO_SFX_PATH))
		# The approved intro already includes its mix envelope. Cancel only the
		# global scene-music reduction; user BGM level/mute still applies on its bus.
		intro_audio.players[0].volume_db=linear_to_db(1.0/(SoundSettings.BGM_REFERENCE_GAIN*SoundSettings.BGM_MIX))
		intro_music.assign(intro_audio.players)
		intro_music_choice=button(stage,"음원 %d"%(intro_track_index()+1),cycle_intro_music)
		style_start_prompt(intro_music_choice)
		intro_music_choice.name="IntroMusicChoice"
		intro_music_choice.anchor_left=1.0;intro_music_choice.anchor_right=1.0
		intro_music_choice.offset_left=-130;intro_music_choice.offset_right=-22
		intro_music_choice.alignment=HORIZONTAL_ALIGNMENT_RIGHT
	if hunt_intro_pending:
		intro_sound.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		intro_sound.size = Vector2(56, 56)
		hunt_record = CHAPTER_RECORD_PLAYBACK.new(intro_player, self)
		var footer := CHAPTER_RECORD_PLAYBACK.FIRST_FOOTER_HEIGHT
		hunt_record.add_skip_control(stage, self, request_hunt_intro_skip, Vector2(CHAPTER_RECORD_PLAYBACK.FIRST_SKIP_WIDTH, footer))
		hunt_record.add_fast_forward(stage, self, Rect2(0, 0, CHAPTER_RECORD_PLAYBACK.FIRST_FAST_WIDTH, footer),
			0.0, true)
		hunt_record.add_first_view_overlay(stage)
		hunt_record.completed.connect(_finish_chapter_record_hunt)
	else:
		var skip := button(stage, "화면을 터치하여 시작", finish_intro)
		style_start_prompt(skip)
		skip.offset_left = -116
		skip.offset_right = 116
		skip.name = "SkipIntro"
	intro_position = -1.0
	intro_stall = 0.0
	var texture := intro_player.get_video_texture()
	if texture:texture.changed.connect(intro_first_frame_ready,CONNECT_ONE_SHOT)
	if intro_stream:
		intro_player.play()
		sync_intro_player_pause()
		fit_intro_video()
	else:
		fail_intro_playback()


func sync_intro_player_pause() -> void:
	if not is_instance_valid(intro_player):
		return
	var blocked := not application_active or modal or intro_leaving or intro_playback_failed
	if hunt_intro_pending and hunt_record != null:
		hunt_record.set_suspended(blocked)
	else:
		intro_player.paused = blocked


func fail_intro_playback() -> void:
	intro_playback_failed = true
	intro_preparing = false
	sync_intro_player_pause()
	sync_intro_music()
	if hunt_intro_pending: finish_intro()
	else: reveal_intro_destination()

func intro_first_frame_ready() -> void:
	if screen!="intro" or not intro_preparing:return
	intro_preparing = false
	intro_stall = 0.0
	sync_intro_music()
	fit_intro_video()
	reveal_intro_destination()

func fit_intro_video() -> void:
	if not is_instance_valid(intro_player):return
	var texture := intro_player.get_video_texture()
	var source_size := texture.get_size() if texture else Vector2.ZERO
	if source_size.x <= 0 or source_size.y <= 0:source_size = Vector2(16,9)
	var available := stage.size
	if hunt_intro_pending and hunt_record != null:
		hunt_record.layout_first(available, source_size, intro_sound)
		return
	var frame:=preload("res://scripts/story_bar303.gd").picture_rect(available,source_size)
	intro_player.size=frame.size
	intro_player.position=frame.position

func claim_chapter_record_hold_hint() -> bool:
	if bool(settings.get_value("chapter_record", "hold_hint_seen", false)):
		return false
	settings.set_value("chapter_record", "hold_hint_seen", true)
	settings.save(prefs_path)
	return true

func request_hunt_intro_skip() -> void:
	if screen != "intro" or not hunt_intro_pending or intro_leaving or modal or not application_active:
		return
	story_prompt("intro",Dawn158.TITLES[0]+" 이야기를 건너뛸까요?", "첫 완주 보상은 만능 광석 20개예요.\n지금 건너뛰면 이번에는 받지 못해요.", [
		{"text":"건너뛰기", "action":confirm_hunt_intro_skip},
		{"text":"계속 보기", "action":close_modal, "primary":true},
	], false, true, false, Vector2(510,270))
	overlay.name = "HuntIntroSkipConfirmation"
	sync_intro_player_pause()

func confirm_hunt_intro_skip() -> void:
	finish_intro()
	close_modal()

func _warm_chapter_record_hunt() -> void:
	if intro_to_selection or screen != "intro" or not hunt_intro_pending or intro_leaving or is_instance_valid(prepared_record_hunt):
		return
	prepared_record_hunt = _stage_hidden_hunt()

func _stage_hidden_hunt() -> Control:
	var pending = load(HUNT_SCREEN_PATH).new()
	pending.prepare_during_record = true
	pending.app = self
	pending.theme = ui.theme
	pending.hide()
	pending.process_mode = Node.PROCESS_MODE_DISABLED
	var future_stage := Control.new()
	future_stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(future_stage)
	future_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	future_stage.add_child(pending)
	pending.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return pending


func _save_hunt_intro(completed: bool) -> bool:
	if intro_playback_failed:
		return false
	var next := model.state.duplicate(true)
	next[HUNT_CHAPTER_ONE.INTRO_SEEN_KEY] = true
	var award:=completed and CraftRules.grant(next,"video")
	if not model.commit(next):return false
	return award

func replay_reward()->void:
	var next:=model.state.duplicate(true)
	if CraftRules.grant(next,"video") and model.commit(next):show_craft_reward("video")

func show_craft_reward(id:String)->void:
	# The discovery card has its own panel. Skip loading the generic paper and throwing it away.
	_open_modal_layer(close_modal, false, true, "popup_open", "")
	show_modal_immediately()
	var popup:=preload("res://scripts/craft_screen.gd").new()
	popup.app=self
	popup.mode="reward"
	popup.reward=id
	overlay.add_child(popup)
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index=4020
	overlay.set_meta("craft_reward",popup)

func _finish_chapter_record_hunt() -> void:
	if screen != "intro" or intro_leaving or not hunt_intro_pending:
		return
	_warm_chapter_record_hunt()
	if not intro_to_selection:prepared_record_hunt.finish_record_entry()
	intro_leaving = true
	intro_preparing = false
	var awarded := _save_hunt_intro(true)
	hunt_intro_pending = false
	hunt_record = null
	intro_player = null
	intro_stream = null
	clear_first_story()
	if intro_to_selection:
		intro_to_selection=false
		show_screen("hunt_select")
	else:show_screen("hunt", false, true, false)
	if awarded: show_craft_reward("video")
	intro_leaving = false


func finish_intro(return_to_title := false) -> void:
	if screen!="intro" or intro_leaving:return
	intro_leaving = true
	sync_intro_music()
	intro_preparing = false
	sync_intro_player_pause()
	cover_intro(leave_intro_under_cover.bind(return_to_title),not return_to_title)

func leave_intro_under_cover(return_to_title := false) -> void:
	var covered_at := Time.get_ticks_usec()
	if is_instance_valid(intro_player):intro_player.stop()
	hunt_record = null
	intro_player = null
	intro_music.clear()
	intro_stream = null
	clear_first_story()
	if hunt_intro_pending:
		hunt_intro_pending = false
		if is_instance_valid(prepared_record_hunt):
			prepared_record_hunt.get_parent().free()
			prepared_record_hunt = null
		_save_hunt_intro(false)
		show_screen("hunt_select" if intro_to_selection else "hunt")
		intro_to_selection=false
		reveal_intro_destination()
		return
	if return_to_title:
		show_screen("title")
		reveal_intro_destination()
		return
	if not model.state.is_empty() and not is_instance_valid(world):
		if not is_instance_valid(prepared_intro_world):
			show_delayed_village_spinner()
			prepare_intro_world()
			await intro_world_prepared
		adopt_prepared_world()
		await get_tree().physics_frame
		world.refresh_residents()
		await get_tree().process_frame
	while not application_active:
		await get_tree().process_frame
	await continue_to_village()
	await get_tree().process_frame
	intro_probe_step("covered_to_first_frame",covered_at)
	reveal_intro_destination()

func preload_intro_assets() -> void:
	if is_instance_valid(world):return
	if not intro_preload_started:
		intro_preload_started = true
		var paths: Array[String] = []
		for path in WorldAnimal.MODELS.values():paths.append(path)
		for path in paths:
			if ResourceLoader.load_threaded_request(path)==OK:
				intro_preload_paths.append(path)
	for index in range(intro_preload_paths.size()-1,-1,-1):
		var path := intro_preload_paths[index]
		match ResourceLoader.load_threaded_get_status(path):
			ResourceLoader.THREAD_LOAD_LOADED:
				intro_preloaded.append(ResourceLoader.load_threaded_get(path))
				intro_preload_paths.remove_at(index)
			ResourceLoader.THREAD_LOAD_FAILED:
				ResourceLoader.load_threaded_get(path)
				intro_preload_paths.remove_at(index)
			ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				intro_preload_paths.remove_at(index)

func prepare_intro_world() -> void:
	if preparing_intro_world or is_instance_valid(prepared_intro_world) or is_instance_valid(world) or model.state.is_empty():
		return
	preparing_intro_world = true
	var generation := title_load_generation
	var world_started := Time.get_ticks_usec()
	var assembling_world := DemoWorld.new(model)
	assembling_world.spread_startup = true
	assembling_world.hide()
	assembling_world.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(assembling_world)
	await assembling_world.startup_completed
	if generation!=title_load_generation:
		assembling_world.queue_free()
		preparing_intro_world = false
		return
	prepared_intro_world = assembling_world
	intro_preloaded.clear()
	preparing_intro_world = false
	intro_probe_step("world",world_started)
	intro_world_prepared.emit()

func adopt_prepared_world() -> void:
	world = prepared_intro_world
	prepared_intro_world = null
	world.resume_staged_startup()
	world.feedback.sound_cue.connect(audio.cue)

func intro_probe_step(phase: String, started: int) -> void:
	if intro_probe and (intro_leaving or screen in ["intro","title"]):
		print("ROX_INTRO_TIMING ",phase," ms=",(Time.get_ticks_usec()-started)/1000.0)

func continue_to_village() -> void:
	if model.state.is_empty():chapter_menu()
	else:await enter_game(false,true)

func toggle_sound() -> void:
	if set_audio_preference("sound", not settings.get_value("app", "sound", true)):
		toast("소리 켜짐" if settings.get_value("app", "sound", true) else "소리 꺼짐")

func install_speaker_icon(control: DemoButton, chapter_intro := false) -> void:
	if chapter_intro:
		control.set_meta("chapter_speaker", true)
		control.set_meta("speaker_icon", picture(control, null, Rect2(4,4,48,48)))
		return
	var icon := AtlasTexture.new()
	icon.region = Rect2(170,153,905,929)
	icon.filter_clip = true
	control.set_meta("speaker_icon",picture(control,icon,Rect2(4,4,48,48)))


func update_title_sound() -> void:
	var enabled: bool = settings.get_value("app","sound",true)
	if is_instance_valid(intro_sound): update_speaker_icon(intro_sound, enabled)
	get_node("/root/PatchBootstrap/Overlay").sync_launch_sound()


func update_speaker_icon(control: DemoButton, enabled: bool) -> void:
	var source := preload("res://assets/ui/title-hanbando/speaker-on-v2.png") if enabled else preload("res://assets/ui/title-hanbando/speaker-off-v2.png")
	var icon: TextureRect = control.get_meta("speaker_icon")
	if control.has_meta("chapter_speaker"):
		icon.texture = preload("res://assets/ui/combat-stone-00119/speaker-on.svg") if enabled else preload("res://assets/ui/combat-stone-00119/speaker-off.svg")
	else:
		icon.texture.atlas = source
	icon.modulate.a = .45 if control.disabled else 1.0
	control.set_meta("semantic_text","소리 끄기" if enabled else "소리 켜기")


func intro_track_index()->int:
	var saved=settings.get_value("app","intro_bgm",0)
	return int(saved) if (typeof(saved)==TYPE_INT and int(saved) in [0,1]) else 0

func cycle_intro_music()->void:
	if screen!="intro" or intro_leaving:return
	settings.set_value("app","intro_bgm",1-intro_track_index())
	if settings.save(prefs_path)!=OK:show_error("인트로 음악 설정을 저장하지 못했습니다.")
	intro_music_choice.text="음원 %d"%(intro_track_index()+1)
	var running:=application_active and not intro_preparing and not intro_playback_failed and intro_player.is_playing() and not intro_player.paused
	intro_audio.select_music(load(INTRO_BGM_PATHS[intro_track_index()]),intro_player.stream_position,running)

func sync_intro_music(force := false) -> void:
	if not is_instance_valid(intro_audio):return
	var running:bool=screen=="intro" and application_active and not intro_leaving and not intro_preparing and not intro_playback_failed and is_instance_valid(intro_player) and intro_player.is_playing() and not intro_player.paused
	# Muting belongs to the existing BGM/SFX buses; keep the silent decoder
	# clocks moving so changing a volume never restarts either stem.
	intro_audio.sync(intro_player.stream_position if is_instance_valid(intro_player) else 0.0,running,force)


func chapter_menu() -> void:
	if preparing_intro_world:await intro_world_prepared
	discard_prepared_intro_world()
	close_modal()
	show_screen("chapter")

func new_game_prompt() -> void:
	story_prompt("new","새 여정 시작","새 여정을 시작하면 기존 진행이 교체됩니다. 소리 설정은 유지합니다.",[
		{"text":"돌아가기","action":close_modal},
		{"text":"새로 시작","action":chapter_menu,"primary":true}],false,false,false,Vector2.ZERO,true)

func discard_prepared_intro_world() -> void:
	title_load_generation += 1
	if is_instance_valid(prepared_intro_world):prepared_intro_world.queue_free()
	prepared_intro_world = null

func full_reset() -> void:
	await reset_journey(true)

func region_screen() -> void:
	region_selection=RegionSelection.new(self,region_snapshot)
	stage.add_child(region_selection)

func request_first_village() -> void:
	if is_instance_valid(region_selection) and region_selection.arm_delay>0:return
	if screen!="region" or first_village_loading or is_instance_valid(intro_cloud) or not application_active:return
	if not is_instance_valid(region_selection) or not model.state.is_empty():return
	if not RegionCatalog.REGIONS.get(region_selection.selected,{}).get("playable",false):return
	first_village_loading = true
	region_selection.depart()
	cover_intro(start_region_under_cover,true)

func start_region_under_cover() -> void:
	while not application_active:
		await get_tree().process_frame
	await start_region()
	await get_tree().process_frame
	reveal_intro_destination()

func start_region() -> void:
	if not is_instance_valid(region_selection) or not model.state.is_empty():return
	if not RegionCatalog.REGIONS.get(region_selection.selected,{}).get("playable",false):return
	var watched={}
	for id in ["opening","jeongok","amsa","dongsam"]:
		if settings.get_value("era253",id,false):watched[id]=true
	if model.start_new(settings.get_value("development","reset_debug_settings",{}),skip_tutorial,watched,not test_mode,region_selection.selected):
		ayun.reset()
		if settings.has_section("era253"):
			settings.erase_section("era253")
			settings.save(prefs_path)
		hunt_retry_route=-1
		if is_instance_valid(world):
			remove_child(world)
			world.queue_free()
			world = null
		show_delayed_village_spinner()
		prepare_intro_world()
		await intro_world_prepared
		adopt_prepared_world()
		await enter_game(true)

func enter_game(first_entry:=false,spread_hud:=false) -> void:
	if model.state.is_empty():
		return
	restore_last_hunt_stage()
	if village_alerts and VillageNotifications.EVENTS.any(func(event):return VillageNotifications.setting(model.state,event)):
		village_alerts.request_permission()
	if not is_instance_valid(world):
		var world_started := Time.get_ticks_usec()
		world = DemoWorld.new(model)
		add_child(world)
		intro_probe_step("world",world_started)
		world.feedback.sound_cue.connect(audio.cue)
	if not is_instance_valid(building_workflow):
		building_workflow=BuildingWorkflow.new(self);add_child(building_workflow)
	else:building_workflow.refresh_visual()
	if not is_instance_valid(building_work_audio):
		building_work_audio=BuildingWorkAudio.new(self);add_child(building_work_audio)
	if not is_instance_valid(navigation):
		navigation=AutoTravel.new(self);add_child(navigation)
	var hero_started := Time.get_ticks_usec()
	world.player.set_character_3d(true)
	world.player.return_to_village(false)
	intro_probe_step("hero_3d",hero_started)
	await show_screen("play",spread_hud)
	if first_entry:
		gestures.clear()
		village_entry=VillageEntry.new(world.player,world.boundary_root.get_node_or_null("UnlockedPerimeter"),not first_village_loading)
		stage.modulate.a = 0.0
		village_entry.completed.connect(reveal_first_village_hud.bind(stage))
		ui.add_child(village_entry)

func reveal_first_village_hud(hud: Control) -> void:
	if is_instance_valid(hud):
		var reveal := hud.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		reveal.tween_property(hud,"modulate:a",1.0,.22)
		for group: Array in [[chrome,Vector2(0,-10)],[action_row,Vector2(0,10)],[menu_backdrop,Vector2(0,10)],[resident_panel,Vector2(0,-10)],[debug_shortcut,Vector2(10,0)]]:
			var control: Control=group[0]
			var resting := control.position
			control.position+=Vector2(group[1])
			reveal.tween_property(control,"position",resting,.20)
	if get_viewport().get_visible_rect().size != Vector2(w,h):
		call_deferred("queue_layout")

func village_entry_active()->bool:
	return is_instance_valid(village_entry) and not village_entry.is_queued_for_deletion()

func finish_village_entry()->void:
	if village_entry_active():village_entry.finish()

func update_return_village_button() -> void:
	if not is_instance_valid(return_village_button):return
	var player := world.player
	var distance := player.village_camera_distance()
	var at_center := distance <= VILLAGE_CENTER_TOLERANCE
	var threshold := RETURN_VILLAGE_HIDE if return_village_button.visible and return_village_icon.visible else RETURN_VILLAGE_SHOW
	var guided := is_instance_valid(tutorial) and tutorial.active()
	return_village_button.visible = (at_center or distance > threshold) and not modal and not guided
	focus_han_icon.visible = at_center
	return_village_icon.visible = not at_center
	return_village_button.set_meta("semantic_text", "한결에게" if at_center else "마을로")


func return_to_village() -> void:
	if screen!="play" or modal or not application_active or not is_instance_valid(world):return
	gestures.clear()
	if world.player.village_camera_distance() <= VILLAGE_CENTER_TOLERANCE:
		world.player.hold_tutorial_camera(world.player.global_position)
		world.player.tutorial_camera_tween.finished.connect(world.player.resume_camera, CONNECT_ONE_SHOT)
	else:
		world.player.return_to_village()


func play_hud(spread:=false) -> void:
	var hud_started := Time.get_ticks_usec()
	performance_hud=PERFORMANCE_HUD.new()
	stage.add_child(performance_hud)
	performance_hud.position=Vector2(w-safe.x-193,safe.y+156)
	performance_hud.visible=PerformanceDiagnostics.hud_enabled(settings)
	performance_hud.update_sample(performance_diagnostics.latest)
	quest_hud=QuestHud.new(self)
	stage.add_child(quest_hud)
	objective=quest_hud.title
	joystick=DemoJoystick.new();stage.add_child(joystick);joystick.position=Vector2(safe.x,h-safe.y-140);joystick.hide();joystick.set_process_input(false)
	var action_width:=82.0*VillageHudArt.factor(self)
	var menu_width: float = (action_width + 8) * VILLAGE_ACTIONS.size() + 56.0
	menu_backdrop=Panel.new();menu_backdrop.name="MenuBackdrop";menu_backdrop.z_index=30;menu_backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE;stage.add_child(menu_backdrop)
	var capsule:=StyleBoxFlat.new();capsule.bg_color=Color(.33,.25,.12,.83);capsule.border_color=Color(.83,.68,.38,.9);capsule.set_border_width_all(2);capsule.set_corner_radius_all(30);capsule.shadow_color=Color(0,0,0,.2);capsule.shadow_size=3;menu_backdrop.add_theme_stylebox_override("panel",capsule)
	action_row=Control.new();action_row.name="Actions";action_row.z_index=31;action_row.mouse_filter=Control.MOUSE_FILTER_IGNORE;stage.add_child(action_row)
	action_row.position=Vector2(w-safe.x-menu_width,VillageHudArt.footer(self));action_row.size=Vector2(menu_width,103*VillageHudArt.factor(self))

	return_village_button=button(stage,"",return_to_village)
	return_village_button.name="ReturnToVillage"
	return_village_button.custom_minimum_size=Vector2.ZERO
	return_village_button.position=Vector2(w-safe.x-48,(h-48)*.5)
	return_village_button.size=Vector2(48,48)
	return_village_button.set_meta("semantic_text","마을로")
	for state in ["normal","hover","pressed","focus"]:
		return_village_button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var return_icon := AtlasTexture.new()
	return_icon.atlas = preload("res://assets/ui/title-hanbando/return-village-v1.png")
	return_icon.region = Rect2(149,164,930,950)
	return_icon.filter_clip = true
	return_village_icon = picture(return_village_button,return_icon,Rect2(0,0,48,48))
	focus_han_icon = picture(return_village_button,preload("res://scripts/hero_portrait_art.gd").normal_for(0),Rect2(0,0,48,48))
	var portrait_shader := Shader.new()
	portrait_shader.code = """
shader_type canvas_item;
void fragment() {
	vec4 portrait = texture(TEXTURE, UV);
	float radius = distance(UV, vec2(.5));
	vec3 face = mix(vec3(.24,.16,.085), portrait.rgb, portrait.a);
	vec3 ink = mix(face, vec3(.86,.65,.36), smoothstep(.441,.466,radius));
	COLOR = vec4(ink,1.0-smoothstep(.479,.5,radius));
}
"""
	var portrait_material := ShaderMaterial.new()
	portrait_material.shader = portrait_shader
	focus_han_icon.material = portrait_material
	focus_han_icon.hide()
	return_village_button.z_index=36
	return_village_button.hide()
	debug_shortcut=button(stage,"",toggle_performance_debug,false,"","debug_click")
	debug_shortcut.name="PerformanceDebugShortcut"
	debug_shortcut.custom_minimum_size=Vector2.ZERO
	debug_shortcut.size=Vector2(48,48)
	# Reserve the return button's slot even while the camera hides it.
	var lab_y:=maxf(action_row.position.y-181.,return_village_button.position.y+57.)
	debug_shortcut.position=Vector2(w-safe.x-48,lab_y+57.)
	debug_shortcut.z_index=36
	add_lab_entry(debug_shortcut.position-Vector2(0,57))
	debug_shortcut_icon=picture(debug_shortcut,preload("res://assets/ui/v0158/debug-bug.svg"),Rect2(9,9,30,30))
	update_debug_shortcut()
	for data in VILLAGE_ACTIONS:
		var caption:String=data[0]
		var callback:Callable=toggle_craft_menu if caption=="제작" else open_relic_codex if caption=="도감" else open_hunt if caption=="사냥" else construction_menu if caption=="건설" else inventory_summary if caption=="가방" else open_hero_level_up
		var b:=button(action_row,caption,callback,false,data[1],"");b.custom_minimum_size=Vector2(action_width,72)
		b.set_meta("permanent_action",true)
		b.set_meta("chapter_menu",caption)
		b.set_meta("auxiliary_action",caption!="건설")
		if caption=="사냥":b.name="HuntButton"
		if caption=="영웅":b.name="HeroLevelUpButton"
		b.icon=preload("res://assets/ui/s40000/hunt-bow-stone-v001.png") if caption=="사냥" else DemoArt.play_icon(data[1])
		if caption=="제작":
			b.name="CraftButton"
			craft_button=b
			b.icon=preload("res://assets/ui/forge526/main-craft-icon.png")
		if caption=="가방":b.name="InventoryButton"
		if caption=="건설":b.name="BuildingTrayButton"
		var action_style:=StyleBoxFlat.new();action_style.bg_color=Color.TRANSPARENT;action_style.set_content_margin_all(2)
		for state in ["normal","hover","pressed","disabled"]:b.add_theme_stylebox_override(state,action_style)
		if caption == "도감":
			b.name = "RelicCodexEntry"
			b.icon = preload(RELIC_CODEX.ART+"book.png")
		var visual:=ActionVisual.new(b,b.icon);visual.name="ActionVisual";b.icon=null;b.add_child(visual)
		if caption == "도감":
			visual.pedestal.texture = VillageHudArt.PLINTH
			var badge := Panel.new()
			badge.name = "CodexNewBadge"
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.visible = RELIC_CODEX.has_unread_entries(model.state)
			var tag := StyleBoxFlat.new()
			tag.bg_color = Color("942e20")
			tag.border_color = Color("d97554")
			tag.set_border_width_all(1)
			tag.set_corner_radius_all(5)
			badge.add_theme_stylebox_override("panel",tag)
			visual.add_child(badge)
			badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			badge.offset_left = -39
			badge.offset_right = -8
			badge.offset_top = 5
			badge.offset_bottom = 20
			var text := label(badge,"NEW",9,Color("fff0cf"))
			text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			text.mouse_filter = Control.MOUSE_FILTER_IGNORE
			text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for color_name in ["font_color","font_hover_color","font_pressed_color","font_disabled_color","font_focus_color"]:b.add_theme_color_override(color_name,Color.TRANSPARENT)
		if caption=="건설":
			build_button=b
			build_visual=visual
			build_return_badge=picture(b,preload("res://assets/ui/construction-side-v006/return-badge.svg"),Rect2(35,0,28,28))
			build_return_badge.hide()
			build_lock_icon=picture(b,IntegratedMenuArt.lock_icon(),Rect2(3,37,23,23))
			build_lock_icon.visible=first_construction_locked()
			b.disabled=build_lock_icon.visible
	menu_toggle=button(action_row,"‹",toggle_menu,false,"","");menu_toggle.name="MenuToggle";menu_toggle.custom_minimum_size=Vector2(56,56);menu_toggle.size_flags_vertical=Control.SIZE_SHRINK_CENTER;menu_toggle.hint_text="보조 메뉴 펼침·접힘"
	menu_toggle.icon=null;menu_toggle.expand_icon=true;menu_toggle.add_theme_constant_override("icon_max_width",54)
	var circle:=StyleBoxEmpty.new()
	for state in ["normal","hover","pressed","focus"]:menu_toggle.add_theme_stylebox_override(state,circle)
	menu_toggle.text="";menu_toggle.icon=null
	var toggle_visual:=MenuToggleVisual.new();toggle_visual.name="ToggleVisual";menu_toggle.add_child(toggle_visual)
	apply_menu_state()
	if spread:await get_tree().process_frame
	build_side=BuildSideMenu.new(self);stage.add_child(build_side)
	first_book=FirstBook.new(self);stage.add_child(first_book)
	build_side.visibility_changed.connect(update_construction_row)
	tutorial=IntroTutorial.new(self);stage.add_child(tutorial)
	building_menu=BuildingMenu.new(self)
	queued_action_indicator=QueuedActionIndicator.new(self);stage.add_child(queued_action_indicator)
	build_preview=BuildPreview.new(self);world.add_child(build_preview)
	task_bar=ProgressBar.new();task_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE;task_bar.show_percentage=false;task_bar.position=Vector2(w*.5-100,h-safe.y-120);task_bar.size=Vector2(200,7);stage.add_child(task_bar);task_bar.visible=false
	chrome=PlayChrome.new(self);chrome.z_index=30;stage.add_child(chrome);chrome.size=Vector2(w,h)
	resident_panel=ResidentPanel.new(self);stage.add_child(resident_panel)
	stage.add_child(ConstructionProgress.new(self))
	stage.add_child(ConstructionProgress.new(self,false,true))
	family=FamilyArrival.new(self);stage.add_child(family)
	var map_hit:=button(stage,"",recenter_map);map_hit.name="RecenterCamera";map_hit.custom_minimum_size=Vector2.ZERO;map_hit.position=chrome.minimap_hit_rect().position;map_hit.size=chrome.minimap_hit_rect().size
	map_hit.hint_text="현재 위치로 지도 맞추기"
	for state in ["normal","hover","pressed"]:map_hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	intro_probe_step("hud_before_map",hud_started)
	var map_started := Time.get_ticks_usec()
	world_map = null
	if spread:await get_tree().process_frame
	intro_probe_step("hud_map",map_started)
	map_toggle=button(stage,"",toggle_world_map,false,"","");map_toggle.icon=VillageHudArt.MAP;map_toggle.material=Skin201.map_material();map_toggle.set_meta("round_map",map_toggle.material);map_toggle.expand_icon=true;map_toggle.add_theme_constant_override("icon_max_width",roundi(chrome.gps_rect().size.x));map_toggle.custom_minimum_size=Vector2.ZERO;map_toggle.position=chrome.gps_rect().position;map_toggle.size=chrome.gps_rect().size;map_toggle.z_index=31
	for state in ["normal","hover","pressed","focus"]:map_toggle.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var settings_button:=button(stage,"",pause_game);settings_button.name="SettingsButton";settings_button.z_index=31
	settings_button.icon=VillageHudArt.SETTINGS;settings_button.expand_icon=true
	settings_button.custom_minimum_size=Vector2.ZERO;settings_button.position=chrome.settings_rect().position;settings_button.size=chrome.settings_rect().size
	settings_button.add_theme_constant_override("icon_max_width",roundi(settings_button.size.x))
	for state in ["normal","hover","pressed","focus"]:settings_button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	quest_reward_count=QuestRewards.install_entry(self)
	tutorial.sync_controls()
	stage.add_child(BuildingUpgradeSigns.new(self))
	# GUI hit testing visits later siblings first; the menu only blocks through its buttons.
	stage.add_child(building_menu)
	stage.move_child(quest_hud,-1)
	world_map_open=false
	atlas=preload("res://scripts/atlas212/panel.gd").new()
	atlas.app=self
	stage.add_child(atlas)
	update_hud()
	intro_probe_step("hud_total",hud_started)

var gate_hint_pending:=false
var gate
var gate_poll:=0.

func check_village_gate(delta:float)->void:
	if is_instance_valid(gate):
		if not gate.closing and not is_instance_valid(overlay):modal=true
		return
	if not application_active or modal or model.busy or choosing_plot or toast_time>0. or stage.has_meta("gate_checked"):return
	gate_poll-=delta
	if gate_poll>0.:return
	gate_poll=.35
	if not model.state.get("bangudae_gate_open",false) and not model.state.get(HUNT_CHAPTER_ONE.CLEARS_KEY,{}).get(HUNT_CHAPTER_ONE.ALL_KEYS[39],false):return
	if (is_instance_valid(tutorial) and (tutorial.focused or tutorial.active())) or (is_instance_valid(first_book) and first_book.visible):return
	if build_side.visible or is_instance_valid(craft_menu) or (is_instance_valid(building_menu) and building_menu.visible):return
	if model.state.get("bangudae_gate_seen",false):
		stage.set_meta("gate_checked",true)
		return
	if not model.state.get("bangudae_gate_open",false):
		if not GameState.gate_ready(model.state):
			if not gate_hint_pending:return
			gate_hint_pending=false
			if model.pending_construction_count("shrine")>0:
				toast("신당이 완공되면 반구대 던전에 입장할 수 있어요.")
			elif model.chief_level()<BuildingRules.REQUIRED_HQ.shrine:
				toast("반구대 돌문 · 신당 건설에 촌장집 Lv.4 필요")
			else:
				story_prompt("gate","반구대의 숨은 길","신당을 완공하면 반구대 던전에 입장할 수 있어요.",[{"text":"나중에","action":close_modal},{"text":"건설 메뉴","action":gate_construction,"primary":true}])
			return
		if not model.commit(model.state.duplicate(true)):
			stage.set_meta("gate_checked",true)
			return
		if modal:return
	stage.set_meta("gate_checked",true)
	gate_hint_pending=false
	if not model.state.get("bangudae_entry_notice160",false) and GameState.gate_ready(model.state):
		var next=model.state.duplicate(true)
		next.bangudae_entry_notice160=true
		if model.commit(next):toast("반구대 던전 개방  ·  신당에서 입장하세요.",3.0)

func gate_construction()->void:
	close_modal()
	construction_menu()

func open_folio() -> void:
	if modal or screen not in ["play","relic_codex"] or not application_active:return
	if screen=="play" and (world_map_open or map_transition_active or village_entry_active() or (is_instance_valid(tutorial) and tutorial.active())):return
	gestures.clear()
	if is_instance_valid(joystick):joystick.clear()
	if is_instance_valid(world):
		world.player.direction=Vector2.ZERO
		world.player.presentation_paused=true
	modal=true
	sync_audio()
	var book=preload("res://scripts/folio181.gd").new()
	book.app=self
	overlay=book
	book.z_index=1000
	ui.add_child(book)
	book.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func open_relic_codex() -> void:
	if screen != "play" or modal or world_map_open or map_transition_active or not application_active or village_entry_active(): return
	if is_instance_valid(tutorial) and tutorial.active(): return
	gestures.clear()
	cancel_task()
	world.player.direction = Vector2.ZERO
	show_screen("relic_codex")


func close_craft_menu()->void:
	if is_instance_valid(craft_menu):
		craft_menu.hide()
		craft_menu.queue_free()
		craft_menu=null

func toggle_craft_menu()->void:
	if screen!="play" or modal or menu_animating or world_map_open or village_entry_active():return
	if is_instance_valid(craft_menu):
		close_craft_menu()
		return
	if is_instance_valid(building_menu) and building_menu.visible:building_menu.close()
	if build_side.visible:build_side.hide()
	var k:=VillageHudArt.factor(self)*1.3*.8
	craft_menu=Control.new()
	craft_menu.name="CraftMenu"
	craft_menu.z_index=34
	stage.add_child(craft_menu)
	craft_menu.scale=Vector2.ONE*k
	craft_menu.size=Vector2(360,91)
	var center_x:=action_row.position.x+craft_button.get_rect().get_center().x
	craft_menu.position=Vector2(center_x-craft_menu.size.x*k*.5,action_row.position.y-108.*k)
	# Keep this shade behind the menu and out of its input rectangle.
	var shade:=picture(craft_menu,build_side.shade.texture,Rect2(-craft_menu.position/k,Vector2(w,h)/k))
	shade.name="CraftShade"
	shade.stretch_mode=TextureRect.STRETCH_SCALE
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.modulate.a=.55
	var skin=preload("res://scripts/workshop_skin.gd")
	skin.frame(craft_menu,Rect2(0,-12,360,115))
	for x in [125,235]:skin.pane(craft_menu,Rect2(x,8,1,75),Color("e6bd7947"),Color.TRANSPARENT,0,0)

	for i in 3:
		var entry:=DemoButton.new()
		entry.name=["Dismantle","Refine","EquipmentEnhancement"][i]
		entry.flat=true
		entry.accessibility_name=["유물 분해","보석 가공","장비 강화"][i]
		entry.position=Vector2(15+i*110,0)
		entry.size=Vector2(110,89)
		craft_menu.add_child(entry)
		var tex:Texture2D=[preload("res://assets/ui/craft173/dismantle.png"),preload("res://assets/ui/craft173/refine.png"),preload("res://assets/ui/forge526/craft-equipment-enhancement.png")][i]
		picture(entry,tex,Rect2(26,0,58,58))
		skin.label(entry,entry.accessibility_name,Rect2(0,60,110,26),17).name="Caption"
		entry.pressed.connect(open_forge.bind(["dismantle","refine","forge"][i]))
		entry.modulate.a=0
		entry.create_tween().tween_property(entry,"modulate:a",1.,.16).set_delay(.06*(2-i))
	craft_menu.modulate.a=0.
	craft_menu.create_tween().tween_property(craft_menu,"modulate:a",1.,.18)

func open_forge(destination:="forge")->void:
	if screen!="play" or modal or world_map_open or map_transition_active or not application_active or village_entry_active():return
	if is_instance_valid(tutorial) and tutorial.active():return
	close_craft_menu()
	gestures.clear()
	cancel_task()
	world.player.direction=Vector2.ZERO
	show_screen(destination)

func open_hero_level_up() -> void:
	if screen != "play" or modal or world_map_open or map_transition_active or not application_active or village_entry_active(): return
	if is_instance_valid(tutorial) and tutorial.active(): return
	gestures.clear()
	cancel_task()
	world.player.direction = Vector2.ZERO
	show_screen("hero_level_up")

func can_switch_map()->bool:
	if screen!="play" or not application_active or modal or map_transition_active or not is_instance_valid(world):return false
	if village_entry_active() or tutorial.active() or choosing_plot or not relocating_key.is_empty() or task!="" or not gestures.moving_key.is_empty():return false
	if is_instance_valid(build_side) and build_side.visible or is_instance_valid(craft_menu):return false
	return is_instance_valid(atlas) and not atlas.blocking()

func toggle_world_map(pair:Dictionary={},threshold:=1.,wheel:=false)->void:
	if not can_switch_map():return
	world.player.settle_pan(false)
	gestures.clear()
	world.player.camera.position_smoothing_enabled=true
	world.player.direction=Vector2.ZERO
	world.player.presentation_paused=true
	if is_instance_valid(building_menu):building_menu.close()
	if not is_instance_valid(world_map):
		world_map=VillageWorldMap.new(self)
		stage.add_child(world_map)
		stage.move_child(world_map,0)
	world_map.clear_input()
	map_transition_active=true
	atlas.travel(not world_map_open,pair,threshold,wheel)

func switch_map_scene()->void:
	if not is_instance_valid(world_map):
		world_map = VillageWorldMap.new(self)
		stage.add_child(world_map)
		stage.move_child(world_map,0)
	chrome.clear_effects()
	world_map_open=not world_map_open
	sync_audio()
	audio.cue("atlas_ridge" if world_map_open else "atlas_hearth")
	gestures.clear()
	world_map.activate(world_map_open)
	world.visible=not world_map_open
	world.set_process_mode(Node.PROCESS_MODE_DISABLED if world_map_open else Node.PROCESS_MODE_INHERIT)
	if world_map_open:close_craft_menu()
	action_row.visible=not world_map_open
	objective.get_parent().visible=not world_map_open
	family.bubble.visible=not world_map_open and model.family_available() and not family.busy_placing133()
	map_toggle.icon=null if world_map_open else VillageHudArt.MAP
	map_toggle.material=null if world_map_open else map_toggle.get_meta("round_map")
	var home_face=map_toggle.get_node_or_null("FigmaHomeFace")
	if not home_face:
		home_face=TextureRect.new();home_face.name="FigmaHomeFace";home_face.mouse_filter=Control.MOUSE_FILTER_IGNORE
		home_face.texture=load("res://assets/refactor-v035/map-button.png")
		home_face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;home_face.position=Vector2(4,4.5714);home_face.size=Vector2(48,46.8571)
		var material:=ShaderMaterial.new();material.shader=load("res://shaders/figma_home_toggle.gdshader")
		material.set_shader_parameter("background_tex",load("res://assets/ui/review-v037/home-background.svg"))
		material.set_shader_parameter("border_tex",load("res://assets/refactor-v035/map-button.png"))
		material.set_shader_parameter("mask_tex",load("res://assets/ui/review-v037/home-border-mask.svg"))
		home_face.material=material;map_toggle.add_child(home_face)
		var village_icon:=TextureRect.new();village_icon.name="VillagePicture"
		village_icon.texture=AssetCatalog.texture("WORLD-VILLAGE");village_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		village_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;village_icon.position=Vector2(0,2);village_icon.size=Vector2(48,43)
		village_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE;home_face.add_child(village_icon)
	home_face.visible=world_map_open
	map_toggle.hint_text="마을로 돌아가기" if world_map_open else "세계 지도"
	map_toggle.accessibility_name=map_toggle.hint_text
	var badge=map_toggle.get_node_or_null("MapReturn")
	if badge==null:
		badge=preload("res://scripts/workshop_skin.gd").pane(map_toggle,Rect2(-18,map_toggle.size.y+3,92,30),Color("142c2bfa"),Color("c3a46a"),12,2)
		badge.name="MapReturn"
		Skin201.label_on(badge,"마을 복귀",Rect2(0,0,92,30),16,Color("ffe4aa"),true)
	badge.visible=world_map_open
	if world_map_open:
		world.player.direction=Vector2.ZERO
		return_village_button.hide()
		cancel_build_preview()
		task_bar.hide()
	chrome.queue_redraw()

func recenter_map()->void:
	if world_map_open:
		world_map.center=Vector2.ZERO;world_map.clear_input();world_map.queue_redraw()
	else:world.player.resume_camera()
	chrome.queue_redraw()

func update_construction_row()->void:
	apply_menu_state()
	if build_side.visible:build_side.refresh()

func toggle_menu()->void:
	if is_instance_valid(build_side):build_side.hide()
	if is_instance_valid(gestures):gestures.clear()
	menu_expanded=not menu_expanded
	apply_menu_state(true)
	audio.cue("action_click")

var review_all_menus:=false
var last_menu_stage:=-1
var hero_invite_seen:=false

func toggle_review_menus(value:bool)->void:
	review_all_menus=value
	if screen=="play":
		tutorial.sync_controls()
		var signs:=stage.get_node_or_null('BuildingUpgradeSigns')
		if signs:signs.dirty=true
		quest_hud.refresh(true)
		menu_expanded=true
		apply_menu_state()

func menu_stage()->int:
	if review_all_menus:return 7
	var state:Dictionary=model.state
	if state.get("tutorial_skipped",false) or not state.get("guided_intro",false):return 6
	var clear:Dictionary=state.get("hunt_ch1_completed",{})
	if clear.get("ch1-10",false) or int(state.get("hunt_cleared",0))>=10:return 6
	if clear.get("ch1-05",false) or state.get("hunt_ch1_intro_hand_axe",false):return 5
	if clear.get("ch1-03",false) or HeroGrowth.owns(state,"uram"):return 4
	if not FirstQuests.on_path(state):return 3
	if FirstQuests.current(state) in [0,1,2]:return 1
	return 3 if FirstQuests.hunt_ready(state) else 2

const MENU_AT:={"건설":1,"가방":2,"사냥":3,"영웅":4,"도감":5,"제작":6}
func apply_menu_state(animated:bool=false)->void:
	if animated or (is_instance_valid(build_side) and build_side.visible):close_craft_menu()
	if not is_instance_valid(action_row):return
	if menu_tween:menu_tween.kill()
	var k:=VillageHudArt.factor(self)*1.3
	last_menu_stage=menu_stage()
	var action_count:=VILLAGE_ACTIONS.size()
	var visible_count:=0
	for entry in action_row.get_children():
		if MENU_AT.get(entry.get_meta("chapter_menu",""),8)<=last_menu_stage:visible_count+=1
	var cursor:=action_count-visible_count
	var stride:=VillageHudArt.MENU_STEP*k
	var width:=stride*(action_count-1)+138.*k
	action_row.size=Vector2(width,103*k)
	action_row.position=Vector2(w-VillageHudArt.inset(self).x-width,VillageHudArt.footer(self))
	var construction_open:=is_instance_valid(build_side) and build_side.visible
	menu_animating=animated
	if animated:
		menu_tween=create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		menu_tween.finished.connect(func():
			menu_animating=false
			apply_menu_state(false))
	for i in action_count:
		var child:Control=action_row.get_child(i)
		var visual:Control=child.get_node("ActionVisual")
		var shown:bool=menu_expanded and (not child.get_meta("auxiliary_action",false) or not construction_open)
		var unlocked:bool=MENU_AT.get(child.get_meta("chapter_menu",""),8)<=last_menu_stage
		shown=shown and unlocked
		if is_instance_valid(tutorial) and tutorial.focused and not review_all_menus:
			shown=child==build_button
		var target:=Vector2(stride*cursor,0) if shown else Vector2(stride*(action_count-1),0)
		if unlocked:cursor+=1
		if shown and is_instance_valid(tutorial) and tutorial.focused and not tutorial.build_only and not review_all_menus:
			child.visible=true
			child.position=target
			child.modulate.a=.54
			child.mouse_filter=Control.MOUSE_FILTER_IGNORE
			continue
		child.custom_minimum_size=Vector2.ZERO
		child.size=Vector2(82,103)*k
		visual.scale=Vector2.ONE*k;visual.pivot_offset=Vector2.ZERO
		child.mouse_filter=Control.MOUSE_FILTER_STOP if shown else Control.MOUSE_FILTER_IGNORE
		if animated and not construction_open and unlocked:
			# Retarget from the current position on every tap; no overshoot or scale pop.
			if shown and not child.visible:child.position=Vector2(stride*(action_count-1),0)
			child.show()
			var delay:=float(action_count-1-i if shown else i)*.025
			menu_tween.tween_property(child,"position",target,.18).set_delay(delay)
			menu_tween.tween_property(child,"modulate:a",1.0 if shown else 0.0,.18).set_delay(delay)
		else:
			child.position=target;child.modulate.a=1.0 if shown else 0.0;child.visible=shown
	menu_toggle.text="";menu_toggle.icon=null
	menu_toggle.get_node("ToggleVisual").expanded=menu_expanded
	menu_toggle.get_node("ToggleVisual").queue_redraw()
	menu_toggle.hint_text=""
	menu_toggle.accessibility_name="메뉴 접기" if menu_expanded else "메뉴 펼치기"
	menu_toggle.custom_minimum_size=Vector2.ZERO
	menu_toggle.size=Vector2(48,78)*k;menu_toggle.position=Vector2(width-48.*k,12.*k)
	menu_toggle.rotation=0.0
	menu_toggle.visible=not construction_open and not (is_instance_valid(tutorial) and tutorial.focused)
	build_return_badge.visible=construction_open
	build_visual.pedestal.self_modulate=Color(1.25,1.08,.72) if construction_open else Color.WHITE
	if construction_open:build_button.position.x=width-build_button.size.x
	menu_backdrop.hide()

func inventory_summary() -> void:
	show_modal("","",[],false,true,false,Vector2.ZERO,false,true,"bag_open")
	show_modal_immediately()
	overlay.z_index=4020
	overlay.set_meta("full_screen_bag", true)
	var backdrop: Control=overlay.get_child(0)
	var placeholder: Control=overlay.get_child(1)
	overlay.remove_child(placeholder)
	placeholder.queue_free()
	backdrop.modulate.a=.72
	overlay.add_child(preload("res://scripts/bag_popup.gd").new(self))

func reduced_ui_motion() -> bool:
	if settings.get_value("app","reduce_motion",false) or OS.get_cmdline_user_args().has("--reduce-motion"):
		return true
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"): return false
	var wrapper := Engine.get_singleton("JavaClassWrapper")
	if wrapper == null: return false
	var platform_settings: Variant = wrapper.wrap("android.provider.Settings$Global")
	var activity: Variant = Engine.get_singleton("AndroidRuntime").getActivity()
	return platform_settings != null and activity != null and float(platform_settings.getFloat(activity.getContentResolver(),"animator_duration_scale",1.0)) <= 0.0

func show_modal_immediately() -> void:
	var tween: Tween = overlay.get_meta("modal_fade_in")
	if tween.is_valid(): tween.kill()
	overlay.modulate.a = 1.0

func update_hud() -> void:
	if screen!="play" or not is_instance_valid(objective) or model.state.is_empty():return
	update_quest()

func show_pending_quest_guide()->void:
	if model.state.get("tutorial_skipped",false): return
	if village_entry_active() or modal or choosing_plot or not task.is_empty() or not application_active:return
	var current:=FirstQuests.current(model.state)
	if current<0 or current>FirstQuests.INTRO_KINDS.size():return
	if FirstQuests.intro_reward_ready(model.state,current):
		if is_instance_valid(tutorial) and tutorial.show_result(current):return
		var body := "화면을 눌러 %s %d개를 받으세요.\n%s" % [FirstQuests.INTRO_RESOURCES[current], FirstQuests.INTRO_AMOUNT, [
			"이제 표시된 바위를 눌러 석재를 모아 볼까요?",
			"아래의 ‘건설’을 눌러 촌장집을 지어 보세요.",
			"가방이 열려요. 이제 ‘건설’에서 움집을 지어 보세요."
		][current]]
		show_character_guide(FirstQuests.INTRO_SUCCESSES[current],body,claim_intro_reward.bind(current),true,current)
		return
	# The previous reward already introduces steps 2–3 and the first hut.
	# Live instructions are derived from the save and survive a relaunch.
	if current == 0 and model.mark_quest_guide(current):
		show_character_guide("우리 마을을 지어 볼까요?", "먼저 손가락이 가리키는 나무를 눌러 보세요.\n나무까지 자동으로 이동해 목재를 모아요.",Callable(),true,-1)
	elif current > 0 and not model.state.get("guided_intro",false) and model.mark_quest_guide(current):
		show_character_guide(FirstQuests.TITLES[current],FirstQuests.OBJECTIVES[current])

func claim_intro_reward(index:int)->void:
	if not model.claim_quest_reward(index):return
	if model.state.get("guided_intro",false) and index==2:
		tutorial.frame_settlement()
	var kind: String = FirstQuests.INTRO_KINDS[index]
	chrome.tutorial_reward_effect(kind,world.player.position+Vector2(0,-52))

func first_construction_locked()->bool:
	return not model.state.get("tutorial_skipped",false) and model.chief_level()==0 and model.pending_construction_count("chief")==0 and FirstQuests.current(model.state) in [0,1]

var notice_poll307:=true
var notice_focus307:=""
var notice_text307:=""

func _guide_completion(event:String,payload:Dictionary)->void:
	if event not in ["construction","upgrade"] or FirstQuests.on_path(model.state):return
	notice_text307=VillageNotifications.message(event,payload.kind).body

func _guide_notice()->void:
	if notice_poll307 and village_alerts:
		notice_poll307=false
		var id:=village_alerts.take_opened()
		if not id.is_empty():notice_focus307=id
	if notice_focus307=="" and notice_text307=="":return
	if not is_instance_valid(build_side) or not is_instance_valid(building_menu):return
	if not application_active or modal or world_map_open or choosing_plot or map_transition_active or village_entry_active() or (is_instance_valid(first_book) and first_book.visible) or not is_instance_valid(tutorial) or tutorial.active() or is_instance_valid(gate) or model.busy or task!="" or build_side.visible or building_menu.visible or model.era_phase() in ["cards","intro","wave"]:return
	if notice_focus307!="":
		var resolved:=VillageNotifications.destination(model,notice_focus307)
		if resolved=="pending":return
		notice_focus307=""
		if resolved!="":
			notice_text307=""
			if resolved=="visitors":family.focus_visitors()
			else:building_menu.show_key(resolved,true)
			return
	if notice_text307!="" and toast_time<=0.:
		toast(notice_text307)
		notice_text307=""

func _process(delta: float) -> void:
	if guide_art_pending and screen != "title":
		poll_first_guide()
		if not guide_art_pending:
			first_guide_art = null
	if quit_in_progress:return
	# The staged village HUD yields a frame before the build menu and tutorial exist.
	if screen=="play" and (not is_instance_valid(build_side) or not is_instance_valid(tutorial)):return
	if is_instance_valid(era_view) or is_instance_valid(history_view):return
	if screen=="play" and is_instance_valid(world):
		tick_era()
		if is_instance_valid(era_view):return
		if application_active and ((notice_poll307 and village_alerts!=null) or notice_focus307!="" or notice_text307!=""):_guide_notice()
	if screen=="play" and is_instance_valid(world) and is_instance_valid(world.dawn):
		if world.dawn.waiting:world.dawn.try_open(self,delta)
		if is_instance_valid(world.dawn.opening):return
		if model.state.get("hunt_last_stage",0)==141 and not model.state.get("river_intro_seen",false) and model.era_phase()=="done" and not stage.has_node("RiverGuide160") and is_instance_valid(action_row) and action_row.has_node("HuntButton") and hunt_stage_is_unlocked(141):
			preload("res://scripts/river160.gd").new().setup(self,action_row.get_node("HuntButton"))
	if screen=="play" and is_instance_valid(stage) and stage.has_node("FolioEntry"):
		if is_instance_valid(action_row) and not menu_animating and last_menu_stage!=menu_stage():
			if last_menu_stage==2 and menu_stage()==3 and FirstQuests.on_path(model.state):
				menu_expanded=true
			apply_menu_state()
		if last_menu_stage==4 and not hero_invite_seen and not modal and not world_map_open and not map_transition_active and not village_entry_active() and menu_expanded and not choosing_plot and is_instance_valid(action_row):
			var grow:=action_row.get_node_or_null("HeroLevelUpButton") as Control
			if is_instance_valid(grow) and grow.is_visible_in_tree() and not settings.get_value("guide","hero_menu",false):
				hero_invite_seen=true
				settings.set_value("guide","hero_menu",true)
				settings.save(prefs_path)
				toast("영웅에서 우람을 성장시켜 보세요")
		stage.get_node("FolioEntry").visible=(review_all_menus or last_menu_stage>=6) and stage.get_node("JournalButton").visible and not world_map_open and not map_transition_active
	if windows_unfocused_since >= 0:
		update_windows_idle(Time.get_ticks_msec())
	performance_diagnostics.tick(self,delta)
	_tick_hunt_power_auto()
	hunt_preloader.pump()
	if screen=="play" and application_active and is_instance_valid(world) and not hunt_background_suppressed and map_preloader.wanted.is_empty():
		var faces := PackedStringArray(["res://assets/refactor-v035/map-button.png",
			"res://shaders/figma_home_toggle.gdshader","res://assets/ui/review-v037/home-background.svg",
			"res://assets/ui/review-v037/home-border-mask.svg",AssetCatalog.entry("WORLD-VILLAGE").get("file","")])
		map_preloader.set_paths(faces,PackedStringArray(),true)
	map_preloader.pump()
	_tick_background_hunt_warm(delta)
	if is_instance_valid(hunt_loading):hunt_loading.sample(hunt_preloader.progress(),delta,application_active)
	if screen=="intro":
		if hunt_record != null:
			if application_active and not modal and not intro_preparing and not intro_leaving and not intro_player.paused and intro_player.stream_position >= RECORD_HUNT_WARM_AT:
				if is_instance_valid(prepared_record_hunt):
					prepared_record_hunt.advance_record_entry()
				else:
					_warm_chapter_record_hunt()
			hunt_record.tick(delta, not intro_preparing and not intro_leaving)
		if application_active and not modal and not intro_leaving and not intro_playback_failed and is_instance_valid(intro_player) and (intro_preparing or not intro_player.paused):
			var position := intro_player.stream_position
			if position+.5<intro_position:
				for player in intro_music:player.stop()
				sync_intro_music()
			intro_stall = intro_stall+delta if intro_preparing or is_equal_approx(position,intro_position) else 0.0
			intro_position = position
			if intro_stall>=3.0:
				fail_intro_playback()
			elif intro_preparing:intro_loading.visible = intro_stall>=1.0
		sync_intro_music()
		return
	if screen == "title": advance_opening(delta)
	if is_instance_valid(toast_panel): toast_panel.visible = toast_time > 0 and toast_label.text != ""
	if toast_time > 0:
		toast_time -= delta
		if toast_time <= 0 and is_instance_valid(toast_label): toast_label.text = ""
	if is_instance_valid(world):world.simulation_paused=not application_active or world_map_open or map_transition_active
	if is_instance_valid(danger_move_bubble) and is_instance_valid(world):
		position_danger_move_bubble()
	if screen != "play" or world_map_open or map_transition_active or is_instance_valid(intro_cloud) or village_entry_active() or not is_instance_valid(world):
		return
	if model.state.get("tutorial_choice_pending",false):
		show_tutorial_choice()
		return
	show_mounted_patch_notes()
	show_pending_quest_guide()
	check_village_gate(delta)
	update_return_village_button()
	if application_active:
		farm_tick+=delta
		if farm_tick>=1.0:
			FarmProduction.tick(model,farm_tick);farm_tick=0.0
		refresh_town_audio(delta)
	var ear:=world.player.camera.get_screen_center_position()
	var river_distance:=INF
	for i in world.SHORE.size()-1:
		var closest:=Geometry2D.get_closest_point_to_segment(ear,world.SHORE[i],world.SHORE[i+1])
		river_distance=minf(river_distance,ear.distance_to(closest)*world.player.camera.zoom.x)
	audio.river_proximity=1.0-smoothstep(80,720,river_distance)
	var direction := Vector2.ZERO
	if not modal and application_active and not gestures.blocked and not tutorial.active():
		if is_instance_valid(joystick): direction = joystick.value
		var keyboard := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		if keyboard.length() > 0: direction = keyboard.normalized()
	if direction.length()>0.12 and is_instance_valid(navigation):
		cancel_task() # Explicit user choice: manual input cancels work and the one reservation.
		if world.player.manual_camera:world.player.resume_camera()
	world.player.direction = direction
	world.player.presentation_paused = modal or not application_active
	if task != "" and not modal and application_active:
		var reason := ""
		if direction.length()>0.12:
			reason="작업 범위를 벗어나 멈췄습니다."
		elif task=="gather":
			var target:=world.gather_target(task_target)
			if target.is_empty() or world.exhausted(target):
				reason="채집 대상이 사라졌어요"
			elif not world.in_gather_range(target):
				reason="작업 범위를 벗어나 멈췄습니다."
			elif not model.owns_gather(task_target,"hero") or not model.can_gather_active_node(target,"hero"):
				reason=ResourceStorage.gather_reason(model,task_target)
		if not reason.is_empty():
			cancel_task()
			toast(reason)
		elif task=="gather" and world.player.activity=="gather_prepare":
			if world.player.action_time>=DemoPlayer.VILLAGE_HAN.GATHER_PREPARE_SECONDS:
				world.player.set_activity("gather")
				world.feedback.begin("gather",task_target)
		else:
			task_remaining -= delta
			world.feedback.update_work(task_total-task_remaining,task_total)
			task_bar.value = (1.0-task_remaining/task_total)*100
			if task_remaining <= 0: finish_task()
	# Disabled controls only need a reason during the guide or a modal.
	build_button.hint_text="안내를 마친 뒤 건설할 수 있어요"
	build_button.set_working(task=="build")
	build_button.text="건설"
	build_lock_icon.visible=first_construction_locked()
	build_button.disabled = modal or build_lock_icon.visible
	if build_lock_icon.visible:build_button.hint_text="목재·석재 채집 보상을 받으면 건설할 수 있어요"
	style_action_state(build_button)
	autosave += delta
	if autosave >= 8 and not modal and task == "":
		autosave = 0
		model.save_position(world.player.position)

func _find_gather_route()->bool:
	var origin:=world.player.position
	var candidates:Array=[]
	var full:Dictionary={}
	var claimed:=false
	for node in world.resource_layout_view():
		if world.exhausted(node) or origin.distance_to(DemoConfig.point(node.position))>GATHER_SEARCH_RADIUS:continue
		if ResourceStorage.room(model,node.kind)==0:
			full[node.kind]=true
		elif model.can_gather_active_node(node,"hero"):
			candidates.append(node)
		else:claimed=true
	if not candidates.is_empty() and navigation.start_best_gather(candidates):return true
	if not candidates.is_empty():toast("채집물까지 이동할 길이 없어요")
	elif claimed:toast("다른 채집자가 선택한 대상이에요")
	elif not full.is_empty():
		var label_text:="목재·석재" if full.size()>1 else ("목재" if full.has("wood") else "석재")
		toast(label_text+" 저장 공간이 가득 찼어요")
	else:toast("주변에 채집물이 없어요")
	return false

func gather_action(selected_id:String="") -> bool:
	if modal or gestures.blocked or screen != "play": return false
	if task!="":
		reserve_action({"kind":"gather","id":selected_id})
		return pending_action.get("kind","") == "gather" and pending_action.get("id","") == selected_id
	var n := world.nearest() if selected_id.is_empty() else world.gather_target(selected_id)
	if not selected_id.is_empty() and (n.is_empty() or world.exhausted(n)):
		toast("예약한 채집 대상이 사라졌어요");return false
	if not n.is_empty() and not model.can_gather_active_node(n,"hero"):
		toast(ResourceStorage.gather_reason(model,n.id));return false
	if n.is_empty():return _find_gather_route()
	if world.player.position.distance_to(DemoConfig.point(n.position))>float(DemoConfig.get_data().interact_radius):
		return navigation.start("gather",n.id,world.gather_stand(DemoConfig.point(n.position),n.kind))
	navigation.cancel()
	if not model.claim_gather(n.id,"hero"):return false
	task = "gather"
	world.player.face_target(DemoConfig.point(n.position))
	var target_point:=DemoConfig.point(n.position)
	# Already inside the accepted interaction radius: keep the player's feet planted.
	gather_approach=false
	world.player.work_destination=Vector2.INF
	# The approved draw/ready is presentation before the unchanged three-second job.
	world.player.external_work_clock=false
	world.player.set_activity("gather_prepare")
	task_target = n.id
	task_total = DemoPlayer.VILLAGE_HAN.GATHER_SECONDS
	task_remaining = task_total
	task_bar.visible = false
	return true

func construction_menu()->void:
	if build_side.transition or first_chief_placement():return
	if modal or gestures.blocked or first_construction_locked():return
	if is_instance_valid(building_menu):building_menu.close()
	cancel_build_preview()
	if model.chief_level()==0:
		if model.pending_construction_count("chief")>0:
			build_side.select_kind("chief")
		else:
			start_first_chief_placement()
		if choosing_plot:audio.cue("action_click")
		return
	close_craft_menu()
	if first_book.visible:first_book.hide()
	else:first_book.open_for("" if review_all_menus else FirstQuests.recommended(model.state))

func start_first_chief_placement()->void:
	if screen!="play" or not is_instance_valid(world) or model.chief_level()>0 or model.pending_construction_count("chief")>0:return
	build_side.hide()
	build_kind="chief"
	choosing_plot=true
	if tutorial.active():
		if not tutorial.choose_plot():
			choosing_plot=false
			toast("건설 가능한 부지를 찾지 못했어요. 다시 시도해 주세요")
		return
	var center:=Vector2(w*.5,h*.55)
	var at:Vector2=world.get_global_transform_with_canvas().affine_inverse()*center
	build_preview.select_position(at,build_kind)

func first_chief_placement()->bool:
	return screen=="play" and choosing_plot and build_kind=="chief" and model.chief_level()==0 and model.pending_construction_count("chief")==0 and is_instance_valid(build_preview) and build_preview.moving_key.is_empty()

func cancel_build_preview()->void:
	if first_chief_placement():return
	if choosing_plot and is_instance_valid(world) and task!="build":world.clear_site()
	choosing_plot=false
	if is_instance_valid(build_preview):build_preview.clear()
	if is_instance_valid(world):
		world.show_candidates=false;world.queue_redraw()
		var layout := world.get_node_or_null("VillageLayout") as VillageLayout
		if layout: layout.set_move_grid(false)

func show_build_shortage()->void:
	build_preview.warn_shortage()

var warn_after:=0
func build_warning()->void:
	if Time.get_ticks_msec()<warn_after:return
	warn_after=Time.get_ticks_msec()+300
	audio.cue("prompt_warn")

func confirm_build_preview()->void:
	if not is_instance_valid(build_preview) or not build_preview.active() or not application_active or modal:return
	var reason:String=build_preview.block_reason()
	if not reason.is_empty():toast(reason);return
	var at:Vector2=build_preview.placement_position
	if not build_preview.moving_key.is_empty():return
	build_preview.refresh_cost()
	if build_preview.cost_display.shortage != Vector2i.ZERO:
		show_build_shortage()
		return
	if not can_build_selected(): return
	var exit:=Vector2.INF
	if build_kind=="chief" and Geometry2D.is_point_in_polygon(world.player.position,VillageLayout.corners("chief",at)):
		exit=chief_plot_exit(at)
		if not exit.is_finite():
			toast("한결이 비켜설 공간을 확보해 주세요.")
			return
	if model.begin_construction(build_kind,at):
		if exit.is_finite():navigation.start("move","",exit,0,[],true)
		var guided_hut:bool=build_kind=="hut" and model.state.get("guided_intro",false) and FirstQuests.current(model.state)==3
		if not guided_hut and not tutorial.active() and not reduced_ui_motion():
			build_preview.cost_display.close_after_commit(world.get_global_transform_with_canvas()*at)
			building_workflow.update_constructions()
			var uid:=str(model.construction_jobs().back().uid)
			var meter:ConstructionProgress=building_workflow.construction_progress.get(uid)
			if is_instance_valid(meter):meter.reveal_after_placement()
		world.evacuate_animals(at,build_kind)
		cancel_build_preview()
		if guided_hut:tutorial.house_started(at)
		elif not tutorial.active() and not get_viewport().get_visible_rect().has_point(world.get_global_transform_with_canvas()*at):toast("건설을 시작했어요")
	else:toast("건설 조건이 변경되었어요. 다시 확인해 주세요")

# Only the first chief site can be placed over the starting hero.
func chief_plot_exit(at:Vector2)->Vector2:
	var hero:DemoPlayer=world.player
	var center:=at+VillageLayout.offset_for("chief")
	var radius:=32.*VillageLayout.lot_span("chief")
	var exits:Array[Vector2]=[]
	for extra in [52.,96.,144.]:
		for side in [-1.,1.]:
			for i in 13:
				var x:float=(radius+extra)*i/12.
				exits.append(center+Vector2(side*x,(radius+extra-x)*.5))
	exits.sort_custom(func(a,b):return hero.position.distance_squared_to(a)<hero.position.distance_squared_to(b))
	var clear_x:=clampf(124./maxf(.1,hero.camera.zoom.x),196.,280.)
	var shore:=VillageBounds.shoreline(DemoWorld.RIVER_POLYGON)
	var resources:=world.resource_layout_view()
	# Prefer the sides clear of the progress indicator, retaining front exits at boundaries.
	var preferred:=exits.filter(func(pt):return absf(pt.x-center.x)>=clear_x)
	for point in preferred+exits:
		if Geometry2D.is_point_in_polygon(point,shore):continue
		var occupied:=false
		for node in resources:
			if not world.exhausted(node) and point.distance_squared_to(DemoConfig.point(node.position))<52.*52.:
				occupied=true
				break
		if occupied:continue
		if not world.playable_rect().grow(-24).has_point(point) or not VillageLayout.ground_ok(point):continue
		var pose:=hero.transform
		pose.origin=point
		if hero.test_move(pose,Vector2.ZERO,null,.08,true):continue
		if not navigation.plan_route(point,[]).is_empty():return point
	return Vector2.INF

func start_building_move(key:String)->bool:
	if not relocating_key.is_empty() or choosing_plot or modal or not application_active or world_map_open:return false
	var found:=model.lookup_building(key)
	if found.is_empty():return false
	if found.data.has("upgrade"):
		toast("공사 완료 후 이동할 수 있어요")
		return false
	cancel_task();build_side.hide();building_menu.close()
	build_preview.move_dragging=true
	build_preview.select_position(model.building_position(key),str(found.kind),key)
	world.get_node("VillageLayout").set_move_grid(true)
	return true

func finish_building_move()->void:
	var key := build_preview.moving_key
	build_preview.move_dragging=false
	world.get_node("VillageLayout").set_move_grid(false)
	if key.is_empty() or not build_preview.validity():return
	var at := build_preview.placement_position
	var from := model.building_position(key)
	if at.is_equal_approx(from):
		cancel_build_preview()
		return
	var original: Sprite2D = world.building_sprite(key)
	if not is_instance_valid(original):return
	var snapshot:=Sprite2D.new()
	snapshot.texture=original.texture
	snapshot.centered=original.centered
	snapshot.offset=original.offset
	snapshot.transform=world.global_transform.affine_inverse()*original.global_transform
	var layout: VillageLayout=world.get_node("VillageLayout")
	var with_crops: bool = build_preview.kind=="farm" and FarmProduction.entry(model,key).phase!="prepare"
	layout.relocated_road_delay=RelocationEffect.road_delay(build_preview.kind,with_crops)
	var moved:=model.move_building(key,at)
	layout.relocated_road_delay=0.0
	if moved:
		world.evacuate_animals(at,build_preview.kind)
		var kind := build_preview.kind
		var level := build_preview.moving_level
		cancel_build_preview()
		relocating_key=key
		world.add_child(RelocationEffect.new(self,key,snapshot,at,kind,level,with_crops))
	else:
		snapshot.free()
		toast("위치가 변경되었어요. 다시 확인해 주세요")

func reserve_action(request:Dictionary)->void:
	if request.get("kind","")=="gather" and not str(request.get("id","")).is_empty():
		if not model.claim_gather(str(request.id),"hero-pending"):
			toast("다른 채집자가 선택한 대상이에요");return
	else:model.release_gather("hero-pending")
	pending_action=request.duplicate(true)
	if is_instance_valid(queued_action_indicator):queued_action_indicator.reserve(request)

func run_reserved_action()->void:
	var request:=pending_action.duplicate(true)
	if request.is_empty():return
	var receipt_generation:int=queued_action_indicator.dispatch()
	pending_action.clear()
	model.release_gather("hero-pending")
	dispatching_reserved_action=true
	match str(request.kind):
		"move":navigation.start("move","",request.at)
		"family":navigation.start("family","first",FamilyArrival.MEETING)
		"gather":gather_action(str(request.get("id","")))
		"build":
			build_kind=str(request.get("building","hut"))
			if world.select_site(int(request.id)):build_action()
			else:toast("예약한 건설 부지를 사용할 수 없어요")

	dispatching_reserved_action=false
	queued_action_indicator.observe_dispatch(receipt_generation)

func build_action() -> void:
	if modal or gestures.blocked:return
	if world.selected_site<0:toast("건설할 위치를 선택해 주세요");return
	build_preview.refresh_cost()
	if build_preview.cost_display.shortage != Vector2i.ZERO:
		show_build_shortage()
		return
	if not can_build_selected(): return
	build_preview.select_position(DemoConfig.BUILD_SITES[world.selected_site],build_kind)
	confirm_build_preview()

func finish_task() -> void:
	var kind:=task
	var target:=task_target
	cancel_task(false)
	if kind=="gather":
		if model.gather(target,world.player.position):
			world.feedback.gathered(target)
			var resource_kind: String = world.resource_labels[target].kind
			chrome.gained(resource_kind,world.art_nodes[target].position+Vector2(0,-70),true)
			toast("",0)
	elif kind=="family":family.finish()
	call_deferred("run_reserved_action")

func cancel_task(clear_reservation:bool=true,preserve_receipt:bool=false) -> void:
	if model:model.release_gather("hero")
	if clear_reservation:
		if model:model.release_gather("hero-pending")
		pending_action.clear()
		if is_instance_valid(queued_action_indicator) and not dispatching_reserved_action and not preserve_receipt:queued_action_indicator.clear_receipt()
		cancel_build_preview()
	if is_instance_valid(navigation):navigation.cancel()
	if is_instance_valid(audio): audio.stop_work()
	task = ""
	if model:model.construction_busy=false
	task_target = ""
	task_site = -1
	gather_approach=false
	if is_instance_valid(world):
		world.player.work_destination=Vector2.INF
		world.player.set_activity("")
		world.feedback.cancel()
	if is_instance_valid(task_bar): task_bar.visible = false

func completion() -> void:
	pass # The building's reward marker is the completion affordance.

func request_building_menu(screen_point:Vector2)->void:
	if is_instance_valid(building_menu):building_menu.show_at(screen_point)

func request_demolition(screen_point:Vector2)->void:
	if modal or not application_active or screen!="play":return
	var at:=world.get_global_transform_with_canvas().affine_inverse()*screen_point
	for i in model.built_count():
		if world.reward_hit(i,at):show_demolition_confirmation(model.home_key(i));return

func show_demolition_confirmation(key:String)->void:
	if modal or not application_active or screen!="play":return
	var quote:=model.demolition_quote(key)
	if quote.is_empty():toast("현재 철거할 수 없는 건물이에요");return
	var n:=int(quote.departures)
	var reason:="철거한 건물은 되돌릴 수 없어요."
	if n>0:reason="주민 %d명이 무작위로 떠나고 배정이 풀려요.\n운반 중인 짐은 마을 자원으로 돌아와요."%n
	preload("res://scripts/village_details.gd").confirm(self,BuildingWorkflow.building_name(quote.kind)+" 철거",reason,"","철거",close_modal,confirm_demolition.bind(key),quote)
	demolition_key=key

func confirm_demolition(key:String)->void:
	if not application_active or not modal or demolition_key!=key:return
	var quote:=model.demolition_quote(key)
	if quote.is_empty():close_modal();return
	var level := int(model.lookup_building(key).data.get("level",1))
	var at:=model.building_position(key)
	var prior:Sprite2D=world.building_sprite(key)
	var ghost:Sprite2D
	var ghost_transform:=Transform2D.IDENTITY
	if is_instance_valid(prior):
		ghost=Sprite2D.new();ghost.texture=prior.texture;ghost.material=prior.material
		ghost.centered=prior.centered;ghost.offset=prior.offset;ghost_transform=prior.global_transform
	if model.demolish(key):
		close_modal()
		if is_instance_valid(ghost):
			var effect:=DemolitionEffect.new(ghost, self, quote.kind, level)
			effect.position=at
			world.add_child(effect)
			ghost.global_transform=ghost_transform
			effect.rest_position=ghost.position
		audio.cue("demolish")
		toast("나무 %d개 · 돌 %d개 반환"%[quote.wood,quote.stone],2)
	elif is_instance_valid(ghost):ghost.free()

func claim_home(index:int) -> void:
	if model.claim_reward(index):
		world.feedback.rewarded()
		chrome.gained("tokens",world.reward_marker_rect(index).get_center())

func show_danger_move_hint() -> void:
	if is_instance_valid(danger_move_bubble) or not is_instance_valid(world):
		return
	var player := world.player
	var was_manual := player.manual_camera
	var previous_center := player.camera.get_screen_center_position()
	player.hold_tutorial_camera(player.global_position)
	var focus_tween := player.tutorial_camera_tween
	var bubble := Control.new()
	bubble.name = "DangerMoveSpeech"
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.z_index = 24
	stage.add_child(bubble)
	var paper := FamilyArrival.make_paper(bubble)
	var speech := FamilyArrival.make_headline(bubble)
	speech.text = "저쪽은 위험해. 다른 길로 가자."
	var text_size := speech.get_minimum_size()
	var padding := FamilyArrival.text_padding(speech)
	bubble.size = text_size + padding * 2.0
	paper.position.y = -FamilyArrival.BUBBLE_BODY_TOP
	paper.size = Vector2(bubble.size.x, FamilyArrival.BUBBLE_HEIGHT)
	speech.position = padding
	speech.size = text_size
	danger_move_bubble = bubble
	position_danger_move_bubble()
	# Leaving the village destroys the bubble and cancels its callback.
	var lifetime:=bubble.create_tween()
	lifetime.tween_interval(1.8)
	lifetime.tween_callback(func():
		bubble.queue_free()
		if not is_instance_valid(player) or player.tutorial_camera_tween != focus_tween:return
		if was_manual:player.hold_tutorial_camera(previous_center)
		else:player.release_tutorial_camera())


func position_danger_move_bubble() -> void:
	var bubble := danger_move_bubble
	var viewport_point := world.player.get_global_transform_with_canvas() * Vector2(0, -112)
	var anchor := stage.get_global_transform_with_canvas().affine_inverse() * viewport_point
	bubble.position = Vector2(
		clampf(anchor.x - bubble.size.x * 0.5, safe.x, w - safe.x - bubble.size.x),
		clampf(anchor.y - bubble.size.y - 6.0, safe.y, h - safe.y - bubble.size.y))


func world_tap(screen_point:Vector2) -> void:
	if menu_animating and action_row.get_global_rect().has_point(screen_point):return
	if camera_modal():close_modal();return
	if world_map_open or modal or gestures.blocked:return
	var at:Vector2=world.get_global_transform_with_canvas().affine_inverse()*screen_point
	if not relocating_key.is_empty() and building_menu.hit_key(at)==relocating_key:return
	if is_instance_valid(tutorial) and tutorial.active():return
	if not build_preview.moving_key.is_empty():cancel_build_preview()
	if choosing_plot:
		build_preview.select_position(at,build_kind,build_preview.moving_key)
		return
	if building_workflow.site_press129(screen_point):return
	if world.visitor_hit(at) and (building_menu.hit_key(at).is_empty() or world.visitor_hit(at,true)):
		family.request()
		return
	for i in model.built_count():
		if model.reward_pending(i) and (world.reward_marker_rect(i).grow(6).has_point(at) or building_menu.hit_key(at)==model.home_key(i)):claim_home(i);return
	if is_instance_valid(building_menu):
		if building_menu.show_at(screen_point):return
		if building_menu.visible:building_menu.close();return
	for n in model.nodes():
		if world.exhausted(n):continue
		var point:=DemoConfig.point(n.position)
		if world.resource_hit(n,at):
			if world.exhausted(n):toast("이 자원은 모두 채집했어요");return
			if not task.is_empty():
				navigation.start("gather",n.id,world.gather_stand(point,n.kind));return
			navigation.cancel()
			if world.player.position.distance_to(point)<=float(DemoConfig.get_data().interact_radius):
				if n.kind=="wood":
					# The approved axe swing reaches the trunk from the existing side stance.
					var stand:=world.gather_stand(point,n.kind)
					if stand.is_finite() and world.player.position.distance_to(stand)>14 and navigation.start("gather",n.id,stand,0,[],true):return
				gather_action(n.id)
			else:navigation.start("gather",n.id,world.gather_stand(point,n.kind))
			return
	# Building images own their taps even after their reward has been claimed.
	for prop in world.environment_props:
		if prop.kind=="hut" and prop.visible and Rect2(prop.position-Vector2(170,245),Vector2(340,260)).has_point(at):return
	cancel_build_preview()
	navigation.start("move","",at)

func focus_objective() -> void:
	if gestures.blocked or modal: return
	if (model.built_count()>=DemoConfig.MAX_RESIDENT_HOMES):
		quest_details();return
	guide_current_quest()

func guide_gather(kind:String)->void:
	if ResourceStorage.room(model,kind)<=0:
		toast("저장 공간이 가득 찼어요.")
		return
	var nearest:=Vector2.INF
	for node in model.nodes():
		if node.kind!=kind or not model.can_gather_active_node(node,"hero"):continue
		var spot:=DemoConfig.point(node.position)
		if world.player.position.distance_squared_to(spot)>=world.player.position.distance_squared_to(nearest):continue
		if navigation.plan_route(world.gather_stand(spot,kind,true),[]).is_empty():continue
		nearest=spot
	if nearest.is_finite():tutorial.track_point(nearest-Vector2(0,64 if kind=="wood" else 28))
	else:toast("채집할 자원이 다시 생기면 모을 수 있어요.")

func guide_current_quest() -> void:
	if screen!="play" or modal or world_map_open or map_transition_active or choosing_plot or not application_active:return
	if not task.is_empty():return
	if building_menu.visible:building_menu.close()
	var step:=FirstQuests.current(model.state)
	if step<0:
		if FirstQuests.on_path(model.state) and FirstQuests.hunt_ready(model.state):
			menu_expanded=true
			apply_menu_state()
			tutorial.hunt_invite_done=false
			tutorial.hunt_invite_clock=0.
		else:track_village_guide(FirstQuests.display(model.state))
		return
	var id:String=FirstQuests.IDS[step]
	if id in ["hero_wood","hero_stone"]:
		if tutorial.active():
			for node in model.nodes():
				if node.id==tutorial.target_id:
					tutorial.frame_site(DemoConfig.point(node.position)-Vector2(0,66 if step==0 else 32))
					return
			tutorial.retry_in=0.
		else:guide_gather(FirstQuests.INTRO_KINDS[step])
		return
	if id in ["first_home","first_farm","chief_built","chief_upgrade"]:
		var kind:String={"first_home":"hut","first_farm":"farm"}.get(id,"chief")
		for job in model.construction_jobs():
			if job.kind==kind:
				tutorial.track_point(DemoConfig.point(job.position))
				return
		if not model.state.has("chief_upgrade") and model.builder_available():
			var price:=model.chief_upgrade_cost() if id=="chief_upgrade" else model.building_cost(kind,1)
			for material in ["wood","stone"]:
				if model.state[material]<price.get(material,0):
					guide_gather(material)
					return
		match id:
			"chief_built":
				menu_expanded=true
				apply_menu_state()
				tutorial.track_control(build_button)
			"chief_upgrade":
				tutorial.track_site("chief")
			_:guide_action({"action":"build","key":kind})
	elif id=="first_resident":
		if model.family_available():
			family.focus_visitors()
			if family.first_neighbor():
				family.request()
			else:tutorial.track_control(family.bubble)
		else:
			tutorial.track_point(model.home_position(0))
			toast("새 이웃이 도착하면 맞이해 주세요.")
	elif id=="first_farmer":
		var key:=FirstQuests.field_key(model.state)
		if not key.is_empty() and not tutorial.offer_farmer(key):resident_panel.show_building(key)

func track_village_guide(index:int)->void:
	if screen!="play" or modal or world_map_open or map_transition_active or choosing_plot or not application_active:return
	var guide=FirstQuests.Guide
	if index<guide.START or index>=guide.START+guide.STEPS.size():return
	if not guide.active(model.state) or guide.STEPS[index-guide.START].id in model.state.get(guide.DONE,[]):return
	guide_action(guide.route(model,index))

func guide_store(kind:String)->void:
	var guide=FirstQuests.Guide
	var where:=FirstQuests.Guide.site(model,kind)
	guide_action(guide.target("site","",where) if where!="" else guide.facility(model,kind))

func guide_action(go:Dictionary)->void:
	if screen!="play" or modal or world_map_open or map_transition_active or choosing_plot or not application_active:return
	var kind:String=go.key
	if building_menu.visible:building_menu.close()
	if build_side.visible:build_side.hide()
	match go.action:
		"hunt":guide_hunt()
		"hero":open_hero_level_up()
		"people":resident_panel.show_summary()
		"assign":resident_panel.show_building(kind)
		"visit":family.focus_visitors()
		"era":
			if model.era_ready() and model.era_phase() in ["cards","intro"]:show_era(model.era_phase())
		"site":tutorial.track_site(kind)
		"job":
			for job in model.construction_jobs():
				if job.uid==kind:tutorial.track_point(DemoConfig.point(job.position));return
		"gather":guide_gather(kind)
		"build":
			if model.chief_level()==0 or first_construction_locked():return
			close_craft_menu()
			first_book.open_for(kind)

func quest_details() -> void:
	QuestScreen.new(self).open()

func pause_game() -> void:
	cancel_task()
	if is_instance_valid(world):model.save_position(world.player.position)
	show_game_settings()

func return_to_start_settings() -> void:
	if screen == "title":
		close_modal()
		return
	_go_to_title_from_village()


func show_game_settings() -> void:
	preload("res://scripts/game_settings_menu.gd").open(self)
	enable_settings_backdrop()

func show_combat_effect_settings(return_action := Callable()) -> void:
	preload("res://scripts/game_settings_menu.gd").open_combat_effects(self, return_action)

func battle_effect_level() -> int:
	return clampi(int(settings.get_value("app", "battle_effects", 0)), 0, 2)

func set_battle_effect_level(level: int) -> void:
	var previous := battle_effect_level()
	if level == previous:
		return
	settings.set_value("app", "battle_effects", level)
	if settings.save(prefs_path) != OK:
		settings.set_value("app", "battle_effects", previous)
		toast("이펙트 설정을 저장하지 못했어요.")

func show_development_settings()->void:
	DevelopmentSettings.open(self)
	enable_settings_backdrop()

func show_lab_notice() -> void:
	if screen == "play" and not modal and application_active:
		if not is_instance_valid(world) or world_map_open or map_transition_active:return
		world.clay_enabled=not world.clay_enabled
		world.update_ground_look()
		var lab=stage.get_node_or_null("LabEntry")
		if not is_instance_valid(lab):return
		var caption=lab.get_node_or_null("GroundHint")
		if caption:
			lab.remove_child(caption)
			caption.queue_free()
		caption=Label.new()
		caption.name="GroundHint"
		caption.text="황토" if world.clay_enabled else "기존 잔디"
		caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		caption.add_theme_font_size_override("font_size",13)
		caption.add_theme_color_override("font_color",Color("ffefce"))
		var bg=StyleBoxFlat.new()
		bg.bg_color=Color("122522eb")
		bg.set_corner_radius_all(12)
		bg.border_color=Color("d6ab63")
		bg.set_border_width_all(1)
		caption.add_theme_stylebox_override("normal",bg)
		caption.position=Vector2(-82,11)
		caption.size=Vector2(78,26)
		lab.add_child(caption)
		var fx=caption.create_tween()
		fx.tween_interval(.76)
		fx.tween_property(caption,"modulate:a",0.,.22)
		fx.tween_callback(caption.queue_free)

func add_lab_entry(at: Vector2) -> void:
	var lab := button(stage, "", show_lab_notice, false, "", "")
	lab.name = "LabEntry"
	lab.set_meta("semantic_text", "실험실")
	picture(lab, preload("res://assets/ui/d0031/lab-flask.png"), Rect2(8, 8, 32, 32))
	lab.custom_minimum_size = Vector2.ZERO
	lab.position = at
	lab.size = Vector2(48, 48)
	lab.scale = Vector2.ONE
	lab.z_index = 36
	var box := StyleBoxTexture.new()
	box.texture = preload("res://assets/ui/d0060/round-silver.svg")
	for state in ["normal", "hover", "pressed", "focus"]:
		lab.add_theme_stylebox_override(state, box)

func set_quest_preview_enabled(enabled: bool) -> void:
	var previous := quest_preview_enabled
	settings.set_value("development","quest_hold_preview",enabled)
	if settings.save(prefs_path) != OK:
		settings.set_value("development","quest_hold_preview",previous)
		show_error("퀘스트 샘플 설정을 저장하지 못했습니다.")
		return
	quest_preview_enabled = enabled

func debug_shortcut_visible() -> bool:
	return settings.get_value("development","performance_shortcut",true)

func set_debug_shortcut_visible(enabled:bool) -> void:
	var previous:=debug_shortcut_visible()
	settings.set_value("development","performance_shortcut",enabled)
	if settings.save(prefs_path)!=OK:
		settings.set_value("development","performance_shortcut",previous)
		show_error("디버그 버튼 표시 설정을 저장하지 못했습니다.")
	update_debug_shortcut()

func update_debug_shortcut() -> void:
	if not is_instance_valid(debug_shortcut):return
	var active:=PerformanceDiagnostics.enabled(settings) or PerformanceDiagnostics.hud_enabled(settings)
	debug_shortcut.visible=debug_shortcut_visible()
	var semantic_label := "성능 로그·HUD 끄기" if active else "성능 로그·HUD 켜기"
	debug_shortcut.set_meta("semantic_text",semantic_label)
	debug_shortcut_icon.modulate=Color("92eea8") if active else Color("a2a6ad")

func toggle_performance_debug() -> void:
	if modal or world_map_open or map_transition_active:return
	var old_logs:=PerformanceDiagnostics.enabled(settings)
	var old_hud:=PerformanceDiagnostics.hud_enabled(settings)
	var enabled:=not (old_logs or old_hud)
	settings.set_value("development","performance_diagnostics",enabled)
	settings.set_value("development","performance_hud",enabled)
	if settings.save(prefs_path)!=OK:
		settings.set_value("development","performance_diagnostics",old_logs)
		settings.set_value("development","performance_hud",old_hud)
		show_error("성능 진단 설정을 저장하지 못했습니다.")
		return
	if is_instance_valid(performance_hud):performance_hud.visible=enabled
	update_debug_shortcut()

func set_performance_hud(enabled:bool)->void:
	var previous:=PerformanceDiagnostics.hud_enabled(settings)
	settings.set_value("development","performance_hud",enabled)
	if settings.save(prefs_path)!=OK:
		settings.set_value("development","performance_hud",previous)
		show_error("성능 HUD 설정을 저장하지 못했습니다.")
		return
	if is_instance_valid(performance_hud):performance_hud.visible=enabled
	update_debug_shortcut()

func confirm_delete_performance_logs() -> void:
	var logs:=PerformanceDiagnostics.log_summary()
	preload("res://scripts/village_details.gd").confirm(self,"진단 로그 삭제","진단 로그 %d개(%s)를 삭제해요."%[logs.count,String.humanize_size(logs.bytes)],"기록 기능이 켜져 있으면 새 로그가 쌓여요.","로그 삭제",show_development_settings,delete_performance_logs)

func delete_performance_logs() -> void:
	var failed:=performance_diagnostics.delete_logs()
	show_development_settings()
	if failed>0:toast("로그 %d개를 삭제하지 못했습니다."%failed)

func export_performance_logs()->void:
	var zip:=performance_diagnostics.export_zip()
	if zip.is_empty():
		show_error("내보낼 진단 기록이 없거나 ZIP을 만들지 못했습니다.")
		return
	var destination:=ProjectSettings.globalize_path(zip)
	if OS.has_feature("android"):
		if not village_alerts or not village_alerts.save_diagnostic_zip(destination,zip.get_file()):
			show_error("다운로드 폴더에 저장하지 못했습니다. 최신 APK와 Android 10 이상이 필요합니다.")
			return
		destination="다운로드/"+zip.get_file()
	story_prompt("diagnostic","진단 기록 저장 완료",destination,[{"text":"확인","action":show_development_settings}])

func set_performance_diagnostics(enabled:bool)->void:
	var previous:=PerformanceDiagnostics.enabled(settings)
	settings.set_value("development","performance_diagnostics",enabled)
	if settings.save(prefs_path)!=OK:
		settings.set_value("development","performance_diagnostics",previous)
		show_error("성능 진단 설정을 저장하지 못했습니다.")
	update_debug_shortcut()

func confirm_hero_growth_reset(return_action := Callable()) -> void:
	if model.state.is_empty(): return
	var back: Callable = return_action if return_action.is_valid() else show_development_settings
	preload("res://scripts/village_details.gd").confirm(self,"영웅 성장 초기화","모든 영웅이 Lv.1, 경험치 0으로 돌아가요.\n사용한 고기는 돌려받을 수 없어요.","보유 영웅과 사냥 진행은 유지돼요.","레벨 초기화",back,_reset_hero_growth.bind(back))

func _reset_hero_growth(return_action: Callable) -> void:
	if not model.reset_hero_growth():
		show_error("캐릭터 레벨을 초기화하지 못했습니다.")
		return
	return_action.call()
	toast("캐릭터 레벨과 경험치를 초기화했습니다.")

func confirm_progress_reset()->void:
	preload("res://scripts/village_details.gd").confirm(self,"진행 초기화","진행 기록과 자원이 모두 지워져요.\n삭제한 기록은 복구할 수 없어요.","게임 설정과 디버그 설정은 유지돼요.","진행 초기화",show_development_settings,reset_progress)

func reset_progress()->void:
	await reset_journey(false)

func reset_journey(full:bool)->void:
	if preparing_intro_world:await intro_world_prepared
	# Save the live switches before erasing progress, including the empty-title retry case.
	var original:=settings.encode_to_text()
	if not model.state.is_empty():
		settings.set_value("development","reset_debug_settings",model.reset_debug_settings())
	if settings.has_section("journal"):settings.erase_section("journal")
	if full:
		for section in ["era253","guide","chapter_record","codex"]:
			if settings.has_section(section):settings.erase_section(section)
		if settings.has_section_key("app","welcomed"):settings.erase_section_key("app","welcomed")
	if settings.save(prefs_path)!=OK:
		settings.clear()
		settings.parse(original)
		show_error("기존 설정을 저장하지 못해 초기화를 중단했어요.")
		return
	if not model.store.erase_progress():
		settings.clear()
		settings.parse(original)
		if settings.save(prefs_path)!=OK:show_error("초기화 전 설정을 복구하지 못했어요.")
		else:show_error(model.store.message)
		return
	hunt_retry_route=-1
	tutorial_choice_made=false
	skip_tutorial=false
	if full:hero_invite_seen=false
	discard_prepared_intro_world()
	cancel_task()
	model.state.clear()
	if village_alerts:village_alerts.sync()
	if is_instance_valid(world):remove_child(world);world.queue_free();world=null
	close_modal();show_screen("title")

func confirm_development_reset()->void:
	preload("res://scripts/village_details.gd").confirm(self,"게임 전체 초기화","진행 기록과 자원, 시청·안내 기록을 지워요.\n삭제한 기록은 복구할 수 없어요.","게임 설정과 디버그 설정은 유지돼요.","완전 초기화",show_development_settings,full_reset)

func show_sound_settings(return_action := Callable()) -> void:
	SoundSettings.open(self, return_action)
	enable_settings_backdrop()

func set_audio_preference(key: String, value: Variant) -> bool:
	var previous: Variant = settings.get_value("app", key) if settings.has_section_key("app", key) else null
	settings.set_value("app", key, value)
	if settings.save(prefs_path) != OK:
		if previous == null:settings.erase_section_key("app", key)
		else:settings.set_value("app", key, previous)
		show_error("소리 설정을 저장하지 못했습니다.")
		return false
	sync_audio()
	update_title_sound()
	return true

func show_about() -> void:
	preload("res://scripts/village_details.gd").guide(self)

func story_prompt(kind:String,title:String,body:String,actions:Array,compact:=false,preserve_work:=false,brief:=false,panel_size:=Vector2.ZERO,confirmation:=false)->ScrollContainer:
	return show_modal(title,body,actions,compact,preserve_work,brief,panel_size,confirmation,false,"popup_open","",kind)

func modal_depth() -> int:
	if screen in ["hunt","hunt_select"]:return 3100
	return 80 if screen=="play" else 50

func _open_modal_layer(dismiss: Callable, compact: bool, preserve_work: bool, opening_cue: String, story_kind: String) -> void:
	if is_instance_valid(region_selection):region_selection.cancel_input()
	if gestures: gestures.clear()
	if is_instance_valid(joystick): joystick.clear()
	if not preserve_work:cancel_task()
	if is_instance_valid(world):
		world.player.settle_pan(false)
		world.player.direction = Vector2.ZERO
		world.player.presentation_paused = true
	if is_instance_valid(overlay):
		if overlay.has_meta("restore_stage_visibility") and is_instance_valid(stage):stage.visible=overlay.get_meta("restore_stage_visibility")
		retire_modal(overlay)
	modal = true
	sync_audio()
	popup_sound_revision += 1
	if story_kind.is_empty():
		if not opening_cue.is_empty():audio.cue(opening_cue)
	else:
		audio.cue("prompt_warn" if story_kind in ["intro","new","save"] else "prompt_page" if story_kind in ["museum","record"] else "prompt_open")
	overlay = Control.new();overlay.z_index=modal_depth()
	overlay.set_meta("fade_modal",true)
	overlay.modulate.a = 0.0
	ui.add_child(overlay)
	var fade_in := overlay.create_tween()
	fade_in.tween_property(overlay,"modulate:a",1.0,.15)
	overlay.set_meta("modal_fade_in",fade_in)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ModalBackdrop.new();shade.name="ModalBackdrop";shade.dismiss=dismiss
	shade.color = Color(0,0,0,0.18 if compact else 0.55)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func show_modal(title: String, body: String, actions: Array, compact: bool = false, preserve_work:bool=false, brief:bool=false, panel_size:Vector2=Vector2.ZERO,confirmation:bool=false,custom_panel:=false, opening_cue := "popup_open", stone_format := "",story_kind: String="") -> ScrollContainer:
	var dismiss:Callable=actions[0].action if confirmation and actions.size()>1 else close_modal
	var displayed_actions:Array=[actions[-1]] if confirmation and not actions.is_empty() else actions
	_open_modal_layer(dismiss, compact, preserve_work, opening_cue, story_kind)
	if not story_kind.is_empty():
		return preload("res://scripts/story_dialog.gd").new().open(self,story_kind,title,body,actions,dismiss)
	var width := minf(300 if brief else 390 if compact else 680,w-safe.x*2)
	var height := minf(h-safe.y*2,220 if brief else 290 if compact else 500)
	if panel_size!=Vector2.ZERO:
		width=minf(panel_size.x,w-safe.x*2)
		height=minf(panel_size.y,h-safe.y*2)
	var at := Vector2(w-safe.x-width,safe.y) if compact and not brief else Vector2((w-width)/2,(h-height)/2)
	var p := box(overlay,Rect2(at,Vector2(width,height)))
	var finish := "wood" if stone_format.is_empty() else "stone"
	if not custom_panel:
		p.shared_shell = SharedPopupArt.shell(finish,stone_format if finish=="stone" else "s" if height<=320 else "m")
		p.queue_redraw()
	if not custom_panel:animate_popup(p)
	var v := column(p,8 if brief else 12)
	var header:=HBoxContainer.new();header.name="ModalHeader";header.add_theme_constant_override("separation",10);v.add_child(header)
	var modal_title:=label(header,title,20 if brief else 28,Color("47240e"));modal_title.add_theme_font_override("font",FigmaArt.TITLE);modal_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;modal_title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	SharedPopupArt.header_title(modal_title)
	var close := HudButtons.create_modal_close(header,dismiss,"ModalClose")
	if not custom_panel and finish=="wood": SharedPopupArt.close_icon(close)
	var scroll:ScrollContainer = DevelopmentSettingsScroll.new() if title in ["개발 설정","전체 주민 배분","일 선택","주민 배정","미배정 주민 선택"] or title.ends_with(" · 주민 배정") else ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	SharedPopupArt.style_scroll(scroll,finish=="stone")
	v.add_child(scroll)
	if not body.is_empty():
		paragraph(scroll,body,16 if brief else 20)
	var footer := MarginContainer.new()
	var button_width := 176.0 if finish=="stone" else 137.0
	var available_width := SharedPopupArt.content_rect(Vector2(width,height)).size.x
	footer.visible = not displayed_actions.is_empty()
	v.add_child(footer)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	row.alignment = BoxContainer.ALIGNMENT_END
	footer.add_child(row)
	row.name="ModalActions"
	for a in displayed_actions:
		var b := button(row,a.text,a.action,a.get("primary",false))
		b.disabled=a.get("disabled",false)
		for state in ["normal","hover","pressed","disabled","focus"]:b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		for color_key in ["font_color","font_hover_color","font_pressed_color","font_disabled_color"]:b.add_theme_color_override(color_key,Color("47240e"))
		b.add_theme_font_override("font",FigmaArt.BODY)
		var color: String = a.get("color","gold" if a.get("primary",false) or displayed_actions.size()==1 else "silver" if finish=="stone" else "gray")
		SharedPopupArt.button_style(b,finish,color)
		b.custom_minimum_size.x = minf(button_width,(available_width-12*maxi(0,displayed_actions.size()-1))/maxi(1,displayed_actions.size()))
		b.custom_minimum_size.y = 44.0 if finish=="stone" or brief else SharedPopupArt.WOOD_ACTION_HEIGHT
		b.add_theme_font_size_override("font_size",17)
	return scroll

func animate_popup(panel: Control, center := Vector2.INF) -> void:
	if reduced_ui_motion(): return
	var final_scale := panel.scale
	var pivot := center if center.is_finite() else panel.size*.5
	panel.position += (pivot-panel.pivot_offset)*(final_scale-Vector2.ONE)
	panel.pivot_offset=pivot
	panel.scale=final_scale*.94
	var opening := panel.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	opening.tween_property(panel,"scale",final_scale*1.03,.13)
	opening.tween_property(panel,"scale",final_scale,.07)
	panel.set_meta("popup_opening",opening)

func stop_popup_openings(root: Control) -> void:
	for panel in root.find_children("*","Control",true,false):
		if panel.has_meta("popup_opening"):
			var opening: Tween = panel.get_meta("popup_opening")
			if opening.is_valid():opening.kill()

func show_character_guide(title:String,body:String,after:Callable=Callable(),play_sound:=true,village_step:int=-2)->void:
	if overlay is CharacterGuide:
		overlay.enqueue(title,body,after)
		return
	# Informational overlay: no save mutation, reward or action cancellation.
	close_modal()
	if gestures:gestures.clear()
	if is_instance_valid(world):
		world.player.direction=Vector2.ZERO
		world.player.presentation_paused=true
	modal=true;toast_time=0
	if village_step>=-1 and village_step<=5:
		overlay=preload("res://scripts/village_story.gd").new(self,title,body)
		overlay.village_step=village_step
	else:
		overlay=CharacterGuide.new(self,title,body)
	overlay.z_index=modal_depth();ui.add_child(overlay);sync_audio()
	if after.is_valid():overlay.completions.append(after)
	if play_sound:
		if village_step==-2:audio.cue("guide_open")
		else:audio.story_cue(["welcome","timber","rock","home","welcome","settled","welcome"][village_step+1])

func close_modal(play_guide_sound := true) -> void:
	if is_instance_valid(building_workflow):building_workflow.confirmation_target=-1
	demolition_key=""
	if is_instance_valid(overlay):
		if overlay is CharacterGuide and play_guide_sound and not overlay.has_meta("story_reward"): audio.cue("guide_dismiss")
		if overlay.has_meta("fade_modal"):
			popup_sound_revision += 1
			if overlay.has_meta("prompt_card"):
				if not overlay.has_meta("prompt_answered"):audio.cue("prompt_close")
			else:
				audio.cue("bag_close" if overlay.has_meta("full_screen_bag") else "popup_close")
		if overlay.has_meta("restore_stage_visibility") and is_instance_valid(stage):stage.visible=overlay.get_meta("restore_stage_visibility")
		retire_modal(overlay)
	overlay = null
	modal = is_instance_valid(gate) and not gate.closing
	if is_instance_valid(joystick): joystick.clear()
	if is_instance_valid(world): world.player.presentation_paused = not application_active
	if screen == "intro" and hunt_intro_pending:
		sync_intro_player_pause()
	if is_instance_valid(relic_codex):
		relic_codex.sync_record_playback()
	sync_audio()

func retire_modal(closing: Control) -> void:
	if closing.has_meta("story_exit") and not reduced_ui_motion():
		closing.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_DISABLED
		closing.set_process(false)
		closing.z_index=modal_depth()-1
		var farewell:=closing.create_tween().set_parallel(true)
		farewell.tween_property(closing,"modulate:a",0.,.16).set_delay(.08)
		farewell.tween_property(closing.layout,"position:y",closing.layout.position.y+14.,.16).set_delay(.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		farewell.chain().tween_callback(closing.queue_free)
		return
	stop_popup_openings(closing)
	if closing.has_meta("fade_modal"):
		var fade_in: Tween = closing.get_meta("modal_fade_in")
		if fade_in.is_valid():fade_in.kill()
		closing.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		closing.process_mode = Node.PROCESS_MODE_DISABLED
		closing.z_index = modal_depth()-1
		var fade := closing.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		if closing.has_meta("prompt_card") and not reduced_ui_motion():
			var target:=closing.get_node_or_null("StoryPanel")
			if target==null:target=closing.get_node_or_null("UpdateNotesPanel")
			if target is Control:
				fade.set_parallel(true)
				fade.tween_property(target,"position:y",target.position.y+8.,.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				fade.tween_property(target,"scale",target.scale*.974,.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			fade.tween_property(closing,"modulate:a",0.,.17).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			fade.chain()
		else:
			fade.tween_property(closing,"modulate:a",0.0,.12)
		fade.tween_callback(closing.queue_free)
	else:
		ui.remove_child(closing)
		closing.queue_free()

func sync_audio() -> void:
	var sound: bool = settings.get_value("app", "sound", true)
	SoundSettings.apply(settings,screen=="hunt")
	sync_intro_music()
	if not is_instance_valid(audio):return
	var closing_film := screen=="hunt" and is_instance_valid(hunt) and is_instance_valid(hunt.chapter_closing)
	var forest_film := screen=="hunt_select" and stage.has_node("HuntStageSelection/ChapterPreview/ForestFilm")
	var hunt_music := "hunt_preparation" if screen=="hunt_select" and not forest_film else ""
	var hunt_popup := false
	if screen == "hunt" and is_instance_valid(hunt):
		if hunt.result_shown:
			hunt_music = DemoSoundscape.HUNT_RESULT_SCENE
		elif hunt.battle_music_started:
			hunt_music = "hunt_battle"
		elif not hunt.chapter_record_entry:
			hunt_music = "hunt_preparation"
		hunt.sync_chapter_record_audio()
		hunt_popup = is_instance_valid(hunt.exit_popup)
	audio.configure(sound, application_active, screen == "play",
		modal or hunt_popup, screen == "region", false, "" if closing_film or is_instance_valid(record_credits) else hunt_music, world_map_open)
	if is_instance_valid(history_view) or is_instance_valid(era_view) or closing_film or is_instance_valid(record_credits) or forest_film or screen in ["intro","title"]:
		# Do not leave a title/region crossfade audible beneath the authored intro.
		for player in audio.scene_music_players.values():player.stop()
		audio.bgm.stop()

func toast(message: String, seconds: float = 3.0) -> void:
	if is_instance_valid(toast_label): toast_label.text = message
	toast_time = seconds

func show_error(message: String) -> void:
	call_deferred("display_error",message)

func display_error(message: String) -> void:
	cancel_task()
	story_prompt("save","저장 확인",message+"\n저장 공간을 확인한 뒤 다시 시도해 주세요.",[{"text":"확인","action":close_modal}])

func guide_hunt()->void:
	var cleared:Dictionary=model.state.get("hunt_ch1_completed",{})
	for i in range(1,41):
		if not cleared.get(HUNT_CHAPTER_ONE.ALL_KEYS[i-1],false):
			open_hunt(HUNT_CHAPTER_ONE.route_id(i))
			return
	open_hunt()

func open_hunt(guide_stage:int=-1) -> void:
	if menu_stage()<MENU_AT["사냥"]:return
	if hunt_preparing or screen!="play" or modal or world_map_open or map_transition_active or village_entry_active() or tutorial.active():
		return
	cancel_task()
	gestures.clear()
	world.player.direction = Vector2.ZERO
	restore_last_hunt_stage()
	if guide_stage>0 and hunt_stage_is_unlocked(guide_stage):
		hunt_stage=guide_stage
		hunt_prey_id=_hunt_lead_species(guide_stage)
	if chapter_one_story_number(hunt_stage)==1 and not model.state.get(HUNT_CHAPTER_ONE.INTRO_SEEN_KEY,true) and not model.state.get("hunt_ch1_completed",{}).get("ch1-01",false):
		intro_to_selection=true
		hunt_intro_pending=true
		cover_intro(prepare_intro,true)
		return
	show_screen("hunt_select")

func saved_hunt_stage() -> int:
	var fallback := HUNT_CHAPTER_ONE.route_id(1)
	var raw:Variant = model.state.get(HUNT_LAST_STAGE_KEY,fallback)
	if not (raw is int or raw is float) or not is_finite(float(raw)) or float(raw) != floorf(float(raw)):
		return fallback
	var id := int(raw)
	return id if hunt_stage_is_unlocked(id) else fallback

func restore_last_hunt_stage() -> void:
	var restored := saved_hunt_stage()
	if restored != hunt_stage:
		hunt_preloader.set_paths(PackedStringArray())
		hunt_background_age = 0.0
	hunt_stage = restored
	hunt_prey_id = _hunt_lead_species(restored)

func remember_hunt_setup() -> bool:
	if has_meta("stone_run"):return true
	# Save setup only: never persist combat HP/SP, clocks, casts or outcome.
	# Codex replay and the hidden parry layout probe must not change this state.
	if model.state.is_empty(): return true
	if screen == "hunt" and is_instance_valid(hunt) and hunt.chapter_record_entry: return true
	if not hunt_stage_is_unlocked(hunt_stage): return true
	var next:Dictionary = model.state.duplicate(true)
	next[HUNT_LAST_STAGE_KEY] = hunt_stage
	if screen == "hunt" and is_instance_valid(hunt):
		var raw:Variant = next.get(hunt.FORMATION_SAVE_KEY,{})
		var cells:Dictionary = raw.duplicate() if raw is Dictionary else {}
		for i in hunt.prep_ally_indices:
			cells[hunt.FORMATION_HERO_IDS[i]] = hunt.assigned_cells[i]
		next[hunt.FORMATION_SAVE_KEY] = cells
	if next == model.state: return true
	if not model.commit(next): return false
	if screen == "hunt" and is_instance_valid(hunt): hunt.formation_changed = false
	return true

func hunt_preparation_paths(stage_id: int, party_override: Array = []) -> PackedStringArray:
	# Queue the selector before the heavier combat scripts, independently of their dependencies.
	# Request shared art before the screen script resolves the same dependencies serially.
	var paths := PackedStringArray([
		HUNT_SELECTION_PATH,
		"res://assets/ui/hunting-formation/clearing-meadow-1.png",
		"res://assets/ui/ch01-hill/01-meadow.png",
		"res://assets/ui/death-preview/ally-angel-common.png",
		"res://assets/ui/death-preview/ally-tombstone.png",
		"res://assets/ui/duel-hud/boar-selector.png",
		"res://assets/ui/hunting-combat/png/common/deer-approved.png",
		"res://assets/ui/result-00121/defeat-aura-10fps.png",
		"res://assets/environment/rock-v018.png",
	])
	paths.append(HUNT_SCREEN_PATH)
	var story := chapter_one_story_number(stage_id)
	if story > 0:
		# Keep the campaign backend in the existing threaded warm queue, not the VS callback.
		if story>=2 or HUNT_FORMATION.free_selection(story,chapter_one_story_completions()):
			paths.append("res://scripts/hunt_duel_local_squad.gd")
		for species: String in HUNT_CHAPTER_ONE.encounter(story).prey:
			var path := HUNT_PREY_PROFILE.model_path(species)
			if not paths.has(path):paths.append(path)
	else:
		paths.append(HUNT_PREY_PROFILE.model_path(_hunt_lead_species(stage_id)))
	# Include scripted arrivals even when their preparation slot is hidden.
	var party: Array = HUNT_CHAPTER_ONE.encounter(story).party if story > 0 else HUNT_CHAPTER_ONE.TEAM
	if HUNT_FORMATION.free_selection(story,chapter_one_story_completions()):
		var available:Array=[]
		for id in HUNT_FORMATION.HEROES:
			if HeroGrowth.owns(model.state,id):available.append(id)
		party=party_override if HUNT_FORMATION.valid(party_override,available) else HUNT_FORMATION.active_party(model.state,available)
	for id in party:
		if HUNT_PREP_MODELS.has(id):paths.append_array(HUNT_PREP_MODELS[id])
	paths.append_array(HUNT_GUEST.preparation_paths(party))
	var lead := _hunt_lead_species(stage_id)
	paths.append_array(HUNT_READINESS_ART.preparation_paths(lead != "adult"))
	return paths


# These short image sequences previously opened hundreds of files in _ready.
# The fight still owns validation, playback and the synchronous cold fallback.
var hunt_effect_paths: Dictionary = {}

func _queue_hunt_resources(paths:PackedStringArray) -> void:
	const Dome = preload("res://scripts/hunt_han_3sp_ground.gd")
	const Shield = preload("res://scripts/hunt_uram_3sp_combined.gd")
	const Silver = preload("res://scripts/saebom_rally_silver_vfx.gd")
	if hunt_effect_paths.is_empty():
		for sequence in [
			["han","res://assets/effects/duel-2sp-authored/han_2sp_impact_%02d.png",11],
			["han","res://assets/effects/duel-3sp-authored/hangyeol/192/han_chain_impact_%02d.png",21],
			["han",Dome.FRAME_PATH,Dome.FRAME_COUNT],
			["uram",Shield.PATH,Shield.FRAME_COUNT],
			["saebom",Silver.FRAME_FOLDER+"saebom_buff_silver_%03d.png",Silver.FRAME_COUNT],
		]:
			var frames: PackedStringArray = hunt_effect_paths.get(sequence[0],PackedStringArray())
			for i in sequence[2]:frames.append(sequence[1]%i)
			hunt_effect_paths[sequence[0]]=frames
	var effects := PackedStringArray()
	# Use the same roster as model preloading, including scripted arrivals.
	for id in hunt_effect_paths:
		if paths.has(HUNT_PREP_MODELS[id][0]):
			effects.append_array(hunt_effect_paths[id])
	# Optional only: the result must never extend the entry progress gate.
	# Held with the current hunt manifest until eviction or memory pressure.
	effects.append_array(HUNT_PRELOADER.result_assets(reduced_ui_motion()))
	hunt_preloader.set_paths(paths,effects)
	# Only on confirmed entry. Browsing stones must never trigger GPU compilation.
	if hunt_preparing and paths.has(HUNT_GUEST.SOURCE_PATHS.bau):
		HUNT_GUEST.prime_totem(self)

func warm_hunt_resources(stage_id: int = -1) -> void:
	_queue_hunt_resources(hunt_preparation_paths(hunt_stage if stage_id < 0 else stage_id))



func _tick_background_hunt_warm(delta:float)->void:
	if screen!="play" or not application_active or modal or hunt_preparing or hunt_background_suppressed:return
	if not is_instance_valid(world) or model.state.is_empty() or village_entry_active():return
	if not hunt_preloader.wanted.is_empty():
		# Keep quick round trips warm. Retire only the full combat pins after
		# settling in the village. The preloader still drains pending jobs.
		if hunt_preloader.background:return
		hunt_background_age+=maxf(0.,delta)
		if hunt_background_age<HUNT_RETURN_GRACE:return
	else:
		hunt_background_age+=maxf(0.,delta)
		if hunt_background_age<HUNT_BACKGROUND_DELAY:return
	var paths:=hunt_preparation_paths(hunt_stage)
	var index:=paths.find(HAN_DRIVER)
	if index>=0:paths.remove_at(index)
	hunt_preloader.set_paths(paths,PackedStringArray(),true)

func show_hunt_loading()->void:
	if is_instance_valid(hunt_loading):return
	var selector:=stage.get_node_or_null("HuntStageSelection")
	if is_instance_valid(selector):selector.set_information_loading(true)
	hunt_loading=HUNT_LOADING_UI.new()
	stage.add_child(hunt_loading)
	hunt_loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hunt_loading.sample(hunt_preloader.progress(),0.,application_active)

func close_hunt_loading()->void:
	if is_instance_valid(hunt_loading):
		hunt_loading.hide()
		hunt_loading.queue_free()
	hunt_loading=null
	if is_instance_valid(stage):
		var selector:=stage.get_node_or_null("HuntStageSelection")
		if is_instance_valid(selector):selector.set_information_loading(false)
	if is_instance_valid(hunt_preparation_input):
		hunt_preparation_input.hide();hunt_preparation_input.queue_free()
	hunt_preparation_input=null

# Temporary owner QA entry point. Never call the full save-reset path here.
func confirm_hunt_progress_reset(on_reset: Callable) -> void:
	if screen != "hunt_select" or hunt_preparing or modal or model.state.is_empty():
		return
	preload("res://scripts/village_details.gd").confirm(self,"사냥 진행 초기화","사냥 기록과 별, 해금한 단계가 모두 지워져요.\n다시 1-1부터 시작해요.","마을과 건물, 영웅과 장비, 자원 및 설정은 유지돼요.","사냥 초기화",close_modal,_reset_hunt_progress.bind(on_reset))

func _reset_hunt_progress(on_reset: Callable) -> void:
	if screen != "hunt_select" or hunt_preparing or not modal or model.state.is_empty():
		return
	var previous := hunt_recruitment_clears()
	var retained: Variant = model.state.get("hunt_ch1_recruited", [])
	var recruited: Array[String] = []
	for id in ["gahui","bau","dangun"]:
		if retained is Array and id in retained:recruited.append(id)
	for hero: String in [HUNT_CHAPTER_ONE.ALLY_URAM, HUNT_CHAPTER_ONE.ALLY_SAEBOM]:
		var join_key := "ch1-03" if hero == HUNT_CHAPTER_ONE.ALLY_URAM else "ch1-04"
		if previous.get(join_key, false) or (retained is Array and hero in retained):
			recruited.append(hero)
	var next := model.state.duplicate(true)
	if not recruited.is_empty():
		next["hunt_ch1_recruited"] = recruited
	next.erase(HUNT_LAST_STAGE_KEY)
	next.erase("hunt_formation_cells")
	next["hunt_cleared"] = 0
	next[HUNT_CHAPTER_ONE.CLEARS_KEY] = {}
	next.erase(HUNT_CHAPTER_ONE.BEST_STARS_KEY)
	next.erase(AUTO153.MANUAL_STARS)
	next.erase(AUTO153.KEY)
	next.erase(HUNT_CHAPTER_ONE.FIRST_BATTLE_STARTED_KEY)
	next[HUNT_CHAPTER_ONE.INTRO_SEEN_KEY] = false
	if not model.commit(next):
		show_error("사냥 진행을 초기화하지 못했습니다.")
		return
	hunt_retry_route=-1
	hunt_stage = HUNT_CHAPTER_ONE.route_id(1)
	hunt_prey_id = "forest"
	close_modal()
	if on_reset.is_valid():
		on_reset.call()


func prepare_selected_hunt() -> void:
	if screen == "hunt_select":
		_prepare_hunt_stage(hunt_stage)

func chapter_one_story_number(stage_id: int) -> int:
	return HUNT_CHAPTER_ONE.story_number(stage_id)

func forest_entry_unlocked() -> bool:
	# Eligibility is independent of whether a battle is implemented.
	return chapter_one_story_completions().get(HUNT_CHAPTER_ONE.STAGE_KEYS.back(),false) == true

func hunt_recruitment_clears() -> Dictionary:
	# Legacy stage counters unlock navigation, not characters the player never recruited.
	var raw: Variant = model.state.get(HUNT_CHAPTER_ONE.CLEARS_KEY, {})
	return raw if raw is Dictionary else {}


func chapter_one_story_completions() -> Dictionary:
	var raw: Variant = model.state.get(HUNT_CHAPTER_ONE.CLEARS_KEY, {})
	return HUNT_CHAPTER_ONE.completion_view(int(model.state.get("hunt_cleared", 0)), raw if raw is Dictionary else {})


func chapter_six_hint()->String:
	if chapter_six_lock().is_empty():return "제6장 해금  ·  단군왕검"
	if model.chief_level()<5:return "마을에서 촌장집을 Lv.5로 올려 주세요"
	if int(model.state.get("river_neighbor",0)) not in [1,2]:return "월드맵에서 이웃 마을 한 곳과 합류하세요"
	if not model.state.get("river_integrated",false):return "월드맵에서 강나루 마을을 통합하세요"
	return "사냥터에서 5-10을 클리어하세요"

func chapter_six_lock(_assuming_acceptance:=false)->String:
	if chapter_one_story_completions().get("ch6-01",false) or int(model.state.get("hunt_entered_chapter",1))>=6:return ""
	var missing:=PackedStringArray()
	if not chapter_one_story_completions().get("ch5-10",false):missing.append("5-10 승리")
	if model.chief_level()<5:missing.append("촌장집 Lv.5 완공")
	if int(model.state.get("river_neighbor",0)) not in [1,2]:missing.append("이웃 마을 합류")
	elif not model.state.get("river_integrated",false):
		missing.append("강나루 마을 통합")
	return "" if missing.is_empty() else "필요 조건  ·  "+" / ".join(missing)

func hunt_stage_is_unlocked(stage_id: int) -> bool:
	if stage_id>=141 and stage_id<=150 and model.era_phase()!="done":
		if model.state.has("era253"):return false
		# Preserve previously entered chapter routes on legacy saves.
		if int(model.state.get("hunt_entered_chapter",1))<5 and not model.state.get("hunt_ch1_completed",{}).get("ch5-01",false):return false
	if stage_id==151:return chapter_six_lock().is_empty()
	return HUNT_CHAPTER_ONE.is_unlocked(HUNT_CHAPTER_ONE.story_number(stage_id), chapter_one_story_completions())

func next_hunt_stage_id() -> int:
	if screen != "hunt" or not is_instance_valid(hunt) or not hunt.result_shown or hunt.rules.outcome != "win":
		return -1
	var story := chapter_one_story_number(hunt_stage)
	if story in [10,20,30,40,50]:return -1
	var next := HUNT_CHAPTER_ONE.route_id(story + 1) if story > 0 else -1
	return next if next >= 0 and hunt_stage_is_unlocked(next) else -1

func prepare_next_hunt() -> void:
	var next := next_hunt_stage_id()
	if next >= 0:
		_prepare_hunt_stage(next)

func continue_after_river()->void:
	if screen!="hunt" or hunt_stage!=150 or not is_instance_valid(hunt) or not hunt.result_shown or hunt.rules.outcome!="win":return
	if not chapter_one_story_completions().get("ch5-10",false):return
	if hunt_stage_is_unlocked(151):
		if not remember_hunt_setup():return
		hunt=null
		hunt_stage=151
		hunt_prey_id=_hunt_lead_species(151)
		show_screen("hunt_select")
		return
	leave_hunt_result_to_village()
	if screen!="play" or model.chief_level()<5:return
	var village_view:=stage
	await get_tree().process_frame
	if is_instance_valid(village_view) and stage==village_view and not world_map_open and can_switch_map():
		toggle_world_map()

func leave_hunt_result_to_village() -> void:
	if screen == "hunt":
		if not remember_hunt_setup(): return
		hunt = null
		hunt_prey_id = "forest"
		if is_instance_valid(world):
			show_screen("play")
		else:
			enter_game()

func _hunt_request_current(origin_view: Control, origin_screen: String, origin_stage: int, selected_stage: int) -> bool:
	return not hunt_preparation_cancelled and is_instance_valid(origin_view) and stage == origin_view and screen == origin_screen and origin_stage == hunt_stage and not modal and not world_map_open and hunt_stage_is_unlocked(selected_stage)

func _hunt_lead_species(stage_id: int) -> String:
	var story := chapter_one_story_number(stage_id)
	if story > 0:
		return HUNT_CHAPTER_ONE.encounter(story).prey[0]
	return ""

func _ensure_hunt_power_ui() -> void:
	if is_instance_valid(hunt_power_ui):
		return
	var power_layer := CanvasLayer.new()
	power_layer.layer = canvas.layer + 1
	add_child(power_layer)
	hunt_power_ui = HUNT_POWER_LOCK.new()
	hunt_power_ui.app = self
	hunt_power_ui.theme = ui.theme
	power_layer.add_child(hunt_power_ui)
	hunt_power_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func hunt_power_input_covered() -> bool:
	return hunt_auto.locked or (is_instance_valid(hunt_power_ui) and hunt_power_ui.configuring)


const AUTO153=preload("res://scripts/auto_mastery158.gd")
func hunt_auto_available(route:int)->bool:
	var n:=chapter_one_story_number(route)
	if not hunt_stage_is_unlocked(route) or n<1:return false
	var cleared:=chapter_one_story_completions()
	if n>50:return bool(cleared.get(_hunt_auto_stage_key(route),false))
	return HUNT_CHAPTER_ONE.is_unlocked(6,cleared) and (n>=6 or bool(cleared.get(_hunt_auto_stage_key(route),false)))

func open_hunt_power_settings() -> void:
	var key := _hunt_auto_stage_key(hunt_stage)
	if screen != "hunt_select" or modal or hunt_power_input_covered() or not hunt_auto_available(hunt_stage):
		return
	_ensure_hunt_power_ui()
	hunt_power_ui.open_settings(key)


func begin_hunt_power_lock(mode: int, count: int) -> void:
	if screen != "hunt_select" or not is_instance_valid(hunt_power_ui) or not hunt_power_ui.configuring:
		return
	var key := _hunt_auto_stage_key(hunt_stage)
	if key != hunt_power_ui.stage_key or not hunt_auto_available(hunt_stage) or hunt_preparing or modal:
		return
	if mode not in [HUNT_AUTOMATION.Mode.ADVANCE, HUNT_AUTOMATION.Mode.REPEAT]:
		return
	if count < 1 or count > mini(HUNT_AUTOMATION.remaining_today(model.state, key), mini(HUNT_AUTOMATION.MAX_RUNS, int(model.state.get("grain", 0)) / HUNT_AUTOMATION.ENTRY_GRAIN)):
		return
	var next: Dictionary = model.state.duplicate(true)
	var plans: Dictionary = next.get("hunt_auto_settings", {}).duplicate(true)
	plans[key] = {"mode": mode, "count": count}
	next["hunt_auto_settings"] = plans
	if model.commit(next):
		hunt_power_ui.close_settings()
		if chapter_one_story_number(hunt_stage) in range(1,HUNT_CHAPTER_ONE.ALL_KEYS.size()+1):
			var destination:=hunt_stage
			await _prepare_hunt_stage(destination)
			if screen!="hunt" or hunt_stage!=destination or not is_instance_valid(hunt) or hunt.running:return
			hunt_auto.begin(mode,count)
			hunt_auto.handled_battle=0
			hunt_auto.pending_stage=destination
			hunt_power_ui.show_lock()
			_present_hunt_power_status()

func lock_hunt_screen() -> void:
	if not is_instance_valid(hunt) or not hunt.can_open_hunt_power_settings() or hunt_power_input_covered():
		return
	_ensure_hunt_power_ui()
	hunt.clear_hunt_power_input()
	var plans: Dictionary = model.state.get("hunt_auto_settings", {})
	var plan: Dictionary = plans.get(_hunt_auto_stage_key(hunt_stage), {})
	if hunt_auto_available(hunt_stage) and not plan.is_empty() and hunt_auto.remaining <= 0:
		hunt_auto.begin(int(plan.get("mode", 0)), int(plan.get("count", 1)))
	if hunt_auto.remaining > 0:
		hunt.enable_hunt_power_auto()
	hunt_auto.locked = true
	hunt_power_ui.show_lock()
	_present_hunt_power_status()


func unlock_hunt_power_lock() -> void:
	if hunt_preparing and hunt_auto.pending_stage >= 0:
		hunt_preparation_cancelled = true
	if is_instance_valid(hunt):hunt.cancel_timed_auto()
	hunt_auto.stop()
	hunt_auto.locked = false
	if is_instance_valid(hunt_power_ui):
		hunt_power_ui.hide_lock()
	if is_instance_valid(hunt):
		hunt.clear_hunt_power_input()


func _present_hunt_power_status() -> void:
	var story := chapter_one_story_number(hunt_stage)
	var status := ("절전 자동사냥 중" if hunt_auto.remaining > 0 else "화면 잠금 중") if hunt_auto.status.is_empty() else hunt_auto.status
	var phase := "사냥 중" if is_instance_valid(hunt) and hunt.running else "사냥 준비 중"
	if not hunt_auto.status.is_empty():
		phase = "자동사냥 종료"
	elif is_instance_valid(hunt) and hunt.result_shown:
		phase = "사냥 결과"
	if hunt_preparing and hunt_auto.pending_stage >= 0:
		story = chapter_one_story_number(hunt_auto.pending_stage)
		phase = "사냥 준비 중"
	if is_instance_valid(hunt) and hunt.running and hunt.auto_seconds>0 and hunt_auto.status.is_empty():
		status="자동사냥 Lv.%d  ·  %d%%  ·  %d초"%[hunt.auto_rank,preload("res://scripts/auto_mastery158.gd").odds(story,hunt.auto_rank),ceili(maxf(0.,hunt.auto_seconds-hunt.auto_age))]
	hunt_power_ui.present_status(status, HUNT_CHAPTER_ONE.Expansion.caption(story)+" "+phase)


func _hunt_auto_stage_key(stage_id: int) -> String:
	var story := chapter_one_story_number(stage_id)
	return HUNT_CHAPTER_ONE.ALL_KEYS[story - 1] if story > 0 else ""


func _hunt_auto_is_uncleared_boss(target: int) -> bool:
	if chapter_one_story_number(target) in range(1,51):return false
	if hunt_auto.mode != HUNT_AUTOMATION.Mode.ADVANCE:
		return false
	var encounter := HUNT_CHAPTER_ONE.encounter(chapter_one_story_number(target))
	return encounter.get("rank", "") in ["midboss", "finalboss"] and not bool(chapter_one_story_completions().get(_hunt_auto_stage_key(target), false))


func _hunt_auto_entry_issue(target: int) -> String:
	if not hunt_stage_is_unlocked(target):
		return "자동 입장 가능한 사냥터가 없습니다."
	if chapter_one_story_number(target) in range(1,51) and not hunt_auto_available(target):return "1-5 승리 후 자동사냥이 열립니다."
	if chapter_one_story_number(target)>50 and not hunt_auto_available(target):return "첫 승리 후 자동사냥이 열립니다."
	if _hunt_auto_is_uncleared_boss(target):
		return "첫 보스전은 직접 시작해 주세요."
	return HUNT_AUTOMATION.admission_issue(model.state, _hunt_auto_stage_key(target))


func stage_hunt_auto_debit(next: Dictionary, battle: Control) -> bool:
	if not hunt_auto.locked or hunt_auto.remaining <= 0 or screen != "hunt" or battle != hunt or hunt_auto.pending_stage != hunt_stage:
		return false
	var issue := _hunt_auto_entry_issue(hunt_stage)
	if not issue.is_empty():
		hunt_auto.stop(issue)
		return false
	HUNT_AUTOMATION.debit_entry(next, _hunt_auto_stage_key(hunt_stage))
	return true


func finish_hunt_auto_debit(saved: bool) -> void:
	if saved:
		hunt_auto.pending_stage = -1
		hunt_auto.remaining -= 1
	else:
		hunt_auto.stop("자동 입장을 저장하지 못했습니다.")


func _tick_hunt_power_auto() -> void:
	if not hunt_auto.locked or not application_active or screen != "hunt" or not is_instance_valid(hunt):
		return
	_present_hunt_power_status()
	if hunt.running and hunt.hunt_power_requires_guide_input():
		unlock_hunt_power_lock()
		return
	if not hunt_auto.status.is_empty() or hunt_preparing:
		return
	var battle_id: int = hunt.get_instance_id()
	if hunt_auto.pending_stage >= 0:
		if battle_id != hunt_auto.handled_battle and hunt.arrival_finished and hunt.settle_age >= .18:
			hunt.start_combat(true)
		return
	if not hunt.result_shown or battle_id == hunt_auto.handled_battle:
		return
	hunt_auto.handled_battle = battle_id
	var won: bool = hunt.rules.outcome == "win"
	if won and recorded_hunt_win_id != battle_id:
		hunt_auto.stop("사냥 결과를 저장하지 못했습니다.")
		return
	if not won and (hunt_auto.mode == HUNT_AUTOMATION.Mode.ADVANCE or not HUNT_AUTOMATION.REPEAT_AFTER_LOSS):
		hunt_auto.stop("사냥에 실패해 자동사냥을 종료했습니다.")
		return
	var target := next_hunt_stage_id() if hunt_auto.mode == HUNT_AUTOMATION.Mode.ADVANCE else hunt_stage
	if target < 0:
		hunt_auto.stop("마지막 사냥터에 도착했습니다.")
		return
	if hunt_auto.remaining <= 0 and not _hunt_auto_is_uncleared_boss(target):
		hunt_auto.stop("설정한 자동사냥을 완료했습니다.")
		return
	var issue := _hunt_auto_entry_issue(target)
	if not issue.is_empty():
		hunt_auto.stop(issue)
		return
	hunt_auto.pending_stage = target
	_prepare_hunt_stage(target, true)


func _prepare_hunt_stage(selected_stage: int, automatic := false, party_change: Dictionary = {}) -> void:
	var content_chapter=ceili(chapter_one_story_number(selected_stage)/10.)
	if content_chapter>=2 and content_chapter<=6 and not packs.ready_for(content_chapter):
		packs.ask(content_chapter,_prepare_hunt_stage.bind(selected_stage,automatic,party_change))
		return
	var origin_view := stage
	var origin_screen := screen
	var origin_stage := hunt_stage
	if hunt_preparing or modal or not hunt_stage_is_unlocked(selected_stage):
		if automatic: hunt_auto.stop("자동 입장을 시작하지 못했습니다.")
		return
	hunt_preparing = true
	hunt_preparation_cancelled = false
	# Block taps immediately, without drawing anything during a warm/fast entry.
	# Android Back still reaches the existing cancellation path.
	hunt_preparation_input=Control.new()
	hunt_preparation_input.name="HuntPreparationInputBlock"
	hunt_preparation_input.mouse_filter=Control.MOUSE_FILTER_STOP
	stage.add_child(hunt_preparation_input)
	hunt_preparation_input.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	audio.cue("action_click")
	var paths := hunt_preparation_paths(selected_stage,party_change.get("party",[]))
	_queue_hunt_resources(paths)
	var retried: Dictionary = {}
	var wait_age := 0.0
	var overlay_age := 0.0
	var succeeded := false
	while is_instance_valid(origin_view) and _hunt_request_current(origin_view,origin_screen,origin_stage,selected_stage):
		# Include time spent importing resources in the loading indicator delay.
		var tick := Time.get_ticks_msec()
		var was_active := application_active
		if application_active:
			hunt_preloader.pump()
			var pending := false
			var failure := false
			for path in paths:
				var status := hunt_preloader.state(path)
				if status == HUNT_PRELOADER.State.READY:continue
				if status == HUNT_PRELOADER.State.PENDING:
					pending = true
					continue
				if not retried.has(path) and hunt_preloader.request(path,true):
					retried[path] = true
					pending = pending or hunt_preloader.state(path) != HUNT_PRELOADER.State.READY
				else:
					failure = true
					break
			if failure:break
			if not pending:
				succeeded = true
				break
			if wait_age >= HUNT_PREP_WAIT_SECONDS:break
			if overlay_age>=HUNT_LOADING_SHOW_DELAY:show_hunt_loading()
		var frame_start := Time.get_ticks_msec()
		await get_tree().process_frame
		if application_active:wait_age += minf(.25,float(Time.get_ticks_msec()-frame_start)*.001)
		if was_active and application_active:overlay_age += float(Time.get_ticks_msec()-tick)*.001
	close_hunt_loading()
	hunt_preparing = false
	if not is_instance_valid(origin_view) or not _hunt_request_current(origin_view,origin_screen,origin_stage,selected_stage):
		if automatic and hunt_auto.locked: hunt_auto.stop("자동 입장이 취소되었습니다.")
		return
	if not succeeded:
		if automatic: hunt_auto.stop("사냥터를 불러오지 못했습니다.")
		toast("사냥터를 불러오지 못했어요. 다시 시도해 주세요.",4.0)
		return
	# Commit the selected destination before combat can start or the app can stop.
	var next:Dictionary=model.state.duplicate(true)
	next[HUNT_LAST_STAGE_KEY]=selected_stage
	var chapter:=ceili(chapter_one_story_number(selected_stage)/10.)
	if chapter>int(next.get("hunt_entered_chapter",1)):next.hunt_entered_chapter=chapter
	if not party_change.is_empty():next[HUNT_FORMATION.SAVE_KEY]=party_change.party.duplicate()
	if next != model.state and not model.commit(next):
		toast("사냥 설정을 저장하지 못했어요.",3.)
		return
	hunt_stage = selected_stage
	hunt_prey_id = _hunt_lead_species(selected_stage)
	toast_time = 0.0
	if origin_screen == "hunt_select" and chapter_one_story_number(selected_stage) == 1 and not model.state.get(HUNT_CHAPTER_ONE.INTRO_SEEN_KEY, true) and not model.state.get("hunt_ch1_completed",{}).get("ch1-01",false):
		hunt_intro_pending = true
		cover_intro(prepare_intro, true)
	else:
		show_screen("hunt")
	if not party_change.is_empty() and screen=="hunt" and is_instance_valid(hunt):
		hunt.assigned_cells=party_change.cells
		hunt.formation_changed=party_change.drag
		hunt.zoom=party_change.zoom
		hunt.pan=party_change.pan
		hunt.update_actors(0.)
		hunt.update_camera(0.)




var recorded_hunt_win_id := 0

func record_hunt_win(stars: int = 0, battle: Node = null) -> Dictionary:
	if battle != null:
		if battle != hunt or battle.rules.outcome != "win" or battle.get_instance_id() == recorded_hunt_win_id:
			return {}
	var story := chapter_one_story_number(hunt_stage)
	var next := model.state.duplicate(true)
	var mastery_changed:=false
	var mark_changed:=false
	var helped:bool=battle != null and battle.used_auto153()
	if battle != null and story in range(1,HUNT_CHAPTER_ONE.ALL_KEYS.size()+1) and not battle.chapter_record_entry:
		mark_changed=AUTO153.mark(next,HUNT_CHAPTER_ONE.ALL_KEYS[story-1],stars,helped)
		if story in AUTO153.BOSSES and is_instance_valid(battle.chapter_story_battle):
			mastery_changed=AUTO153.earn(next,story,stars,helped)
	var progress := false
	var best_improved := false
	var meat_awarded := 0
	var relic:=""
	var joined:=""
	if story > 0:
		var next_story := HUNT_CHAPTER_ONE.after_first_win(story, chapter_one_story_completions())
		if not next_story.is_empty():
			var verified := hunt_recruitment_clears().duplicate()
			verified[HUNT_CHAPTER_ONE.ALL_KEYS[story-1]] = true
			next[HUNT_CHAPTER_ONE.CLEARS_KEY] = verified
			if story in [20,30] or (story==60 and battle!=null and not battle.chapter_record_entry):
				var hero:String="dangun" if story==60 else "gahui" if story==20 else "bau"
				var owned:Array=next.get(HUNT_CHAPTER_ONE.RECRUITS_KEY,[]).duplicate()
				if hero not in owned:
					owned.append(hero)
					joined=hero
				next[HUNT_CHAPTER_ONE.RECRUITS_KEY]=owned
			next.hunt_cleared = maxi(int(next.get("hunt_cleared", 0)), HUNT_CHAPTER_ONE.legacy_prefix(next_story))
			progress = true
		# S40420: same ordinary payout on first and repeat clears. Extra first-clear bonus remains TBD.
		if battle != null and stars >= 1 and stars <= 3:
			var stage_key: String = HUNT_CHAPTER_ONE.ALL_KEYS[story - 1]
			var best: Dictionary = next.get(HUNT_CHAPTER_ONE.BEST_STARS_KEY, {})
			if not helped and stars > int(best.get(stage_key, 0)):
				best[stage_key] = stars
				next[HUNT_CHAPTER_ONE.BEST_STARS_KEY] = best
				best_improved = true
			var base := int(HUNT_CHAPTER_ONE.encounter(story).get("base_meat",0))
			var multipliers := [1.0,1.5,2.0]
			meat_awarded = model.credit_hunt_meat(next, roundi(base * multipliers[stars-1]))
			var prize:String={5:"handaxe",10:"chopper"}.get(story,"")
			# A first AUTO clear can open the next stage, but keeps the one-time relic for manual play.
			if story>10 and (progress or best_improved):prize=HUNT_CHAPTER_ONE.Expansion.PRIZES.get(story,"")
			if not helped and prize!="" and CraftRules.grant(next,prize):relic=prize
	if progress and battle!=null and story in [10,20,30,40] and not Dawn158.seen(model,"end"+str(story/10)):
		next.dawn158_due="end"+str(story/10)
	if (progress or best_improved or mastery_changed or mark_changed or meat_awarded > 0 or relic!="") and not model.commit(next):
		toast("사냥 결과를 저장하지 못했습니다.")
		return {}
	if battle != null:
		recorded_hunt_win_id = battle.get_instance_id()
		if relic!="" and story<=10:
			if not next.has("dawn158_due"):show_craft_reward(relic)
		elif relic!="":toast("%s 획득"%CraftRules.LABEL[relic],3.)
	var result:Dictionary={"meat":meat_awarded} if meat_awarded > 0 else {}
	if joined!="" and battle!=null:result.joined=joined
	if story in [50,60] and progress and battle!=null:result.show_closing=true
	if progress and story in [10,20,30,40] and battle!=null and next.has("dawn158_due"):
		result.end158=story/10
		if story==10:result.prize158=relic
	if story==40 and progress and not model.state.get("bangudae_gate_seen",false):
		result.discovery=true
		gate_hint_pending=not model.state.get("bangudae_gate_open",false)
	return result


func retry_hunt(direct := false) -> void:
	if screen != "hunt" or not remember_hunt_setup():return
	var replay: Control
	if direct and not has_meta("stone_run"):
		# Keep the result screen in charge of input until the new field is complete.
		var previous = hunt
		var route := hunt_stage
		replay = _stage_hidden_hunt()
		while replay.has_entry_work():
			await get_tree().process_frame
			if not is_instance_valid(replay) or not replay.is_inside_tree():return
			if screen != "hunt" or hunt != previous or hunt_stage != route or modal or not application_active or hunt_auto.locked:
				replay.get_parent().queue_free()
				return
			var deadline := Time.get_ticks_usec() + 6000
			while replay.has_entry_work() and Time.get_ticks_usec() < deadline:
				replay.advance_record_entry()
	hunt = null
	show_screen("hunt",false,false,false,replay)

func close_hunt() -> void:
	if has_meta("stone_run"):
		preload("res://scripts/stone218/screen.gd").leave(self)
		return
	if screen!="hunt":return
	if not remember_hunt_setup(): return
	hunt = null
	hunt_prey_id = "forest"
	show_screen("hunt_select")

func go_back() -> void:
	if is_instance_valid(packs.popup):
		packs.close()
		return
	if is_instance_valid(history_view):
		history_view.back()
		return
	if not modal and first_chief_placement():return
	if is_instance_valid(era_view):
		era_view.back()
		return
	if screen=="play" and is_instance_valid(atlas) and not modal and atlas.back():return
	if world_map_open and not modal:
		toggle_world_map()
		return
	if is_instance_valid(gate) and not is_instance_valid(overlay):
		gate.skip()
		return
	if modal and is_instance_valid(overlay) and overlay.name=="HaedongFolio":
		close_modal()
		return
	if is_instance_valid(record_credits): return
	if screen=="hunt" and is_instance_valid(hunt) and is_instance_valid(hunt.chapter_closing):
		hunt.chapter_closing.finish(false)
		return
	if screen=="play" and not modal and is_instance_valid(first_book) and first_book.visible:
		first_book.hide()
		return
	if modal and is_instance_valid(overlay) and overlay.has_meta("craft_reward"):
		overlay.get_meta("craft_reward").back()
		return
	if screen in ["refine","dismantle"] and stage.get_node("CraftScreen").cancel_selection():return
	if is_instance_valid(hunt) and is_instance_valid(hunt.power_result) and hunt.power_result.dismiss_level_up():return
	if hunt_auto.locked:
		hunt_power_ui.cancel_drag()
		return
	if is_instance_valid(hunt_power_ui) and hunt_power_ui.configuring:
		hunt_power_ui.close_settings()
		return
	if modal and is_instance_valid(overlay) and overlay.has_meta("full_screen_bag"):
		close_modal()
		return
	if hunt_preparing:
		hunt_preparation_cancelled = true
		toast_time = 0.0
		return
	if screen == "title" and not launch_settings_open:
		var updates := get_node("/root/PatchBootstrap/Overlay")
		if is_instance_valid(updates.dialog.notes_panel):
			updates.dialog.close_notes()
			return
		if updates.popup.visible: return
	if screen=="intro":
		if hunt_intro_pending:
			if modal: close_modal()
			else: request_hunt_intro_skip()
		else: finish_intro(true)
	elif is_instance_valid(intro_cloud):
		return
	elif screen=="hunt":
		hunt.request_exit()
	elif village_entry_active():
		finish_village_entry()
	elif overlay is CharacterGuide:
		overlay.advance()
	elif modal:
		if is_instance_valid(resident_panel) and is_instance_valid(resident_panel.waiting_overlay):
			resident_panel.close_waiting()
		elif is_instance_valid(overlay) and overlay.has_meta("back_action"):
			var back: Callable = overlay.get_meta("back_action")
			back.call()
		else:
			close_modal()
	elif screen == "relic_codex":
		relic_codex.back_from_page()
	elif screen == "hunt_select" and stage.has_node("HuntStageSelection/ChapterPreview/ForestFilm"):
		stage.get_node("HuntStageSelection/ChapterPreview/ForestFilm").request_skip()
	elif screen == "hunt_select" and stage.has_node("HuntStageSelection/ChapterPreview"):
		stage.get_node("HuntStageSelection").close_chapter_preview()
	elif screen=="play" and is_instance_valid(craft_menu) and craft_menu.visible:
		close_craft_menu()
	elif screen in ["hunt_select","hero_level_up","forge","refine","dismantle"]:
		show_screen("play")
	elif screen == "play" and is_instance_valid(build_side) and build_side.visible:
		build_side.hide()
	elif screen == "play":
		story_prompt("exit","게임을 종료할까요?","진행은 기기에 저장됩니다.",[
			{"text":"시작 화면","action":_go_to_title_from_village},
			{"text":"종료","action":save_and_quit_windows,"primary":true}],false,true,true,Vector2(424,230))
	elif screen == "region": show_screen("chapter")
	elif screen == "chapter": show_screen("title")
	else:
		story_prompt("leave","여정을 나갈까요?","앱을 종료합니다.",[
			{"text":"돌아가기","action":close_modal},{"text":"종료","action":_quit_after_windows_cleanup,"primary":true}])

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(windows_idle_layer):
		if event.is_action_pressed("ui_cancel"): reset_windows_idle(Time.get_ticks_msec())
		get_viewport().set_input_as_handled()
		return
	if map_transition_active or (is_instance_valid(intro_cloud) and screen!="intro"):return
	if event.is_action_pressed("ui_cancel"):
		go_back()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and screen == "play" and not world_map_open and not modal and not tutorial.active():
		if event.physical_keycode == KEY_E: gather_action()
		elif event.physical_keycode == KEY_B: construction_menu()

func windows_focus_changed(focused: bool, now: int) -> void:
	windows_idle_focused = focused
	if focused:
		if windows_idle_warning_deadline < 0: reset_windows_idle(now)
		return
	if windows_unfocused_since >= 0: return
	windows_unfocused_since = now
	if is_instance_valid(region_selection): region_selection.cancel_input()
	if gestures: gestures.clear()
	if is_instance_valid(joystick): joystick.clear()
	if is_instance_valid(world):
		world.player.direction = Vector2.ZERO
		world.player.settle_pan(false)

func reset_windows_idle(now: int) -> void:
	windows_unfocused_since = -1 if windows_idle_focused else now
	windows_idle_warning_deadline = -1
	windows_idle_save_failed = false
	if is_instance_valid(windows_idle_layer): windows_idle_layer.queue_free()
	windows_idle_layer = null
	windows_idle_label = null
	windows_idle_confirm = null

func update_windows_idle(now: int) -> void:
	if windows_unfocused_since < 0 or windows_idle_save_failed: return
	if windows_idle_warning_deadline < 0:
		if now-windows_unfocused_since < WINDOWS_IDLE_EXIT_MS-WINDOWS_IDLE_WARNING_MS: return
		windows_idle_warning_deadline = now+WINDOWS_IDLE_WARNING_MS
		DisplayServer.window_request_attention(get_window().get_window_id())
		audio.cue("popup_open")
	var remaining := windows_idle_warning_deadline-now
	if remaining <= 0:
		confirm_windows_idle_exit()
		return
	show_windows_idle_notice("%d초 후 게임을 저장하고 닫습니다." % ceili(remaining/1000.0))

func confirm_windows_idle_exit() -> void:
	if windows_idle_warning_deadline < 0 or windows_idle_save_failed: return
	if save_and_quit_windows(): return
	windows_idle_save_failed = true
	show_windows_idle_notice("진행을 저장하지 못해 자동 종료를 취소했습니다.")
	windows_idle_confirm.disabled = true

func show_windows_idle_notice(message: String) -> void:
	if not is_instance_valid(windows_idle_layer):
		windows_idle_layer = CanvasLayer.new()
		windows_idle_layer.layer = 110
		add_child(windows_idle_layer)
		var holder := CenterContainer.new()
		holder.mouse_filter = Control.MOUSE_FILTER_STOP
		windows_idle_layer.add_child(holder)
		holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var shade:=ColorRect.new()
		shade.color=Color("040c11a8")
		shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
		windows_idle_layer.add_child(shade)
		windows_idle_layer.move_child(shade,0)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var panel := PanelContainer.new()
		holder.add_child(panel)
		Skin201.frame(panel,28,true)
		var content := VBoxContainer.new()
		content.custom_minimum_size.x = 424
		content.add_theme_constant_override("separation",15)
		panel.add_child(content)
		var title:=label(content,"자동 종료 안내",24,Skin201.GOLD)
		title.add_theme_font_override("font",VillageHudArt.font())
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		windows_idle_label=paragraph(content,"",18,Skin201.IVORY)
		windows_idle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation",12)
		content.add_child(buttons)
		var cancel := button(buttons,"계속하기",func(): reset_windows_idle(Time.get_ticks_msec()),false,"","")
		windows_idle_confirm = button(buttons,"저장 후 종료",confirm_windows_idle_exit,true,"","")
		for b in [cancel,windows_idle_confirm]:
			b.custom_minimum_size=Vector2(170,49)
			b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			Skin201.action(b,b!=cancel)
			b.add_theme_font_size_override("font_size",18)
	if windows_idle_label.text != message: windows_idle_label.text = message

func _go_to_title_from_village() -> void:
	if title_restart_requested: return
	if is_instance_valid(world) and not model.save_position(world.player.position):
		return
	close_modal()
	title_restart_requested = true
	if not _restart_application_for_update():
		title_restart_requested = false
		story_prompt("restart","다시 시작","게임을 다시 열지 못했습니다. 한 번 더 눌러 주세요.",[{"text":"확인","action":close_modal}])

func _restart_application_for_update() -> bool:
	if screen in ["hunt","hunt_select"] and not remember_hunt_setup(): return false
	# Use the same native restart as the verified patch installer. A fresh
	# launch resets manifest-check state and mounts any downloaded patch.
	if OS.has_feature("android"):
		return OS.create_instance(PackedStringArray()) >= 0
	OS.set_restart_on_exit(true,OS.get_cmdline_args())
	_quit_after_windows_cleanup()
	return true

func resume_from_title() -> void:
	if screen != "title" or not application_active or modal: return
	var updates := get_node("/root/PatchBootstrap/Overlay")
	if updates.popup.visible or not title_initial_update_done or title_update_in_flight: return
	title_wait_for_start = false
	start_or_continue()


var quit_in_progress := false

func save_and_quit_windows() -> bool:
	if quit_in_progress:return true
	if screen in ["hunt","hunt_select"] and not remember_hunt_setup(): return false
	if is_instance_valid(world) and not model.save_position(world.player.position): return false
	windows_unfocused_since = -1
	_quit_after_windows_cleanup()
	return true

func _quit_after_windows_cleanup() -> void:
	if quit_in_progress:return
	quit_in_progress = true
	var tree := get_tree()
	process_mode = Node.PROCESS_MODE_DISABLED
	hunt_preloader.begin_shutdown()
	map_preloader.begin_shutdown()
	# Scene imports can need the render thread. Keep frames flowing until
	# both queues have collected their completed jobs, even when unfocused.
	while not hunt_preloader.in_flight.is_empty() or not map_preloader.in_flight.is_empty():
		await tree.process_frame
		hunt_preloader.pump()
		map_preloader.pump()
	if not OS.has_feature("windows"):
		tree.quit()
		return
	if is_queued_for_deletion(): return
	# Release the game and video textures before shutting down the Windows GL context.
	tree.create_timer(0.15).timeout.connect(tree.quit)
	queue_free()

static func _finish_detached_load(loader:RefCounted, tree:SceneTree) -> void:
	loader.pump()
	if not loader.in_flight.is_empty():
		tree.process_frame.connect(_finish_detached_load.bind(loader,tree),CONNECT_ONE_SHOT)

func _exit_tree() -> void:
	if story_copy != null:
		story_copy.wait_to_finish()
		story_copy = null
	if story_audio_pending:
		ResourceLoader.load_threaded_get(CHAPTER_RECORD_PLAYBACK.chapter_mix_path(1))
		story_audio_pending = false
	clear_first_story()
	performance_diagnostics.shutdown()
	# Scene replacement and test teardown can bypass the normal quit path.
	if hunt_preloader != null:
		for loader in [hunt_preloader,map_preloader]:
			loader.begin_shutdown()
			if not loader.in_flight.is_empty():
				# Do not join a worker while deleting nodes. Retain only the loader until its tokens drain.
				get_tree().process_frame.connect(_finish_detached_load.bind(loader,get_tree()),CONNECT_ONE_SHOT)
	# The title can close before the first guide artwork is polled.
	if guide_art_pending:
		guide_art_pending = false
		if ResourceLoader.load_threaded_get_status(FIRST_GUIDE_ART) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(FIRST_GUIDE_ART)
	for path in intro_preload_paths:
		ResourceLoader.load_threaded_get(path)
	intro_preload_paths.clear()

func _notification(what: int) -> void:
	if quit_in_progress:return
	if what==NOTIFICATION_OS_MEMORY_WARNING and screen=="play" and not hunt_preparing:
		# Release optional idle cache under OS pressure; the next click uses the
		# ordinary bounded loader. Never build scene nodes in a worker thread.
		hunt_background_suppressed=true
		map_preloader.set_paths(PackedStringArray())
		hunt_preloader.set_paths(PackedStringArray())
		return
	# Synthetic tests issue PAUSED/RESUMED explicitly; desktop focus is external.
	if test_mode and what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_IN]: return
	if OS.has_feature("windows") and what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_IN]:
		windows_focus_changed(what == NOTIFICATION_APPLICATION_FOCUS_IN,Time.get_ticks_msec())
		# LaunchEntry can lose focus before Main takes ownership of the title.
		if screen=="title" and not opening_finished:
			application_active=what==NOTIFICATION_APPLICATION_FOCUS_IN
			if not application_active and is_instance_valid(opening):opening.paused=true
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_instance_valid(world) and is_instance_valid(world.dawn) and is_instance_valid(world.dawn.opening):return
		go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if screen in ["hunt","hunt_select"]: remember_hunt_setup()
		finish_village_entry()
		var was_demolition:=not demolition_key.is_empty()
		if was_demolition:close_modal()
		if is_instance_valid(region_selection):region_selection.cancel_input()
		if gestures: gestures.clear()
		if is_instance_valid(chrome): chrome.clear_effects()
		application_active = false
		if is_instance_valid(hunt_power_ui): hunt_power_ui.cancel_drag()
		if screen=="hunt" and is_instance_valid(hunt):
			hunt.pause_for_background()
		if screen == "title" and is_instance_valid(opening): opening.paused = true
		if intro_cloud_tween and intro_cloud_tween.is_valid():intro_cloud_tween.pause()
		sync_intro_player_pause()
		if is_instance_valid(relic_codex): relic_codex.sync_record_playback()
		sync_audio()
		if is_instance_valid(world): world.feedback.clear_transients()
		if is_instance_valid(joystick): joystick.clear()
		if not overlay is CharacterGuide:cancel_task()
		if is_instance_valid(world) and screen == "play":
			world.player.direction = Vector2.ZERO
			world.player.presentation_paused = true
			if not was_demolition:model.save_position(world.player.position)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		application_active = true
		notice_poll307=true
		if screen=="title":call_deferred("check_title_update")
		if intro_cloud_tween and intro_cloud_tween.is_valid():intro_cloud_tween.play()
		sync_intro_player_pause()
		if is_instance_valid(relic_codex): relic_codex.sync_record_playback()
		sync_audio()
		if is_instance_valid(world): world.player.presentation_paused = modal
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		if screen in ["hunt","hunt_select"] and not remember_hunt_setup(): return
		if is_instance_valid(world): model.save_position(world.player.position)
		_quit_after_windows_cleanup()

# Available actions use the selected option-3 gold pedestal; unavailable actions
# remain readable and retain DemoButton's reason-on-tap behavior.
func style_action_state(control:DemoButton)->void:
	var state:="working" if control.working else "unavailable" if control.disabled else "ready"
	if control.get_meta("action_state","")==state:return
	control.set_meta("action_state",state)
	# Authored art supplies all borders, shadows and nameplates. No proximity halo.
	for variant in ["normal","hover","pressed","disabled"]:control.add_theme_stylebox_override(variant,StyleBoxEmpty.new())

func can_build_selected()->bool:
	var reason:String=building_workflow.build_block_reason(build_kind)
	if not reason.is_empty():toast(reason);return false
	return true

func enable_settings_backdrop()->void:
	if not is_instance_valid(overlay) or overlay.get_child_count()==0:return
	var shade:Control=overlay.get_child(0)
	if not shade is ModalBackdrop:
		shade.gui_input.connect(func(event:InputEvent):
			if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT):
				get_viewport().set_input_as_handled()
				close_modal())

func show_notification_settings()->void:
	preload("res://scripts/village_details.gd").alerts(self)
