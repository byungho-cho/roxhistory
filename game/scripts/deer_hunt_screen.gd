extends Control
const Trim=preload("res://scripts/popup_trim.gd")
const Tempo := preload("res://scripts/combat_action_tempo.gd")
const HeroPortraits := preload("res://scripts/hero_portrait_art.gd")

const ViewportLayout = preload("res://scripts/runtime_viewport_layout.gd")

signal preparation_ready

const BranchVS:=preload("res://scripts/hunt_branch_vs.gd")
const ReadinessArt:=preload("res://scripts/hunt_readiness_art.gd")
var branch_video:BranchVS
var formation_vs: Control
var formation_vs_ally: TextureRect
var formation_vs_enemy: TextureRect
var prep_tags:Array[Control]=[]
var chapter_one_solo:=false
var chapter_story_encounter: Dictionary = {}
var stone_run:Dictionary={}
var ink66:Control
var stone_display:Control
var stone_refresh_at:=-1.0
const Stone = preload("res://scripts/stone218/run.gd")
const StoneUI = preload("res://scripts/stone218/screen.gd")
var prep_ally_count := 3
var prep_ally_indices: Array[int] = []
var party_picker: Control
var party_picker_header_visibility: Array[bool] = []
const CHROME_Z := 1300
const StoneControlArt := preload("res://scripts/combat_stone_art.gd")
const StoneOpening := preload("res://scripts/combat_opening_00119/controller.gd")
const HanBasicClock := preload("res://scripts/han137/tempo.gd")
var stone_opening: Control
var stone_vs_fade_age := -1.0
const HuntParty := preload("res://scripts/hunt_party_picker.gd")
const QuickDeploy := preload("res://scripts/hunt_quick_deploy.gd")
var quick_deploy_button: DemoButton
var battle_speed := 1.0
var speed_button: DemoButton
var speed_label: Label
# From the allied formation's centroid to the opposing formation's centroid.
const PREP_ALLY_FORWARD := Vector2(900, -634)
const PREP_PREY_IDLE_RATE := .5
const CampaignSaebomPrep := preload("res://scripts/saebom_approved/field_rig.gd")
# Match the final screen silhouette, including the actor presentation shader, to battle idle.
const SAEBOM_PREP_BATTLE_MATCH := 0.870709778
var prep_club_visible := false
const HanModel = preload("res://battlefield_reset/han_motion/han_motion_viewer.gd")
const DuelWorld := preload("res://scripts/combat_sources/pose_helpers.gd")
const BattleToon := preload("res://scripts/battle_toon.gd")
var prep_han_view: HanModel
var battle_han_view: HanModel
var prep_saebom_view: CampaignSaebomPrep
var prep_saebom_donor_layers: Dictionary = {}
var prep_saebom_knife: Node2D
const EquipmentGleam := preload("res://scripts/hunt_equipment_gleam.gd")
var story_cutin: CharacterGuide
var join_voice:AudioStreamPlayer
var story_cutin_pointer:=-2
var story_cutin_touch:=Vector2.INF
const ChapterOneCatalog := preload("res://scripts/hunt_chapter_one_catalog.gd")
# Private proof only: do not make part of a release until every story route and
# normal frontier behavior are verified.
var chapter_story_preview := false
var chapter_story_number := 0
var chapter_story_battle
var chapter_prep_foes: Array[NativeBoar] = []
var chapter_prep_foe_tags: Array[Control] = []
var chapter_prep_setup_ok := false
var stage_one_one:=false
const RolePlate = preload("res://scripts/battle_role_plate.gd")
var story_party_stats: Array[Dictionary] = []
var battle_toggles_unlocked:=false
var branch_header:Control
var vs_ally:TextureRect
var vs_enemy:TextureRect
var vs_ally_name:Label
var vs_enemy_name:Label
var vs_name_rules:Array[ColorRect]=[]
const Timing := preload("res://scripts/motion_timing.gd")
const ShieldWave := preload("res://scripts/duel_uram_counter_wave.gd")
const UramCombined := preload("res://scripts/hunt_uram_3sp_combined.gd")
var uram_combined := UramCombined.new()
var uram_nonparry_art_ready := false
var uram_last_field_ordinary := false

const URAM_FIELD_CAST := "uram_shield_field"
const URAM_FIELD_CONTACT := .46
const URAM_FIELD_POSE := .79
var uram_field_reserved := false
const SkillHUD := preload("res://scripts/duel_skill_hud.gd")
const HeadHUD := preload("res://scripts/battle_head_hud.gd")
const StoneContact := preload("res://scripts/hunt_production_projectile_contact.gd")
const StoneGold := preload("res://scripts/hunt_duel_saebom_2p_effect.gd")
const BOM_PALM_ENTER := 30.0
const BOM_PALM_LEAVE := 36.0
const BOM_HOP_ENTER := 55.0
const BOM_HOP_LEAVE := 66.0
const BOM_HOP_MAX := 18.0
var bom_close := false
var bom_hop_close := false
var bom_shoving := false
var bom_hop_offset := Vector2.ZERO
var bom_hop_strength := 0.0
var bom_last_shove := ""
var bom_hand_previous := Vector3.INF
var bom_prey_pocket := Vector2.INF
var bom_prey_depart := Vector2.INF
var bom_prey_travel_from := Vector2.ZERO
const STONE_METRIC := 32.0
const STONE_HEAVY_NATIVE_RELEASE := 3.566667
var stone := StoneContact.new()
var stone_previous_capsule: Dictionary
var stone_trail := PackedVector2Array()
var stone_origin := Vector2.ZERO
var stone_hit_point := Vector2.ZERO
var stone_hit_direction := Vector2.RIGHT
var stone_hit_age := 2.0
var stone_trail_age := 2.0
var stone_last_result := ""
var stone_glow: GradientTexture2D
var stone_overlay: Control
const SaebomRig := preload("res://scripts/hunt_production_saebom_rig.gd")
var head_headers:Array=[]
const MATCH := preload("res://scripts/hunt_match_art.gd")
const RULES := preload("res://scripts/deer_hunt_rules.gd")
const DESIGN := Vector2(960,540)
const FormationPolicy = preload("res://scripts/hunt_formation_policy.gd")
const GuestActor = preload("res://scripts/hunt_guest_actor.gd")
const FORMATION_DEFAULT_CELLS: Array[int] = [3,5,0,1,2]
const FORMATION_HERO_IDS: Array[String] = ["han","uram","saebom","gahui","bau"]
const FORMATION_SAVE_KEY := "hunt_formation_cells"
# S40500 02-E (4558:822), 1673×940. The live arena keeps its own projection.
const PREP_02E_DIR := "res://assets/ui/hunt-prep-02e/"
const PREP_02E_SCALE := 960.0 / 1673.0
const PREP_02E_BLACK := preload(PREP_02E_DIR+"NotoSerifKR-Black.ttf")
const PREP_02E_BOLD := preload(PREP_02E_DIR+"NotoSerifKR-Bold.ttf")
const PREP_02E_NUMBERS := preload(PREP_02E_DIR+"Jua-Numbers.ttf")
const CLEARING := preload("res://assets/ui/hunting-formation/clearing-meadow-1.png")
const COMMON_MEADOW := preload("res://assets/ui/ch01-hill/01-meadow.png")
# Leave one tenth of the screen at either vertical edge for panning.
const MEADOW_OVERSCAN := 1.20
const FIRST_HUNT_PAN_LIMIT := Vector2(.20,.10)
const PREP_HUD_SIDE_MARGIN := 48.0 * 960.0 / 1670.0
const PC_HUNT_MAP_ZOOM := .8
var hunt_map: ShaderMaterial
var use_common_meadow := false
const ALLY_CELL := preload("res://assets/ui/hunting-formation/ally-cell.svg")
const ENEMY_CELL := preload("res://assets/ui/hunting-formation/enemy-cell.svg")
const NativeBoar := preload("res://scripts/hunt_production_boar_actor.gd")
const APPROVED_BOAR := preload("res://assets/ui/duel-hud/boar-selector.png")
const APPROVED_DEER := preload("res://assets/ui/hunting-combat/png/common/deer-approved.png")
const Frontline := preload("res://scripts/hunt_production_frontline_rig.gd")
const BATTLEFIELD_MODEL_MULTIPLIER := 1.5
# Prep badges are taller than compact combat HP bars. Keep the badge clear of antlers.
const PREP_ALLY_LEVEL_NUDGE := 3.0
const PREP_PREY_LEVEL_CLEARANCE := 49.0
const FRONTLINE_VISUAL_SCALE := 1.20
const IMPACT_ART := "res://assets/ui/hunt-impact/"
const BASIC_HIT := preload(IMPACT_ART+"basic-contact.svg")
const HEAVY_HIT := preload(IMPACT_ART+"heavy-contact.svg")
const GROUND_PULSE := preload(IMPACT_ART+"heavy-ground-pulse.svg")
const PREP_HAN_SCALE := .70
const PREP_PREY_SCALE := .48
const VICTORY_RESULT_HOLD := .96
const FirstHuntDrop = preload("res://scripts/model_death_effect.gd")
var first_hunt_end_age := -1.0
var first_hunt_drop: Node2D
var hit_age := 1.0
var hit_kind := ""
var hit_point := Vector2.ZERO
var hit_origin := Vector2.ZERO
var hit_damage := 0
var hit_on_hunter := false
var damage_numbers := preload("res://scripts/hunt_damage_numbers.gd").new()
const IMPACT_SECONDS := RULES.POSE_SECONDS * .5
const JumpMotion := preload("res://scripts/combat_pose_driver.gd")
# Final 1920×1080 placement centers expressed in the 960×540 game canvas.
const ALLY_CELLS := [Vector2(396.5,377.5),Vector2(422.75,321.75),Vector2(475.25,358.75),
	Vector2(449,266),Vector2(501.5,303),Vector2(554,340)]
const ENEMY_CELLS := [Vector2(686.5,172.5),Vector2(607.75,191.25),Vector2(660.25,228.25),
	Vector2(529,210),Vector2(581.5,247),Vector2(634,284)]
# Closest row first: middle, upper lane, lower lane; then middle and back rows.
const ENEMY_FRONT_FILL := [4,3,5,2,1,0]
const FRONT_MIDDLE_CELL := 4
const CELL_SIZE := Vector2(87.74,62.52)
# Preparation placement uses screen-space diamonds; the 3D camera is independent.
const PREP_CELL_SIZE := CELL_SIZE * 1.5 * 1.30 * .88
const PREP_CELL_PITCH_SCALE := 1.30
const PREP_VIEW_ZOOM := .90
const PREP_CELL_OFFSET := Vector2(-37.5,-37.5) # 50 px left and up at the reference 1280 px game canvas.
const PREP_RING_RADIUS := CELL_SIZE.x*.40*.62*1.20
const PREP_DEER_MODEL_SCALE := .80
const HUNT_JUVENILE_BOAR_MODEL_SCALE := .70
const PREP_ELEVATION := 38.0
const PREP_CAMERA_YAW := 8.0
const PREP_PAINT_ANGLES := Vector2(36.0, 23.0)
const BattlefieldCamera := preload("res://scripts/battlefield_camera.gd")
const PREP_ALLY_PIVOT := Vector2(363,271)
const PREP_ENEMY_PIVOT := Vector2(500,184)
const PREP_ALLY_STAGGER := Vector2(40,-86)
const PREP_ROW_STEP := Vector2(81,57)
const PREP_ENEMY_STAGGER := PREP_ALLY_STAGGER + PREP_ROW_STEP
const PREP_ALLY_LATTICE := [Vector2(-2,0),Vector2(-1,0),Vector2(-1,1),Vector2(0,0),Vector2(0,1),Vector2(0,2)]
const PREP_ENEMY_LATTICE := [Vector2(2,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(0,1),Vector2(0,2)]
var prep_camera_transforms: Dictionary = {}
var battlefield_angles := BattlefieldCamera.DEFAULT_ANGLES
var pc_hunt_frame_locked := false
var pc_prepared_actor_scales := PackedFloat32Array()
var pc_prepared_body_heights := PackedFloat32Array()
var prep_global_projection := Transform2D.IDENTITY
var battle_team_forward := Vector2.ZERO
const PREP_PC_FRAME_ZOOM := .80
const NAME_BRUSH := preload("res://assets/ui/brush/resource-slot-brush@2x.png")
const PREP_ART := "res://assets/ui/d0026/"
const CARD_ART := "res://assets/ui/d0027/"
const CARD_SKILLS := [preload(CARD_ART+"skill-stab-A.png"),preload(CARD_ART+"skill-hit-B.png"),preload(CARD_ART+"skill-cooperation-A.png")]
const CHARGE_EMPTY := preload(CARD_ART+"charge-empty.png")
const CHARGE_FULL := preload(CARD_ART+"charge-filled.png")
const CARD_TRACK := preload(CARD_ART+"hp-shell.png")
const VS_CENTER := Vector2(480,250)
const VS_CONTACT := .63
const VS_PLAYBACK_RATE := 2.0
const VS_SECONDS := BranchVS.AUTHORED_DURATION / VS_PLAYBACK_RATE
const VS_APPROACH_SECONDS := .65
const VS_APPROACH_POSE_SECONDS := .80
const VS_RECENTER_SECONDS := .55
const FORMATION_VS_SECONDS := 2.65
const FORMATION_START_PAUSE := 1.0
const FORMATION_VS_OPACITY := .8
const FORMATION_VS_SCALE := 1.32
const FORMATION_VS_PORTRAIT_OFFSET := 245.0
const FORMATION_VS_PORTRAIT_RECT := Rect2(0,0,130,130)
const TRANSITION_SECONDS := 9.25 # Retained for the standalone legacy duel lab.
const HUNT_AUDIO := preload("res://scripts/hunt_audio.gd")
const HUNTER_BATTLE_CENTER := Vector2(521,279)
const FORMATION_CENTER := Vector2(473,325)
const DEER_SLOT := Vector2(598,245)
# Logical battlefield feet distances, independent of viewport or HUD scale.
const HanCombatIdleVisual = preload("res://scripts/hunt_han_strong_hit_visual.gd")
const FirstHuntVisualScale := preload("res://shaders/hunt_actor_visual_scale.gdshader")
# Match 100 output pixels in the 1280x720 reference view after the approach.
const FIRST_HUNT_HAN_VISUAL_SCALE := 1.58
const FIRST_HUNT_FLOWER_DEER_VISUAL_SCALE := 1.35
const FIRST_HUNT_HAN_STANDOFF := 51.0
const FIRST_HUNT_WALK_SPEED := 132.0
const HanApproach := preload("res://scripts/han_approach_gait.gd")
var han_approach := HanApproach.new()
const FIRST_HUNT_HAN_WALK_STRIDE_SCALE := 1.5
const FOREST_DUEL_LANE := Vector2(1.0,-.60)
const FOREST_DUEL_BASIC_CONTACT_START := .13
const FOREST_DUEL_CHAIN_IMPACT := .57
# Basic reach is measured to the deer's head in the campaign projection.
const FOREST_DUEL_BASIC_ADVANCE := 45.0 / DuelWorld.FOREST_STANDOFF_PX
const FOREST_DUEL_CHAIN_ADVANCE := 81.0 / DuelWorld.FOREST_STANDOFF_PX
const FIRST_HUNT_BODY_CLEARANCE := 36.0
const FIRST_HUNT_HAN_CONTACT_BEGIN := .17
const FIRST_HUNT_HAN_CONTACT_END := .43
var first_hunt_han_ready := .65
var first_hunt_han_ground := Vector2.ZERO
var first_hunt_attack_ground := Vector2.ZERO
var first_hunt_duel_direction := FOREST_DUEL_LANE.normalized()
var first_hunt_prey_ground := DEER_SLOT
const FIRST_DEER_VISIBLE_DELAY := .50
var first_hunt_deer_ready := INF
var flower_view
var first_hunt_deer_age := INF
var first_hunt_deer_hit_pending := false
var first_hunt_victory_pose:Array[Transform3D]=[]
var first_hunt_victory_yaw:=0.0
var first_hunt_victory_pivot:=Vector3.ZERO

var app: Node
var rules := RULES.new()
var canvas: Control
var header: Control
var match_impact: TextureRect
var impact_atlas: AtlasTexture
var arrival_duration: float
var arrival_finished := false
var arrival_skip_pointer := -2
var vs_skip_presses: Dictionary = {}
var match_vs: Dictionary
var roster_home: Vector2
var footer_left_home: Vector2
var footer_right_home: Vector2
var arrival_elapsed := 0.0
var hunter_markers: Array[Control] = []
var hunter_field_bars: Array[TextureProgressBar] = []
var roster_edge: Control
var footer_left: Control
var footer_right: Control
var header_left: Control
var header_right: Control
var power_header: Control
var preparation_power: Control
var battlefield: Control
var ground: TextureRect
var zoom := 1.0
var pan := Vector2.ZERO
var battle_entry_pan := Vector2.ZERO
var battle_recenter_age := INF
var pan_pointer := -2
var pan_last := Vector2.ZERO
var pan_start := Vector2.ZERO
var pan_moved := false
var touch_points := {}
const BATTLE_SPEED := 1.0
var speed := BATTLE_SPEED:
	set(_value):
		speed=BATTLE_SPEED
const AutoMastery=preload("res://scripts/auto_mastery158.gd")
var auto_info:AutoMastery
var auto_button: DemoButton
const HuntPowerUI := preload("res://scripts/hunt_power_lock.gd")
const PowerEntryArt := preload("res://assets/ui/hunt-lock/lock-entry.png")
var power_lock_button: DemoButton
var power_result: Control
var _power_saved_colors := {}
var _power_render_always := {}
var _power_viewports: Array[SubViewport] = []
var _power_render_wait := 0.0
var _power_previewing := false
var exit_popup: Control
var battle_settings_button: DemoButton
var pause_settings_button: DemoButton
var speed_indicator: TextureRect
var combat_safe := Rect2()
const COMBAT_EDGE := 24.0 # 48px on the 1920×1080 design (960×540 canvas).
const COMBAT_TIMER_SIZE := Vector2(90, 25.5)
var combat_icon_coverage: Dictionary[Texture2D, Rect2] = {}
var battle_countdown: Label
var battle_vs_art: TextureRect
var pause_actions: Control
var pause_continue: DemoButton
var pause_end: Control
var pause_back: DemoButton
var exit_shade: ColorRect
var prey_hud: Control
var prey_hp: TextureProgressBar
var controls_gray: Shader
const ART := "res://assets/ui/hunting-combat/"
var preparation: Control
var combat: Control
var combat_controls: Control
var party_skill_controls: Control
var placement_grid: Control
var portrait_frames: Array[Panel] = []
var assigned_cells: Array[int] = FORMATION_DEFAULT_CELLS.duplicate()
var formation_changed := false
var party_cards: Array[Dictionary] = []
var selected_hunter := 0
var drag_pointer := -2
var drag_start := Vector2.ZERO
var drag_grab_offset:=Vector2.ZERO
var drag_feet:=Vector2.ZERO
var settle_from:Array[Vector2]=[]
var settle_age:=1.0

var drag_cell := -1
var dragging := false
var start_pending:=false
var hunt_audio = HUNT_AUDIO.new()
var battle_music_started := false
var impact_pending := false
var approach := 0.0
var ally_hud: Control
var enemy_hud: Control
var duel_ally_portrait: TextureRect
var prep_ally_portrait: TextureRect
var preparation_han_portrait: TextureRect
var prep_back_art: TextureRect
var combat_back_art: TextureRect
var battle_header: Control
var location_brush: TextureRect
var location_caption: Label

var deer_health_text: Label
var hunter_health_text: Label
var transition_elapsed := -1.0
var keep_prepared_combat_frame := false
var prepared_combat_transform := Transform2D.IDENTITY
var prepared_neutral_scale:=Vector2.ONE
var prepared_ground_rect:=Rect2()
var preparation_exit_tween:Tween
var combat_layout := false
var chapter_record_entry := false
var chapter_record_entry_age := 0.0
var chapter_record_entry_duration := 0.0
var chapter_record_river: AudioStreamPlayer
const CHAPTER_RECORD_RIVER_DURATION := .68
var hunters: Array[HybridCharacter] = []
var deer: WorldAnimal
var adult_markers: Dictionary
var hunter_bar: TextureProgressBar
var deer_bar: TextureProgressBar
var running := false
var result_shown := false
var han_fall_age := 0.0
var han_grave: Node2D

var pose_clock := 1.0
var hunt_stride_phases: Array[float] = [0.,0.,0.,0.,0.]
const BASIC_RECOIL_TIME := 0.19
var basic_recoil := 0.0
var ordinary_prey_visual_offset := Vector2.ZERO
var actor_delta := 0.0
var pose := ""
var exit_button: DemoButton
var prep_sound_button: DemoButton
var prep_auto153:DemoButton
var prep_camera_button: DemoButton
var prep_bag_button: DemoButton
var prep_camera_guide: CanvasLayer
const PrepCameraGuide := preload("res://scripts/hunt_prep_camera_guide.gd")

# Only the invisible 1-1 screen under the first film is built incrementally.
var prepare_during_record := false
var _entry_steps: Array[Callable] = []
var _entry_actors: Node2D

func has_entry_work() -> bool:
	return not _entry_steps.is_empty()

func advance_record_entry() -> void:
	if not _entry_steps.is_empty():
		var step: Callable = _entry_steps.pop_front()
		step.call()

func finish_record_entry() -> void:
	while not _entry_steps.is_empty():
		advance_record_entry()

func _ready() -> void:
	_entry_steps.assign([_entry_allies, _entry_art, _setup_prep_equipment, _entry_prey,
		build_preparation, build_combat, _entry_labels, _entry_layout, _entry_materials])
	_entry_field()
	if stone_run.is_empty():
		var relic: String = {5: "handaxe", 10: "chopper"}.get(chapter_story_number, "")
		if not relic.is_empty() and app.model.state.get("craft_claims", {}).get(relic, false):
			relic = ""
		app.hunt_preloader.prioritize_results(app.reduced_ui_motion(), relic)
	if not prepare_during_record:
		finish_record_entry()

func _entry_field() -> void:
	stone_run=app.get_meta("stone_run",{})
	rules.external_auto_skills = true
	chapter_story_number = int(app.chapter_one_story_number(int(app.hunt_stage)))
	use_common_meadow = chapter_story_number > 0
	chapter_story_preview = chapter_story_number >= 2
	chapter_one_solo = chapter_story_number <= 2
	stage_one_one=int(app.hunt_stage)==0
	battle_toggles_unlocked=int(app.hunt_stage)>=3
	if chapter_one_solo: prep_ally_count = 1
	if stage_one_one:
		var completed:Dictionary = app.chapter_one_story_completions()
		rules.first_hunt = not bool(completed.get(ChapterOneCatalog.STAGE_KEYS[0],false))
		var prey_stats := ChapterOneCatalog.prey_stats(1, ChapterOneCatalog.FLOWER)
		rules.prey_basic_damage = int(prey_stats.attack)
		if chapter_story_number == 1:
			rules.deer_max_hp = int(prey_stats.hp)
			rules.deer_hp = rules.deer_max_hp
		else:
			rules.han_ordinary_damage = RallyCloud.SQUAD_BASE
		rules.manual_only = rules.first_hunt
		if not rules.first_hunt:
			prep_ally_count = mini(FormationPolicy.LIMIT,ChapterOneCatalog.replay_opening_party(app.hunt_recruitment_clears()).size())
			chapter_one_solo = prep_ally_count == 1
			# The squad engine owns independent casts; a solo 1-1 replay keeps its original duel.
			chapter_story_preview = chapter_story_number == 1 and not chapter_one_solo
			battle_toggles_unlocked = ChapterOneCatalog.is_unlocked(4,completed)
	if chapter_story_preview:
		var completed:Dictionary=app.chapter_one_story_completions()
		chapter_story_encounter=ChapterOneCatalog.playable_encounter(chapter_story_number,completed,app.hunt_recruitment_clears())
		prep_ally_count=chapter_story_encounter.get("opening_party",chapter_story_encounter.party).size()
		if bool(chapter_story_encounter.get("free_replay",false)):
			chapter_one_solo=prep_ally_count==1
			battle_toggles_unlocked=ChapterOneCatalog.is_unlocked(4,completed)
	if stone_run.is_empty() and chapter_story_number in range(1,ChapterOneCatalog.ALL_KEYS.size()+1):
		battle_toggles_unlocked=app.hunt_auto_available(app.hunt_stage)
	# A replay, including a solo replay, uses the same freely selected campaign roster.
	var completed: Dictionary = app.chapter_one_story_completions()
	if not stone_run.is_empty() or FormationPolicy.free_selection(chapter_story_number,completed):
		chapter_story_preview = true
		chapter_story_encounter = ChapterOneCatalog.playable_encounter(chapter_story_number,completed,app.hunt_recruitment_clears())
		var chosen := HuntParty.active_party(app.model.state, _eligible_hunt_party())
		if not stone_run.is_empty():
			chosen.clear()
			for id in stone_run.party:
				if stone_run.units[id].hp>0:chosen.append(id)
			chapter_story_encounter.free_formation=true
			chapter_story_encounter.free_replay=true
			chapter_story_encounter.first_visit=false
			chapter_story_encounter.seconds=stone_run.remaining
			chapter_story_encounter.stone=stone_run
			Stone.configure(chapter_story_encounter,stone_run)
		prep_ally_indices.clear()
		for id in chosen: prep_ally_indices.append(FORMATION_HERO_IDS.find(id))
		prep_ally_count = chosen.size()
		chapter_one_solo = false
		chapter_story_encounter.party = chosen.duplicate()
		chapter_story_encounter.opening_party = chosen.duplicate()
		chapter_story_encounter.party_limit = FormationPolicy.LIMIT
		selected_hunter = prep_ally_indices[0]
	else:
		for i in prep_ally_count: prep_ally_indices.append(i)
	if _free_formation():
		rules.party_hp.append_array([0,0])
		rules.party_max_hp.append_array([0,0])
		rules.party_growth.append_array([1.,1.])
		rules.charges.append_array([1.,1.])
		rules.rally_remaining.append_array([0.,0.])
		rules.rally_fifths.append_array([0,0])
	for i in _formation_slot_count():
		var level: int = HeroGrowth.read(app.model.state, HeroGrowth.HEROES[i]).level
		if not stone_run.is_empty() and HeroGrowth.HEROES[i] in stone_run.units:level=stone_run.units[HeroGrowth.HEROES[i]].level
		if i < 3: rules.apply_growth(i, HeroGrowth.secondary_effect_multiplier(level))
		if chapter_story_number > 0:
			var stats := HeroGrowth.equipped(app.model.state, HeroGrowth.HEROES[i], level)
			stats.level = level
			story_party_stats.append(stats)
			rules.party_max_hp[i] = int(stats.hp)
			rules.party_hp[i] = int(stats.hp)
			if stage_one_one and i == 0:
				rules.han_story_stats = stats
				rules.han_ordinary_damage = int(stats.attack)
		if i not in prep_ally_indices:
			rules.party_hp[i] = 0
	_restore_hunt_formation()
	add_child(hunt_audio)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop:Texture2D=COMMON_MEADOW if use_common_meadow else CLEARING
	if Stone.modern(stone_run):backdrop=load("res://scripts/stone218/arena.png")
	elif chapter_story_number>10:backdrop=load("res://assets/ui/chapters541/%d.png"%ceili(chapter_story_number/10.))
	ground = app.picture(self,backdrop,Rect2())
	ground.z_as_relative=false;ground.z_index=-2
	if Stone.modern(stone_run):
		ground.modulate=Color.WHITE.lerp(Color(Stone.ROOMS[stone_run.room].tint),.24)
	if use_common_meadow:
		ground.name = "CommonMeadowBackdrop"
		ground.stretch_mode = TextureRect.STRETCH_SCALE
		_add_meadow_corner_haze()
	else:
		ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ground.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_install_hunt_map()
	canvas = Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.size = DESIGN
	add_child(canvas)
	battlefield = layer()
	build_scenery()
	battlefield.draw.connect(draw_stage)
	damage_numbers.z_index = 3
	battlefield.add_child(damage_numbers)
	rules.hp_lost.connect(_show_hunt_hp_loss)
	placement_grid = layer(battlefield)
	placement_grid.z_index = -1
	placement_grid.draw.connect(_draw_prep_grid)
	var actors := Node2D.new()
	actors.y_sort_enabled = true
	battlefield.add_child(actors)
	_entry_actors = actors

func _entry_allies() -> void:
	var actors := _entry_actors
	for index in _formation_slot_count():
		var hunter: HybridCharacter
		if index >= 3 or index not in prep_ally_indices:
			hunter = GuestActor.new()
			hunter.character = FORMATION_HERO_IDS[index]
			hunter.dormant = index not in prep_ally_indices
		else: hunter = Frontline.create("uram") if index == 1 else Frontline.create("hangyeol") if index==0 else SaebomRig.new()
		hunter.render_size_factor = .5
		actors.add_child(hunter)
		hunter.set_enabled(index in prep_ally_indices)
		hunter.camera.position.y = 7.45
		hunter.camera.look_at(Vector3(0,1.45,0))
		hunter.display.position = -hunter.camera.unproject_position(Vector3.ZERO)*hunter.display.scale
		hunters.append(hunter)

func _entry_art() -> void:
	_setup_native_hunt_art(_entry_actors)

func _entry_prey() -> void:
	var actors := _entry_actors
	if NativeBoar.Prey.accepts(str(app.get("hunt_prey_id"))):
		var adult := NativeBoar.new()
		adult.native_species = str(app.get("hunt_prey_id"))
		adult.world_height = 90
		adult.heading = -PI*.72
		adult.position = DEER_SLOT
		actors.add_child(adult)
		if adult.is_native_ready():
			deer = adult
			adult_markers = adult.native_markers()
		else:
			adult.queue_free()
			app.set("hunt_prey_id","forest")
	if not is_instance_valid(deer):
		deer = WorldAnimal.new()
		deer.world_height = 90
		deer.heading = -PI*.72
		deer.position = DEER_SLOT
		actors.add_child(deer)
	deer.camera.position.y = 7.0
	deer.camera.look_at(Vector3(0,1,0))
	deer.update_geometry()
	deer.set_physics_process(false)
	deer.presentation_paused = true
	deer.footprint_body.collision_layer = 0
	deer.footprint_body.collision_mask = 0
	deer.scale = Vector2.ONE

func _entry_labels() -> void:
	build_duel_header()
	for i in hunters.size()+1:
		var tag:=layer(battlefield)
		build_level(tag,i<hunters.size(),ReadinessArt.hero_role(FORMATION_HERO_IDS[i]) if i<hunters.size() else "enemy-melee", i)
		prep_tags.append(tag)
	if chapter_story_preview:
		_build_chapter_preparation_foes(_entry_actors)
	_entry_actors = null

func _entry_layout() -> void:
	_setup_prep_camera()
	prep_camera_guide = PrepCameraGuide.new()
	add_child(prep_camera_guide)
	prep_camera_guide.setup(self)
	update_combat_ui()
	resized.connect(fit_layout)
	fit_layout()
	update_actors(0.1)
	build_arrival()

func _entry_materials() -> void:
	if DisplayServer.get_name()!="headless":
		_prime_combat_materials()

# A hidden CanvasItem is culled. Draw the participating effects in a tiny
# isolated viewport for one frame so first use doesn't compile during combat.
static var result191_primed:=false
func _prime_combat_materials() -> void:
	var shaders:Array[Shader]=[
		preload("res://scripts/hud_ready_interior.gdshader"),
		preload("res://scripts/wildlife164/polish.gdshader"),
		preload("res://scripts/wildlife164/spark.gdshader"),
	]
	if app.battle_effect_level()==0 and 0 in prep_ally_indices and 1 in prep_ally_indices and 2 in prep_ally_indices:
		shaders.append(preload("res://scripts/yeol203/Trinity/tri.gdshader"))
	if 0 in prep_ally_indices:
		shaders.append_array([
			preload("res://scripts/han137/crescent.gdshader"),
			preload("res://scripts/han_basic_v6/ground.gdshader"),
			preload("res://scripts/han137/frost.gdshader"),
			preload("res://scripts/han137/hail_ground.gdshader"),
			preload("res://scripts/han137/split.gdshader"),
		])
	if 1 in prep_ally_indices or "uram" in chapter_story_encounter.get("party",[]):
		shaders.append_array([
			preload("res://scripts/uram_00129/fist.gdshader"),
			preload("res://scripts/uram_00129/earth.gdshader"),
			preload("res://scripts/uram_00129/bloom.gdshader"),
			preload("res://scripts/uram_00129/ground.gdshader"),
			preload("res://scripts/uram_plant_impact.gdshader"),
			preload("res://scripts/jingak_hint_dissolve.gdshader"),
			preload("res://scripts/res060/parry.gdshader"),
			preload("res://scripts/uram_ultimate_pressure.gdshader"),
			preload("res://scripts/uram_res072_wave.gdshader"),
			preload("res://scripts/uram_taunt_flare.gdshader"),
			preload("res://scripts/uram_taunt_pressure.gdshader"),
			preload("res://scripts/wildlife/parry_halo.gdshader"),
			preload("res://scripts/wildlife/parry_focus.gdshader"),
		])
		if chapter_story_number==10:
			shaders.append(preload("res://scripts/wildlife/boss_wave.gdshader"))
	if 2 in prep_ally_indices or "saebom" in chapter_story_encounter.get("party",[]):
		shaders.append(preload("res://scripts/saebom_approved/rally_golden_veil.gdshader"))
	# Match the wildlife sweep and boar charge variants used in combat.
	if chapter_story_number > 0:
		shaders.append(preload("res://scripts/wildlife/softjade.gdshader"))
		if chapter_story_number >= 5:
			shaders.append(preload("res://scripts/res056/boar_eye_flame.gdshader"))
		if chapter_story_number == 10:
			shaders.append(preload("res://scripts/res056/boar_wind_cap.gdshader"))
	var target:=SubViewport.new()
	target.size=Vector2i(4,4)
	target.disable_3d=true
	target.gui_disable_input=true
	target.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(target)
	var rim:=preload("res://scripts/ready_circle_electricity.gd").new()
	rim.position=Vector2(2,2)
	rim.scale=Vector2.ONE*.04
	target.add_child(rim)
	for shader in shaders:
		var probe:=ColorRect.new()
		probe.mouse_filter=Control.MOUSE_FILTER_IGNORE
		probe.size=Vector2(4,4)
		var mat:=ShaderMaterial.new()
		mat.shader=shader
		probe.material=mat
		target.add_child(probe)
	# Prime the result programs once on the existing isolated 4x4 canvas.
	# Keep the Shader resources resident, never the videos or battle nodes.
	if not result191_primed:
		result191_primed=true
		for fx in preload("res://scripts/result191/ceremony.gd").PROGRAMS.values():
			var pass_rect:=ColorRect.new()
			pass_rect.size=Vector2(4,4)
			var program:=ShaderMaterial.new()
			program.shader=fx
			program.set_shader_parameter("victory",true)
			program.set_shader_parameter("axis",.695)
			pass_rect.material=program
			target.add_child(pass_rect)
	# Touch the fist atlas and its first fracture before simultaneous melee.
	if 1 in prep_ally_indices or "uram" in chapter_story_encounter.get("party",[]):
		for atlas in [preload("res://assets/uram501/amber.png"),preload("res://assets/uram501/fracture.png")]:
			var sprite:=Sprite2D.new()
			sprite.texture=atlas
			sprite.centered=false
			sprite.region_enabled=true
			sprite.region_rect=Rect2(0,0,192,128)
			sprite.scale=Vector2(4./192.,4./128.)
			target.add_child(sprite)
	# Han's crescent uses canvas triangles, a different GL program from rectangles.
	if 0 in prep_ally_indices:
		var ribbon := Node2D.new()
		var material := ShaderMaterial.new()
		material.shader = preload("res://scripts/han137/crescent.gdshader")
		ribbon.material = material
		target.add_child(ribbon)
		ribbon.draw.connect(func():
			RenderingServer.canvas_item_add_triangle_array(ribbon.get_canvas_item(),
				PackedInt32Array([0,1,2]), PackedVector2Array([Vector2.ZERO,Vector2(4,0),Vector2(0,4)]),
				PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE]),
				PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN]))
		, CONNECT_ONE_SHOT)
	RenderingServer.frame_post_draw.connect(target.queue_free,CONNECT_ONE_SHOT)

func _install_hunt_map() -> void:
	# Extend the map just beyond its painted edges so the complete view can pan
	# at the default zoom while the HUD stays anchored to the screen.
	var map_shader := Shader.new()
	map_shader.code = """
shader_type canvas_item;
uniform float scene_zoom = .704;
uniform vec2 scene_pan = vec2(0.0);
uniform float prep_ground_angle = 0.0;
uniform vec2 prep_inverse_x = vec2(1.0,0.0);
uniform vec2 prep_inverse_y = vec2(0.0,1.0);
uniform vec2 prep_source_metric = vec2(1.7777778,1.0);
uniform vec2 painted_x = vec2(1.,0.);
uniform vec2 painted_y = vec2(0.,1.);
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec2 p = UV - vec2(0.5) - scene_pan;
	vec2 metric = p * prep_source_metric;
	vec2 planar = metric.x * prep_inverse_x + metric.y * prep_inverse_y;
	vec2 painted_p = planar.x * painted_x + planar.y * painted_y;
	vec2 uv = painted_p / prep_source_metric * (.704 / max(scene_zoom,.001)) + vec2(.5);
	uv = vec2(1.0) - abs(vec2(1.0) - mod(uv, vec2(2.0)));
	COLOR = tint * texture(TEXTURE, uv);
}
"""
	hunt_map = ShaderMaterial.new()
	hunt_map.shader = map_shader
	# At the approved preparation angle, show the painting without orbit distortion.
	var painted := _prep_projection_for_angles(PREP_PAINT_ANGLES.x, PREP_PAINT_ANGLES.y)
	hunt_map.set_shader_parameter("painted_x",painted.x)
	hunt_map.set_shader_parameter("painted_y",painted.y)
	ground.material = hunt_map

func build_scenery() -> void:
	# The supplied dirt painting already includes edge clouds and foliage.
	# This small rock uses a distinct unpainted location and remains independent.
	var rock := MATCH.picture(battlefield,preload("res://assets/environment/rock-v018.png"),Rect2(767,346,38,25))
	rock.name = "ReactiveRock"
	rock.pivot_offset = Vector2(rock.size.x*.5,rock.size.y*.85)


func _add_meadow_corner_haze() -> void:
	var haze := ColorRect.new()
	haze.name = "MeadowCornerHaze"
	haze.z_as_relative=false;haze.z_index=-1
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	vec2 corner = min(UV, vec2(1.0) - UV);
	float fade = 1.0 - smoothstep(0.0, 1.0, length(corner / vec2(0.15, 0.20)));
	COLOR = vec4(0.61, 0.79, 0.85, fade * 0.26);
}
"""
	var haze_material := ShaderMaterial.new()
	haze_material.shader = shader
	haze.material = haze_material
	add_child(haze)
	haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func fit_layout() -> void:
	_fit_hunt_chrome(ViewportLayout.content_rect(size))
	if use_common_meadow and not (formation_vs != null and transition_elapsed >= 0.0):
		update_camera(0.0)

func _fit_hunt_chrome(safe_area:Rect2)->void:
	var safe_start:=safe_area.position
	var safe_end:=safe_area.end
	var safe_size:=safe_area.size
	var fit := maxf(.1,minf(safe_size.x/DESIGN.x,safe_size.y/DESIGN.y))
	canvas.scale = Vector2.ONE*fit
	canvas.position = safe_start+(safe_size-DESIGN*fit)*.5
	var start := (safe_start-canvas.position)/fit
	var end := (safe_end-canvas.position)/fit
	var chrome := _combat_chrome_rect()
	combat_safe = Rect2((chrome.position - canvas.position) / fit, chrome.size / fit)
	header_left.position = combat_safe.position if combat_layout else start
	if combat_layout:
		header_left.position.x = (_combat_left_edge() - canvas.position.x) / fit
	header_right.position = Vector2(combat_safe.end.x - DESIGN.x, combat_safe.position.y) if combat_layout else Vector2(end.x - DESIGN.x, start.y)
	preparation_power.position = Vector2(480 - 1673.0 * .5 * PREP_02E_SCALE, -canvas.position.y/fit)
	power_header.position = preparation_power.position
	if combat_layout or chapter_story_number > 0:
		var center_chrome := _combat_center_header_rect()
		var center_in_canvas := Rect2((center_chrome.position-canvas.position)/fit,center_chrome.size/fit)
		power_header.position = Vector2(center_in_canvas.get_center().x - 1673.0 * .5 * PREP_02E_SCALE, center_in_canvas.position.y - 4.0 * PREP_02E_SCALE)
	if combat_layout:
		exit_button.position = -_combat_art_bounds(combat_back_art).position
		var speed_art := _combat_art_bounds(speed_indicator)
		speed_indicator.position = Vector2(DESIGN.x - 120.0 - speed_art.size.x, 0) - (speed_art.position - speed_indicator.position)
		var auto_icon: TextureRect = auto_button.get_meta("toggle_icon")
		var auto_art := _combat_art_bounds(auto_icon)
		auto_button.position = Vector2(DESIGN.x - 120.0 - speed_art.size.x - 12.0 - auto_art.end.x, -auto_art.position.y)
	# The safe area belongs to interactive chrome, not scenery.
	var full_start := -canvas.position/fit
	var full_size := size/fit
	for group in [power_header, preparation_power]:
		var sky := group.get_node_or_null("PowerSkyBackdrop") as Control
		if sky:
			sky.position=full_start-group.position
			sky.size=Vector2(full_size.x,134.222*.7+start.y-full_start.y)
	if formation_vs != null:
		branch_video.position = full_start + full_size * .5 - branch_video.pivot_offset
	elif is_instance_valid(branch_video):
		branch_video.fit_background(Rect2(full_start,full_size))
	battle_header.position = Vector2(-45, start.y + 6.0)
	roster_home = Vector2(start.x,end.y-940.0*PREP_02E_SCALE)
	footer_left_home = roster_home
	footer_right_home = Vector2(end.x-DESIGN.x,roster_home.y)
	roster_edge.position = roster_home
	footer_left.position = footer_left_home
	footer_right.position = footer_right_home
	combat_controls.position = Vector2(0,end.y-DESIGN.y)
	if combat_layout:
		_fit_party_skill_controls()
	if is_instance_valid(power_lock_button):
		var art := power_lock_button.get_child(0) as TextureRect
		art.position = Vector2(5, 5) * fit
		art.size = Vector2(48, 48) * fit
		power_lock_button.size = Vector2(58, 58) * fit
		power_lock_button.position = Vector2(chrome.end.x - 60.*fit - _combat_art_bounds(art).end.x, chrome.position.y - _combat_art_bounds(art).position.y)
	_fit_pause_chrome(safe_area, chrome, fit)
	_fit_stone_controls(fit)
	_fit_integrated_header()
	_fit_countdown_to_vs()


func _place_stone_control(button: DemoButton, role: String, at: Vector2, fit: float) -> void:
	if not is_instance_valid(button):return
	var parent_transform := button.get_parent().get_global_transform_with_canvas() as Transform2D
	var local_unit := Vector2.ONE * fit / parent_transform.get_scale().abs()
	button.scale = Vector2.ONE
	button.position = parent_transform.affine_inverse() * (get_global_transform_with_canvas() * at)
	button.size = Vector2(48,48) * local_unit
	var art = StoneControlArt.attach(button,role)
	art.scale = local_unit * .5
	art.show_variant(1 if role == "lock" else 2)
	art.show_state(rules.auto_enabled,battle_speed)


func _fit_stone_controls(fit: float) -> void:
	if not combat_layout:return
	var left := Vector2(24,24)*fit
	var right := Vector2(size.x-72*fit,24*fit)
	_place_stone_control(exit_button,"back",left,fit)
	_place_stone_control(auto_button,"auto",right-Vector2(120*fit,0),fit)
	_place_stone_control(speed_button,"speed",right-Vector2(60*fit,0),fit)
	_place_stone_control(battle_settings_button,"settings",right,fit)
	_place_stone_control(power_lock_button,"lock",Vector2(right.x,size.y-72*fit),fit)
	# Hide only the old parent TextureRect's drawing; its child button stays interactive.
	speed_indicator.self_modulate.a = 0.0
	speed_label.hide()
	_fit_stone_pause_controls(fit)


func _fit_stone_pause_controls(fit: float) -> void:
	if not combat_layout or not is_instance_valid(exit_popup):return
	_place_stone_control(pause_back,"back",Vector2(24,24)*fit,fit)
	_place_stone_control(pause_settings_button,"settings",Vector2(size.x-72*fit,24*fit),fit)


func _begin_stone_opening() -> void:
	stone_vs_fade_age=-1.
	battle_vs_art.modulate.a=1.
	stone_opening=StoneOpening.new()
	stone_opening.hunt=self
	stone_opening.commit_requested.connect(finish_battle_transition)
	stone_opening.completed.connect(func():stone_vs_fade_age=0.;stone_opening=null)
	add_child(stone_opening)
	if is_instance_valid(ink66):
		stone_opening.vfx.hide()
		battle_vs_art.self_modulate.a=0.
		stone_opening.boxes.hide()
	# Freeze the actual prepared camera; only the UI overlay moves before commit.
	battlefield.queue_redraw()


func _step_stone_opening(delta: float) -> float:
	if is_instance_valid(stone_opening):
		var active=stone_opening
		var available:float=active.advance(delta)
		# Recenter and restore scale on the existing VS clock, even while combat is held.
		battle_recenter_age=minf(active.age,VS_RECENTER_SECONDS)
		update_camera(0.)
		return available
	if running and not result_shown and stone_vs_fade_age>=0.:
		stone_vs_fade_age+=delta
		battle_vs_art.modulate.a=StoneOpening.versus_alpha(stone_vs_fade_age)
	return delta


func _combat_chrome_rect() -> Rect2:
	var fit := maxf(.1,minf(size.x/DESIGN.x,size.y/DESIGN.y))
	return Rect2(Vector2.ZERO,size).grow(-COMBAT_EDGE*fit)

func _combat_left_edge() -> float:
	return _combat_chrome_rect().position.x

func _combat_center_header_rect() -> Rect2:
	# D0090 changes side controls, but explicitly retains the shipped VS/timer.
	var safe := ViewportLayout.startup_controls_rect(size)
	var display_scale := (get_viewport().get_final_transform()*get_global_transform_with_canvas()).get_scale().abs()
	var inset := Vector2.ONE*46.0/display_scale
	return safe.grow_individual(-inset.x,-inset.y,-inset.x,-inset.y)

func _combat_art_bounds(icon: TextureRect) -> Rect2:
	var texture := icon.texture
	if not combat_icon_coverage.has(texture):
		var image := texture.get_image()
		var coverage := Rect2(Vector2.ZERO, Vector2.ONE)
		if image != null and not image.is_empty():
			if image.is_compressed():
				image.decompress()
			var image_size := Vector2(image.get_size())
			var bounds := Rect2(image.get_used_rect())
			coverage = Rect2(bounds.position / image_size, bounds.size / image_size)
		combat_icon_coverage[texture] = coverage
	var used: Rect2 = combat_icon_coverage[texture]
	var art_size := texture.get_size()
	art_size *= minf(icon.size.x / art_size.x, icon.size.y / art_size.y)
	return Rect2(icon.position + (icon.size - art_size) * .5 + used.position * art_size, used.size * art_size)


func _build_chapter_preparation_foes(parent: Node2D) -> void:
	var species_list: Array = chapter_story_encounter.prey if not stone_run.is_empty() else ChapterOneCatalog.encounter(chapter_story_number).prey
	for i in species_list.size():
		var species: String = species_list[i]
		var actor: NativeBoar
		if i == 0 and deer is NativeBoar and deer.native_species == species:
			actor = deer
		else:
			actor = NativeBoar.new()
			actor.native_species = species
			actor.world_height = 90
			actor.heading = -PI * .72
			parent.add_child(actor)
			if not actor.is_native_ready():
				actor.queue_free()
				for prior in chapter_prep_foes:
					if prior != deer: prior.queue_free()
				for prior in chapter_prep_foe_tags: prior.queue_free()
				chapter_prep_foes.clear()
				chapter_prep_foe_tags.clear()
				push_error("Chapter One prep could not load its exact wildlife roster")
				return
			actor.set_physics_process(false)
			actor.presentation_paused = true
		if ApprovedDeerPose.supports(species):
			BattleToon.apply(actor.camera, .72)
		if chapter_story_number>10:
			var animal:String=chapter_story_encounter.forest_species[i]
			var presentation=preload("res://scripts/wildlife164/presentation.gd")
			if chapter_story_number==15 and animal=="adult":animal="Boar"
			if presentation.FOREST.has(animal):
				var layer_view=presentation.new()
				actor.add_child(layer_view)
				layer_view.configure_story(chapter_story_number if stone_run.is_empty() else 0,animal)
				layer_view.setup(actor,actor,animal,0)
				layer_view.hide()
				actor.set_meta("expansion_view",layer_view)
		actor.name = "ChapterPrepFoe%d" % i
		var kinds:Array=chapter_story_encounter.get("forest_species",[])
		var bow=i<kinds.size() and kinds[i]=="Archer"
		var bow_slot=1
		if bow and kinds.count("Archer")==2:bow_slot=0 if kinds.find("Archer")==i else 2
		actor.set_meta("chapter_prep_slot", bow_slot if bow else int(ENEMY_FRONT_FILL[i]))
		chapter_prep_foes.append(actor)
		var tag := layer(battlefield)
		tag.name = "ChapterPrepEnemyMelee%d" % i
		build_level(tag, false, "enemy-ranged" if bow else "enemy-melee")
		chapter_prep_foe_tags.append(tag)
	chapter_prep_setup_ok = true


static func battlefield_ground_heading(cam:Camera3D,d:Vector2)->float:
	if d.is_zero_approx():return 0.0
	if not is_instance_valid(cam):return atan2(d.x,d.y)
	var p:=cam.unproject_position(Vector3.ZERO)
	var x:=cam.unproject_position(Vector3.RIGHT)-p
	var z:=cam.unproject_position(Vector3.BACK)-p
	var det:=x.cross(z)
	if absf(det)<.0001:return atan2(d.x,d.y)
	var ground:=Vector2(d.cross(z),x.cross(d))/det
	return atan2(ground.x,ground.y)

func _setup_prep_equipment() -> void:
	if 0 in prep_ally_indices:
		var han := hunters[0]
		var han_view := HanModel.new()
		han_view.duel_binding = true
		han_view.tune_duel_attacks = true
		han.add_child(han_view)
		han_view.hunt137 = true
		if han_view.bind_duel(han.pivot, null, han.camera):
			prep_han_view = han_view
			if chapter_story_number > 0:
				BattleToon.apply(han.camera, .62)
		else:
			han_view.queue_free()
	if 1 in prep_ally_indices:
		var tank := hunters[1] as Frontline.Uram
		prep_club_visible = tank.club.visible
		tank.enable_campaign_right_shield()
		tank.prep_shield_face_camera = true
	if RULES.SAEBOM in prep_ally_indices:
		var view := hunters[RULES.SAEBOM]
		for mesh: MeshInstance3D in view.pivot.find_children("*", "MeshInstance3D", true, false):
			prep_saebom_donor_layers[mesh] = mesh.layers
		prep_saebom_view = CampaignSaebomPrep.new(view)
	prep_saebom_knife = Node2D.new()
	battlefield.add_child(prep_saebom_knife)
	prep_saebom_knife.z_index = 2
	prep_saebom_knife.draw.connect(_draw_prep_saebom_knife)

func _draw_prep_saebom_knife() -> void:
	var han := hunters[0] as Frontline.Han
	if prep_han_view == null and is_instance_valid(han) and han.visible and han.has_spear_anchor():
		var tip := prep_saebom_knife.to_local(han.spear_tip_world())
		var wrist3d := han.skeleton.to_global(han.skeleton.get_bone_global_pose(han.hand_index).origin)
		var wrist := prep_saebom_knife.to_local(han.display.to_global(han.camera.unproject_position(wrist3d)))
		EquipmentGleam.spear(prep_saebom_knife,prey_art.soft,tip,wrist)

func _end_prep_equipment() -> void:
	if prep_han_view != null:
		prep_han_view.restore_duel_donor()
		prep_han_view.queue_free()
		prep_han_view = null
	var tank := hunters[1] as Frontline.Uram
	if is_instance_valid(tank) and tank.campaign_right_shield:
		tank.disable_campaign_right_shield()
		tank.club.visible = prep_club_visible
	if prep_saebom_view != null:
		prep_saebom_view.dispose()
		prep_saebom_view = null
		for mesh: MeshInstance3D in prep_saebom_donor_layers:
			mesh.layers = int(prep_saebom_donor_layers[mesh])
		prep_saebom_donor_layers.clear()
	if is_instance_valid(prep_saebom_knife):
		prep_saebom_knife.hide()
		prep_saebom_knife.queue_free()
		prep_saebom_knife = null


func _sync_chapter_preparation_foes() -> void:
	if not chapter_prep_setup_ok: return
	var preparing := transition_elapsed < 0.0 and not running and not is_instance_valid(chapter_story_battle) and not result_shown
	deer.hide()
	deer.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	prep_tags[hunters.size()].hide()
	for i in chapter_prep_foes.size():
		var actor := chapter_prep_foes[i]
		var tag := chapter_prep_foe_tags[i]
		actor.visible = preparing
		tag.visible = preparing and arrival_finished
		if not preparing:
			actor.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
			continue
		actor.position = prep_cell_center(int(actor.get_meta("chapter_prep_slot")), false)
		actor.scale = Vector2.ONE * PREP_PREY_SCALE * BATTLEFIELD_MODEL_MULTIPLIER * _preparation_prey_multiplier(actor.native_species)
		actor.heading = battlefield_ground_heading(actor.camera, -prep_global_projection.basis_xform(PREP_ALLY_FORWARD))
		actor.sample_native_phase("idle", fposmod(pose_clock * PREP_PREY_IDLE_RATE + .29 * i, maxf(.01, actor.native.length(NativeBoar.Prey.clips(actor.native_species).idle))))
		if actor.has_meta("expansion_view"):
			var layer_view=actor.get_meta("expansion_view")
			layer_view.holder.rotation.y=actor.heading
			layer_view.forest_pose("idle",0.,pose_clock+.29*i,.3,0.,Vector2.ZERO,null)
		actor.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		ActorSize.apply(actor, actor.native_species, _resting_battlefield_zoom(),_prey_idle_size(actor.native_species))
		tag.position = actor.position + Vector2(0, -actor.world_height * actor.scale.y * ally_display_correction(actor.display) - PREP_PREY_LEVEL_CLEARANCE)


func build_arrival() -> void:
	arrival_duration = .97
	var vs_layer := layer()
	vs_layer.z_index = 4
	if chapter_story_number > 0:
		formation_vs = vs_layer
		formation_vs.name = "HuntFormationVersus"
		formation_vs.modulate.a = FORMATION_VS_OPACITY
		branch_video = BranchVS.new()
		branch_video.include_backdrop = false
		branch_video.title_enabled = false
		branch_video.name = "HuntFormationBurningTitle"
		formation_vs.add_child(branch_video)
		branch_video.pivot_offset = Vector2(480,268)
		branch_video.scale = Vector2.ONE * FORMATION_VS_SCALE
		# The V6 opening owns this path; do not load retired burning-title atlas pages.
		formation_vs_ally = MATCH.picture(formation_vs, preparation_han_portrait.texture, FORMATION_VS_PORTRAIT_RECT)
		formation_vs_ally.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var enemy_art := preparation_power.get_node("HuntEnemyReadinessPortrait") as TextureRect
		formation_vs_enemy = MATCH.picture(formation_vs, enemy_art.texture, FORMATION_VS_PORTRAIT_RECT)
		formation_vs_enemy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		formation_vs.hide()
	else:
		_build_legacy_battle_vs(vs_layer)
	preparation.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	header.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	advance_arrival(0.0)


func _build_legacy_battle_vs(vs_layer: Control) -> void:
	match_vs = MATCH.versus(vs_layer,VS_CENTER,156)
	match_vs.root.hide()
	branch_video=BranchVS.new()
	vs_layer.add_child(branch_video)
	branch_video.hide()
	vs_ally=app.picture(vs_layer,_vs_hunter_portrait(selected_hunter),Rect2(100.5,117.5,285,275))
	vs_ally.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var enemy_vs_rect := Rect2(536,53.5,380,329)
	if _presented_prey_species()==ChapterOneCatalog.JUVENILE:
		var old_size := enemy_vs_rect.size
		enemy_vs_rect.size *= HUNT_JUVENILE_BOAR_MODEL_SCALE
		enemy_vs_rect.position += (old_size-enemy_vs_rect.size)*Vector2(.5,.70)
	vs_enemy=app.picture(vs_layer,_vs_prey_portrait(),enemy_vs_rect)
	vs_enemy.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vs_enemy.material=ReadinessArt.vs_portrait_material(vs_enemy.texture,false)
	vs_ally_name=caption(vs_layer,"",Rect2(145,398,180,35),23,Color("fae4bc"))
	vs_enemy_name=caption(vs_layer,"",Rect2(637,398,180,35),23,Color("fae4bc"))
	vs_ally_name.hide();vs_enemy_name.hide()
	for name_label in [vs_ally_name,vs_enemy_name]:
		name_label.add_theme_color_override("font_outline_color",Color("261b14"))
		name_label.add_theme_constant_override("outline_size",1)
	for x in [191,683]:
		var rule:=ColorRect.new()
		rule.color=Color("bc8652");rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
		rule.position=Vector2(x,398);rule.size=Vector2(88,1)
		vs_layer.add_child(rule);rule.hide();vs_name_rules.append(rule)
	vs_ally.hide();vs_enemy.hide()
	impact_atlas = AtlasTexture.new()
	impact_atlas.atlas = preload(PREP_ART+"impact-soft.png")
	impact_atlas.filter_clip = true
	match_impact = MATCH.picture(vs_layer,impact_atlas,Rect2(VS_CENTER-Vector2(93,93),Vector2(186,186)))
	match_impact.hide()

func advance_arrival(delta: float) -> void:
	if arrival_finished: return
	arrival_elapsed = minf(arrival_duration,arrival_elapsed+delta)
	for part: Control in [header,preparation_power,placement_grid]:
		part.modulate.a = smoothstep(0.0,.20,arrival_elapsed)
	var roster_progress := clampf((arrival_elapsed-.13)/.60,0,1)
	var footer_progress := clampf((arrival_elapsed-.29)/.68,0,1)
	roster_edge.modulate.a = smoothstep(0,.55,roster_progress)
	roster_edge.position.x = roster_home.x-22*(1.0-entry_ease(roster_progress))
	for part: Control in [footer_left,footer_right]:
		part.modulate.a = smoothstep(0,.55,footer_progress)
	footer_left.position.y = footer_left_home.y+18*(1.0-entry_ease(footer_progress))
	footer_right.position.y = footer_right_home.y+18*(1.0-entry_ease(footer_progress))
	if arrival_elapsed >= arrival_duration:
		arrival_finished = true
		prep_sound_button.show()
		if is_instance_valid(prep_camera_button): prep_camera_button.show()
		preparation.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		header.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		fit_layout()
		if is_instance_valid(prep_auto153) and not app.hunt_auto.locked:prep_auto153.show()
		if chapter_story_number == 6 and is_instance_valid(prep_auto153) and prep_auto153.visible and _pref153() and not app.model.state.get("hunt_ch1_completed",{}).get("ch1-06",false):
			app.toast("AUTO 켜짐 · 고기는 받고, 별은 직접 조작할 때만 기록돼요.",3.5)
		preparation_ready.emit()

func entry_ease(progress: float) -> float:
	return Tween.interpolate_value(0.0,1.0,progress,1.0,Tween.TRANS_BACK,Tween.EASE_OUT)

func _animate_formation_vs(before: float, elapsed: float) -> void:
	# Use the original ignition and burn. The long ash hold is omitted so the
	# introduction leaves room for a clear look at the formation.
	var progress := elapsed / FORMATION_VS_SECONDS
	var entry := BranchVS.authored_ease((elapsed - .19) / .49)
	formation_vs.modulate.a = FORMATION_VS_OPACITY * (1.0 - smoothstep(.90, 1.0, progress))
	var center := branch_video.position + branch_video.pivot_offset
	var separation := FORMATION_VS_PORTRAIT_OFFSET + (1.0 - entry) * 101.0
	formation_vs_ally.position = center - Vector2(separation, 0) - formation_vs_ally.size * .5
	formation_vs_enemy.position = center + Vector2(separation, 0) - formation_vs_enemy.size * .5
	formation_vs_ally.modulate.a = entry
	formation_vs_enemy.modulate.a = entry
	var shrink := smoothstep(.57, 1.0, progress)
	branch_video.scale = Vector2.ONE * lerpf(FORMATION_VS_SCALE, .06, shrink)
	branch_video.present(elapsed)
	if before < VS_CONTACT and elapsed >= VS_CONTACT:
		_play_vs_collision()


func animate_battle_vs(before: float, elapsed: float) -> void:
	match_vs.root.hide();match_impact.hide()
	var time := elapsed * VS_PLAYBACK_RATE
	var active := elapsed < VS_SECONDS
	branch_video.visible = active
	if active:
		branch_video.present(time, true)
	var q:=BranchVS.authored_ease((time-.19)/.49)
	var ending:=BranchVS.exit_amount(time)
	vs_ally.visible=active;vs_enemy.visible=active
	vs_ally.position.x=243.-177.*(1.-q)-36.*(1.-ending)-vs_ally.size.x*.5
	vs_enemy.position.x=726.+175.*(1.-q)+36.*(1.-ending)-vs_enemy.size.x*.5
	vs_ally.modulate.a=q*ending;vs_enemy.modulate.a=q*ending
	vs_ally_name.text=["한결","우람","새봄","가희","바우"][selected_hunter]
	vs_enemy_name.text=_presented_prey_name()
	for name_label in [vs_ally_name,vs_enemy_name]:
		name_label.visible=active
		name_label.modulate.a=BranchVS.authored_ease((time-.77)/.2)*ending
	for rule in vs_name_rules:
		rule.visible=active;rule.modulate.a=BranchVS.authored_ease((time-.77)/.2)*ending
	if before*VS_PLAYBACK_RATE<VS_CONTACT and time>=VS_CONTACT:
		_play_vs_collision()


func _play_vs_collision() -> void:
	hunt_audio.cue("S11",2)
	app.audio.hold_hunt_vs_cue(hunt_audio.VS_COLLISION.get_length() + AudioServer.get_output_latency())


func crop(texture: Texture2D, rect: Rect2) -> AtlasTexture:
	var result := AtlasTexture.new()
	result.atlas = texture
	result.region = rect
	result.filter_clip = true
	return result

func hunter_portrait(index: int) -> Texture2D:
	return HeroPortraits.normal_for(index)

const Strategy25=preload("res://scripts/hunt_strategy25.gd")
var guide25
func build_preparation() -> void:
	preparation = layer()
	if not stone_run.is_empty():preparation.hide()
	if _free_formation() and Strategy25.available(chapter_story_encounter):
		guide25=Strategy25.new()
		preparation.add_child(guide25)
		guide25.build(self)
	roster_edge = layer(preparation)
	footer_left = layer(preparation)
	footer_right = layer(preparation)
	preparation_power = layer(preparation)
	preparation_power.z_as_relative=false;preparation_power.z_index=1200
	power_header = MATCH.layer(canvas,Vector2.ZERO)
	# VS, portraits and both ratings remain readable above all cinematic VFX.
	power_header.z_as_relative = false
	power_header.z_index = 1200
	prep_image(roster_edge,preload(PREP_02E_DIR+"roster-stone.png"),Rect2(35,684,607,238))
	var fixed_story := chapter_story_number in range(1,6) and not _free_formation()
	prep_label(roster_edge,"고정 편성" if fixed_story else "출전 편성",Rect2(104,703,122,37),21,Color("f5e8ce"))
	prep_label(roster_edge,"%d / %d"%[prep_ally_count,FormationPolicy.LIMIT if _free_formation() else prep_ally_count],Rect2(124,734,89,40),25,Color("f5e8ce"),PREP_02E_BOLD)
	if not fixed_story:
		prep_image(roster_edge,preload(PREP_02E_DIR+"previous.svg"),Rect2(49,821,36,58))
		prep_image(roster_edge,preload(PREP_02E_DIR+"next.svg"),Rect2(566,821,36,58))
	var slot_positions := [138.0,283.0,424.0]
	for index in slot_positions.size():
		var x: float = slot_positions[index]
		if index>=prep_ally_count:
			if fixed_story:continue
			var add := make_button(roster_edge,"",prep_rect(Rect2(x,800,100,96)),_open_party_picker)
			add.name = "HuntPartyAdd%d" % index
			add.accessibility_name = "사냥단 편성"
			clear_button_art(add)
			prep_image(add,preload(PREP_02E_DIR+"empty-slot.svg"),Rect2(0,0,100,96))
			continue
		var hunter_index := prep_ally_indices[index]
		var card := make_button(roster_edge,"",prep_rect(Rect2(x,800,96,96)),select_hunter.bind(hunter_index))
		clear_button_art(card)
		card.name = "Hunter%d"%hunter_index
		var mask := Panel.new()
		mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mask.size = card.size
		mask.add_theme_stylebox_override("panel",box(Color.WHITE,Color.WHITE,11))
		mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		card.add_child(mask)
		prep_image(mask,preload(PREP_02E_DIR+"slot-background.svg"),Rect2(0,0,96,96))
		var portrait := HeroPortraits.roster_for(hunter_index)
		prep_image(mask,portrait,Rect2(0,0,96,96),TextureRect.STRETCH_KEEP_ASPECT_CENTERED).name="HunterPortrait_"+FORMATION_HERO_IDS[hunter_index]
		var frame := Panel.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.size = card.size
		card.add_child(frame)
		style_portrait(frame,index==0)
		portrait_frames.append(frame)
		if fixed_story:continue
		var swap := make_button(card,"",prep_rect(Rect2(75,56,44,44)),_open_party_picker)
		swap.name = "HuntPartySwap%d" % hunter_index
		swap.accessibility_name = "사냥단 편성"
		clear_button_art(swap)
		prep_image(swap,preload(PREP_02E_DIR+"swap.svg"),Rect2(0,0,44,44))
	prep_image(footer_left,preload(PREP_02E_DIR+"bag-shadow.svg"),Rect2(689,880,105,33))
	prep_image(footer_left,preload(PREP_02E_DIR+"bag-contact.svg"),Rect2(698.5,888.5,69,18))
	prep_bag_button = make_button(footer_left,"",prep_rect(Rect2(688,813,92,102)),app.inventory_summary)
	prep_bag_button.name = "HuntPreparationBag"
	prep_bag_button.accessibility_name = "가방"
	clear_button_art(prep_bag_button)
	prep_image(prep_bag_button,preload(PREP_02E_DIR+"bag.png"),Rect2(0,0,92,102),TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	prep_image(footer_right,preload(PREP_02E_DIR+"quick-shadow.svg"),Rect2(1073.5,893.5,251,28))
	prep_image(footer_right,preload(PREP_02E_DIR+"start-shadow.svg"),Rect2(1335.2,893.2,274.6,28.6))
	var start := prep_action("전투 시작",Rect2(1335,824,286,90),Rect2(91,19,164,50),30,preload("res://assets/ui/d0097/figma-final/prepare-plate.png"),start_combat,Color("572d14"),false)
	start.name = "StartBattle"
	var quick := prep_action("빠른 출전",Rect2(1073,824,247,90),Rect2(63,19,149,50),26,preload("res://assets/ui/d0097/figma-final/auto-plate.png"),quick_deploy,Color("f9ead0"))
	quick.name="QuickDeploy"
	quick_deploy_button = quick
	_refresh_quick_deploy()
	preparation_han_portrait = build_match_header(preparation_power, false)
	prep_ally_portrait = build_match_header(power_header, true)
	if chapter_story_number > 0:
		# The same header survives the preparation footer's exit animation.
		preparation_power.hide()
		preparation_han_portrait = prep_ally_portrait
		power_header.show()
	else:
		power_header.hide()

func build_match_header(parent: Control, in_battle: bool) -> TextureRect:
	if not use_common_meadow:ReadinessArt.sky(parent)
	var ally := prep_image(parent,_latest_power_portrait(selected_hunter),Rect2(643,4,105,105),TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	ally.name = "HuntBattleAllyPortrait" if in_battle else "HuntAllyReadinessPortrait"
	var enemy_art := preload(PREP_02E_DIR+"deer-portrait.png") if chapter_story_number<=10 and not Stone.modern(stone_run) and _presented_prey_species()==ChapterOneCatalog.FLOWER else _portrait_for_prey()
	var enemy := prep_image(parent,enemy_art,Rect2(963,4,120,104),TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	enemy.name = "HuntBattleEnemyPortrait" if in_battle else "HuntEnemyReadinessPortrait"
	var vs := prep_image(parent,preload(PREP_02E_DIR+"vs-stone.png"),Rect2(784,15,136,145))
	if in_battle:
		battle_vs_art = vs
		vs.texture = StoneOpening.FINAL_VS
		vs.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		vs.position.x = (1673.0 * PREP_02E_SCALE - vs.size.x) * .5
	vs.name = "HuntBattleStoneVS" if in_battle else "HuntPreparationStoneVS"
	var ratings := _preparation_power_ratings()
	var stones := [preload("res://assets/ui/result-followup-00121/power-ally.svg"),preload("res://assets/ui/result-followup-00121/power-enemy.svg")]
	var colors := [Color("72c8ff"),Color("ff7568")]
	var plate_names := ["HuntBattleAllyPowerPlate","HuntBattleEnemyPowerPlate"] if in_battle else ["HuntAllyPowerPlate","HuntEnemyPowerPlate"]
	for index in stones.size():
		var x := (1673.0*.5-68.0-10.0-185.0 if index==0 else 1673.0*.5+68.0+10.0) if in_battle else (604.0 if index==0 else 930.0)
		var plate := prep_image(parent,stones[index],Rect2(x,106,185,41))
		plate.name = plate_names[index]
		plate.flip_h=index==1
		var value_shade:=TextureRect.new()
		value_shade.name="PowerValueShade";value_shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var gradient:=Gradient.new()
		gradient.offsets=PackedFloat32Array([0.,.22,.78,1.])
		gradient.colors=PackedColorArray([Color(0,0,0,0),Color(0,0,0,.32),Color(0,0,0,.32),Color(0,0,0,0)])
		var texture:=GradientTexture2D.new();texture.gradient=gradient
		texture.fill_from=Vector2(0,.5);texture.fill_to=Vector2(1,.5)
		value_shade.texture=texture;value_shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		plate.add_child(value_shade);value_shade.size=plate.size
		prep_label(plate,MATCH.format_power(ratings[index]),Rect2(0,4,185,38),30,colors[index],PREP_02E_NUMBERS)
	if in_battle and chapter_story_preview:
		var planned: Array = chapter_story_encounter.prey if not stone_run.is_empty() else ChapterOneCatalog.encounter(chapter_story_number).prey
		var roster := caption(parent,"적 %d마리" % planned.size() if planned.size() > 1 else _presented_prey_name(),Rect2(),12)
		roster.name = "ChapterPrepEnemyRosterCaption"
		roster.hide()
	if in_battle:
		var dim:TextureRect=app.picture(parent,preload("res://assets/ui/result-00121/timer-shadow.svg"),Rect2(441.75,32.4867,77,31))
		dim.name="BattleCountdownShadow"
		dim.z_as_relative=false
		dim.z_index=2099
		for face in [ally,enemy]:face.z_index=1
	_layout_match_header(parent,in_battle)
	return ally


func _free_formation() -> bool:
	return bool(chapter_story_encounter.get("free_formation", false))

func _latest_power_portrait(index:int)->Texture2D:
	return SkillHUD.PORTRAITS[["hangyeol","uram","saebom","gahui","bau"][clampi(index,0,4)]]

func _formation_slot_count() -> int:
	return 5 if _free_formation() else 3

func _eligible_hunt_party() -> Array:
	if not stone_run.is_empty():return chapter_story_encounter.party
	if not _free_formation(): return chapter_story_encounter.get("opening_party",ChapterOneCatalog.SOLO)
	var result: Array = []
	for id in FormationPolicy.HEROES:
		if HeroGrowth.owns(app.model.state,id): result.append(id)
	return result


func _quick_deploy_plan() -> Dictionary:
	var party: Array = []
	var cells := {}
	for i in _formation_slot_count():
		cells[FORMATION_HERO_IDS[i]] = assigned_cells[i]
		if i in prep_ally_indices: party.append(FORMATION_HERO_IDS[i])
	# Authored story parties may include recruits while the party picker is locked.
	var eligible := _eligible_hunt_party().duplicate()
	for hero in party:
		if hero not in eligible: eligible.append(hero)
	var limit := 1 if rules.first_hunt else int(chapter_story_encounter.get("party_limit", QuickDeploy.MAX_PARTY))
	return QuickDeploy.plan(party, eligible, cells, ALLY_CELLS.size(), limit)


func _refresh_quick_deploy() -> void:
	if is_instance_valid(quick_deploy_button):
		quick_deploy_button.disabled = running or transition_elapsed >= 0.0 or not _quick_deploy_plan().enabled
		quick_deploy_button.modulate.a = .5 if quick_deploy_button.disabled else 1.0


func quick_deploy() -> void:
	if not arrival_finished or running or transition_elapsed >= 0.0 or app.modal or not app.application_active: return
	var plan := _quick_deploy_plan()
	if not plan.enabled: return
	for i in _formation_slot_count():
		assigned_cells[i] = int(plan.cells.get(FORMATION_HERO_IDS[i], -1))
	formation_changed = true
	var selected: Array[String] = []
	selected.assign(plan.party)
	var previous: Array = []
	for i in prep_ally_indices: previous.append(FORMATION_HERO_IDS[i])
	if selected != previous:
		app.audio.cue("deploy")
		_confirm_party(selected)
		return
	app.audio.cue("deploy")
	update_actors(0.0)
	_refresh_quick_deploy()


func _open_party_picker() -> void:
	if not _free_formation() or not arrival_finished or running or transition_elapsed >= 0.0 or app.modal or not app.application_active:
		return
	clear_formation_drag()
	touch_points.clear()
	pan_pointer = -2
	var picker := HuntParty.new()
	picker.app = app
	picker.tactics_enabled=is_instance_valid(guide25)
	for id: String in HeroGrowth.HEROES:
		if HeroGrowth.owns(app.model.state, id):
			picker.owned.append(id)
	for id: String in _eligible_hunt_party():
		picker.eligible.append(id)
	for i in prep_ally_indices:
		var id: String = FORMATION_HERO_IDS[i]
		if id in picker.eligible: picker.pending.append(id)
	picker.chapter_title = "사냥 준비 - 01. "+preload("res://scripts/dawn158.gd").TITLES[0] if chapter_story_number<=10 else "사냥 준비 - "+ChapterOneCatalog.Expansion.caption(chapter_story_number)
	picker.canceled.connect(_close_party_picker)
	picker.confirmed.connect(_confirm_party)
	party_picker = picker
	party_picker_header_visibility.assign([power_header.visible, preparation_power.visible])
	power_header.hide()
	preparation_power.hide()
	# The picker owns this screen; elevated combat chrome must not escape above it.
	app.modal = true
	add_child(picker)
	picker.z_index = 1500
	picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _close_party_picker(confirming := false) -> bool:
	if not is_instance_valid(party_picker):
		return false
	party_picker.queue_free()
	party_picker = null
	if party_picker_header_visibility.size() == 2:
		power_header.visible = party_picker_header_visibility[0]
		preparation_power.visible = party_picker_header_visibility[1]
	party_picker_header_visibility.clear()
	app.modal = false
	# Back discards pending edits, but cannot restore revoked test-only grants.
	if not confirming and FormationPolicy.test_recruitment_enabled():
		var available := _eligible_hunt_party()
		for i in prep_ally_indices:
			if FORMATION_HERO_IDS[i] not in available:
				app._prepare_hunt_stage(int(app.hunt_stage), false)
				break
	return true


func _confirm_party(chosen: Array[String]) -> void:
	var eligible := _eligible_hunt_party()
	if not _free_formation() or not FormationPolicy.valid(chosen,eligible): return
	var validated := HuntParty.active_party({HuntParty.SAVE_KEY: chosen}, eligible)
	if chosen != validated:
		return
	var last: Array[String] = []
	for i in prep_ally_indices:
		last.append(FORMATION_HERO_IDS[i])
	if validated == last:
		_close_party_picker()
		return
	# Prepare only the newly selected heavy character source before rebuilding.
	# Main owns the await so freeing this screen cannot abandon the continuation.
	var change:Dictionary={"party":validated.duplicate(),"cells":assigned_cells.duplicate(),"drag":formation_changed,"zoom":zoom,"pan":pan}
	_close_party_picker(true)
	app._prepare_hunt_stage(int(app.hunt_stage),false,change)


func _prey_is_adult() -> bool:
	return deer is NativeBoar and deer.native_species == "adult"

func _presented_prey_species() -> String:
	if Stone.modern(stone_run):return chapter_story_encounter.prey[0]
	if chapter_story_number>0:
		var planned:Array=ChapterOneCatalog.encounter(chapter_story_number).get("prey",[])
		if not planned.is_empty():return str(planned[0])
	return ChapterOneCatalog.ADULT if _prey_is_adult() else ChapterOneCatalog.FLOWER


static func _preparation_prey_multiplier(species: String) -> float:
	if species==ChapterOneCatalog.JUVENILE: return HUNT_JUVENILE_BOAR_MODEL_SCALE
	return PREP_DEER_MODEL_SCALE if species in [ChapterOneCatalog.STAG, ChapterOneCatalog.FLOWER] else 1.0

func _presented_prey_is_boar() -> bool:
	return _presented_prey_species() in [ChapterOneCatalog.JUVENILE,ChapterOneCatalog.ADULT]


func _presented_prey_name() -> String:
	if Stone.modern(stone_run) and chapter_story_encounter.forest_species[0]=="forest":return "꽃사슴"
	if chapter_story_number==60:return "단군왕검"
	if chapter_story_number==55:return "성문 수비대장"
	if chapter_story_number>10:return ChapterOneCatalog.Expansion.NAMES[chapter_story_encounter.forest_species[0]]
	match _presented_prey_species():
		ChapterOneCatalog.JUVENILE:return "어린 수퇘지"
		ChapterOneCatalog.ADULT:return "큰 멧돼지"
		ChapterOneCatalog.STAG:return "수사슴"
		_:return "꽃사슴"


func _portrait_for_prey() -> Texture2D:
	if chapter_story_number>10:
		var kind:String=chapter_story_encounter.forest_species[0]
		if kind=="forest":return APPROVED_DEER
		if chapter_story_number==60 and kind=="Chief":return preload("res://folio295/Dangun.res")
		if chapter_story_number==55 and kind=="Captain":return preload("res://scripts/gate181.res")
		if kind=="Archer":return preload("res://scripts/asadal_archer180.res")
		if kind in ["Weasel","RedFox","ForestFox","Marten","BlackBear","BrownBear","Wolf","Tiger","Lynx"]:
			return load("res://assets/ui/wildlife198/"+kind+".png")
		if kind not in ["adult","juvenile"]:return load("res://assets/ui/chapters541/"+kind+".png")
	match _presented_prey_species():
		ChapterOneCatalog.JUVENILE:return preload("res://assets/ui/hunt-stage-information/final/young_boar.png")
		ChapterOneCatalog.ADULT:return preload("res://assets/ui/hunt-stage-information/final/boss_boar.png")
	return APPROVED_DEER


func _preparation_power_ratings() -> Array[int]:
	var prey_power := rules.deer_max_hp*RULES.COUNTER_DAMAGE
	if Stone.modern(stone_run):
		prey_power=0
		for data in Stone.wave_data(stone_run):prey_power+=int(data[1])+10*int(data[2])
		return [rules.hunter_hp*int(RULES.SKILLS.thrust.damage),prey_power]
	if chapter_story_number in range(1,ChapterOneCatalog.ALL_KEYS.size()+1) and stone_run.is_empty():
		var allies:=0
		for i in prep_ally_indices:
			if i>=0 and i<story_party_stats.size():allies+=ChapterOneCatalog.Early.rating(story_party_stats[i])
		var row:=ChapterOneCatalog.encounter(chapter_story_number)
		prey_power=0
		for j in row.prey.size():
			var stats:=ChapterOneCatalog.Expansion.stats(chapter_story_number,j) if chapter_story_number>10 else ChapterOneCatalog.field_stats(chapter_story_number,row.prey[j],chapter_story_encounter.get("free_replay",false))
			prey_power+=ChapterOneCatalog.Early.rating(stats)
		return [allies,prey_power]
	if chapter_story_number > 0:
		prey_power = 0
		for species: String in ChapterOneCatalog.encounter(chapter_story_number).get("forest_species",ChapterOneCatalog.encounter(chapter_story_number).prey):
			prey_power += int(ChapterOneCatalog.field_stats(chapter_story_number,species,chapter_story_encounter.get("free_replay",false)).power)
	return [rules.hunter_hp*int(RULES.SKILLS.thrust.damage),prey_power]


func begin_chapter_record_entry(show_reward: bool) -> void:
	chapter_record_entry = true
	advance_arrival(arrival_duration)
	chapter_record_entry_duration = CHAPTER_RECORD_RIVER_DURATION
	chapter_record_river = AudioStreamPlayer.new()
	chapter_record_river.stream = load("res://assets/audio/d0004-approved/river-flow.wav")
	chapter_record_river.bus = &"Environment"
	chapter_record_river.volume_db = -9.0
	add_child(chapter_record_river)
	chapter_record_river.play()
	sync_chapter_record_audio()
	if show_reward:
		var reward := preload("res://scripts/intro_hand_axe_reward.gd").new()
		add_child(reward)
		reward.play(prep_bag_button)
		chapter_record_entry_duration = reward.DURATION
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED


func sync_chapter_record_audio() -> void:
	if is_instance_valid(chapter_record_river):
		chapter_record_river.stream_paused = not app.application_active or app.modal


func _advance_chapter_record_entry(delta: float) -> void:
	chapter_record_entry_age += delta
	if is_instance_valid(chapter_record_river):
		var river_gain := 1.0 - smoothstep(.15, CHAPTER_RECORD_RIVER_DURATION, chapter_record_entry_age)
		chapter_record_river.volume_db = -9.0 + linear_to_db(maxf(.001, river_gain))
		if chapter_record_entry_age >= CHAPTER_RECORD_RIVER_DURATION:
			chapter_record_river.stop()
			chapter_record_river.queue_free()
			chapter_record_river = null
	if chapter_record_entry_age < chapter_record_entry_duration:
		return
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	chapter_record_entry = false
	update_toggles()
	app.sync_audio()

func prep_rect(rect: Rect2) -> Rect2:
	return Rect2(rect.position * PREP_02E_SCALE, rect.size * PREP_02E_SCALE)


func prep_image(parent: Control, texture: Texture2D, rect: Rect2, stretch := TextureRect.STRETCH_SCALE) -> TextureRect:
	var picture := app.picture(parent,texture,prep_rect(rect)) as TextureRect
	picture.stretch_mode = stretch
	return picture


func prep_label(parent: Control, value: String, rect: Rect2, font_size: int, ink: Color, font: Font = PREP_02E_BLACK) -> Label:
	var label := caption(parent,value,prep_rect(rect),roundi(font_size*PREP_02E_SCALE),ink)
	label.add_theme_font_override("font",font)
	label.add_theme_color_override("font_shadow_color",Color(0.11,0.07,0.03,.9))
	label.add_theme_constant_override("shadow_offset_x",0)
	label.add_theme_constant_override("shadow_offset_y",1)
	return label


func prep_action(label: String, rect: Rect2, text_rect: Rect2, font_size: int, texture: Texture2D, action: Callable, ink: Color, shadow := true) -> DemoButton:
	var button := make_button(footer_right,"",prep_rect(rect),action)
	button.accessibility_name = label
	clear_button_art(button)
	prep_image(button,texture,Rect2(Vector2.ZERO,rect.size),TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	var text := prep_label(button,label,text_rect,font_size,ink)
	if not shadow:
		text.remove_theme_color_override("font_shadow_color")
	return button


func clear_button_art(control: DemoButton) -> void:
	for state in ["normal","hover","pressed","disabled","focus"]:
		control.add_theme_stylebox_override(state,StyleBoxEmpty.new())

func style_portrait(frame: Panel, selected: bool) -> void:
	var outline := box(Color.TRANSPARENT,Color("1fadff") if selected else Color("53616b"),11)
	outline.draw_center = false
	outline.set_border_width_all(1)
	frame.add_theme_stylebox_override("panel",outline)


func select_hunter(index: int) -> void:
	if index not in prep_ally_indices:return
	if not arrival_finished or transition_elapsed>=0 or running:return
	selected_hunter = index
	hunt_audio.cue("S02")
	for i in portrait_frames.size():
		style_portrait(portrait_frames[i],prep_ally_indices[i]==index)
	preparation_han_portrait.texture = _latest_power_portrait(index)
	if prep_ally_portrait:
		prep_ally_portrait.texture = preparation_han_portrait.texture
	if duel_ally_portrait:
		duel_ally_portrait.texture = hunter_portrait(index)

func build_duel_header() -> void:
	header = layer()
	header_left = layer(header)
	header_right = layer(header)
	prep_sound_button = make_button(header_right,"",prep_rect(Rect2(1535,19,77,77)),open_preparation_sound)
	prep_sound_button.z_as_relative = false
	prep_sound_button.z_index = CHROME_Z
	prep_sound_button.name = "HuntPreparationSound"
	prep_sound_button.accessibility_name = "소리 설정"
	prep_sound_button.set_meta("semantic_text",prep_sound_button.accessibility_name)
	clear_button_art(prep_sound_button)
	prep_image(prep_sound_button,preload("res://assets/ui/combat-stone-00119/settings.png"),Rect2(0,0,77,77))
	prep_sound_button.hide()
	prep_camera_button = make_button(header_right,"",prep_rect(Rect2(1442,19,77,77)),_toggle_prep_camera_guide)
	prep_camera_button.z_as_relative = false
	prep_camera_button.z_index = CHROME_Z
	prep_camera_button.name = "HuntPreparationCamera"
	prep_camera_button.accessibility_name = "카메라 조정 (F7)" if OS.has_feature("windows") else "카메라 조정"
	clear_button_art(prep_camera_button)
	prep_image(prep_camera_button,preload("res://assets/ui/result-followup-00121/camera-stone.png"),Rect2(0,0,77,77))
	prep_camera_button.hide()
	if _auto_scope153():
		prep_auto153=toggle_control(header_right,prep_rect(Rect2(1349,19,77,77)),"AUTO","auto",_toggle_prep153)
		prep_auto153.name="PreparationAuto153"
		prep_auto153.z_as_relative=false
		prep_auto153.z_index=CHROME_Z
		prep_auto153.hide()
		_refresh_prep153()
	location_brush = TextureRect.new()
	location_brush.name="HuntPreparationLocation";location_brush.mouse_filter=Control.MOUSE_FILTER_IGNORE
	header_left.add_child(location_brush)
	location_brush.position=prep_rect(Rect2(135,21.5,310,77)).position
	location_brush.size=prep_rect(Rect2(0,0,310,77)).size
	var stage_title:String = ChapterOneCatalog.Expansion.caption(chapter_story_number) if chapter_story_number>0 else "초원"
	if not stone_run.is_empty():stage_title=Stone.ROOMS[stone_run.room].title+"   "+str(stone_run.wave)+" / 3"
	location_caption = prep_label(location_brush,stage_title,Rect2(0,0,310,77),33,Color.WHITE)
	location_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	location_caption.autowrap_mode=TextServer.AUTOWRAP_OFF
	exit_button = make_button(header_left,"",prep_rect(Rect2(45,21.5,77,77)),request_exit)
	exit_button.z_as_relative = false
	exit_button.z_index = CHROME_Z
	exit_button.name = "ExitHunt"
	clear_button_art(exit_button)
	prep_back_art = prep_image(exit_button,preload("res://assets/ui/combat-stone-00119/back.png"),Rect2(0,0,77,77))
	combat_back_art = app.picture(exit_button,preload("res://assets/ui/combat-stone-00119/back.png"),Rect2(0,0,48,48))
	combat_back_art.hide()
	battle_header = layer(header)
	battle_header.hide()
	ally_hud = layer(battle_header)
	enemy_hud = layer(battle_header)
	hunter_bar = hp_bar(ally_hud,Rect2(339,32,160,32),true,true)
	deer_bar = hp_bar(enemy_hud,Rect2(552,32,160,32),false,true)
	hunter_health_text = caption(hunter_bar,"",Rect2(0,0,155,27),15,Color.WHITE)
	deer_health_text = caption(deer_bar,"",Rect2(0,0,155,27),15,Color.WHITE)
	for text in [hunter_health_text,deer_health_text]:
		text.add_theme_color_override("font_outline_color",Color("331a12"))
		text.add_theme_constant_override("outline_size",4)
	duel_ally_portrait = app.picture(ally_hud,hunter_portrait(selected_hunter),Rect2(303,13,46,49))
	duel_ally_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var deer_portrait: TextureRect = app.picture(enemy_hud,_portrait_for_prey(),Rect2(701,11,54,52))
	deer_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# This first encounter uses the same level on both portraits.
	for badge in [[ally_hud,321],[enemy_hud,730]]:
		var brush: TextureRect = app.picture(badge[0],NAME_BRUSH,Rect2(badge[1]-28,57,56,16))
		brush.modulate.a = .8
		caption(brush,"Lv %d"%(HeroGrowth.read(app.model.state, ChapterOneCatalog.ALLY_HAN).level if badge[0]==ally_hud else (20 if Stone.modern(stone_run) else ChapterOneCatalog.prey_level(chapter_story_number))),Rect2(0,0,56,16),11)
	auto_button = toggle_control(header_right, Rect2(806, 10, 46, 46), "AUTO", "auto", toggle_auto)
	speed_indicator = app.picture(header_right, preload("res://assets/ui/hunt-readiness/X2-0.png"), Rect2(868, 10, 46, 46))
	speed_indicator.name = "HuntSpeed"
	speed_indicator.accessibility_name = "전투 속도 1배"
	speed_button = make_button(speed_indicator, "", Rect2(0,0,46,46), toggle_speed)
	speed_button.name = "HuntSpeedToggle"
	clear_button_art(speed_button)
	speed_button.accessibility_name = "전투 속도 1배, 눌러 2배로 전환"
	speed_label = caption(speed_indicator, "1X", Rect2(12,33,22,11), 9, Color("f4e1b5"))
	var speed_ink := StyleBoxFlat.new()
	speed_ink.bg_color = Color("171c1c")
	speed_ink.set_corner_radius_all(2)
	speed_label.add_theme_stylebox_override("normal", speed_ink)
	speed_indicator.hide()
	_build_pause_chrome()
	power_lock_button = HuntPowerUI.LockButton.new()
	power_lock_button.name = "HuntPowerLockEntry"
	power_lock_button.accessibility_name = "절전 화면 잠금"
	power_lock_button.z_index = 2100
	power_lock_button.hide()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		power_lock_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	power_lock_button.pressed.connect(app.lock_hunt_screen)
	add_child(power_lock_button)
	app.picture(power_lock_button, PowerEntryArt, Rect2(5, 5, 48, 48))
	update_toggles()

func _can_show_hunt_power_entry() -> bool:
	return battle_toggles_unlocked and running and not chapter_record_entry and not result_shown and not app.modal and app.application_active and rules.outcome.is_empty() and not _story_bottom_controls_locked()


func can_open_hunt_power_settings() -> bool:
	return _can_show_hunt_power_entry() and not exit_popup


func clear_hunt_power_input() -> void:
	pan_pointer = -2
	touch_points.clear()
	clear_formation_drag()
	power_lock_button.clear()
	for button in [battle_settings_button, exit_button, auto_button, speed_button]:
		if is_instance_valid(button):button.clear()
	for card in party_cards:
		card.hud.cancel_touch()
	if is_instance_valid(chapter_story_battle):
		for hud in chapter_story_battle.huds:
			hud.cancel_touch()
	get_viewport().gui_release_focus()


var auto_rank:=0
var auto_seconds:=0
var auto_age:=0.
var auto_admitted:=false

func cancel_timed_auto()->void:
	# Releasing the power lock resumes live play. Re-locking cannot roll this entry again.
	if auto_admitted and not result_shown:
		auto_seconds=0
		auto_rank=0
		auto_age=0.

func _admit_auto()->void:
	auto_admitted=true
	auto_rank=AutoMastery.effective(app.model.state,chapter_story_number)
	auto_seconds=AutoMastery.duration(chapter_story_number,auto_rank)

func _timed_auto_frame(delta:float)->void:
	if not app.application_active or app.modal or exit_popup!=null or result_shown:return
	auto_age=minf(auto_seconds,auto_age+delta)
	if auto_age<auto_seconds-.000001:return
	var b=chapter_story_battle
	var payout:=AutoMastery.resolve(chapter_story_number,auto_rank,randi_range(0,99))
	b.elapsed=float(auto_seconds)+b.join_presentation_seconds
	b.ended=true
	b.story_outcome="win" if payout>0 else "loss"
	rules.outcome=b.story_outcome
	show_result()

func enable_hunt_power_auto() -> void:
	if battle_toggles_unlocked and not _story_bottom_controls_locked():
		rules.set_auto(true)
		if is_instance_valid(chapter_story_battle):chapter_story_battle.assist_used=true
		update_toggles()


func hunt_power_requires_guide_input() -> bool:
	return is_instance_valid(chapter_story_battle) and is_instance_valid(story_cutin) and story_cutin.visible


func _update_hunt_power_presentation(delta: float) -> void:
	var locked: bool = app.hunt_auto.locked
	power_lock_button.visible = not locked and _can_show_hunt_power_entry()
	if not locked:
		if _power_saved_colors.is_empty():
			return
		for item in _power_saved_colors:
			if is_instance_valid(item):
				item.modulate = _power_saved_colors[item]
		for viewport in _power_render_always:
			if is_instance_valid(viewport) and not result_shown:
				viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_power_saved_colors.clear()
		_power_render_always.clear()
		_power_viewports.clear()
		return

	var layers: Array = [header_left, header_right, power_header, battle_header, battle_countdown, battle_settings_button, combat_controls, preparation, battle_vfx_under, battle_vfx_front, damage_numbers, power_result]
	for bar in hunter_field_bars:
		layers.append(bar.get_parent())
	if is_instance_valid(prey_hp):
		layers.append(prey_hp.get_parent())
	if is_instance_valid(chapter_story_battle):
		layers.append(chapter_story_battle.hud_parent)
		layers.append(chapter_story_battle.bars_paint)
	for item in layers:
		if not is_instance_valid(item):
			continue
		if not _power_saved_colors.has(item):
			_power_saved_colors[item] = item.modulate
		item.modulate.a = 0.0

	# Pose sampling and the simulation still run normally. Only the actor
	# subviewports are throttled, since the lock does not need 60 rendered frames.
	if _power_viewports.is_empty() or (_power_previewing and running):
		_power_viewports.assign(find_children("*", "SubViewport", true, false))
		_power_previewing = not running
	_power_render_wait -= delta
	var render_frame: bool = _power_render_wait <= 0.0 and app.application_active and not result_shown
	if render_frame:
		_power_render_wait = 1.0 / 12.0
	for viewport: SubViewport in _power_viewports:
		if not is_instance_valid(viewport):
			continue
		var mode := viewport.render_target_update_mode
		if mode == SubViewport.UPDATE_ALWAYS:
			_power_render_always[viewport] = true
		if render_frame:
			if mode != SubViewport.UPDATE_DISABLED or _power_render_always.has(viewport):
				viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		else:
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _toggle_prep_camera_guide() -> void:
	if is_instance_valid(prep_camera_guide) and arrival_finished and not running and not app.modal:
		pan_pointer = -2
		touch_points.clear()
		clear_formation_drag()
		prep_camera_guide.toggle_guide()

func toggle_control(parent: Control, rect: Rect2, label: String, asset: String, action: Callable) -> DemoButton:
	var button := make_button(parent,"",rect,action)
	clear_button_art(button)
	var icon: TextureRect = app.picture(button,load("res://assets/ui/hunt-readiness/"+label+"-0.png"),Rect2(Vector2.ZERO,rect.size))
	button.set_meta("toggle_icon",icon)
	button.set_meta("toggle_name",label)
	button.accessibility_name = label
	return button

func _auto_scope153()->bool:
	return stone_run.is_empty() and not chapter_record_entry and battle_toggles_unlocked and chapter_story_number in range(1,ChapterOneCatalog.ALL_KEYS.size()+1)

func used_auto153()->bool:
	return auto_admitted or rules.auto_enabled or (is_instance_valid(chapter_story_battle) and AutoMastery.is_assisted(chapter_story_battle))

func _pref153()->bool:
	return bool(app.settings.get_value("app","hunt_auto_enabled_153",false))

func _save_pref153(value:bool)->void:
	var before:=_pref153()
	app.settings.set_value("app","hunt_auto_enabled_153",value)
	if app.settings.save(app.prefs_path)!=OK:
		app.settings.set_value("app","hunt_auto_enabled_153",before)
		app.toast("자동 전투 설정을 저장하지 못했어요.",2.)

func _refresh_prep153()->void:
	var icon:TextureRect=prep_auto153.get_meta("toggle_icon")
	icon.texture=load("res://assets/ui/hunt-readiness/AUTO-%d.png"%int(_pref153()))
	prep_auto153.accessibility_name="스킬 자동 사용 "+("켜짐" if _pref153() else "꺼짐")

func _toggle_prep153()->void:
	if not arrival_finished or running or start_pending or combat_layout or app.modal or app.hunt_auto.locked:return
	_save_pref153(not _pref153())
	_refresh_prep153()
	app.toast("AUTO 켜짐  ·  고기만 획득" if _pref153() else "직접 조작  ·  별 기록 도전",1.6)

func toggle_auto() -> void:
	if is_instance_valid(auto_info) and auto_info.consumed(): return
	if not battle_toggles_unlocked or exit_popup or app.modal or result_shown or _story_bottom_controls_locked():return
	hunt_audio.cue("S06")
	rules.set_auto(running and not rules.auto_enabled)
	if running and _auto_scope153():_save_pref153(rules.auto_enabled)
	if rules.auto_enabled and is_instance_valid(chapter_story_battle):chapter_story_battle.assist_used=true
	update_toggles()


func toggle_speed() -> void:
	if not battle_toggles_unlocked or not running or exit_popup or app.modal or result_shown or _story_bottom_controls_locked(): return
	battle_speed = 2.0 if battle_speed == 1.0 else 1.0
	if is_instance_valid(chapter_story_battle):
		chapter_story_battle.hud_charge_rate=battle_speed*Engine.time_scale
		chapter_story_battle.hud_sound_enabled=hunt_audio.enabled and not hunt_audio.paused
		chapter_story_battle._sync_skill_huds(0.)
	else:update_combat_ui(0.)
	update_toggles()

func update_toggles() -> void:
	if not battle_toggles_unlocked:
		rules.set_auto(false)
	auto_button.visible=battle_toggles_unlocked and combat_layout and running and not chapter_record_entry and not _story_bottom_controls_locked()
	auto_button.disabled=not auto_button.visible
	speed_indicator.visible = auto_button.visible
	speed_button.disabled = not auto_button.visible
	speed_indicator.texture = load("res://assets/ui/hunt-readiness/X2-%d.png" % int(battle_speed == 2.0))
	speed_button.accessibility_name = "전투 속도 %d배, 눌러 %d배로 전환" % [int(battle_speed), 1 if battle_speed == 2.0 else 2]
	speed_indicator.accessibility_name = "전투 속도 %d배" % int(battle_speed)
	speed_label.text = "%dX" % int(battle_speed)
	var active:bool=rules.auto_enabled
	var icon:TextureRect=auto_button.get_meta("toggle_icon")
	icon.texture=load("res://assets/ui/hunt-readiness/AUTO-%d.png"%int(active))
	auto_button.set_meta("active",active)
	auto_button.accessibility_description="AUTO %s"%("ON" if active else "OFF")
	if is_instance_valid(auto_info):
		auto_button.accessibility_description+=" · 숙련도 %d단계 · 길게 눌러 진행도 보기"%auto_info.rank
	for button in [auto_button,speed_button]:
		var art = button.get_node_or_null("StoneControlsArt")
		if art:art.show_state(active,battle_speed)


var field_lesson
func build_combat() -> void:
	combat = layer()
	combat.hide()
	combat_controls = layer(combat)
	party_skill_controls = layer(combat_controls)
	party_skill_controls.name = "HuntPartySkillControls"
	if stage_one_one and rules.first_hunt and not app.model.state.get("first_combat_controls_learned",false) and not app.model.state.get("tutorial_skipped",false):
		add_child(preload("res://scripts/first_combat_guide.gd").new(self))
	elif preload("res://scripts/battle_lesson.gd").eligible(self):
		field_lesson=preload("res://scripts/battle_lesson.gd").new(self)
		add_child(field_lesson)
	# Keep the interactive cards above depth-sorted actors and battlefield effects,
	# with story cut-ins and pause chrome still in front.
	party_skill_controls.z_index = 1000
	for index in hunters.size():
		var hud:=SkillHUD.new()
		hud.position=Vector2(447. if prep_ally_count==1 and index==0 else 354.6+92.4*index,437)
		hud.chain_allowed=not (stage_one_one and (rules.first_hunt or chapter_story_number == 0))
		hud.hunt_han_portraits = true
		party_skill_controls.add_child(hud)
		hud.reset(["hangyeol","uram","saebom","gahui","bau"][index],true)
		hud.enable_duel_ready_feedback()
		hud.enable_portrait_damage_feedback()
		hud.requested.connect(_on_party_skill_requested.bind(index))
		party_cards.append({"hud":hud,"button":hud.chain_button,"portrait":hud.portrait,"charges":hud.orbs,"hp":hud.hp})
		var head:=NativeHud.create_head(combat_controls,true)
		RolePlate.attach(head.panel, ReadinessArt.hero_role(FORMATION_HERO_IDS[index]), HeroGrowth.read(app.model.state,HeroGrowth.HEROES[index]).level)
		head_headers.append(head)
		hunter_markers.append(head.panel)
		hunter_field_bars.append(head.bar)
	var enemy:=NativeHud.create_head(combat_controls,false)
	RolePlate.attach(enemy.panel,"enemy-melee",(20 if Stone.modern(stone_run) else ChapterOneCatalog.prey_level(chapter_story_number)))
	head_headers.append(enemy)
	prey_hud=enemy.panel
	prey_hp=enemy.bar
	prey_hp.max_value=rules.deer_max_hp

func build_level(marker: Control, ally: bool, role:String="", index := 0) -> void:
	var brush:TextureRect=app.picture(marker,load(ReadinessArt.ART+"brush/lv-brush-"+("ally" if ally else "enemy")+"-up3.png"),Rect2(-30,-12,60,25))
	brush.modulate.a=1.0
	var badge:=Panel.new()
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	marker.add_child(badge)
	badge.position=Vector2(-26,-9)
	badge.size=Vector2(19,19)
	var skin:=StyleBoxFlat.new()
	skin.bg_color=Color("202020")
	skin.set_corner_radius_all(4)
	badge.add_theme_stylebox_override("panel",skin)
	var glyph:TextureRect=app.picture(badge,ReadinessArt.role_texture(role if not role.is_empty() else "ally-melee" if ally else "enemy-melee"),Rect2(0,0,19,19))
	glyph.name="HuntCombatType";glyph.set_meta("combat_role",role)
	glyph.material=ReadinessArt.role_material()
	var label:=caption(marker,"Lv.%d"%(HeroGrowth.read(app.model.state, HeroGrowth.HEROES[index]).level if ally else (20 if Stone.modern(stone_run) else ChapterOneCatalog.prey_level(chapter_story_number))),Rect2(-4,-9,38,19),11,Color.WHITE)
	label.name="HuntLevelText"
	label.add_theme_constant_override("outline_size",3)
	label.add_theme_color_override("font_outline_color",Color.BLACK)


func open_preparation_sound() -> void:
	if not arrival_finished or not preparation.visible or start_pending or transition_elapsed>=0.0 or running or result_shown or exit_popup or app.modal or not app.application_active:return
	clear_formation_drag()
	pan_pointer = -2
	touch_points.clear()
	app.show_sound_settings(app.close_modal)


func _build_pause_chrome() -> void:
	battle_settings_button = _make_battle_settings_button(self)
	battle_settings_button.z_as_relative = false
	battle_settings_button.z_index = CHROME_Z
	battle_settings_button.hide()
	battle_countdown = caption(self, "", Rect2(Vector2.ZERO, COMBAT_TIMER_SIZE), 23, Color("fff0ca"))
	var black_font := FontVariation.new()
	black_font.base_font = StoneControlArt.FONT
	black_font.variation_opentype = {0x77676874:900.0}
	battle_countdown.add_theme_font_override("font",black_font)
	battle_countdown.add_theme_font_size_override("font_size",18)
	battle_countdown.name = "HuntRemainingTime"
	battle_countdown.accessibility_name = "남은 전투 시간"
	battle_countdown.add_theme_constant_override("outline_size",1)
	battle_countdown.add_theme_color_override("font_outline_color",Color(0,0,0,.85))
	battle_countdown.add_theme_color_override("font_shadow_color",Color(0,0,0,.8))
	battle_countdown.add_theme_constant_override("shadow_offset_x",0)
	battle_countdown.add_theme_constant_override("shadow_offset_y",1)
	battle_countdown.z_index = 2100
	battle_countdown.hide()


func _make_battle_settings_button(parent: Control) -> DemoButton:
	var button := make_button(parent, "", Rect2(0, 0, 48, 48), open_battle_effect_settings)
	button.name = "HuntEffectSettings"
	button.accessibility_name = "게임 설정"
	clear_button_art(button)
	app.picture(button, preload(PREP_02E_DIR+"settings.png"), Rect2(0, 0, 48, 48))
	return button


func open_battle_effect_settings() -> void:
	if not running or result_shown or chapter_record_entry or app.modal or not app.application_active:
		return
	_cancel_battle_end()
	clear_hunt_power_input()
	app.show_combat_effect_settings(app.close_modal)
	app.overlay.z_index = 3100


func _fit_party_skill_controls() -> void:
	var cards: Array = []
	if is_instance_valid(chapter_story_battle):
		cards.assign(chapter_story_battle.ordered_skill_huds())
	else:
		for i in prep_ally_indices:
			cards.append(party_cards[i].hud)
	var visible_cards := cards.filter(func(hud: Control) -> bool: return hud.visible)
	if visible_cards.is_empty():
		return
	# V6 reserves the bottom-right corner for lock; keep the live skill strip centered.
	var centered_bounds := combat_safe
	var width := (248.+278.*maxi(0,visible_cards.size()-1))*SkillHUD.RIGHT_HUD_SCALE
	centered_bounds.size.x = combat_safe.get_center().x + width*.5 - centered_bounds.position.x
	SkillHUD.layout_bottom(visible_cards,centered_bounds,combat_controls.position)


func _fit_pause_chrome(safe_area: Rect2, chrome: Rect2, fit: float) -> void:
	if is_instance_valid(battle_settings_button):
		var top_right := Vector2(chrome.end.x,chrome.position.y)
		var art := _combat_art_bounds(battle_settings_button.get_child(0))
		battle_settings_button.position = top_right - Vector2(art.end.x,art.position.y) * fit
		battle_settings_button.scale = Vector2.ONE * fit

	if is_instance_valid(pause_actions):
		pause_actions.scale = Vector2.ONE * fit
		pause_actions.position = safe_area.get_center()
		pause_back.position = Vector2(_combat_left_edge(), chrome.position.y) - _combat_art_bounds(pause_back.get_child(0)).position * fit
		pause_back.scale = Vector2.ONE * fit
		pause_settings_button.position = battle_settings_button.position
		pause_settings_button.scale = battle_settings_button.scale
	if is_instance_valid(exit_shade):
		exit_shade.size = size
	_fit_stone_pause_controls(fit)


func _layout_match_header(group:Control,in_battle:bool)->void:
	# Approved 4558:822 preparation and 5622:2232 combat coordinates.
	# Portrait and lacquer plate share a bottom edge, with the portrait at the outside end.
	var specs:Dictionary
	if in_battle:
		specs={"HuntBattleAllyPortrait":Rect2(302.381,8.7633,54.8857,51),"HuntBattleEnemyPortrait":Rect2(600.753,8.7633,58.8462,51),"HuntBattleStoneVS":Rect2(443.5,13.2367,73.5,69.5),"HuntBattleAllyPowerPlate":Rect2(329.824,36.2367,106.157,23.527),"HuntBattleEnemyPowerPlate":Rect2(524.02,36.2367,106.157,23.527)}
	else:
		specs={"HuntAllyReadinessPortrait":prep_rect(Rect2(530.28,6.36,94.623,87.924)),"HuntEnemyReadinessPortrait":prep_rect(Rect2(1044.68,6.36,101.451,87.924)),"HuntPreparationStoneVS":prep_rect(Rect2(773.57,14.07,126.714,119.818)),"HuntAllyPowerPlate":prep_rect(Rect2(577.6,53.72,183.014,40.56)),"HuntEnemyPowerPlate":prep_rect(Rect2(912.39,53.72,183.014,40.56))}
	for child in group.get_children():
		if not specs.has(str(child.name)):continue
		var rect:Rect2=specs[str(child.name)]
		child.position=rect.position;child.size=rect.size
		if "Portrait" in str(child.name):child.z_index=1
		if "PowerPlate" in str(child.name):
			for label in child.get_children():
				if label.name=="PowerValueShade":label.size=rect.size
				if label is Label:
					label.position=Vector2(rect.size.x*.15,0);label.size=Vector2(rect.size.x*.70,rect.size.y)
					label.add_theme_font_size_override("font_size",17)


func _fit_integrated_header()->void:
	if not combat_layout and chapter_story_number<=0:return
	var center:float=combat_safe.get_center().x
	power_header.position=Vector2(center-480.,combat_safe.position.y-24.)
	_layout_match_header(power_header,true)


func _fit_countdown_to_vs() -> void:
	if not is_instance_valid(battle_countdown) or not is_instance_valid(battle_vs_art): return
	var local := get_global_transform_with_canvas().affine_inverse() * battle_vs_art.get_global_transform_with_canvas()
	# The stone and timer share one center after the header has been laid out,
	# regardless of the safe-area source used by the side buttons.
	battle_countdown.size = COMBAT_TIMER_SIZE.max(battle_countdown.get_combined_minimum_size())
	battle_countdown.scale = local.get_scale().abs()
	battle_countdown.position = local * (battle_vs_art.size * .5) - battle_countdown.size * battle_countdown.scale * .5

func _refresh_battle_countdown() -> void:
	if not running or not is_instance_valid(battle_countdown):return
	var seconds := -1
	if is_instance_valid(chapter_story_battle):
		seconds = ceili(maxf(0.,float(chapter_story_battle.story_encounter.seconds)-chapter_story_battle.battle_elapsed()-.00001))
	elif stage_one_one:
		seconds = ceili(maxf(0.0, ChapterOneCatalog.FIRST_STAGE_SECONDS - manual_combat_clock - .00001))
	var value := "%02d:%02d" % [seconds/60,seconds%60] if seconds>=0 else "시간 제한 없음"
	if battle_countdown.text!=value:
		battle_countdown.text=value
		battle_countdown.add_theme_font_size_override("font_size",18 if seconds>=0 else 19)
		_fit_countdown_to_vs()


func request_exit() -> void:
	if is_instance_valid(guide25) and guide25.close():return
	if is_instance_valid(chapter_closing) or direct_replay:return
	if result_shown and is_instance_valid(power_result) and not app.modal and not app.hunt_auto.locked:
		if not power_result.dismiss_level_up():power_result.return_village()
		return
	if chapter_record_entry:return
	if _close_party_picker():
		return
	if not result_shown and rules.outcome == "win":return
	pan_pointer = -2
	clear_formation_drag()
	if not app.application_active or result_shown:return
	if app.modal:
		app.close_modal()
		return
	if is_instance_valid(exit_popup):
		resume_battle()
		return
	if not arrival_finished:
		app.close_hunt()
		return
	if transition_elapsed>=0:return
	if not running:
		if is_instance_valid(prep_camera_guide) and prep_camera_guide.ui.visible:
			prep_camera_guide.toggle_guide()
			return
		app.close_hunt()
		return
	pause_battle()


func pause_for_background() -> void:
	_cancel_battle_end()
	if is_instance_valid(exit_popup):
		# Android can drop the release while inactive. Require a new, deliberate tap.
		pause_continue.clear()
		pause_end.clear()
		pause_back.clear()
		pause_settings_button.clear()


func pause_battle() -> void:
	if app.application_active:
		_open_battle_pause(true)


func _open_battle_pause(with_cue:bool) -> void:
	if not rules.outcome.is_empty():return
	if not running or chapter_record_entry or result_shown or exit_popup or app.modal:return
	pan_pointer = -2
	touch_points.clear()
	clear_formation_drag()
	story_cutin_pointer = -2
	story_cutin_touch = Vector2.INF
	for control in [battle_settings_button,exit_button,auto_button,speed_button,power_lock_button]:
		if is_instance_valid(control):control.clear()
	# A touch begun before the overlay must not activate an underlying skill.
	for card in party_cards:card.hud.cancel_touch()
	if is_instance_valid(chapter_story_battle):
		for hud in chapter_story_battle.huds:
			hud.cancel_touch()
	if is_instance_valid(story_cutin): story_cutin.hide()
	if with_cue:hunt_audio.cue("S07")
	exit_popup = Control.new()
	exit_popup.name = "HuntPauseOverlay"
	exit_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	exit_popup.z_index = 3000
	add_child(exit_popup)
	exit_popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	exit_shade = ColorRect.new()
	exit_shade.name = "BattlePauseDim"
	exit_shade.color = Color(0,0,0,.78)
	exit_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	exit_popup.add_child(exit_shade)
	pause_actions = Control.new()
	pause_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	exit_popup.add_child(pause_actions)
	pause_actions.position = size*.5
	pause_actions.scale = canvas.scale
	exit_shade.size = size
	Trim.layer(pause_actions,Rect2(-192,-190,384,350),"frame","battle")
	app.picture(pause_actions,preload("res://assets/ui/d0090/pause_emblem.svg"),Rect2(-45,-160,90,90))
	caption(pause_actions,"전투 일시정지",Rect2(-220,-58,440,42),32,Color("f5deb2"))
	pause_continue = make_button(pause_actions,"",Rect2(-143,6,286,45.5),resume_battle)
	pause_continue.name = "ContinueBattle"
	pause_continue.accessibility_name = "전투 재개"
	clear_button_art(pause_continue)
	Trim.face(pause_continue,"gold")
	caption(pause_continue,"전투 재개",Rect2(0,0,286,45.5),22,Color("382719"))
	pause_end = preload("res://scripts/battle_exit_slider.gd").new()
	pause_end.name = "ExitBattleSlider"
	pause_end.position = Vector2(-143,69)
	pause_end.size = Vector2(286,47)
	pause_actions.add_child(pause_end)
	pause_end.completed.connect(_request_battle_end)
	pause_back = make_button(exit_popup,"",Rect2(0,0,48,48),resume_battle)
	pause_back.name = "PauseBackToBattle"
	pause_back.accessibility_name = "계속하기"
	clear_button_art(pause_back)
	app.picture(pause_back,preload("res://assets/ui/combat-stone-00119/back.png"),Rect2(0,0,48,48))
	pause_settings_button = _make_battle_settings_button(exit_popup)
	_fit_pause_chrome(ViewportLayout.content_rect(size), _combat_chrome_rect(), canvas.scale.x)
	_refresh_battle_countdown()
	hunt_audio.update(app.application_active and app.settings.get_value("app","sound",true),true)
	app.sync_audio()


func _request_battle_end() -> void:
	_commit_battle_end()

func _cancel_battle_end() -> void:
	if is_instance_valid(pause_end):pause_end.clear()


func _commit_battle_end() -> void:
	if not is_instance_valid(exit_popup) or not app.application_active or app.modal:
		_cancel_battle_end()
		return
	_cancel_battle_end()
	app.close_hunt()


func resume_battle() -> void:
	_cancel_battle_end()
	if not is_instance_valid(exit_popup) or not app.application_active:return
	exit_popup.hide()
	exit_popup.queue_free()
	exit_popup = null
	exit_shade = null
	pause_actions = null
	pause_continue = null
	pause_end = null
	pause_back = null
	pause_settings_button = null
	hunt_audio.update(app.settings.get_value("app","sound",true),false)
	hunt_audio.cue("S08")
	app.sync_audio()


func layer(parent: Control = null) -> Control:
	var result := Control.new()
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(canvas if parent==null else parent).add_child(result)
	result.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return result

func make_button(parent: Control, title: String, rect: Rect2, callback: Callable, click_cue := "ui") -> DemoButton:
	var button: DemoButton = app.button(parent,title,callback,false,"",click_cue)
	button.custom_minimum_size = Vector2.ZERO
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_size_override("font_size",20)
	return button

func plaque(parent: Control, rect: Rect2, color: Color, border: Color) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = rect.position
	panel.size = rect.size
	panel.add_theme_stylebox_override("panel",box(color,border,14))
	parent.add_child(panel)
	return panel

func box(color: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	return style

func caption(parent: Control, value: String, rect: Rect2, font_size: int, color := Color("fff0d0")) -> Label:
	var line: Label = app.label(parent,value,font_size,color)
	line.position = rect.position
	line.size = rect.size
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line

func hp_bar(parent: Control, rect: Rect2, ally: bool, duel := false) -> TextureProgressBar:
	var bar := TextureProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.max_value = RULES.MAX_HP if ally else rules.deer_max_hp
	bar.step = 0.0
	bar.value = bar.max_value
	bar.nine_patch_stretch = true
	if duel:
		var track := plaque(parent,rect,Color("523621"),Color("f5bf4f"))
		track.add_theme_stylebox_override("panel",box(Color("523621"),Color("f5bf4f"),8))
	else:
		app.picture(parent,preload("res://assets/ui/hunting-combat/png/common/hp-track.png"),rect)
	bar.texture_progress = preload("res://assets/ui/hunting-combat/png/common/hp-fill-ally.png") if ally else preload("res://assets/ui/hunting-combat/png/common/hp-fill-enemy.png")
	bar.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT
	var inset := Vector2.ONE*(2.5 if duel else minf(2.0,rect.size.y*.12))
	bar.position = rect.position+inset
	bar.size = rect.size-inset*2
	parent.add_child(bar)
	return bar

func handle_arrival_skip(event: InputEvent) -> bool:
	var pointer := -2
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		pointer = event.index
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer = -1
	if pointer == -2:return false
	if pointer == arrival_skip_pointer:
		if not event is InputEventScreenDrag and not event.pressed:
			arrival_skip_pointer = -2
		return true
	if arrival_finished or not app.application_active or app.modal or not event.is_pressed() or event.is_canceled():
		return false
	arrival_skip_pointer = pointer
	advance_arrival(arrival_duration)
	return true


func handle_vs_skip(event: InputEvent) -> bool:
	var pointer := -2
	var motion := false
	if event is InputEventScreenTouch:
		pointer = event.index
	elif event is InputEventScreenDrag:
		pointer = event.index
		motion = true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer = -1
	elif event is InputEventMouseMotion:
		pointer = -1
		motion = true
	if pointer == -2:
		return false
	var active: bool = transition_elapsed >= 0.0 and not running and not result_shown and app.application_active and not app.modal and exit_popup == null
	if motion:
		if not vs_skip_presses.has(pointer):
			return false
		var origin: Vector2 = vs_skip_presses[pointer]
		if origin.distance_to(event.position) > 24.0:
			vs_skip_presses[pointer] = Vector2.INF
		return true
	if event.is_pressed() and not event.is_canceled():
		if not active:
			return vs_skip_presses.has(pointer)
		vs_skip_presses[pointer] = event.position
		return true
	if vs_skip_presses.has(pointer):
		var origin: Vector2 = vs_skip_presses[pointer]
		vs_skip_presses.erase(pointer)
		if active and not event.is_canceled() and origin.distance_to(event.position) <= 24.0:
			if formation_vs == null:
				animate_battle_vs(VS_SECONDS, VS_SECONDS)
				finish_battle_transition()
			elif formation_vs.visible:
				_end_formation_vs()
		return true
	# Consume a release crossing the prep/VS boundary, but never treat it as a new tap.
	return active


func _input(event: InputEvent) -> void:
	if is_instance_valid(app.era_view):return
	if is_instance_valid(chapter_closing):return
	if event is InputEventScreenTouch and event.pressed or event is InputEventMouseButton and event.pressed:
		if not _waiting_for_story_skill() and _integrated_hud_contains(event.position):return
	if chapter_record_entry or app.hunt_power_input_covered():return
	if not result_shown and rules.outcome == "win":
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch and event.canceled:
		for control in [prep_camera_button,prep_sound_button,battle_settings_button,pause_continue,pause_end,pause_back,pause_settings_button]:
			if is_instance_valid(control) and control.finger == event.index:
				control.clear()
				get_viewport().set_input_as_handled()
				return
	if _handle_story_cutin_pointer(event):
		get_viewport().set_input_as_handled()
		return
	if handle_vs_skip(event):
		get_viewport().set_input_as_handled()
		return
	if result_shown: return
	if handle_arrival_skip(event):
		get_viewport().set_input_as_handled()
		return
	if drag_pointer!=-2 and handle_formation_pointer(event,true):
		get_viewport().set_input_as_handled()
		return
	if _cinematic_owns_camera():
		return
	if pan_pointer!=-2 and event is InputEventMouse and handle_pan(event,event.position):
		get_viewport().set_input_as_handled()
		return
	if not arrival_finished or transition_elapsed>=0 or result_shown or exit_popup or app.modal or not app.application_active:
		pan_pointer = -2
		touch_points.clear()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if not running and pointer_over_preparation_ui(event.position):return
			touch_points[event.index] = event.position
			if touch_points.size()>1:pan_pointer = -2
		else:
			touch_points.erase(event.index)
			if pan_pointer==event.index and handle_pan(event,event.position):
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and touch_points.has(event.index):
		var previous: Vector2 = touch_points[event.index]
		touch_points[event.index] = event.position
		if touch_points.size()!=2:
			if pan_pointer==event.index and handle_pan(event,event.position):get_viewport().set_input_as_handled()
			return
		pan_pointer = -2
		var keys := touch_points.keys()
		var other: Vector2 = touch_points[keys[0] if keys[1]==event.index else keys[1]]
		var span := previous.distance_to(other)
		if span>1.0:
			zoom = clampf(zoom*event.position.distance_to(other)/span,1.0,1.30)
			for card in party_cards:card.hud.reset(card.hud.character,true)
			get_viewport().set_input_as_handled()

func _integrated_hud_contains(at:Vector2)->bool:
	if not combat_layout:return false
	for control in [exit_button,battle_settings_button,power_lock_button,auto_button,speed_button]:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(at):return true
	var cards:Array=[]
	if is_instance_valid(chapter_story_battle):cards=chapter_story_battle.huds
	else:
		for row in party_cards:cards.append(row.hud)
	for hud in cards:
		if not hud.is_visible_in_tree():continue
		for button in [hud.portrait_button,hud.badge_button,hud.chain_button]:
			if button.is_visible_in_tree() and button._has_point(button.get_global_transform().affine_inverse()*at):return true
	return false


func _gui_input(event: InputEvent) -> void:
	if chapter_record_entry:return
	if not arrival_finished or exit_popup or not app.application_active or app.modal:return
	if transition_elapsed>=0 or result_shown or _cinematic_owns_camera():return
	if not running and handle_formation_pointer(event,false):
		accept_event()
		return
	if event is InputEventMagnifyGesture:
		zoom = clampf(zoom*event.factor,1.0,1.30)
		accept_event()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom = clampf(zoom+(.10 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -.10),1.0,1.30)
		accept_event()
		return
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		if touch_points.size()<2 and handle_pan(event,get_global_transform()*event.position):
			accept_event()
			return
	if running or event.is_canceled():return
	var released: bool = (event is InputEventScreenTouch and not event.pressed) or (
		event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed)
	if not released:return
	var at: Vector2 = battlefield.get_global_transform().affine_inverse() * (get_global_transform() * event.position)
	var index := formation_cell(at)
	if index>=0:
		move_hunter(index)
		accept_event()


func handle_pan(event: InputEvent, at: Vector2) -> bool:
	if _cinematic_owns_camera(): return false
	var pointer := -2
	var press := false
	var release := false
	if event is InputEventScreenTouch:
		pointer = event.index
		press = event.pressed
		release = not press
	elif event is InputEventScreenDrag:
		pointer = event.index
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		pointer = -1
		press = event.pressed
		release = not press
	elif event is InputEventMouseMotion:
		pointer = -1
	else:return false
	if not arrival_finished or transition_elapsed>=0 or result_shown or exit_popup or app.modal or not app.application_active:
		pan_pointer = -2
		return false
	var precision:bool=running and is_instance_valid(chapter_story_battle) and chapter_story_battle.soft_field() and chapter_story_battle.units.size()>chapter_story_battle.ally_slots+1
	var slop:=clampf(10.*absf(canvas.scale.x),9.,20.) if precision else 7.
	if release:
		if pan_pointer!=pointer:return false
		pan_pointer = -2
		if running and not pan_moved and at.distance_to(pan_start)<slop and not event.canceled and is_instance_valid(chapter_story_battle) and not _integrated_hud_contains(at):
			chapter_story_battle.team_focus.select_at(chapter_story_battle,chapter_story_battle.to_local(at))
		return pan_moved or running
	if press:
		if pan_pointer!=-2:return false
		pan_pointer = pointer
		pan_last = at
		pan_start = at
		pan_moved = false
		return true
	if pan_pointer!=pointer:return false
	if not pan_moved and at.distance_to(pan_start)<slop:return true
	pan_moved = true
	pan += (at-pan_last)/canvas.scale
	if use_common_meadow:
		pan = _clamp_meadow_pan(pan, _meadow_art_rect(zoom))
	else:
		var margin := Vector2(45,25)+DESIGN*(zoom-1.0)*.15
		pan = pan.clamp(-margin,margin)
	pan_last = at
	return true


func _setup_prep_camera() -> void:
	var views: Array[Node] = [deer]
	views.append_array(hunters)
	for foe in chapter_prep_foes:
		if foe != deer: views.append(foe)
	for view in views:
		var cam: Camera3D = view.camera
		prep_camera_transforms[cam] = cam.transform

func _prep_projection_for_angles(pitch: float, yaw: float) -> Transform2D:
	var ground_pitch := sin(deg_to_rad(clampf(pitch,15.0,70.0)))
	var ref_pitch := sin(deg_to_rad(PREP_ELEVATION))
	var ground_yaw := deg_to_rad(yaw-PREP_CAMERA_YAW)
	var cl := cos(ground_yaw)
	var sl := sin(ground_yaw)
	return Transform2D(Vector2(cl,ground_pitch*sl),
		Vector2(-sl/ref_pitch,ground_pitch*cl/ref_pitch),Vector2.ZERO)

func set_prep_center_orbit(pitch: float, yaw: float) -> Vector3:
	battlefield_angles = Vector2(pitch, yaw)
	pc_hunt_frame_locked = OS.has_feature("windows")
	prep_global_projection = _prep_projection_for_angles(pitch, yaw)
	if hunt_map != null:
		# Legacy maps retain their painted projection when previewing a different orbit.
		var paint := _prep_projection_for_angles(PREP_PAINT_ANGLES.x, PREP_PAINT_ANGLES.y)
		var base := _prep_projection_for_angles(BattlefieldCamera.DEFAULT_ANGLES.x, BattlefieldCamera.DEFAULT_ANGLES.y)
		var inv := prep_global_projection.affine_inverse() * base * paint.affine_inverse()
		hunt_map.set_shader_parameter("prep_inverse_x",inv.x)
		hunt_map.set_shader_parameter("prep_inverse_y",inv.y)
	var views: Array[Node] = [deer]
	views.append_array(hunters)
	for foe in chapter_prep_foes:
		if foe != deer: views.append(foe)
	var guide_ray := Vector3.ZERO
	for view in views:
		var cam: Camera3D = view.camera
		if not prep_camera_transforms.has(cam): continue
		var old: Transform3D = prep_camera_transforms[cam]
		var aim := Vector3(0,1.45 if view is HybridCharacter else 1.0,0)
		if not view is HybridCharacter and not view.has_meta("prep_fixed_pixel_density"):
			var image_axis := cam.global_basis.x.normalized()
			var span := cam.unproject_position(image_axis).distance_to(cam.unproject_position(-image_axis))
			view.set_meta("prep_fixed_pixel_density",view.display.scale.x*span)
		var distance := Vector3(0,5.6 if view is HybridCharacter else 5.65,6).length() if chapter_story_number > 0 else old.origin.distance_to(aim)
		var ray := BattlefieldCamera.orbit(cam, aim, distance, battlefield_angles)
		if view == hunters[0]: guide_ray = ray
		if view is HybridCharacter:
			view.display.position = -cam.unproject_position(Vector3.ZERO)*view.display.scale
		else:
			view.update_geometry()
		if transition_elapsed < 0.0 and not running:
			_sync_first_hunt_visual_origin(view.display)
	update_camera(0.0)
	placement_grid.queue_redraw()
	battlefield.queue_redraw()
	return guide_ray

func _prep_project(point: Vector2) -> Vector2:
	var center := DESIGN*.5
	return center+prep_global_projection.basis_xform(point-center)

func _finish_prep_camera() -> void:
	if is_instance_valid(prep_camera_button): prep_camera_button.hide()
	if is_instance_valid(prep_camera_guide):
		prep_camera_guide.flush_save()
		prep_camera_guide.ui.hide()
	if not stage_one_one and not keep_prepared_combat_frame:
		prep_global_projection = Transform2D.IDENTITY
	for foe: Node in [deer]+chapter_prep_foes:
		if foe.has_meta("prep_fixed_pixel_density"): foe.remove_meta("prep_fixed_pixel_density")
	prep_camera_transforms.clear()

func prep_cell_center(index: int, allied: bool) -> Vector2:
	var default_zoom := PREP_VIEW_ZOOM * (PREP_PC_FRAME_ZOOM if pc_hunt_frame_locked else 1.0)
	return _prep_project(_prep_reference_cell(index,allied)) + PREP_CELL_OFFSET / default_zoom

static func _prep_reference_cell(index: int, allied: bool) -> Vector2:
	var seat: Vector2 = PREP_ALLY_LATTICE[index] if allied else PREP_ENEMY_LATTICE[index]
	var stagger := PREP_ALLY_STAGGER if allied else PREP_ENEMY_STAGGER
	var raw := (PREP_ALLY_PIVOT if allied else PREP_ENEMY_PIVOT) + stagger * seat.x + PREP_ROW_STEP * seat.y
	return DESIGN*.5 + (raw-DESIGN*.5)*PREP_CELL_PITCH_SCALE + (Vector2(52,0) if OS.has_feature("windows") else Vector2.ZERO)

func _prep_cell_polygon(center: Vector2) -> PackedVector2Array:
	var half := PREP_CELL_SIZE * .5
	var x := prep_global_projection.x*half.x
	var y := prep_global_projection.y*half.y
	return PackedVector2Array([center-y,center+x,center+y,center-x])

func _draw_prep_grid() -> void:
	for allied: bool in [true,false]:
		for index in ALLY_CELLS.size():
			var corners := _prep_cell_polygon(prep_cell_center(index, allied))
			placement_grid.draw_colored_polygon(corners, Color(.18,.39,.60,.09) if allied else Color(.71,.23,.14,.09))
			corners.append(corners[0])
			placement_grid.draw_polyline(corners, Color(.26,.62,.79,.65) if allied else Color(.81,.39,.24,.65), 1.1, true)

func formation_cell(at: Vector2) -> int:
	var half := PREP_CELL_SIZE * .5
	for index in ALLY_CELLS.size():
		var local := prep_global_projection.affine_inverse().basis_xform(at - prep_cell_center(index, true))
		if absf(local.x) / half.x + absf(local.y) / half.y <= 1.0:
			return index
	return -1


func handle_formation_pointer(event: InputEvent, global_coordinates: bool) -> bool:
	var pointer := -2
	var pressed := false
	var released := false
	if event is InputEventScreenTouch:
		pointer = event.index
		pressed = event.pressed
		released = not pressed
	elif event is InputEventScreenDrag:
		pointer = event.index
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		pointer = -1
		pressed = event.pressed
		released = not pressed
	elif event is InputEventMouseMotion:
		pointer = -1
	else:return false
	if _locked_first_story_deployment() or start_pending or not arrival_finished or running or transition_elapsed>=0 or not app.application_active or app.modal:
		clear_formation_drag()
		return false
	var viewport_position: Vector2 = event.position if global_coordinates else get_global_transform()*event.position
	var at := battlefield.get_global_transform().affine_inverse()*viewport_position
	if drag_pointer==-2:
		if not pressed:return false
		for index in prep_ally_indices:
			if assigned_cells[index] < 0: continue
			var feet := prep_cell_center(assigned_cells[index], true)
			if Rect2(feet-Vector2(22,53),Vector2(44,58)).has_point(at):
				select_hunter(index)
				drag_pointer = pointer
				drag_start = at
				drag_grab_offset=at-feet
				drag_feet=feet
				return true
		return false
	if pointer!=drag_pointer:return true
	if released:
		var target := formation_cell(at)
		if not event.is_canceled() and dragging:
			if target>=0 and not pointer_over_preparation_ui(viewport_position):move_hunter(target)
			else:hunt_audio.cue("S05")
		clear_formation_drag()
	elif not pressed:
		if not dragging and at.distance_to(drag_start)>=7:
			dragging = true
			hunt_audio.cue("S03")
		if dragging:
			drag_cell = -1 if pointer_over_preparation_ui(viewport_position) else formation_cell(at)
			update_drag_preview(at)
	return true


func pointer_over_preparation_ui(at: Vector2) -> bool:
	if is_instance_valid(guide25) and guide25.visible and guide25.get_child(0).get_global_rect().has_point(at):return true
	if is_instance_valid(prep_camera_guide) and prep_camera_guide.pointer_over(at):return true
	if roster_edge.get_child(0).get_global_rect().has_point(at):return true
	for group in [header_left,header_right,footer_left,footer_right]:
		for control in group.get_children():
			if control is DemoButton and control.visible and control.get_global_rect().has_point(at):return true
	return false


func update_drag_preview(at: Vector2) -> void:
	drag_feet=at-drag_grab_offset


func clear_formation_drag() -> void:
	if dragging:
		settle_from.clear()
		for actor in hunters:settle_from.append(actor.position)
		settle_age=0.0
	drag_pointer = -2
	drag_cell = -1
	dragging = false


func _locked_first_story_deployment()->bool:
	return chapter_story_number==1 and not bool(app.chapter_one_story_completions().get(ChapterOneCatalog.STAGE_KEYS[0],false))


func _restore_hunt_formation() -> void:
	var raw:Variant = app.model.state.get(FORMATION_SAVE_KEY,{})
	var saved:Dictionary = raw if raw is Dictionary else {}
	assigned_cells.clear()
	assigned_cells.resize(_formation_slot_count())
	assigned_cells.fill(-1)
	var reserved: Array[int] = []
	# Existing visible hunters keep their committed positions before defaults
	# or a reserve recruit can claim remaining cells.
	for i in prep_ally_indices:
		if i==0 and _locked_first_story_deployment():
			assigned_cells[i]=FRONT_MIDDLE_CELL;reserved.append(FRONT_MIDDLE_CELL)
		else:_restore_hunt_cell(i,saved,reserved)
	for i in prep_ally_indices:
		if assigned_cells[i]<0 and saved.get(FORMATION_HERO_IDS[i], -2) != -1: _choose_hunt_cell(i,reserved)
	for i in _formation_slot_count():
		if i in prep_ally_indices:
			continue
		_restore_hunt_cell(i,saved,reserved)
		if assigned_cells[i]<0:_choose_hunt_cell(i,reserved)


func _restore_hunt_cell(hero:int,saved:Dictionary,reserved:Array[int]) -> void:
	var raw:Variant = saved.get(FORMATION_HERO_IDS[hero],-1)
	# JSON numbers can be reloaded as floats. Reject fractions and unknown values.
	if not (raw is int or raw is float) or not is_finite(float(raw)):
		return
	var cell := int(raw)
	if float(cell)==float(raw) and cell>=0 and cell<ALLY_CELLS.size() and cell not in reserved:
		assigned_cells[hero]=cell
		reserved.append(cell)


func _choose_hunt_cell(hero:int,reserved:Array[int]) -> void:
	var preferred:Vector2 = ALLY_CELLS[FORMATION_DEFAULT_CELLS[hero]]
	var best_distance:=INF
	for cell in ALLY_CELLS.size():
		if cell in reserved:
			continue
		var distance:float = preferred.distance_squared_to(ALLY_CELLS[cell])
		if distance<best_distance:
			assigned_cells[hero]=cell
			best_distance=distance
	reserved.append(assigned_cells[hero])


func _persist_hunt_formation(automatic := false) -> bool:
	if not stone_run.is_empty():return true
	if not formation_changed and not automatic:
		return app.remember_hunt_setup()
	var next:Dictionary = app.model.state.duplicate(true)
	if not chapter_record_entry: next[app.HUNT_LAST_STAGE_KEY] = int(app.hunt_stage)
	if automatic and not app.stage_hunt_auto_debit(next, self):
		return false
	if formation_changed:
		var raw: Variant = next.get(FORMATION_SAVE_KEY, {})
		var saved: Dictionary = raw if raw is Dictionary else {}
		for i in prep_ally_indices:
			saved[FORMATION_HERO_IDS[i]] = assigned_cells[i]
		next[FORMATION_SAVE_KEY] = saved
	var committed: bool = app.model.commit(next)
	if automatic: app.finish_hunt_auto_debit(committed)
	if not committed: return false
	formation_changed=false
	return true


func move_hunter(index: int) -> void:
	if _locked_first_story_deployment():return
	if index<0 or index>=ALLY_CELLS.size() or transition_elapsed>=0 or running:return
	if index==assigned_cells[selected_hunter]:return
	var occupying := assigned_cells.find(index)
	if occupying>=0:assigned_cells[occupying] = assigned_cells[selected_hunter]
	assigned_cells[selected_hunter] = index
	formation_changed=true
	_refresh_quick_deploy()
	app.audio.cue("deploy")

var solo_impact180:Node2D
func _show_hunt_hp_loss(victim:int,before:int,after:int)->void:
	var ally := victim != RULES.PREY_VICTIM
	if ally and victim not in range(hunters.size()): return
	if not ally and not is_instance_valid(deer): return
	if not ally and before>after and chapter_one_solo and not is_instance_valid(chapter_story_battle) and app.battle_effect_level()==0 and not hunters.is_empty():
		if not is_instance_valid(solo_impact180):
			solo_impact180=preload("res://scripts/hunt_impact180.gd").new()
			deer.get_parent().add_child(solo_impact180)
		var feet:=deer.position+ordinary_prey_visual_offset
		var dir:=hunters[0].position.direction_to(feet)
		solo_impact180.hit(0,deer,feet-Vector2(0,24)-dir*8.,feet,dir,"basic" if pose=="auto_thrust" else "heavy",0,0)
	if _uses_approved_han_hunt():
		var actor: Node2D = hunters[victim] if ally else deer
		var ring := _field_ring(actor, victim)
		var side := -1.0 if ally else 1.0
		var from_ring := ring.get_center() + Vector2(side * ring.size.x * .42, ring.size.y * .49 + 5.0)
		if not ally and han_hunt_number_index >= 0 and is_instance_valid(first_hunt_res070):
			first_hunt_res070.avatar.show_cut_damage(han_hunt_number_index, before - after, from_ring)
		else:
			damage_numbers.show_loss(victim,before,after,from_ring,ally,true)
		return
	var anchor: Vector2
	if ally:
		anchor = hunters[victim].position+Vector2(0,-81)
	else:
		anchor = deer.position+Vector2(0,-deer.world_height*deer.scale.y-33)
	damage_numbers.show_loss(victim,before,after,anchor,ally)

static func projected_body_height(view: Node2D, rig_override: Skeleton3D = null) -> float:
	var rig := rig_override
	if view.pivot.has_meta("han_visible_rig"):
		rig = view.pivot.get_meta("han_visible_rig") as Skeleton3D
	if view.pivot.has_meta("saebom_visible_rig"):
		rig = view.pivot.get_meta("saebom_visible_rig") as Skeleton3D
	if view.pivot.has_meta("gahui_visible_rig"):
		rig = view.pivot.get_meta("gahui_visible_rig") as Skeleton3D
	if rig == null:
		var skeletons: Array[Node] = view.pivot.find_children("*","Skeleton3D",true,false)
		if skeletons.is_empty(): return 0.0
		rig = skeletons[0] as Skeleton3D
	var low := INF
	var high := -INF
	for i in rig.get_bone_count():
		var bone: String = String(rig.get_bone_name(i)).to_lower()
		if "weapon" in bone or "spear" in bone or "shield" in bone or "knife" in bone or "club" in bone: continue
		var world := rig.to_global(rig.get_bone_global_rest(i).origin)
		low = minf(low,world.y)
		high = maxf(high,world.y)
	if not is_finite(low) or high-low < .001: return 0.0
	var cam: Camera3D = view.camera
	var stride := absf(cam.unproject_position(Vector3.UP).y-cam.unproject_position(Vector3.ZERO).y)
	return (high-low)*stride*view.display.scale.y*view.scale.y

var direct_replay := false

func replay_ready(party: Array, cells: Array) -> bool:
	if chapter_record_entry or app.hunt_auto.locked or not app.hunt_stage_is_unlocked(app.hunt_stage):return false
	if prep_ally_indices!=party or party.is_empty():return false
	for idx in party:
		if assigned_cells[idx]<0 or assigned_cells[idx]!=cells[idx]:return false
	return true

func request_direct_replay(party: Array,cells: Array) -> void:
	if not replay_ready(party,cells):return
	direct_replay=true
	advance_arrival(arrival_duration)
	settle_age=.19
	update_actors(0.)
	# The ordinary start path still validates the selection and persists its formation.
	var shield:=ColorRect.new()
	shield.name="ReplayTransition"
	shield.color=Color("0b1521")
	shield.z_index=4003
	shield.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(shield)
	shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var started:=false
	for frame in 300:
		await get_tree().process_frame
		if not is_inside_tree() or app.hunt!=self:return
		if app.modal or not app.application_active or app.hunt_auto.locked:break
		if arrival_finished and settle_age>=.18 and not start_pending:
			# A retry skips the normal VS warm-up. Stage the actors behind the shield.
			if chapter_story_preview and frame < 32 and (not is_instance_valid(staged_squad) or staged_squad.huds.size() < staged_squad.ally_slots):
				var deadline := Time.get_ticks_usec() + 6000
				for step in 8:
					_stage_combat_frame(true)
					if not is_instance_valid(staged_squad) or staged_squad.huds.size() >= staged_squad.ally_slots or Time.get_ticks_usec() >= deadline:break
				continue
			if replay_ready(party,cells):
				start_combat()
				started=transition_elapsed>=0 or running
			break
	direct_replay=false
	if not started:
		shield.queue_free()
		return
	preparation.hide()
	# Wait for a live 3D viewport before exposing the replay.
	for frame in 2:
		await get_tree().process_frame
		if not is_inside_tree() or app.hunt!=self:return
	var t:=shield.create_tween()
	t.tween_property(shield,"modulate:a",0.,.18 if not app.reduced_ui_motion() else .01)
	t.tween_callback(shield.queue_free)

var prepared_victory: VideoStreamPlayer

func start_combat(automatic := false) -> void:
	if start_pending or (not automatic and app.hunt_auto.locked): return
	if settle_age<.18:
		start_pending=true
		await get_tree().create_timer(.18-settle_age).timeout
		start_pending=false
		start_combat(automatic)
		return
	if not arrival_finished or chapter_record_entry or combat_layout or running or transition_elapsed>=0 or not app.application_active or app.modal:return
	if _free_formation():
		var selected: Array = []
		for slot in prep_ally_indices:
			if slot < 0 or slot >= FORMATION_HERO_IDS.size(): return
			selected.append(FORMATION_HERO_IDS[slot])
		if not FormationPolicy.valid(selected,_eligible_hunt_party()): return
	for i in prep_ally_indices:
		if assigned_cells[i] < 0:
			_refresh_quick_deploy()
			return
	if not _persist_hunt_formation(automatic):return
	var preview158=preload("res://scripts/dawn158.gd").preview(chapter_story_number)
	if stone_run.is_empty() and preview158!="" and not app.Dawn158.seen(app.model,preview158) and not app.model.state.get("hunt_ch1_completed",{}).get(ChapterOneCatalog.ALL_KEYS[chapter_story_number-1],false):
		start_pending=true
		await app.show_clips([preview158])
		start_pending=false
		if not is_inside_tree() or app.hunt!=self:return
		if not app.Dawn158.mark(app.model,preview158):
			app.toast("예고 기록 저장에 실패했어요. 다시 출전해 주세요.")
			return
	if is_instance_valid(prep_auto153):prep_auto153.hide()
	if automatic and stone_run.is_empty() and chapter_story_number in range(1,ChapterOneCatalog.ALL_KEYS.size()+1):_admit_auto()
	# Android opens the Theora decoder on stream assignment. Do this before
	# the VS animation, without starting the movie or its result audio.
	if OS.get_name() == "Android" and stone_run.is_empty() and not app.reduced_ui_motion():
		prepared_victory = preload("res://scripts/hunt_result.gd").prepare_victory(canvas)
	# Quick starts can beat the normal staging pass.
	if chapter_story_preview and 0 in prep_ally_indices and not is_instance_valid(staged_squad):
		_stage_combat_frame(true)
	clear_formation_drag()
	pan_pointer = -2
	touch_points.clear()
	prepared_neutral_scale=Vector2.ONE*_resting_battlefield_zoom()
	keep_prepared_combat_frame=chapter_story_number>0
	prepared_combat_transform=battlefield.get_transform()
	prepared_ground_rect=Rect2(ground.position,ground.size)
	battle_recenter_age=0.0
	if stage_one_one:
		# Recenter from the visible frame even if a drag is still easing.
		var frame_zoom := PREP_VIEW_ZOOM * (PREP_PC_FRAME_ZOOM if pc_hunt_frame_locked else 1.0)
		zoom = clampf(battlefield.scale.x / frame_zoom, 1.0, 1.30)
		battle_entry_pan = battlefield.position - _battlefield_camera_center() * (1.0 - battlefield.scale.x)
		pan = battle_entry_pan
	else:
		pan = Vector2.ZERO
	if keep_prepared_combat_frame:
		zoom=1.0;pan=Vector2.ZERO
	if _uses_independent_first_hunt():
		han_approach.reset()
		first_hunt_han_ground = hunters[0].position
		first_hunt_prey_ground = deer.position
		first_hunt_attack_ground = first_hunt_prey_ground.move_toward(first_hunt_han_ground, FIRST_HUNT_HAN_STANDOFF)
		if _uses_forest_duel_spacing():
			var deployment_to_prey := first_hunt_prey_ground - first_hunt_han_ground
			first_hunt_duel_direction = deployment_to_prey.normalized() if not deployment_to_prey.is_zero_approx() else FOREST_DUEL_LANE.normalized()
			var gap := _forest_duel_gap()
			first_hunt_attack_ground = first_hunt_prey_ground.move_toward(first_hunt_han_ground, gap) if rules.first_hunt else first_hunt_prey_ground - first_hunt_duel_direction * gap
	if not chapter_record_entry:
		battle_music_started = true
		app.audio.begin_hunt_vs(int(chapter_story_encounter.get("chapter",1)))
		app.sync_audio()
	if pc_hunt_frame_locked or keep_prepared_combat_frame:
		pc_prepared_actor_scales.clear()
		pc_prepared_body_heights.clear()
		for i in hunters.size():
			pc_prepared_actor_scales.append(hunters[i].scale.x)
			var rig: Skeleton3D = prep_saebom_view.rig if i==RULES.SAEBOM and prep_saebom_view!=null else null
			var body_height:=projected_body_height(hunters[i],rig)
			pc_prepared_body_heights.append(body_height)
		if chapter_prep_foes.is_empty():
			pc_prepared_actor_scales.append(deer.scale.x)
			pc_prepared_body_heights.append(projected_body_height(deer))
		else:
			for foe in chapter_prep_foes:
				pc_prepared_actor_scales.append(foe.scale.x)
				pc_prepared_body_heights.append(projected_body_height(foe))
	battle_team_forward = prep_global_projection.basis_xform(PREP_ALLY_FORWARD)
	if formation_vs == null and _uses_forest_duel_spacing() and prep_han_view != null:
		hunters[0].display.material = null
		deer.display.material = null
	transition_elapsed = 0.0
	placement_grid.hide()
	# Clear deployment labels synchronously, before a battle backend creates HP bars.
	for tag in prep_tags: tag.hide()
	for tag in chapter_prep_foe_tags: tag.hide()
	preparation.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	if chapter_story_number>0 and not chapter_record_entry:
		prep_sound_button.hide()
		prep_camera_button.hide()
		_begin_stone_opening()
		if direct_replay:
			# Commit once behind the cover. Suppress domino, impact and VS from setup.
			stone_opening.boxes.hide()
			stone_opening.age=StoneOpening.IMPACT
			_step_stone_opening(StoneOpening.END-StoneOpening.IMPACT+.001)
		return
	if keep_prepared_combat_frame:
		preparation_exit_tween=create_tween().set_parallel(true)
		preparation_exit_tween.tween_property(preparation,"position:y",preparation.position.y+70.,.24)
		preparation_exit_tween.tween_property(preparation,"modulate:a",0.,.24)
		preparation_exit_tween.chain().tween_callback(preparation.hide)
	else:preparation.hide()
	prep_sound_button.hide()
	if keep_prepared_combat_frame:
		pan=Vector2.ZERO
		# Keep the ground, camera and header in place. Actors start moving while
		# only the deployment controls slide out; no second central VS scene.
		placement_grid.hide()
		finish_battle_transition()
		return
	if chapter_record_entry:
		if formation_vs == null:
			_end_prep_equipment()
			_finish_prep_camera()
			_sync_chapter_preparation_foes()
			placement_grid.hide()
		finish_battle_transition()
		# Synchronize the newly visible deer texture before drawing the held combat frame.
		battle_recenter_age = VS_RECENTER_SECONDS
		update_camera(0.0)
		deer.update_render_resolution()
		_sync_first_hunt_visual_origin(deer.display)
		update_actors(0.0)
		return
	if formation_vs != null:
		header_left.hide()
		header_right.hide()
		formation_vs_ally.texture = preparation_han_portrait.texture
		formation_vs.show()
		branch_video.play()
		_animate_formation_vs(-1.0, 0.0)
		return
	_end_prep_equipment()
	_finish_prep_camera()
	_sync_chapter_preparation_foes()
	vs_ally.texture=_vs_hunter_portrait(selected_hunter)
	vs_ally.material=ReadinessArt.vs_portrait_material(vs_ally.texture,true)
	branch_video.play()
	animate_battle_vs(-1.0, 0.0)
	placement_grid.hide()
	combat.hide()
	update_toggles()

func advance_transition(delta: float) -> void:
	if keep_prepared_combat_frame and _uses_independent_first_hunt():
		var remaining:=first_hunt_han_ground.distance_to(first_hunt_attack_ground)
		first_hunt_han_ground=first_hunt_han_ground.move_toward(first_hunt_attack_ground,HanApproach.speed(remaining,FIRST_HUNT_WALK_SPEED)*delta)
	if is_instance_valid(chapter_story_battle):chapter_story_battle.advance_entry_visual(delta)
	var before := transition_elapsed
	transition_elapsed += delta
	var effect_seconds := FORMATION_VS_SECONDS if formation_vs != null else VS_SECONDS
	app.audio.present_hunt_vs_music(effect_seconds - transition_elapsed)
	if formation_vs != null:
		if transition_elapsed < FORMATION_VS_SECONDS:
			_animate_formation_vs(before, transition_elapsed)
		elif before < FORMATION_VS_SECONDS:
			_end_formation_vs()
		if transition_elapsed >= FORMATION_VS_SECONDS + FORMATION_START_PAUSE:
			finish_battle_transition()
		return
	if stage_one_one:
		pan = battle_entry_pan.lerp(Vector2.ZERO, smoothstep(0.0, VS_RECENTER_SECONDS, transition_elapsed))
	animate_battle_vs(before,transition_elapsed)
	var approach_start := VS_SECONDS - VS_APPROACH_SECONDS
	approach = 0.0 if _uses_independent_first_hunt() else smoothstep(approach_start, VS_SECONDS, transition_elapsed)
	if transition_elapsed >= VS_SECONDS:
		finish_battle_transition()


func _end_formation_vs() -> void:
	# A tap skips the title but still gives the formation its brief hold.
	transition_elapsed = FORMATION_VS_SECONDS
	formation_vs.hide()
	branch_video.stop()
	app.audio.release_hunt_vs()


func finish_battle_transition() -> void:
	if transition_elapsed < 0.0 or running:
		return
	if not chapter_record_entry and not is_instance_valid(stone_opening): app.audio.release_hunt_vs()
	if stage_one_one:
		pan = Vector2.ZERO
		if formation_vs != null: battle_recenter_age = 0.0
	if formation_vs != null:
		placement_grid.hide()
		_end_prep_equipment()
		_finish_prep_camera()
		_sync_chapter_preparation_foes()
		header_left.show()
		header_right.show()
	else:
		branch_video.stop()
	var solo := _uses_independent_first_hunt()
	approach = 1.0
	if solo:
		var han: HybridCharacter = hunters[0]
		battle_han_view = HanModel.new()
		battle_han_view.duel_binding = true
		battle_han_view.hunt137 = stage_one_one and _uses_forest_duel_spacing()
		battle_han_view.tune_duel_attacks = deer is NativeBoar and deer.native_species == "forest"
		han.add_child(battle_han_view)
		if not battle_han_view.bind_duel(han.pivot, null, han.camera):
			battle_han_view.queue_free()
			battle_han_view = null
		if is_instance_valid(battle_han_view) and deer is NativeBoar and deer.native_species == "forest":
			first_hunt_skill_frames = HanSkillImpact.load_skill()
			first_hunt_blade = HanBladeAfterglow.new()
			first_hunt_blade.projection = _project_first_hunt_han
			battlefield.add_child(first_hunt_blade)
			battlefield.move_child(first_hunt_blade, battle_vfx_under.get_index()+1)
			if stage_one_one:
				first_hunt_crescents = HanCrescents.new()
				battlefield.add_child(first_hunt_crescents)
				var approved_hunt := _uses_forest_duel_spacing()
				first_hunt_crescents.configure(_project_first_hunt_han, _resting_battlefield_zoom(), 8, first_hunt_blade.z_index, true, approved_hunt)
				if approved_hunt:
					solo_blade = SoloBladeStage.new()
					solo_blade.story_contact_audio.connect(hunt_audio.cue)
					battlefield.add_child(solo_blade)
					battlefield.move_child(solo_blade,hunters[0].get_parent().get_index())
					first_hunt_blade.readable_basic = true
					first_hunt_blade.z_index = 6
					for actor in [han, deer]:
						var shadow := HanHuntShadow.new()
						battlefield.add_child(shadow)
						battlefield.move_child(shadow, hunters[0].get_parent().get_index())
						shadow.bind(self, actor, actor == han)
				else:
					first_hunt_deer_pearl = DeerPearlArt.new()
					first_hunt_deer_pearl.z_index = 16
					battlefield.add_child(first_hunt_deer_pearl)
					first_hunt_hit_strokes = HanHitStrokes.new()
					first_hunt_hit_strokes.z_index = 18
					battlefield.add_child(first_hunt_hit_strokes)
	transition_elapsed = -1.0
	combat.show()
	combat.modulate.a = 1.0
	combat_layout = true
	running = true
	if _uses_independent_first_hunt():
		first_hunt_han_ready = manual_combat_clock if formation_vs != null else manual_combat_clock+.65
		first_hunt_deer_ready = INF
		first_hunt_deer_age = INF
		first_hunt_deer_hit_pending = false
	if chapter_story_preview:
		_start_chapter_story_preview()
	battle_settings_button.show()
	battle_countdown.show()
	_refresh_battle_countdown()
	location_brush.hide()
	prep_back_art.hide()
	combat_back_art.show()
	exit_button.size = Vector2(48,48)
	power_header.show()
	if app.hunt_auto.locked and (auto_admitted or app.hunt_auto.remaining > 0): enable_hunt_power_auto()
	elif _auto_scope153() and _pref153():
		rules.set_auto(true)
		if is_instance_valid(chapter_story_battle):chapter_story_battle.assist_used=true
	update_toggles()
	fit_layout()
	if solo:
		battlefield.queue_redraw()
		update_actors(0.)
		battle_vfx_under.queue_redraw()

const ActorSize := preload("res://scripts/battlefield_actor_size.gd")
const ALLY_STANDARD_WIDTH_PX := ActorSize.ALLY_WIDTH
const ENEMY_WIDTHS := ActorSize.ENEMY_WIDTHS

static func ally_display_correction(display: Sprite2D) -> float:
	var effect := display.material as ShaderMaterial
	if effect == null or effect.shader != FirstHuntVisualScale: return 1.0
	var correction: Variant = effect.get_shader_parameter("ally_presentation_scale")
	return float(correction) if correction != null else 1.0

func _sync_first_hunt_visual_origin(display: Sprite2D) -> void:
	var effect := display.material as ShaderMaterial
	if effect != null and effect.shader == FirstHuntVisualScale:
		# The Sprite2D is already offset so the projected world origin is at its actor's feet.
		effect.set_shader_parameter("foot_origin", -display.position / display.scale)


const ManualHunt := preload("res://scripts/hunt_production_frontline_actions.gd")
const ChainWindow := preload("res://scripts/hunt_production_chain_window.gd")
const FrontFx := preload("res://scripts/hunt_production_frontline_vfx.gd")
const MANUAL_OWNERS := [&"hangyeol",&"uram",&"saebom"]
var chain_window := ChainWindow.new()
var manual_guard := ManualHunt.Guard.new()
var manual_pending: Array[Dictionary] = []
var manual_ordered_han_finisher := false
var manual_input_clock := 0.0
const RallyCloud := preload("res://scripts/saebom_rally_cloud.gd")
var rally_cloud_origin := Vector2.INF
var rally_cloud_at := -INF
var manual_combat_clock := 0.0
var guard_active := false
var guard_started := -INF
var guard_prey_origin := Vector2.INF
var previous_prey_floor := Vector2.INF
var guard_generation := -1
var last_guard_contact: Dictionary = {}
var manual_tip_prev := Vector3.INF
var manual_prey_prev: Dictionary = {}
var previous_counter_muzzle := Vector3.INF
var previous_shield_face := Transform3D.IDENTITY
var manual_effects: Array[Dictionary] = []
var manual_front_fx := FrontFx.new()
var manual_art_ready := false
const HanBladeAfterglow := preload("res://scripts/han_blade_afterglow.gd")
const HanCrescents := preload("res://scripts/han_res061/crescents.gd")
const HanRes070 := preload("res://scripts/han_res070/cast.gd")
const HanContactPose := preload("res://scripts/han_res066/contact_pose.gd")
const HanBasicPose := preload("res://scripts/han_res066/basic_pose.gd")
const HanHitStrokes := preload("res://scripts/han_res066/impact.gd")
const HanGroundedDeath := preload("res://scripts/han_res066/grounded_death.gd")
const HanEntryDraw := preload("res://scripts/han_res066/entry_draw.gd")
var han_entry_draw: HanEntryDraw
const HanHuntGrip := preload("res://scripts/han_hunt_motion/hip_blade_draw.gd")
const HanHuntShadow := preload("res://scripts/han_hunt_motion/ground_shadow.gd")
const HanHuntCutContact := preload("res://scripts/han_hunt_motion/contact_fx.gd")
const HanHuntDashEcho := preload("res://scripts/han_hunt_motion/dash_echo.gd")
const HanHuntCastMotion := preload("res://scripts/han_hunt_motion/cast_motion.gd")
var han_hunt_grip: HanHuntGrip
var han_hunt_contact: HanHuntCutContact
var han_hunt_echo: HanHuntDashEcho
const HanHuntBasicTrail := preload("res://scripts/han_hunt_motion/basic_trail.gd")
var han_hunt_trace: HanHuntBasicTrail
# The tutorial owns its own damage and SP clock. Only adapt the presentation
# inputs required by the campaign blade renderer.
class SoloBladeStage extends Node2D:
	signal story_contact_audio(id: String, priority: int)
	var units := [{"move":"idle","age":0.0,"hp":1,"victim":1,"pattern":0},{}]
	var elapsed := 0.0
	var ended := false
	var effect_level := 0
	var ally_slots := 1
	var rate := 1.0
	var edge := preload("res://scripts/han137/edge.gd").new()
	var patterns: Array[int] = []
	var rng := RandomNumberGenerator.new()
	var previous_age := 0.0

	func _ready() -> void:
		edge.setup(self,0,true)
		add_child(edge)
		edge.z_index = 6
		edge.prepare_contacts()

	func _combat_shoulder(unit: Dictionary, _weight: float) -> Vector2:
		return unit.shoulder

	func _action_rate(_unit: Dictionary) -> float:
		return rate

	func start() -> void:
		if patterns.is_empty():
			var pick := rng.randi_range(0,1)
			patterns.assign([pick,1-pick])
		units[0].pattern = patterns.pop_back()
		rate = HanBasicClock.attack_rate()
		previous_age = 0.0
		edge.begin()

var solo_blade: SoloBladeStage
var han_hunt_basic_at := -INF
var han_hunt_basic_sound := false
var han_hunt_basic_origin := Vector2.INF
var han_hunt_next_hit := 0
var han_hunt_total_damage := 0
var han_hunt_number_index := -1
var han_hunt_cast_motion := HanHuntCastMotion.new()
var han_hunt_dash_sound := false
var han_entry_draw_at := INF
var han_grounded_death := HanGroundedDeath.new()
const HanSkillImpact := preload("res://scripts/han_skill_impact.gd")
const HanGround := preload("res://scripts/hunt_han_3sp_ground.gd")
const HanRisingAura := preload("res://scripts/han_rising_aura.gd")
const ApprovedHanCinema := preload("res://scripts/han_3sp_approved/cinematic.gd")
var solo_han_cinema: ApprovedHanCinema
var first_hunt_blade: HanBladeAfterglow
var first_hunt_crescents: HanCrescents
var first_hunt_res070: HanRes070
var first_hunt_skill_frames: Array[Texture2D] = []
var first_hunt_chain_frames: Array[Texture2D] = []
var first_hunt_chain_ground: HanGround
var first_hunt_chain_aura: HanRisingAura
var first_hunt_combo_at := -INF
var first_hunt_blade_action := 0
var first_hunt_han_hit_at := -INF
var first_hunt_hit_strokes: HanHitStrokes
var first_hunt_hit_point := Vector2.INF
var first_hunt_hit_direction := Vector2.ZERO

const PreyFx := preload("res://scripts/hunt_production_prey_effects.gd")
const RallyFx := preload("res://scripts/hunt_production_saebom_rally_vfx.gd")
var prey_art := PreyFx.new(HEAVY_HIT)
var rally_art := RallyFx.new()
var rally_veil := preload("res://scripts/saebom_approved/rally_golden_veil.gd").new()
var battle_vfx_under:Node2D
var battle_vfx_front:Node2D
var prey_wake: Array = []
var prey_dust: Array[Dictionary] = []
var prey_charge_progress := -1.0
var prey_fx_tip := Vector2.INF
var spear_wake := PackedVector2Array()


const NativeHud := preload("res://scripts/hunt_production_hunt_presentation.gd")
var native_hud := NativeHud.new(prey_art)
var first_blood_age := -INF
var rally_cast_notice:Dictionary={}
var ready_phase: Array[float] = [0.,0.,0.]
var ring_sizing: Array[Vector2] = []
var tracked_party_hp: Array[int] = []


func _field_ring(actor,index:int) -> Rect2:
	# The phase-dependent camera is settled on start; invalidate at re-entry, not every redraw.
	var center:Vector2 = actor.position + (ordinary_prey_visual_offset if actor == deer else Vector2.ZERO)
	# For the forest matchup use the stable floor anchors, as in the duel.
	if not (running and _uses_forest_duel_spacing()):
		var visual := NativeHud.visual_foot_center(actor,actor==deer)
		if visual.is_finite():
			center=battlefield.get_global_transform().affine_inverse()*visual
	if ring_sizing.size() != 4 or approach<1.0:
		return NativeHud.ground_rect(actor.camera,center,PREP_RING_RADIUS)
	return Rect2(center-ring_sizing[index]*.5,ring_sizing[index])


func _tick_rally_notice(elapsed:float)->void:
	if rally_cast_notice.is_empty():return
	if rules.party_hp[RULES.SAEBOM]<=0:
		rally_cast_notice.clear()
		return
	rally_cast_notice.age+=elapsed
	var remaining:float=rules.rally_remaining[RULES.SAEBOM]
	if remaining>0.:
		rally_cast_notice.was_active=true
		rally_cast_notice.fade=-1.
	elif rally_cast_notice.was_active:
		rally_cast_notice.fade=maxf(0.,float(rally_cast_notice.fade))+elapsed
		if rally_cast_notice.fade>=.26:rally_cast_notice.clear()
	elif not rules.rally_cast_pending:
		rally_cast_notice.clear()


func _tick_native_hud(elapsed:float) -> void:
	_tick_rally_notice(elapsed)
	if ring_sizing.size() != 4 and approach>=1.0:
		ring_sizing.clear()
		for hero in hunters:
			ring_sizing.append(NativeHud.ground_rect(hero.camera,hero.position,PREP_RING_RADIUS).size)
		ring_sizing.append(NativeHud.ground_rect(deer.camera,deer.position,PREP_RING_RADIUS).size)
	if tracked_party_hp.size()==4:
		if not is_finite(first_blood_age) and (rules.deer_hp<tracked_party_hp[3] or rules.party_hp[0]<tracked_party_hp[0] or rules.party_hp[1]<tracked_party_hp[1] or rules.party_hp[2]<tracked_party_hp[2]):
			first_blood_age=0.0
	for i in 3:
		var sp := rules.orbs(i)
		ready_phase[i] += elapsed * (2.0 if sp>=3 else 1.5) / 2.4
	if is_finite(first_blood_age):first_blood_age+=elapsed
	tracked_party_hp.assign([rules.party_hp[0],rules.party_hp[1],rules.party_hp[2],rules.deer_hp])


func _draw_rally_status(dest:Node2D) -> void:
	var rally_slot:=RULES.SAEBOM
	if not rally_cast_notice.is_empty() and rules.party_hp[rally_slot]>0 and (rules.rally_remaining[rally_slot]>0. or rally_cast_notice.fade>=0.):
		native_hud.draw_rally_cast_notice(dest,hunters[rally_slot].position-Vector2(0,64),hunter_markers[rally_slot],rally_cast_notice.texture,rally_cast_notice.age,rules.rally_remaining[rally_slot],rally_cast_notice.fade)


func _setup_native_hunt_art(actor_group:Node2D) -> void:
	var party: Array = chapter_story_encounter.get("party", ["han"] if chapter_story_number==1 else ["han","uram"])
	manual_art_ready = "han" in party and manual_front_fx.prepare()
	uram_nonparry_art_ready = "uram" in party and uram_combined.prepare()
	battle_vfx_under = Node2D.new()
	battle_vfx_front = Node2D.new()
	battlefield.add_child(battle_vfx_under)
	battlefield.move_child(battle_vfx_under,actor_group.get_index())
	battlefield.add_child(battle_vfx_front)
	battle_vfx_front.z_index = 2
	battle_vfx_under.draw.connect(_draw_normal_hunt_art.bind(false))
	battle_vfx_front.draw.connect(_draw_normal_hunt_art.bind(true))
	# Solo story entry cannot summon Saebom. Keep setup for all mutable teams.
	if not (stage_one_one and rules.first_hunt):
		rally_art.setup(battlefield, actor_group,hunters[RULES.SAEBOM] as SaebomRig)
	battlefield.add_child(rally_veil)
	rally_veil.configure(0, 3)


func _update_native_hunt_art(elapsed:float,previous_pose_clock:float) -> void:
	if not is_instance_valid(battle_vfx_front):
		return
	var feet: Array[Vector2] = []
	var living: Array[bool] = []
	for i in hunters.size():
		feet.append(hunters[i].position)
		living.append(rules.party_hp[i] > 0)
	var rally_before:float = rally_art.age
	rally_art.tick(elapsed,feet,living,rules.rally_remaining)
	var veil_feet := PackedVector2Array()
	var veil_heads := PackedVector2Array()
	var veil_remaining := PackedFloat32Array()
	for i in hunters.size():
		var hunter := hunters[i]
		var foot: Vector2 = hunter.position
		var head: Vector2 = foot - Vector2(0, 91.0)
		var remaining := float(rules.rally_remaining[i]) if i < rules.rally_remaining.size() and living[i] else 0.0
		veil_feet.append(foot)
		veil_heads.append(head)
		veil_remaining.append(remaining)
	if result_shown or not rules.outcome.is_empty():
		rally_veil.clear()
	else:
		rally_veil.present(elapsed, veil_feet, veil_heads, veil_remaining, app.battle_effect_level())
	if rally_art.active and rally_before<.62 and rally_art.age>=.62:
		_start_camera_accent("rally",hunters[RULES.SAEBOM].position)
	for i in range(manual_effects.size()-1,-1,-1):
		manual_effects[i].age += elapsed
		if manual_effects[i].age >= 2.2:
			manual_effects.remove_at(i)
	for i in range(prey_dust.size()-1,-1,-1):
		prey_dust[i].age += elapsed
		if prey_dust[i].age >= 2.5:
			prey_dust.remove_at(i)
	var charging := _prey_is_adult() and pose == "counter" and pose_clock <= RULES.POSE_SECONDS
	prey_charge_progress = -1.0
	if charging:
		var takeoff := _native_takeoff_clock()
		prey_charge_progress = clampf(pose_clock/takeoff,0.0,1.05)
		var muzzle := _counter_muzzle()
		if muzzle.is_finite():
			prey_fx_tip = _stone_render_point(muzzle)
		if previous_pose_clock < takeoff and pose_clock >= takeoff:
			prey_dust.append({"age":0.0,"at":previous_prey_floor if previous_prey_floor.is_finite() else deer.position})
		if pose_clock > takeoff and pose_clock <= .29 and prey_fx_tip.is_finite():
			PreyFx.sample_wake(prey_wake,prey_fx_tip,deer.position,manual_combat_clock)
	previous_prey_floor = deer.position
	PreyFx.prune_wake(prey_wake,manual_combat_clock)
	if first_hunt_crescents == null and pose == ManualHunt.HAN_SPEAR_3 and pose_clock < _manual_duration(pose):
		var tip := _weapon_metric(0)
		if tip.is_finite():
			var at := _stone_render_point(tip)
			if spear_wake.is_empty() or at.distance_squared_to(spear_wake[0]) >= 4.0:
				spear_wake.insert(0,at)
				if spear_wake.size() > 9:
					spear_wake.resize(9)
	else:
		spear_wake.clear()
	battle_vfx_under.queue_redraw()
	battle_vfx_front.queue_redraw()


var floor_rings = preload("res://scripts/han137/rings.gd").new()
func _draw_normal_hunt_art(front:bool) -> void:
	if not front: floor_rings.reset()
	if app.hunt_auto.locked: return
	if not combat_layout:
		if not front:
			for i in prep_ally_indices:
				var actor := hunters[i]
				floor_rings.draw(battle_vfx_under,NativeHud.ground_rect(actor.camera,actor.position,PREP_RING_RADIUS),true)
			if chapter_prep_setup_ok:
				for actor in chapter_prep_foes:
					if actor.visible:
						floor_rings.draw(battle_vfx_under, NativeHud.ground_rect(actor.camera, actor.position, PREP_RING_RADIUS), false)
			else:
				floor_rings.draw(battle_vfx_under,NativeHud.ground_rect(deer.camera,deer.position,PREP_RING_RADIUS),false)
		return
	var dest := battle_vfx_front if front else battle_vfx_under
	if not front:
		if app.battle_effect_level() < 2:
			RallyCloud.draw(dest,rally_cloud_origin,manual_combat_clock-rally_cloud_at)
		for i in hunters.size():
			if rules.party_hp[i] > 0:
				var floor_rect := _field_ring(hunters[i],i)
				floor_rings.draw(dest,floor_rect,true)
				var ready := _can_take_hunt_input() and _can_hunt_2sp(i)
				native_hud.draw_ready_ring(dest,floor_rect,3 if _can_submit_manual_chain(i) else 2 if ready else 0,ready_phase[i])
		if rules.deer_hp > 0:
			floor_rings.draw(dest,_field_ring(deer,3),false)
	if app.battle_effect_level() == 2:
		return
	if not front:
		for puff in prey_dust:
			prey_art.draw_dust(puff.at,puff.age,dest)
	if front:
		_draw_rally_status(dest)
		if rules.deer_hp > 0 and rules.prey_stun_remaining > 0.0:_draw_uram_prey_stun(dest)
	if front and _prey_is_adult() and prey_fx_tip.is_finite():
		prey_art.draw_charge(deer.position,prey_fx_tip,prey_charge_progress,pose == "counter" and pose_clock <= .29,prey_wake,manual_combat_clock,dest)
	if front and pose == ManualHunt.URAM_CLUB_2 and pose_clock < .3:
		var tip := _weapon_metric(1)
		if tip.is_finite():
			manual_front_fx.draw_uram_skill_windup(dest,prey_art.soft,_stone_render_point(tip),pose_clock/.3,1.0)
	if front and first_hunt_crescents == null and pose == ManualHunt.HAN_SPEAR_3 and pose_clock < _manual_duration(pose):
		var foot := hunters[0].position
		var phase := pose_clock / _manual_duration(pose)
		if first_hunt_chain_aura != null:
			if impact_pending:
				var tip := battle_han_view.approved_weapon.to_global(HanModel.APPROVED_BLADE_TIP)
				first_hunt_chain_aura.draw(dest, foot, _project_first_hunt_han(tip), phase)
		elif not spear_wake.is_empty():
			manual_front_fx.draw_han_chain_cast(dest,prey_art.soft,foot,foot+Vector2(0,-20),foot.lerp(spear_wake[0],.54),spear_wake[0],phase,spear_wake,.82)
	for effect in manual_effects:
		var position2:Vector2 = effect.pos
		match effect.kind:
			URAM_FIELD_CAST:
				if uram_nonparry_art_ready and bool(effect.get("ordinary", false)):
					if not front:uram_combined.draw(dest,position2,effect.axis,float(effect.age))
				else:ShieldWave.draw_fan(dest,position2,effect.floor,effect.axis,float(effect.reach),float(effect.age)/ShieldWave.FIELD_SECONDS,front,not front)
			"gong":
				if front:
					manual_front_fx.draw_uram_gong(dest,prey_art.soft,position2,effect.axis,effect.age,1.0)
				else:
					manual_front_fx.draw_uram_gong_dust(dest,prey_art.soft,effect.floor,effect.age)
			ManualHunt.HAN_SPEAR_2:
				if front:
					if first_hunt_skill_frames.is_empty():
						manual_front_fx.draw_han_skill_hit(dest,position2,effect.axis,effect.age,.85)
					elif effect.age < HanSkillImpact.SKILL_SECONDS:
						HanSkillImpact.draw_skill(dest,first_hunt_skill_frames,position2,effect.axis.angle()+.57,effect.age,.85)
			ManualHunt.HAN_SPEAR_3:
				if front:
					if first_hunt_chain_frames.is_empty():
						manual_front_fx.draw_han_chain_hit(dest,prey_art.soft,position2,effect.floor,effect.age,.85)
					elif effect.age < HanSkillImpact.CHAIN_SECONDS:
						HanSkillImpact.draw_chain(dest,first_hunt_chain_frames,position2,effect.age)
				elif first_hunt_chain_ground != null:
					first_hunt_chain_ground.draw(dest,effect.floor,effect.age)
				else:
					manual_front_fx.draw_han_chain_ground(dest,prey_art.soft,effect.floor,effect.age,.85)
			ManualHunt.URAM_CLUB_2:
				if front:
					manual_front_fx.draw_uram_skill_hit(dest,prey_art.soft,position2,effect.floor,effect.axis,effect.age,1.0)
			"deer_basic_hit":
				if front:native_hud.draw_deer_basic_hit(dest,position2,effect.age)
			"forest_han_basic":
				if front: _draw_han_basic_impact(dest,position2,effect.age)
			"prey_hit":
				if front:
					prey_art.draw_impact({"center":position2,"floor_point":effect.floor},clampf(effect.age/.56,0.0,1.0),dest)


func _can_take_hunt_input() -> bool:
	return running and not chapter_record_entry and not result_shown and exit_popup == null and not app.modal and app.application_active and (not _uses_independent_first_hunt() or (_first_hunt_has_melee_range() and (battle_han_view == null or manual_combat_clock >= han_entry_draw_at + _first_hunt_entry_duration())))


func _uses_ordered_chain() -> bool:
	return chain_window.active() or _guard_can_arm()


func _guard_can_arm() -> bool:
	return not guard_active and rules.pending_counter and pose == "counter" and rules.attacker == 1 and pose_clock <= .106 and rules.orbs(1) >= 3 and rules.party_hp[1] > 0


func _can_submit_manual_chain(index: int) -> bool:
	if (stage_one_one and (rules.first_hunt or chapter_story_number == 0)) or not _can_take_hunt_input() or not rules.can_reserve_manual(index,3):
		return false
	if index == 1:
		if uram_field_reserved or (pose == URAM_FIELD_CAST and impact_pending):
			return false
		if _guard_can_arm():
			return not _uses_ordered_chain() or chain_window.actionable() == MANUAL_OWNERS[1]
		# Standalone never reserves an ordered-chain step or interrupts an
		# already flying enemy; a late tap waits for the native hit to settle.
		if chain_window.active() or not manual_pending.is_empty():
			return false
		return rules.can_use_frontline_skill(1,3) or (rules.pending_counter and pose == "counter" and rules.orb_lock <= 0.0)
	if _uses_ordered_chain() and chain_window.actionable() != MANUAL_OWNERS[index]:
		return false
	if _uses_ordered_chain():
		return true
	if index == 0 and _uses_approved_han_hunt() and _is_first_hunt_han_basic():
		# Reserve the cast during the basic so it can run before the next one.
		return manual_pending.is_empty() and not rules.pending_counter and not rules.rally_cast_pending
	return rules.can_start_rally() if index == RULES.SAEBOM else rules.can_use_frontline_skill(index,3)


func _reserve_chain_step(hero: StringName) -> bool:
	var index := MANUAL_OWNERS.find(hero)
	return index >= 0 and (index != 1 or _guard_can_arm()) and rules.reserve_manual(index,3)


func _submit_manual_chain(index: int) -> void:
	if not _can_submit_manual_chain(index):
		return
	if index == 1 and not _guard_can_arm():
		if rules.reserve_manual(1,3):
			uram_field_reserved = true
			_execute_uram_field_reserve()
			update_combat_ui()
		return
	var generation := -1
	var accepted_finisher := false
	if _uses_ordered_chain():
		var step:Dictionary = chain_window.accept(MANUAL_OWNERS[index], manual_input_clock, _reserve_chain_step)
		if step.is_empty():
			return
		generation = int(step.generation)
		accepted_finisher = bool(step.full)
	elif not rules.reserve_manual(index,3):
		return
	if index == 1:
		uram_field_reserved = true
		guard_active = manual_guard.arm(1,manual_combat_clock)
		guard_started = manual_combat_clock
		guard_prey_origin = deer.position
		guard_generation = generation
		last_guard_contact.clear()
	else:
		manual_pending.append({"index":index,"id":"rally" if index == RULES.SAEBOM else ManualHunt.HAN_SPEAR_3, "ordered_finisher":accepted_finisher})
		_execute_reserved_followup()
	update_combat_ui()


func _execute_uram_field_reserve() -> bool:
	if not uram_field_reserved or guard_active or not manual_pending.is_empty():
		return false
	if rules.party_hp[1] <= 0 or not rules.outcome.is_empty():
		uram_field_reserved = false
		return false
	if not rules.start_frontline_paid(1,RULES.URAM_SHIELD_COUNTER_DAMAGE,URAM_FIELD_POSE):
		return false
	uram_field_reserved = false
	play_pose(URAM_FIELD_CAST)
	return true


func _land_uram_field(ordinary:bool, origin:Vector2) -> void:
	var amount := rules.resolve_uram_shield_counter(ordinary)
	if amount <= 0:
		return
	var foot:Vector2 = hunters[1].position
	var axis := foot.direction_to(deer.position)
	uram_last_field_ordinary = ordinary
	manual_effects.append({"kind":URAM_FIELD_CAST,"age":0.0,"pos":origin,"floor":foot,"axis":axis,"ordinary":ordinary,
		"reach":ShieldWave.fan_range(foot,deer.position,true)})
	hit_damage = amount
	hit_age = 0.
	hit_kind = URAM_FIELD_CAST
	hit_origin = origin
	hit_point = deer.position + Vector2(0.,-34.)
	hit_on_hunter = false
	basic_recoil = BASIC_RECOIL_TIME


func _draw_uram_prey_stun(layer:Node2D) -> void:
	var p:=1.-rules.prey_stun_remaining/RULES.URAM_SHIELD_COUNTER_STUN
	var fade:=1.-smoothstep(.68,1.,p)
	var top:Vector2=deer.position+Vector2(0.,-deer.world_height*deer.scale.y-30.)
	for i in 3:
		var angle:=p*TAU*1.3+float(i)*TAU/3.
		var at:=top+Vector2(cos(angle)*16.,sin(angle)*4.5)
		var star:=PackedVector2Array()
		for j in 8:
			var a:=float(j)*TAU/8.
			star.append(at+Vector2.from_angle(a)*(4.1 if j%2==0 else 1.45))
		layer.draw_colored_polygon(star,Color(1.,.72,.37,fade))


func _manual_duration(id: String) -> float:
	if first_hunt_crescents != null:
		if id == ManualHunt.HAN_SPEAR_2: return HanRes070.SKILL_END/Tempo.rate("hangyeol","skill")
		if id == ManualHunt.HAN_SPEAR_3: return HanRes070.ULTIMATE_END
	if id == ManualHunt.HAN_SPEAR_3: return .96
	return .68


func _start_frontline_paid(index: int, id: String) -> bool:
	var legacy_damage:=int(RULES.SKILLS[RULES.PARTY_SKILLS[index]].damage)
	if not rules.han_story_stats.is_empty():
		if id == ManualHunt.HAN_SPEAR_2: legacy_damage = int(rules.han_story_stats.skill)
		if id == ManualHunt.HAN_SPEAR_3: legacy_damage = int(rules.han_story_stats.chain)
	elif stage_one_one and id == ManualHunt.HAN_SPEAR_2:
		legacy_damage = ManualHunt.HAN_STORY_2SP_DAMAGE
	var data := ManualHunt.describe(id,legacy_damage)
	if data.is_empty() or not rules.start_frontline_paid(index,int(data.damage),_manual_duration(id)):
		return false
	play_pose(id)
	return true


func _execute_reserved_followup() -> bool:
	if not rules.can_execute_manual():
		return false
	while not manual_pending.is_empty():
		var req:Dictionary = manual_pending.pop_front()
		var index := int(req.index)
		if rules.party_hp[index] <= 0:
			continue
		if req.id == "rally":
			if rules.start_rally_paid():
				play_pose("rally")
				return true
		elif _start_frontline_paid(index,str(req.id)):
			manual_ordered_han_finisher = index==0 and req.id==ManualHunt.HAN_SPEAR_3 and bool(req.get("ordered_finisher",false))
			return true
	return false


func _reset_manual_contact() -> void:
	manual_ordered_han_finisher = false
	manual_tip_prev = Vector3.INF
	manual_prey_prev.clear()
	previous_counter_muzzle = Vector3.INF

func _counter_muzzle() -> Vector3:
	if deer is NativeBoar:
		return _stone_metric_point(deer.camera,deer.display,deer.native_muzzle())
	var rig:Skeleton3D = deer.rig
	var head := rig.find_bone("head") if is_instance_valid(rig) else -1
	if head < 0:
		var capsule := _deer_stone_capsule()
		return capsule.get("b",Vector3.INF)
	rig.force_update_all_bone_transforms()
	return _stone_metric_point(deer.camera,deer.display,rig.to_global(rig.get_bone_global_pose(head).origin))


func _shield_metric(uram:Frontline.Uram) -> Transform3D:
	var shield:Node3D = uram.shield
	var o := _stone_metric_point(uram.camera,uram.display,shield.global_position)
	var right := _stone_metric_point(uram.camera,uram.display,shield.to_global(Vector3.RIGHT)) - o
	var up := _stone_metric_point(uram.camera,uram.display,shield.to_global(Vector3.UP)) - o
	var front := _stone_metric_point(uram.camera,uram.display,shield.to_global(Vector3.BACK)) - o
	return Transform3D(Basis(right,up,front),o)


func _try_counter_guard(from_clock:float, to_clock:float, last_pose:float) -> void:
	var muzzle := _counter_muzzle()
	var uram := hunters[1] as Frontline.Uram
	if not is_instance_valid(uram) or not uram.has_shield_anchor() or not muzzle.is_finite():
		return
	var face := _shield_metric(uram)
	if guard_active and previous_counter_muzzle.is_finite():
		var boundary := inverse_lerp(last_pose,pose_clock,IMPACT_SECONDS) if pose_clock >= IMPACT_SECONDS else INF
		var event := manual_guard.step(from_clock,to_clock,rules.attacker,previous_counter_muzzle,muzzle,previous_shield_face,face,Vector2(.305,.38),pose_clock >= _native_takeoff_clock() and last_pose <= IMPACT_SECONDS,boundary,.18)
		if not event.is_empty() and rules.resolve_guard():
			last_guard_contact = event
			_start_camera_accent("parry",_stone_render_point(event.point))
			impact_pending = false
			guard_active = false
			uram_field_reserved = false
			var ready := []
			for role in chain_window.order.slice(1):
				var slot := MANUAL_OWNERS.find(role)
				ready.append(slot >= 0 and rules.party_hp[slot] > 0 and rules.orbs(slot) >= 3 and rules.skills_enabled)
			chain_window.confirm_guard(manual_input_clock,guard_generation,ready)
			var pos := _stone_render_point(event.point)
			_land_uram_field(false,pos)
			hunt_audio.cue("S18",2)
	previous_counter_muzzle = muzzle
	previous_shield_face = face


func _weapon_metric(index:int) -> Vector3:
	var hero := hunters[index]
	if hero is Frontline.Han and hero.has_spear_anchor():
		hero.skeleton.force_update_all_bone_transforms()
		return _stone_metric_point(hero.camera,hero.display,hero.collision_spear_tip_3d())
	if hero is Frontline.Uram and hero.has_club_anchor():
		return _stone_metric_point(hero.camera,hero.display,hero.club.to_global(Vector3(hero.CLUB_SIZE.x*.34,0,0)))
	return Vector3.INF


func _uses_independent_first_hunt() -> bool:
	return stage_one_one and not chapter_story_preview and prep_ally_count==1 and not _prey_is_adult()


func _uses_forest_duel_spacing() -> bool:
	return _uses_independent_first_hunt() and deer is NativeBoar and deer.native_species == "forest"


func _first_hunt_has_melee_range() -> bool:
	return first_hunt_han_ground.is_equal_approx(first_hunt_attack_ground)


static func campaign_standoff(frame_zoom: float) -> float:
	return DuelWorld.FOREST_STANDOFF_PX / (DuelWorld.FOREST_REVIEW_SCALE * frame_zoom)


func _forest_duel_gap() -> float:
	var frame_zoom := PREP_PC_FRAME_ZOOM if pc_hunt_frame_locked else 1.0
	return campaign_standoff(frame_zoom if rules.first_hunt else frame_zoom * PREP_VIEW_ZOOM)


func _forest_duel_attack_travel() -> float:
	# Same reach and attack phases as the 3D duel, expressed on this stage's floor.
	var phase := pose_clock / RULES.POSE_SECONDS
	var travel := 0.0
	if pose == "auto_thrust" and first_hunt_crescents == null:
		travel = FOREST_DUEL_BASIC_ADVANCE * smoothstep(.07,.32,phase) * (1.0 - smoothstep(.58,1.0,phase))
	elif pose == ManualHunt.HAN_SPEAR_3 and first_hunt_crescents == null:
		phase = pose_clock / _manual_duration(pose)
		travel = FOREST_DUEL_CHAIN_ADVANCE * smoothstep(.29,.47,phase) * (1.0 - smoothstep(.625,.84,phase))
	return _forest_duel_gap() * travel


func _is_first_hunt_han_basic() -> bool:
	return _uses_independent_first_hunt() and pose=="auto_thrust" and rules.attacker==0


func _tick_first_hunt_deer(elapsed:float) -> void:
	if not rules.outcome.is_empty() or rules.deer_hp<=0 or rules.party_hp[0]<=0:
		first_hunt_deer_age=INF
		first_hunt_deer_hit_pending=false
		return
	first_hunt_deer_age+=elapsed
	if first_hunt_deer_hit_pending and first_hunt_deer_age>=IMPACT_SECONDS:
		first_hunt_deer_hit_pending=false
		var hp := rules.party_hp[0]
		if _uses_approved_han_hunt():
			_han_hunt_contact_effect().mark(_first_hunt_deer_bite_target(), true)
		rules.resolve_independent_prey_basic(0)
		if rules.party_hp[0]<hp and is_instance_valid(flower_view):flower_view.landed(manual_combat_clock,_first_hunt_deer_bite_target()+Vector2(0,37))
		if rules.party_hp[0] < hp and is_instance_valid(first_hunt_deer_pearl):
			first_hunt_deer_pearl.contact(_first_hunt_deer_bite_target(), false)
		if not _uses_approved_han_hunt() and rules.party_hp[0] < hp and rules.party_hp[0] > 0:
			first_hunt_han_hit_at = manual_combat_clock
			if is_instance_valid(first_hunt_hit_strokes):
				var shoulder := battle_han_view.rig.find_bone("RightShoulder")
				first_hunt_hit_point = _project_first_hunt_han(battle_han_view.bone_world(shoulder).origin)
				first_hunt_hit_direction = _first_hunt_crescent_target().direction_to(first_hunt_hit_point)
			elif is_instance_valid(first_hunt_blade):
				var spine := battle_han_view.rig.find_bone("Spine")
				var contact := _project_first_hunt_han(battle_han_view.bone_world(spine).origin)
				manual_effects.append({"kind": "deer_basic_hit", "age": 0.0, "pos": contact})
		# A lethal hit cancels an unlanded action, not an already-recorded hit.
		if not rules.outcome.is_empty():
			impact_pending=false
			rules.pending_damage=0
		if rules.party_hp[0]<hp:
			if chapter_story_number == 1:
				hunt_audio.wildlife.contact(3, "forest", "attack")
			hunt_audio.cue("campaign_han_death" if rules.party_hp[0]<=0 else "campaign_han_hit",4 if rules.party_hp[0]<=0 else 2)
	var han_casting := not _uses_approved_han_hunt() and _uses_forest_duel_spacing() and (
		(is_instance_valid(first_hunt_res070) and first_hunt_res070.active)
		or (is_finite(first_hunt_combo_at) and _first_hunt_combo_clock() < HanModel.DUEL_COMBO_RECOVERY.length)
		or (pose == ManualHunt.HAN_SPEAR_3 and pose_clock < _manual_duration(pose)))
	if not han_casting and manual_combat_clock+0.000001>=first_hunt_deer_ready and first_hunt_deer_age>=RULES.POSE_SECONDS and rules.prey_stun_remaining<=0. and rules.outcome.is_empty():
		var period := RULES.POSE_SECONDS + .42 if _uses_approved_han_hunt() else ManualHunt.recurring_attack_period(float(adult_markers.get("basic",0.)))
		first_hunt_deer_ready = manual_combat_clock + period
		first_hunt_deer_age=0.
		first_hunt_deer_hit_pending=true
		if is_instance_valid(first_hunt_deer_pearl):
			first_hunt_deer_pearl.reset()


func _queue_first_hunt_han() -> void:
	if not rules.outcome.is_empty() or rules.deer_hp<=0 or rules.party_hp[0]<=0 or impact_pending or rules.action_lock>0.:
		return
	if manual_combat_clock<first_hunt_han_ready or not _first_hunt_has_melee_range() or not manual_pending.is_empty():
		return
	var clip: float = hunters[0].clip_duration("basic")
	if _uses_approved_han_hunt():
		var span := _approved_han_basic_span()
		# Match the squad cadence. Only delay the next basic, never a paid skill.
		first_hunt_han_ready = manual_combat_clock + span
		if _solo_r7(): first_hunt_han_ready += HanBasicClock.BASIC_RECOVERY
		rules.action_lock = span
	else:
		first_hunt_han_ready = manual_combat_clock + ManualHunt.recurring_attack_period(clip)
		rules.action_lock = RULES.POSE_SECONDS
	rules.queue_attack(rules.han_ordinary_damage,0)
	play_pose("auto_thrust")


func _first_hunt_han_basic_step(prev_clock:float, elapsed:float) -> void:
	if _uses_forest_duel_spacing() and is_instance_valid(first_hunt_blade):
		_forest_duel_contact(prev_clock, elapsed)
		return
	var tip := _weapon_metric(0)
	var cap := _deer_stone_capsule()
	if pose_clock >= FIRST_HUNT_HAN_CONTACT_BEGIN and pose_clock <= FIRST_HUNT_HAN_CONTACT_END and tip.is_finite() and not cap.is_empty():
		var prev := manual_tip_prev if manual_tip_prev.is_finite() and prev_clock>=FIRST_HUNT_HAN_CONTACT_BEGIN else tip
		var delta_cap := Vector3.ZERO
		if prev != tip and not manual_prey_prev.is_empty():
			delta_cap = ((cap.a+cap.b)-(manual_prey_prev.a+manual_prey_prev.b))*.5
		var contact := StoneContact.capsule_hit(prev+delta_cap,tip,cap.a,cap.b,float(cap.radius)+.035)
		if is_finite(contact):
			var hp := rules.deer_hp
			rules.resolve_attack(false, elapsed*contact)
			hit_damage=hp-rules.deer_hp
			hit_age=0.
			hit_kind="auto_thrust"
			hit_on_hunter=false
			hit_point=_stone_render_point(prev.lerp(tip,contact))
			hit_origin=hit_point
			basic_recoil=BASIC_RECOIL_TIME
			if hit_damage>0:hunt_audio.cue("campaign_han_basic",3)
			hunt_audio.cue("S22",1)
			impact_pending=false
	if impact_pending and pose_clock >= FIRST_HUNT_HAN_CONTACT_END:
		rules.pending_damage=0
		impact_pending=false
	manual_tip_prev=tip
	manual_prey_prev=cap


# Same X/Z extraction as SharedDuelWorld.render_poses. Vertical motion and
# authored shoulder, wrist, neck and spear joints retain their action tracks.
func _plant_first_hunt_basic_root(rig:Skeleton3D,root_index:int) -> void:
	if not is_instance_valid(rig) or root_index<0:return
	var authored:=rig.get_bone_pose_position(root_index)
	var rest:=rig.get_bone_rest(root_index).origin
	authored.x=rest.x
	authored.z=rest.z
	rig.set_bone_pose_position(root_index,authored)
	rig.force_update_all_bone_transforms()


func _manual_weapon_contact(elapsed := 0.0) -> void:
	if _uses_forest_duel_spacing() and is_instance_valid(first_hunt_blade):
		_forest_duel_contact(pose_clock - elapsed, elapsed)
		return
	var p := pose_clock / _manual_duration(pose)
	var tip := _weapon_metric(rules.attacker)
	var cap := _deer_stone_capsule()
	if p >= .25 and p <= .87 and tip.is_finite() and manual_tip_prev.is_finite() and not cap.is_empty():
		var skin:float = .14 if pose == ManualHunt.URAM_CLUB_2 else .06
		var shift := Vector3.ZERO
		if not manual_prey_prev.is_empty():
			shift = ((cap.a + cap.b) - (manual_prey_prev.a + manual_prey_prev.b))*.5
		var fraction := StoneContact.capsule_hit(manual_tip_prev+shift,tip,cap.a,cap.b,float(cap.radius)+skin)
		if is_finite(fraction):
			var contact := manual_tip_prev.lerp(tip,fraction)
			var before := rules.deer_hp
			rules.resolve_attack(manual_ordered_han_finisher and pose==ManualHunt.HAN_SPEAR_3, elapsed*fraction)
			manual_ordered_han_finisher = false
			hit_damage = before-rules.deer_hp
			hit_age = 0.0
			hit_kind = "native_manual"
			hit_on_hunter = false
			hit_point = _stone_render_point(contact)
			manual_effects.append({"kind":pose,"age":0.0,"pos":hit_point,"floor":deer.position,"axis":hunters[rules.attacker].position.direction_to(deer.position)})
			impact_pending = false
			basic_recoil = BASIC_RECOIL_TIME
			hunt_audio.cue("S18" if pose == ManualHunt.URAM_CLUB_2 else "S15",2)
	if impact_pending and p >= .87:
		manual_ordered_han_finisher = false
		rules.pending_damage = 0
		impact_pending = false
	manual_tip_prev = tip
	manual_prey_prev = cap


var first_hunt_travel := Vector2.ZERO
var first_hunt_facing := Vector2.RIGHT

func _first_hunt_combo_clock() -> float:
	return manual_combat_clock - first_hunt_combo_at

func _project_first_hunt_han(point: Vector3) -> Vector2:
	var at := _project_first_hunt_actor(hunters[0], point)
	var feet: Vector2 = hunters[0].position
	return feet + (at - feet) * ally_display_correction(hunters[0].display)


func _project_first_hunt_actor(actor: Node2D, point: Vector3) -> Vector2:
	var display: Sprite2D = actor.display
	var origin: Vector2 = display.material.get_shader_parameter("foot_origin")
	var at: Vector2 = actor.camera.unproject_position(point)
	var scale_factor: float = display.material.get_shader_parameter("visual_scale")
	return battlefield.get_global_transform().affine_inverse() * display.to_global(origin + (at - origin) * scale_factor)


func _forest_duel_metric(actor: Node2D, point: Vector3) -> Vector3:
	var visual := _project_first_hunt_actor(actor, point)
	var floor_point := _project_first_hunt_actor(actor, Vector3(point.x, 0.0, point.z))
	return Vector3(visual.x, floor_point.y - visual.y, floor_point.y) / STONE_METRIC


func _forest_deer_head_capsule() -> Dictionary:
	var head := NativeBoar.Prey.bone_world(deer.native, "head")
	var neck := NativeBoar.Prey.bone_world(deer.native, "neck")
	if not head.is_finite() or not neck.is_finite():
		return {}
	return {"a": _forest_duel_metric(deer, head.lerp(neck, .25)),
		"b": _forest_duel_metric(deer, head + neck.direction_to(head) * .15)}


func _aim_first_hunt_slash() -> void:
	var capsule := _forest_deer_head_capsule()
	if capsule.is_empty():
		battle_han_view.duel_blade_target = Vector3.INF
		return
	# Bring the target from the deer's viewport into Han's orthographic view.
	var target: Vector3 = capsule.a.lerp(capsule.b, .6)
	var han := hunters[0]
	var camera: Camera3D = han.camera
	var display: Sprite2D = han.display
	var art_scale: float = display.material.get_shader_parameter("visual_scale")
	var origin: Vector2 = display.material.get_shader_parameter("foot_origin")
	var display_point := display.to_local(battlefield.get_global_transform() * _stone_render_point(target))
	var pixel := origin + (display_point - origin) / art_scale
	var unit_height := _forest_duel_metric(han, Vector3.UP).y
	var aim: Variant = Plane(Vector3.UP, target.y / unit_height).intersects_ray(camera.project_ray_origin(pixel), camera.project_ray_normal(pixel))
	battle_han_view.duel_blade_target = aim if aim is Vector3 else Vector3.INF


func _forest_duel_contact(previous_clock: float, elapsed: float) -> void:
	var basic := pose == "auto_thrust"
	var skill := pose == ManualHunt.HAN_SPEAR_2
	if _uses_approved_han_hunt():
		if basic:
			_resolve_han_hunt_basic()
		elif skill or pose == ManualHunt.HAN_SPEAR_3:
			_resolve_han_hunt_cast()
		return
	if first_hunt_crescents != null and (basic or skill or pose == ManualHunt.HAN_SPEAR_3):
		var impact := HanCrescents.BASIC_IMPACT if basic else HanRes070.SKILL_HIT if skill else HanRes070.ULTIMATE_HIT
		if pose_clock < impact or previous_clock > impact or rules.deer_hp <= 0: return
		var target := _first_hunt_crescent_target() if basic else deer.position
		if target.is_finite():
			var fraction := clampf((impact - previous_clock) / maxf(elapsed, .000001), 0.0, 1.0)
			_finish_forest_duel_hit(target, elapsed * fraction, basic, skill)
		else:
			rules.pending_damage = 0
			impact_pending = false
		return
	var opens := FOREST_DUEL_BASIC_CONTACT_START if basic else HanModel.DUEL_COMBO_IMPACT if skill else .44
	var closes := FIRST_HUNT_HAN_CONTACT_END if basic else opens if skill else .70
	var weapon := battle_han_view.approved_weapon
	var tip := _forest_duel_metric(hunters[0], weapon.to_global(HanModel.APPROVED_BLADE_TIP))
	var edge := _forest_duel_metric(hunters[0], weapon.to_global(HanModel.APPROVED_BLADE_EDGE))
	var previous := manual_tip_prev if manual_tip_prev.is_finite() else tip
	manual_tip_prev = tip
	if pose_clock < opens or previous_clock > closes or rules.deer_hp <= 0:
		return
	var capsule := _forest_deer_head_capsule()
	if capsule.is_empty():
		return
	var front: Vector3 = capsule.b
	var rear: Vector3 = capsule.a
	var radius := .43 if basic else .30
	var fraction := StoneContact.capsule_hit(previous, tip, front, rear, radius)
	var contact := previous.lerp(tip, fraction) if is_finite(fraction) else tip
	if not is_finite(fraction):
		var blade_contact := StoneContact.capsule_hit(edge, tip, front, rear, radius)
		if is_finite(blade_contact):
			fraction = 1.0
			contact = edge.lerp(tip, blade_contact)
	if not is_finite(fraction):
		if basic:
			if pose_clock >= closes:
				rules.pending_damage = 0
				impact_pending = false
			return
		# The planted cut and ground impact also hit at their authored frame.
		var authored := HanModel.DUEL_COMBO_IMPACT if skill else FOREST_DUEL_CHAIN_IMPACT
		if pose_clock < authored:
			return
		fraction = clampf((authored - previous_clock) / maxf(elapsed, .000001), 0.0, 1.0)
		contact = rear
	_finish_forest_duel_hit(_stone_render_point(contact), elapsed * fraction, basic, skill)


func _first_hunt_crescent_target() -> Vector2:
	var capsule := _forest_deer_head_capsule()
	if capsule.is_empty(): return Vector2.INF
	var a: Vector3 = capsule.a
	return _stone_render_point(a.lerp(capsule.b, .68))


func _finish_forest_duel_hit(contact: Vector2, elapsed: float, basic: bool, skill: bool) -> void:
	var before := rules.deer_hp
	rules.resolve_attack(manual_ordered_han_finisher and pose == ManualHunt.HAN_SPEAR_3, elapsed)
	if pose == ManualHunt.HAN_SPEAR_3 and solo_han_cinema != null and solo_han_cinema.active() and rules.deer_hp < before:
		solo_han_cinema.hit(deer.position)
	manual_ordered_han_finisher = false
	impact_pending = false
	hit_damage = before - rules.deer_hp
	hit_age = 0.0
	hit_kind = "auto_thrust" if basic else "native_manual"
	hit_on_hunter = false
	hit_point = contact
	hit_origin = hit_point
	basic_recoil = BASIC_RECOIL_TIME
	if first_hunt_crescents != null:
		if basic and hit_damage > 0 and not _uses_approved_han_hunt(): first_hunt_crescents.hit(manual_combat_clock, hit_point)
		if not basic and is_instance_valid(first_hunt_res070) and hit_damage > 0:
			first_hunt_res070.follow_target(deer.position)
			first_hunt_res070.hit(manual_combat_clock)
		return
	elif basic:
		manual_effects.append({"kind":"forest_han_basic","age":0.0,"pos":hit_point})
	else:
		manual_effects.append({"kind":pose,"age":0.0,"pos":hit_point,"floor":deer.position,"axis":first_hunt_duel_direction})
	if basic:
		if hit_damage>0:hunt_audio.cue("campaign_han_basic",3)
		hunt_audio.cue("S22",1)
	else:
		if hit_damage>0:hunt_audio.cue("campaign_han_skill" if skill else "campaign_han_chain",2)


func _sample_first_hunt_blade(at: float, skill: bool) -> void:
	if not is_instance_valid(first_hunt_blade):
		return
	if not skill and first_hunt_crescents != null:
		first_hunt_crescents.sample_basic(battle_han_view, at, _first_hunt_crescent_target(), hunters[0].camera)
	var blade := PackedVector3Array()
	if not skill or at <= HanModel.DUEL_COMBO_LIGHT_END:
		var weapon := battle_han_view.approved_weapon
		blade = PackedVector3Array([weapon.to_global(HanModel.APPROVED_BLADE_EDGE), weapon.to_global(HanModel.APPROVED_BLADE_TIP)])
	var duration := HanModel.DUEL_COMBO_DURATION if skill else RULES.POSE_SECONDS
	first_hunt_blade.sample(manual_combat_clock, first_hunt_blade_action, at / duration, blade, skill, at - HanModel.DUEL_COMBO_IMPACT)

# Find a short grounded lunge that intersects the real, sampled deer capsule.
# The lunge changes only presentation; _manual_weapon_contact still owns damage.
func _sample_first_hunt_travel() -> void:
	first_hunt_travel=Vector2.ZERO
	var hero:=hunters[0] as Frontline.Han
	var cap:=_deer_stone_capsule()
	if not is_instance_valid(hero) or cap.is_empty():return
	var home:=hero.position
	var duration:=hero.clip_duration("skill")
	first_hunt_facing=home.direction_to(deer.position)
	hero.animate(0.,first_hunt_facing,0.,false,"skill",0.,false)
	var best:=INF
	var a:Vector3=cap.a
	var b:Vector3=cap.b
	for frame in range(9,16):
		var time:=float(frame)/30.
		if not hero.resident_sample("skill",duration*time/_manual_duration(ManualHunt.HAN_SPEAR_2)):continue
		var tip:=_weapon_metric(0)
		if not tip.is_finite():continue
		for j in range(21):
			var gap:=a.lerp(b,float(j)/20.)-tip
			var inner:=float(cap.radius)*.80
			if absf(gap.y)>=inner:continue
			var exact:=Vector2(gap.x,gap.z)*STONE_METRIC
			var tolerance:=sqrt(inner*inner-gap.y*gap.y)*STONE_METRIC
			var offset:=exact.normalized()*maxf(0.,exact.length()-tolerance)
			if offset.length_squared()>=best or offset.length()>92. or (home+offset).distance_to(deer.position)<22.:continue
			best=offset.length_squared()
			first_hunt_travel=offset
	hero.animate(0.,first_hunt_facing,0.,false,"skill",0.,false)

var han_chain_travel := Vector2.ZERO
var han_chain_facing := Vector2.RIGHT

func _sample_han_chain_travel() -> void:
	han_chain_travel=Vector2.ZERO
	var hero := hunters[0] as Frontline.Han
	var cap := _deer_stone_capsule()
	if not is_instance_valid(hero) or cap.is_empty():
		return
	var home := hero.position
	var best := INF
	var fallback_best := INF
	var fallback := Vector2.ZERO
	var heading := Vector2(sin(hero.heading),cos(hero.heading))
	han_chain_facing=heading
	var peer: Array[Vector2] = []
	for i in range(1,hunters.size()):
		if rules.party_hp[i]>0: peer.append(hunters[i].position)
	for time in [.54,.5666667,.60,.6266667]:
		if not hero.resident_sample("chain",hero.clip_duration("chain")*time/_manual_duration(ManualHunt.HAN_SPEAR_3)):
			continue
		var tip := _weapon_metric(0)
		if not tip.is_finite():
			continue
		var capsule_a:Vector3=cap.a
		var capsule_b:Vector3=cap.b
		for j in range(33):
			var hit := capsule_a.lerp(capsule_b,float(j)/32.0)
			var gap := hit-tip
			if absf(gap.y)>=float(cap.radius)+.035:
				continue
			var exact := Vector2(gap.x,gap.z)*STONE_METRIC
			for option in [Vector2(-.025,4.5),Vector2(-.025,6.),Vector2(-.025,8.),Vector2(.048,3.),Vector2(.048,4.)]:
				var interior := maxf(.075,float(cap.radius)+option.x)
				var allowed := sqrt(maxf(0.0,interior*interior-gap.y*gap.y))*STONE_METRIC
				var offset := exact.normalized()*minf(exact.length(),maxf(0.0,exact.length()-allowed)+option.y)
				var endpoint := home+offset
				if offset.length()>(74.0 if option.x > 0.0 else 64.0) or endpoint.distance_to(deer.position)<24.0 or not Rect2(24.,95.,912.,335.).has_point(endpoint):
					continue
				if tip.distance_to(hit-Vector3(offset.x/STONE_METRIC,0.,offset.y/STONE_METRIC))>float(cap.radius)+.045:
					continue
				var safe := true
				for here in peer:
					var segment := Geometry2D.get_closest_point_to_segment(here,home,endpoint)
					if segment.distance_to(here)<minf(home.distance_to(here),19.5)-.1:
						safe=false
						break
				if option.x>0.0:
					if safe and offset.length_squared()<fallback_best:
						fallback_best=offset.length_squared()
						fallback=offset
				elif safe and offset.length_squared()<best:
					best=offset.length_squared()
					han_chain_travel=offset
	if best==INF: han_chain_travel=fallback
	hero.animate(0.0,heading,0.0,false,"chain",0.0,false)


func _is_native_manual(id:String) -> bool:
	return id in [ManualHunt.HAN_SPEAR_2,ManualHunt.HAN_SPEAR_3,ManualHunt.URAM_CLUB_2]


func _solo_han_basic_can_yield() -> bool:
	return _uses_independent_first_hunt() and _is_first_hunt_han_basic() and rules.can_reserve_manual(0,2) and not rules.pending_counter and not rules.rally_cast_pending


func _can_hunt_2sp(index:int) -> bool:
	return rules.can_use(RULES.PARTY_SKILLS[index]) if index==RULES.SAEBOM else (index==0 and _solo_han_basic_can_yield()) or rules.can_use_frontline_skill(index,2)


func _on_party_skill_requested(action: String, index: int) -> void:
	if not _can_take_hunt_input():
		return
	if action == "chain":
		_submit_manual_chain(index)
		return
	if index == RULES.SAEBOM:
		use_skill(RULES.PARTY_SKILLS[index],2)
	elif _can_hunt_2sp(index) and rules.reserve_manual(index,2):
		if index==0 and _is_first_hunt_han_basic():
			# A manual cast replaces this actor's basic, never the independent prey action.
			# Clear an unlanded basic; the next pose owns the only pending contact.
			impact_pending=false
			rules.pending_damage=0
			rules.action_lock=0.0
			rules.basic_lock=0.0
		_start_frontline_paid(index,ManualHunt.HAN_SPEAR_2 if index == 0 else ManualHunt.URAM_CLUB_2)
		update_combat_ui()

func use_skill(id: String, required_sp:int=3) -> void:
	if not running or result_shown or exit_popup or app.modal or not app.application_active:return
	var index := RULES.PARTY_SKILLS.find(id)
	if index<0 or rules.orbs(index)<required_sp:return
	if not rules.use_skill(id):
		hunt_audio.cue("S25")
		return
	play_pose(id)
	update_combat_ui()

func play_pose(id: String) -> void:
	if is_instance_valid(han_hunt_trace):
		han_hunt_trace.clear()
	if _uses_independent_first_hunt() and not is_finite(first_hunt_deer_ready) and id in ["auto_thrust",ManualHunt.HAN_SPEAR_2]:
		if _uses_approved_han_hunt():
			first_hunt_deer_age = 0.0
			first_hunt_deer_hit_pending = true
			first_hunt_deer_ready = manual_combat_clock + RULES.POSE_SECONDS + .42
		else:
			first_hunt_deer_ready = manual_combat_clock + FIRST_DEER_VISIBLE_DELAY
	_reset_manual_contact()
	pose = id
	if first_hunt_crescents != null:
		if is_instance_valid(first_hunt_res070) and first_hunt_res070.active:
			first_hunt_res070.cancel()
			hunt_audio.cue("res070_han_cancel")
		if id == "auto_thrust":
			hunters[0].position = first_hunt_han_ground
			if _uses_approved_han_hunt():
				han_hunt_basic_at = manual_combat_clock
				if _solo_r7(): solo_blade.start()
				han_hunt_basic_sound = false
				han_hunt_basic_origin = Vector2.INF
			else:
				first_hunt_crescents.begin_basic(battle_han_view, manual_combat_clock)
				hunt_audio.cue(HanRes070.BASIC_SOUND)
		else:
			first_hunt_crescents.finish_pose()
			if id in [ManualHunt.HAN_SPEAR_2,ManualHunt.HAN_SPEAR_3]:
				_start_first_hunt_res070(id == ManualHunt.HAN_SPEAR_3)
	if is_instance_valid(first_hunt_blade) and first_hunt_crescents == null:
		first_hunt_blade_action += 1
		first_hunt_combo_at = manual_combat_clock if id == ManualHunt.HAN_SPEAR_2 else -INF
		if id == ManualHunt.HAN_SPEAR_2 and _uses_forest_duel_spacing():
			rules.action_lock = maxf(rules.action_lock, HanModel.DUEL_COMBO_RECOVERY.length)
		if id == ManualHunt.HAN_SPEAR_3 and first_hunt_chain_aura == null:
			first_hunt_chain_frames = HanSkillImpact.load_chain()
			first_hunt_chain_aura = HanRisingAura.new()
			var dome := HanGround.new()
			if dome.prepare():
				first_hunt_chain_ground = dome
	if first_hunt_crescents == null and id == ManualHunt.HAN_SPEAR_3 and _uses_forest_duel_spacing() and is_instance_valid(battle_han_view):
		if solo_han_cinema == null:
			solo_han_cinema = ApprovedHanCinema.new()
			solo_han_cinema.install(battlefield, battle_vfx_under, 6)
		solo_han_cinema.begin()
	guard_prey_origin = Vector2.INF
	if id == "rally":
		rally_art.start(RULES.SAEBOM)
		var hud:Control=party_cards[RULES.SAEBOM].hud
		rally_cast_notice={"texture":hud.chain_art.texture,"age":0.,"was_active":false,"fade":-1.}
	pose_clock = 0.0
	if not _uses_forest_duel_spacing():
		if id == ManualHunt.HAN_SPEAR_3: _sample_han_chain_travel()
		if _uses_independent_first_hunt() and id == ManualHunt.HAN_SPEAR_2:_sample_first_hunt_travel()
	impact_pending = true
	if id=="thrust":
		rules.action_lock = maxf(rules.action_lock,JumpMotion.JUMP_SECONDS)
	match id:
		"auto_thrust":
			if first_hunt_crescents == null: hunt_audio.cue("S15",2)

func _start_first_hunt_res070(ultimate: bool) -> void:
	first_hunt_blade.clear_history()
	first_hunt_res070 = HanRes070.new()
	first_hunt_res070.approved_hunt_motion = _uses_approved_han_hunt()
	han_hunt_next_hit = 0
	han_hunt_total_damage = 0
	han_hunt_cast_motion.reset()
	han_hunt_dash_sound = false
	battle_vfx_under.add_child(first_hunt_res070)
	first_hunt_res070.begin(ultimate,manual_combat_clock,manual_combat_clock,battle_han_view,hunters[0].camera,_project_first_hunt_han,deer.position,100)
	hunt_audio.cue(HanRes070.ULTIMATE_SOUND if ultimate else HanRes070.SKILL_SOUND)

func _sample_first_hunt_res070(clock: float) -> void:
	if not is_instance_valid(first_hunt_res070) or not first_hunt_res070.active: return
	if rules.party_hp[0] <= 0:
		first_hunt_res070.cancel()
		hunt_audio.cue("res070_han_cancel")
		return
	first_hunt_res070.follow_target(deer.position)
	first_hunt_res070.effect_level = app.battle_effect_level()
	hunt_audio.sample_action("hangyeol","chain" if first_hunt_res070.ultimate else "skill",first_hunt_res070.action_age(clock))
	first_hunt_res070.sample(clock, not _uses_approved_han_hunt())
	hunters[0].viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

var staged_squad:Node2D
var staging_next_frame:=0

func _stage_combat_frame(before_vs:=false)->void:
	if not chapter_story_preview or chapter_record_entry or chapter_story_number<1 or running or result_shown or is_instance_valid(chapter_story_battle):return
	# Leave presentation frames between uploads while the player is choosing.
	# Starting immediately still uses the VS window and synchronous fallback.
	if not before_vs and transition_elapsed<0. and Engine.get_process_frames()<staging_next_frame:return
	if not is_instance_valid(staged_squad):
		if not arrival_finished and transition_elapsed<0.:return
		var entry_tick:=Time.get_ticks_usec()
		var backend:GDScript=load("res://scripts/hunt_duel_local_squad.gd")
		if OS.get_cmdline_user_args().has("--profile-battle-entry"):
			print("ENTRY481 initial backend us ",Time.get_ticks_usec()-entry_tick)
		if backend==null or not backend.can_instantiate():return
		var candidate=backend.new()
		if not candidate.configure_story_encounter(chapter_story_encounter):
			candidate.free()
			return
		candidate.hide()
		candidate.process_mode=Node.PROCESS_MODE_DISABLED
		canvas.add_child(candidate)
		staged_squad=candidate
		if "han" in candidate.story_encounter.party:
			candidate._warm_finisher()
	if before_vs:return
	if staged_squad.story_encounter==chapter_story_encounter:
		staged_squad.battlefield_angles=battlefield_angles
		if not staged_squad.units.is_empty():return
		# Between camera settle and the VS handoff, bake only the hidden opening
		# pose. No input, combat ticks, sound connections or HUD reparenting yet.
		if keep_prepared_combat_frame and is_instance_valid(stone_opening) \
				and stone_opening.age >= VS_RECENTER_SECONDS + .06 and stone_opening.age < .88 \
				and staged_squad.huds.size() == staged_squad.ally_slots:
			staged_squad.transform = battlefield.get_transform()
			_setup_story_actors(staged_squad)
			return
		staged_squad.stage_next_actor(prey_art.draw_dust)
		staging_next_frame=Engine.get_process_frames()+2

func _setup_story_actors(battle) -> void:
	# Keep the visible foot anchors when switching to the combat canvas.
	var preparation_to_canvas := canvas.get_global_transform().affine_inverse() * battlefield.get_global_transform()
	battle.story_allied_cells.assign(assigned_cells)
	battle.story_team_forward = battle_team_forward
	battle.battlefield_angles = battlefield_angles
	battle.story_allied_growth = rules.party_growth
	battle.story_party_stats = story_party_stats
	battle.pc_prepared_actor_scales = pc_prepared_actor_scales
	battle.pc_prepared_body_heights = pc_prepared_body_heights
	battle.neutral_actor_frame = battlefield.scale.x if keep_prepared_combat_frame else _resting_battlefield_zoom() if pc_hunt_frame_locked or stage_one_one else 1.0
	var first_hunt_zoom := PREP_VIEW_ZOOM * (PREP_PC_FRAME_ZOOM if pc_hunt_frame_locked else 1.0)
	battle.campaign_walk_speed = FIRST_HUNT_WALK_SPEED * first_hunt_zoom / battle.neutral_actor_frame
	var preparation_to_battle: Transform2D = battle.get_transform().affine_inverse() * preparation_to_canvas
	for i in hunters.size():
		var feet := hunters[i].position if i in prep_ally_indices else prep_cell_center(assigned_cells[i], true)
		battle.story_allied_placement.append(preparation_to_battle * feet)
	for foe in chapter_prep_foes:
		battle.story_enemy_placement.append(preparation_to_battle * foe.position)
	if battle.story_enemy_placement.is_empty():
		battle.story_enemy_placement.append(preparation_to_battle * deer.position)
	battle.opening_center=preparation_to_battle*_first_stage_formation_center()
	battle.setup(prey_art.draw_dust, _draw_story_gong, _draw_story_uram_hit,
		_draw_story_uram_windup, _draw_story_authored_hit, prey_art.draw_charge,
		prey_art.draw_impact, Callable(), Callable(), 1.15, _draw_story_saebom_hit,
		_draw_story_saebom_trail, Callable(), Callable(), Callable(), true)
	battle.setup_chapter_charge_fx(prey_art.ring_band)
	if app.battle_effect_level()==0:
		battle.prepare_special()

func _start_chapter_story_preview() -> void:
	if is_instance_valid(chapter_story_battle):return
	# The legacy squad shares this script's layout constants. Late load avoids
	# introducing a parse-time dependency cycle in the original Hunt scene.
	var profile_entry:=OS.get_cmdline_user_args().has('--profile-battle-entry')
	var entry_started:=Time.get_ticks_usec()
	var backend: GDScript = load("res://scripts/hunt_duel_local_squad.gd")
	if profile_entry:print('ENTRY481 backend ',Time.get_ticks_usec()-entry_started)
	if backend == null or not backend.can_instantiate():
		push_error("Chapter One story backend unavailable")
		return
	var battle = staged_squad
	staged_squad=null
	if is_instance_valid(battle) and battle.story_encounter!=chapter_story_encounter:
		battle.queue_free()
		battle=null
	if not is_instance_valid(battle):battle=backend.new()
	if profile_entry:print('ENTRY481 constructed ',Time.get_ticks_usec()-entry_started)
	var encounter:=chapter_story_encounter
	if not battle.is_inside_tree() and not battle.configure_story_encounter(encounter):
		battle.free()
		push_error("Chapter One story roster was rejected")
		return
	if battle.is_inside_tree():
		canvas.move_child(battle,-1)
		battle.process_mode=Node.PROCESS_MODE_INHERIT
		battle.show()
	else:canvas.add_child(battle)
	chapter_story_battle = battle
	if is_instance_valid(auto_info):
		auto_info.hide()
		auto_info.queue_free()
		auto_info=null
	battle.mastery=AutoMastery.effective(app.model.state,chapter_story_number)
	battle.assist_due=[6.,5.,4.5,4.05][battle.mastery]
	if chapter_story_number in AutoMastery.BOSSES and battle_toggles_unlocked:
		auto_info=AutoMastery.new()
		auto_info.bind(auto_button,chapter_story_number,app.model.state)
	var guest:String={20:"gahui",30:"bau"}.get(chapter_story_number,"")
	if guest!="" and guest not in ChapterOneCatalog.replay_opening_party(app.chapter_one_story_completions(),app.model.state.get(ChapterOneCatalog.RECRUITS_KEY,[])):
		battle.prepare_support(guest)
	battle.combat_ground=ground
	update_camera(0.0)
	if battle.units.is_empty():
		_setup_story_actors(battle)
	if profile_entry:print('ENTRY481 setup ',Time.get_ticks_usec()-entry_started)
	if battle.story_han_view == null:
		battle.story_han_weapon_draw = _draw_story_han_weapon
	battle.story_uram_entrance_impact.connect(func(): hunt_audio.cue("uram_parry",3))
	battle.story_deer_shove_impact.connect(func(): hunt_audio.cue("campaign_han_heavy_hit",3))
	battle.story_contact_audio.connect(hunt_audio.cue)
	battle.story_audio_clock.connect(hunt_audio.sample_action)
	battle.wildlife_audio = hunt_audio.wildlife
	if battle.story_join_slot >= 0: _make_story_cutin(battle.story_join_slot)
	battlefield.queue_redraw()
	for head in head_headers: head.panel.hide()
	for tag in prep_tags: tag.hide()
	battle.hud_parent.reparent(party_skill_controls, false)
	for actor in hunters:
		actor.hide()
		actor.set_enabled(false)
	deer.hide()
	deer.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for row in party_cards:
		row.hud.hide()
	for marker in hunter_markers:
		marker.hide()
	prey_hud.hide()
	battle_vfx_under.hide()
	battle_vfx_front.hide()

func _draw_story_gong(point: Vector2, direction: Vector2, age: float, layer: Node2D) -> void:
	manual_front_fx.draw_uram_gong(layer,prey_art.soft,point,direction,age,1.0)


func _draw_story_uram_hit(point: Vector2, ground: Vector2, direction: Vector2, age: float, layer: Node2D) -> void:
	manual_front_fx.draw_uram_skill_hit(layer,prey_art.soft,point,ground,direction,age,1.0)


func _draw_story_uram_windup(point: Vector2, progress: float, layer: Node2D) -> void:
	manual_front_fx.draw_uram_skill_windup(layer,prey_art.soft,point,progress,1.0)


var story_han_frames := {}

func _draw_han_basic_impact(layer: Node2D, point: Vector2, age: float) -> void:
	if age < 0.0 or age >= .16: return
	var phase := age / .16
	var extent := Vector2(37,25)
	var glow := 1.0 - smoothstep(.05,1.0,phase)
	var flare := 1.0 - smoothstep(.02,.67,phase)
	layer.draw_texture_rect(prey_art.soft,Rect2(point-extent*.915,extent*1.83),false,Color("46baff",glow*.91))
	layer.draw_texture_rect(BASIC_HIT,Rect2(point-extent*.5,extent),false,Color("d7f5ff",flare))


func _draw_story_authored_hit(tag: String, point: Vector2, direction: Vector2, age: float, layer: Node2D) -> void:
	if tag == "han_basic":
		_draw_han_basic_impact(layer, point, age)
		return
	# Exact approved duel lab frame sequences, registration point and 30 fps cadence.
	var count := 11 if tag=="han_skill" else 21
	if tag not in ["han_skill","han_chain"] or age<0.0 or age>=count/30.0:return
	var prefix := "res://assets/effects/duel-2sp-authored/han_2sp_impact_" if tag=="han_skill" else "res://assets/effects/duel-3sp-authored/hangyeol/192/han_chain_impact_"
	var path := prefix+"%02d.png"%clampi(floori(age*30.0),0,count-1)
	if not story_han_frames.has(path):
		story_han_frames[path] = load(path) if ResourceLoader.exists(path) else null
	var texture:Texture2D=story_han_frames[path]
	if texture==null:return
	if tag=="han_skill":
		layer.draw_set_transform(point,direction.angle()+.57)
		layer.draw_texture_rect(texture,Rect2(-Vector2(90,117)*1.5,Vector2.ONE*288.0),false)
		layer.draw_set_transform(Vector2.ZERO)
	else:
		layer.draw_texture_rect(texture,Rect2(point-Vector2(96,121.5),Vector2.ONE*192.0),false)


func _draw_story_han_weapon(tip:Vector2, hand:Vector2, foot:Vector2, age:float, charge:float, layer:Node2D) -> void:
	native_hud.draw_spear_glow(layer,tip,hand,age)
	if pc_hunt_frame_locked: EquipmentGleam.spear(layer,prey_art.soft,tip,hand)
	if charge>=0.0:
		var power:=smoothstep(.03,.68,charge)
		_story_soft_light(layer,foot+Vector2(0,2),Vector2(78,28),Color("319cfd"),power*.56)
		_story_soft_light(layer,hand,Vector2(44,39),Color("4ac5ff"),power*.66)
		for j in range(1,5):
			var f:=float(j)/5.0
			_story_soft_light(layer,hand.lerp(tip,f),Vector2(29,18),Color("8ce8ff"),power*(.20+f*.18))
		_story_soft_light(layer,tip,Vector2(85,64),Color("56c6ff"),power*.96)
		_story_soft_light(layer,tip,Vector2(35,31),Color("e3fbff"),power)


func _story_soft_light(layer:Node2D, at:Vector2, extent:Vector2, tint:Color, alpha:float)->void:
	layer.draw_texture_rect(prey_art.soft,Rect2(at-extent*.5,extent),false,Color(tint,alpha))


func _draw_story_saebom_hit(point: Vector2, direction: Vector2, age: float, layer: Node2D) -> void:
	StoneGold.draw_hit(layer,prey_art.soft,point,direction,age)


func _draw_story_saebom_trail(points: PackedVector2Array, alpha: float, layer: Node2D) -> void:
	StoneGold.draw_trail(layer,prey_art.soft,points,alpha)


static var _hunt_cutin_textures: Dictionary = {}

## Keep the approved source PNG intact. Only the hunt cut-in clears the
## bright Figma ground connected to the edge; white paint inside stays.
static func _hunt_cutin_art(path: String) -> Texture2D:
	if _hunt_cutin_textures.has(path): return _hunt_cutin_textures[path]
	var source := load(path) as Texture2D
	if source == null: return null
	var bitmap := source.get_image()
	if bitmap == null or bitmap.is_empty(): return source
	bitmap.convert(Image.FORMAT_RGBA8)
	var data := bitmap.get_data()
	var w := bitmap.get_width()
	var h := bitmap.get_height()
	var seen := PackedByteArray()
	seen.resize(w*h)
	var pending := PackedInt32Array()
	for x in w:
		pending.append(x)
		pending.append((h-1)*w+x)
	for y in h:
		pending.append(y*w)
		pending.append(y*w+w-1)
	var uram := path.contains("uram")
	# The original boot shadow closes this negative space off from the outside.
	if uram and w == 470 and h == 622: pending.append(545*w+235)
	var cursor := 0
	while cursor < pending.size():
		var p: int = pending[cursor]
		cursor += 1
		if seen[p] != 0: continue
		seen[p] = 1
		var c := 4*p
		var r: int = data[c]
		var g: int = data[c+1]
		var b: int = data[c+2]
		if data[c+3] > 0 and (r < 237 or g < 227 or b < 216 or r-g > 19 or g-b > 22): continue
		data[c+3] = 0
		var x: int = p % w
		if x > 0: pending.append(p-1)
		if x+1 < w: pending.append(p+1)
		if p >= w: pending.append(p-w)
		if p+w < w*h: pending.append(p+w)
	# Fade the original pale contact shadow so it sits on the game ground.
	var floor_y := floori(h*(.91 if uram else .962))
	for y in range(floor_y,h):
		for x in w:
			var c := 4*(y*w+x)
			var red: int = data[c]
			var green: int = data[c+1]
			var blue: int = data[c+2]
			if data[c+3] > 0 and red >= 168 and green >= 126 and blue >= 108 and red-green < 51 and green-blue < 38:
				var fade := lerpf(1.0,.12,smoothstep(float(floor_y),float(floor_y+13),float(y)))
				data[c+3] = roundi(float(data[c+3])*fade)
	var masked := Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,data)
	var clean := ImageTexture.create_from_image(masked)
	_hunt_cutin_textures[path] = clean
	return clean

func _make_story_cutin(slot: int) -> void:
	var character_art:=AtlasTexture.new()
	character_art.atlas=preload("res://assets/ui/hero-level-up/casual-00122/uram-idle-start.png") if slot==1 else preload("res://assets/ui/hero-level-up/casual-00122/saebom-idle-start.png")
	character_art.region=Rect2(305,276,410,610) if slot==1 else Rect2(330,276,270,610)
	story_cutin=CharacterGuide.new(app,"우람" if slot==1 else "새봄","한결아, 내가 앞을 막을게!" if slot==1 else "한결아, 우람아! 뒤는 내가 맡을게!",character_art)
	story_cutin.z_index=2000
	story_cutin.hide()
	add_child(story_cutin)
	join_voice=AudioStreamPlayer.new()
	join_voice.stream=preload("res://assets/audio/hero-entrance/uram.ogg") if slot==1 else preload("res://assets/audio/hero-entrance/saebom.ogg")
	story_cutin.add_child(join_voice)
	story_cutin.hidden.connect(join_voice.stop)
	# Preserve the original touch bounds, body art, text reveal and story clock.
	var frame:=story_cutin.panel_group.get_node("CreamPanel") as TextureRect
	frame.self_modulate.a=0.
	var ink:=preload("res://scripts/hunt_guide_ink.gd").new()
	ink.story=true
	story_cutin.content.position.y+=13.
	story_cutin.content.size.y-=13.
	story_cutin.text_column.add_theme_constant_override("separation",24)
	ink.unit=1.5
	ink.size=frame.size
	frame.add_child(ink)
	story_cutin.text_labels[0].add_theme_color_override("font_color",ink.GOLD)
	story_cutin.text_labels[1].add_theme_color_override("font_color",ink.PAPER)
	var matte:=ShaderMaterial.new()
	matte.shader=Shader.new()
	matte.shader.code="""shader_type canvas_item;
uniform bool shield;
void fragment(){
	vec2 p=UV*960.;
	vec3 rgb=COLOR.rgb;
	float edge=length((p-vec2(441.,682.))/vec2(112.,177.));
	if((shield && edge>1. && p.x<570. && p.y>510. && p.y<863.) || (!shield && p.x<425. && p.y>590. && p.y<779.)){
		float key=smoothstep(.88,.98,rgb.r)*(1.-smoothstep(.10,.19,rgb.b))*smoothstep(.28,.4,rgb.g);
		COLOR.a*=1.-key;
	}
}"""
	matte.set_shader_parameter("shield",slot==1)
	story_cutin.character.material=matte
	var bounds:Rect2=story_cutin.art_rect
	var anchor:=Vector2(bounds.get_center().x,bounds.end.y)
	bounds.size*=1.27 if slot==1 else .91
	bounds.position=anchor-Vector2(bounds.size.x*.5,bounds.size.y)
	story_cutin.art_rect=bounds
	story_cutin.character.size=bounds.size

func _update_story_cutin() -> void:
	if not is_instance_valid(story_cutin):return
	var show_controls:bool = not _story_bottom_controls_locked() or chapter_story_battle.story_demo_active()
	if chapter_story_battle.hud_parent.visible != show_controls:
		chapter_story_battle.hud_parent.visible = show_controls
		if not show_controls:
			for hud in chapter_story_battle.huds: hud.cancel_touch()
			auto_button.clear()
		update_toggles()
	var entering:bool=chapter_story_battle.story_entry_active() and not story_cutin.visible
	story_cutin.visible=chapter_story_battle.story_entry_active()
	if entering and hunt_audio.enabled:join_voice.play()
	if story_cutin.visible:
		story_cutin.present_timed(chapter_story_battle.story_entry_fraction(), chapter_story_battle.STORY_CUTIN_SECONDS)
		if not app.reduced_ui_motion():
			story_cutin.character.position.y-=2.*sin(chapter_story_battle.story_entry_fraction()*TAU)
	else: story_cutin.stop_timed_motion()

func _waiting_for_story_skill()->bool:
	return is_instance_valid(chapter_story_battle) and chapter_story_battle.story_demo_active() and chapter_story_battle.story_demo.waiting_for_input()

func _handle_story_cutin_pointer(event:InputEvent)->bool:
	if not is_instance_valid(story_cutin) or not is_instance_valid(chapter_story_battle):return false
	var waiting:=_waiting_for_story_skill()
	if not story_cutin.visible and not waiting:return false
	if not app.application_active or exit_popup or app.modal:
		story_cutin_pointer=-2
		return false
	var pointer:=-2
	var down:=false
	var motion:=false
	if event is InputEventScreenTouch:
		pointer=event.index
		down=event.pressed
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		pointer=-1
		down=event.pressed
	elif event is InputEventScreenDrag or event is InputEventMouseMotion:
		pointer=event.index if event is InputEventScreenDrag else -1
		motion=true
	else:
		return event is InputEventMouse or event is InputEventGesture
	# A guide tap must not consume the fixed HUD controls, or vice versa.
	for button in [exit_button, battle_settings_button]:
		if button.visible and ((down and button.get_global_rect().has_point(event.position)) or (pointer>=0 and button.finger==pointer) or (pointer==-1 and button.is_pressed())):
			return false
	if waiting:
		var button=chapter_story_battle.huds[chapter_story_battle.story_demo.target].portrait_button
		if not button.is_visible_in_tree() or not button._has_point(button.get_global_transform().affine_inverse()*event.position):
			if pointer==story_cutin_pointer:story_cutin_pointer=-2
			return true
	elif not story_cutin.next_hint.visible:return true
	if motion:
		if pointer==story_cutin_pointer and story_cutin_touch.distance_to(event.position)>14.:
			story_cutin_touch=Vector2.INF
		return true
	if down:
		if not event.is_canceled() and story_cutin_pointer==-2:
			story_cutin_pointer=pointer
			story_cutin_touch=event.position
	elif story_cutin_pointer==pointer:
		story_cutin_pointer=-2
		if not event.is_canceled() and story_cutin_touch.distance_to(event.position)<=14.:
			if waiting:chapter_story_battle.story_demo.confirm_target(chapter_story_battle.story_demo.target)
			else:chapter_story_battle.dismiss_story_entry()
			_update_story_cutin()
		story_cutin_touch=Vector2.INF
	return true

func _process(delta: float) -> void:
	if is_instance_valid(app.era_view):return
	if not stone_run.is_empty() and not result_shown:
		if is_instance_valid(ink66):
			if is_instance_valid(location_caption):location_caption.visible=false
			if running and not is_instance_valid(stone_opening):
				ink66.queue_free()
				ink66=null
			else:ink66.queue_redraw()
		if arrival_finished and settle_age>.19 and not running and not combat_layout and transition_elapsed<0 and not app.modal:
			start_combat()
		if running and is_instance_valid(chapter_story_battle):
			_stone_status()
	if is_instance_valid(guide25):guide25.update_state()
	if is_instance_valid(chapter_closing):return
	_stage_combat_frame()
	if is_instance_valid(chapter_story_battle):chapter_story_battle.hud_charge_rate=battle_speed*Engine.time_scale
	if not running and transition_elapsed < 0.0: _refresh_quick_deploy()
	if is_instance_valid(exit_popup):
		exit_popup.visible = not app.modal
	# Preserve deterministic contact steps on both 30 and 60 fps displays.
	var combat_delta := delta * battle_speed if running and not result_shown else delta
	if is_instance_valid(field_lesson):combat_delta *= field_lesson.rate()
	if running and combat_delta>.018:
		var steps:=ceili(combat_delta*60.)
		for i in steps:
			_tick_hunt_frame(combat_delta/float(steps), i == steps-1)
	else:_tick_hunt_frame(combat_delta)
	if _uses_forest_duel_spacing():
		BattleToon.apply(deer.camera, 0.72)
		if not hunters.is_empty() and is_instance_valid(hunters[0]) and hunters[0].visible:
			var casting := is_instance_valid(first_hunt_res070) and first_hunt_res070.active
			BattleToon.apply(hunters[0].camera, 1.15 if casting else 0.62)
	_apply_solo_effect_visibility()
	_update_hunt_power_presentation(delta)
	if is_instance_valid(chapter_story_battle):
		for bar in hunter_field_bars: bar.get_parent().hide()
		prey_hud.hide()
		if is_instance_valid(hunter_bar): hunter_bar.hide()
		if is_instance_valid(deer_bar): deer_bar.hide()


func _apply_solo_effect_visibility() -> void:
	if not running or is_instance_valid(chapter_story_battle):
		return
	var off: bool = app.battle_effect_level() == 2
	for effect in [han_hunt_contact, han_hunt_trace, han_hunt_echo, first_hunt_blade,
			first_hunt_crescents, first_hunt_hit_strokes, stone_overlay]:
		if is_instance_valid(effect):
			effect.modulate.a = 0.0 if off else 1.0
	if is_instance_valid(rally_art.back_layer):
		rally_art.back_layer.visible = app.battle_effect_level() == 0
		rally_art.front_layer.visible = not off
	if is_instance_valid(first_hunt_drop):
		first_hunt_drop.visible = not off


func _story_bottom_controls_locked() -> bool:
	return is_instance_valid(chapter_story_battle) and chapter_story_battle.story_controls_locked()


func _cinematic_owns_camera() -> bool:
	return (solo_han_cinema != null and solo_han_cinema.active()) or (
		is_instance_valid(first_hunt_res070) and first_hunt_res070.active and first_hunt_res070.ultimate) or (
		is_instance_valid(chapter_story_battle) and (
			chapter_story_battle.han_cinema_active() or chapter_story_battle.han_res070_ultimate_active()
			or chapter_story_battle.story_controls_locked()))


func _tick_hunt_frame(delta: float, final_step := true) -> void:
	if is_instance_valid(stone_opening):stone_opening.set_paused(not app.application_active or exit_popup!=null or app.modal)
	if is_instance_valid(branch_video):branch_video.paused=not app.application_active or exit_popup!=null or app.modal
	if is_instance_valid(story_cutin):
		if not hunt_audio.enabled:join_voice.stop()
		join_voice.stream_paused=not app.application_active or exit_popup != null or app.modal
		story_cutin.pause_timed_motion(not app.application_active or exit_popup != null or app.modal)
	hunt_audio.update(app.application_active and app.settings.get_value("app","sound",true),exit_popup!=null or app.modal)
	if _cinematic_owns_camera():
		# A finger held through the cinematic must start a new gesture afterward.
		pan_pointer = -2
		touch_points.clear()
	if not app.application_active or exit_popup or app.modal or (is_instance_valid(app.hunt_power_ui) and app.hunt_power_ui.configuring):
		story_cutin_pointer=-2
		clear_formation_drag()
		return
	if result_shown: return
	delta=_step_stone_opening(delta)
	if delta<=0.:return
	if chapter_record_entry:
		_advance_chapter_record_entry(delta)
		return
	if battle_recenter_age < VS_RECENTER_SECONDS:
		battle_recenter_age = minf(battle_recenter_age + delta, VS_RECENTER_SECONDS)
		if is_instance_valid(chapter_story_battle): update_camera(delta)
	if first_hunt_end_age>=0.0:
		_tick_first_hunt_drop(delta)
		return
	if solo_han_cinema != null and solo_han_cinema.active():
		solo_han_cinema.show_effects = app.battle_effect_level() < 2
		solo_han_cinema.clear_offset()
		_advance_hunt_frame(solo_han_cinema.step(delta))
		if result_shown: return
		solo_han_cinema.offset_body(hunters[0].display, battlefield)
		var tip := _project_first_hunt_han(battle_han_view.approved_weapon.to_global(HanModel.APPROVED_BLADE_TIP))
		solo_han_cinema.present(tip)
		ground.self_modulate = solo_han_cinema.foreground_tint() if solo_han_cinema.active() else Color.WHITE
		return
	_advance_hunt_frame(delta, final_step)
	_sample_first_hunt_res070(manual_combat_clock)
	if first_hunt_crescents != null and not result_shown and not is_instance_valid(chapter_story_battle):
		var dim := 0.0
		if is_instance_valid(first_hunt_res070) and first_hunt_res070.active:
			var age: float = first_hunt_res070.action_age(manual_combat_clock)
			var duration := HanRes070.ULTIMATE_END if first_hunt_res070.ultimate else HanRes070.SKILL_END
			var rise := .12 if _uses_approved_han_hunt() else .30
			var fade := .18 if _uses_approved_han_hunt() else .45
			dim = (.60 if first_hunt_res070.ultimate else .15) * smoothstep(0.0, rise, age) * (1.0 - smoothstep(duration - fade, duration, age))
		ground.self_modulate = Color.WHITE.lerp(Color.BLACK, dim) if app.battle_effect_level() < 2 else Color.WHITE
	if first_hunt_crescents != null:
		var basic_finished := first_hunt_crescents.action == "basic" and (
			not _han_hunt_ultimate_pose_active() if _uses_approved_han_hunt() else pose_clock >= RULES.POSE_SECONDS)
		var skill_finished := first_hunt_crescents.action == "skill" and _first_hunt_combo_clock() >= HanModel.DUEL_COMBO_RECOVERY.length
		if basic_finished or skill_finished:
			first_hunt_crescents.finish_pose()
		first_hunt_crescents.advance(manual_combat_clock)


func _advance_hunt_frame(delta: float, final_step := true) -> void:
	if formation_vs != null and transition_elapsed >= 0.0:
		advance_transition(delta)
		return
	if running and is_instance_valid(chapter_story_battle):
		if auto_admitted:chapter_story_battle.assist_used=true
		if auto_seconds>0 and app.hunt_auto.locked:
			_timed_auto_frame(delta)
			return
		chapter_story_battle.auto_skills = rules.auto_enabled and battle_toggles_unlocked
		var had_cinema: bool = chapter_story_battle.han_cinema_active()
		if chapter_story_battle.story_outcome.is_empty() or had_cinema:
			chapter_story_battle.effect_level = app.battle_effect_level()
			chapter_story_battle.hud_sound_enabled=hunt_audio.enabled and not hunt_audio.paused
			chapter_story_battle.tick(delta, false, delta, delta / maxf(.0001,battle_speed * Engine.time_scale), final_step)
			if chapter_story_battle.pending_pose_time > 0.0 and not chapter_story_battle.story_controls_locked():
				# Camera smoothing still integrates the original fixed steps.
				update_camera(delta)
				return
		if not had_cinema:update_camera(delta)
		chapter_story_battle.advance_field_light(delta/maxf(.001,battle_speed))
		hunt_audio.assist_mix=chapter_story_battle.soft_field() and chapter_story_battle.auto_skills
		hunt_audio.mix_clock=chapter_story_battle.input_seconds
		hunt_audio.calm=chapter_story_battle.soft_field() and (rules.auto_enabled or battle_speed>1.1 or chapter_story_battle.field_casts>=5)
		var shade:float = chapter_story_battle.campaign_cast_dim()
		if chapter_story_battle.parry_cue and not chapter_story_battle.soft_field():
			shade *= chapter_story_battle.parry_cue.dim_weight
		ground.self_modulate = Color.WHITE.lerp(Color.BLACK, shade)
		if had_cinema:
			var cinema: ApprovedHanCinema = chapter_story_battle.han_cinema
			ground.self_modulate = cinema.foreground_tint() if cinema.active() else Color.WHITE
			update_camera(chapter_story_battle.han_cinema_pose_delta)
		_refresh_battle_countdown()
		_update_story_cutin()
		_fit_party_skill_controls()
		var outcome: String = chapter_story_battle.story_outcome
		if not outcome.is_empty() and not chapter_story_battle.han_cinema_active():
			for i in chapter_story_battle.ally_slots:
				rules.party_hp[i] = chapter_story_battle.units[i].hp
			rules.outcome = outcome
			var death_outro_done: bool = chapter_story_battle.tick_ally_death_outro(delta)
			if chapter_story_battle.victory_age < 0.0:
				battle_settings_button.clear()
				battle_settings_button.hide()
			chapter_story_battle.present_victory(delta)
			if outcome == "win":
				if death_outro_done and chapter_story_battle.victory_age >= VICTORY_RESULT_HOLD:
					show_result()
			elif death_outro_done:
				show_result()
		return
	if not arrival_finished:
		advance_arrival(delta)
	settle_age+=delta
	var elapsed := delta
	var actors_sampled := false
	var previous_pose_clock := pose_clock
	var previous_manual_clock := manual_combat_clock
	pose_clock += elapsed
	basic_recoil = maxf(0.0,basic_recoil-elapsed)
	hit_age += elapsed
	if transition_elapsed>=0:
		advance_transition(delta)
		if is_instance_valid(chapter_story_battle): return
	elif running and not result_shown:
		if rules.auto_enabled and battle_toggles_unlocked and not rules.manual_only:
			for i in prep_ally_indices:
				if _can_submit_manual_chain(i): _on_party_skill_requested("chain", i)
				elif _can_hunt_2sp(i): _on_party_skill_requested("skill", i)
		var active_visual := delta/maxf(Engine.time_scale,.0001)
		manual_input_clock += active_visual / battle_speed
		camera_accent_age += active_visual
		if first_hunt_crescents == null and pose == ManualHunt.HAN_SPEAR_3 and previous_pose_clock < .40 and pose_clock >= .40:
			_start_camera_accent("han_chain",hunters[0].position.lerp(deer.position,.52))
		manual_combat_clock += elapsed
		if stage_one_one:
			_refresh_battle_countdown()
			if rules.outcome.is_empty() and manual_combat_clock >= ChapterOneCatalog.FIRST_STAGE_SECONDS:
				rules.outcome = "loss"
				if solo_han_cinema != null and solo_han_cinema.active():
					solo_han_cinema.finish()
					ground.self_modulate = Color.WHITE
					update_camera(0.0)
				show_result()
				return
		if _uses_independent_first_hunt() and not _first_hunt_has_melee_range():
			# Start ordinary melee travel when the first attack is ready.
			var walking_time := clampf(manual_combat_clock - first_hunt_han_ready, 0.0, elapsed)
			var remaining := first_hunt_han_ground.distance_to(first_hunt_attack_ground)
			var approach_speed := HanApproach.speed(remaining,FIRST_HUNT_WALK_SPEED)
			first_hunt_han_ground = first_hunt_han_ground.move_toward(first_hunt_attack_ground, approach_speed * walking_time)
			if _first_hunt_has_melee_range():first_hunt_han_ready=maxf(first_hunt_han_ready,manual_combat_clock+.12)
		if _uses_independent_first_hunt() and battle_han_view != null and _first_hunt_has_melee_range() and not is_finite(han_entry_draw_at):
			han_entry_draw_at = manual_combat_clock
			first_hunt_han_ready = maxf(first_hunt_han_ready, han_entry_draw_at + _first_hunt_entry_duration())
		chain_window.advance(manual_input_clock)
		var han_basic_pending := impact_pending and _is_first_hunt_han_basic()
		if han_basic_pending or (impact_pending and (pose == "counter" or _is_native_manual(pose))):
			update_actors(actor_delta+elapsed)
			actor_delta = 0.0
			actors_sampled = true
			if han_basic_pending:
				_first_hunt_han_basic_step(previous_pose_clock,elapsed)
			elif pose == "counter":
				_try_counter_guard(previous_manual_clock,manual_combat_clock,previous_pose_clock)
			else:
				_manual_weapon_contact(elapsed)
		if guard_active and manual_combat_clock >= guard_started + ManualHunt.GUARD_CLOSE:
			guard_active = false
			chain_window.fail_guard(guard_generation)
			manual_guard.cancel()
		# Tick existing boosts before a contact; a new release starts at a full five seconds.
		rules.advance_rally_clock(elapsed)
		var rally_releases := impact_pending and pose == "rally" and pose_clock >= IMPACT_SECONDS
		if impact_pending and pose == URAM_FIELD_CAST and pose_clock >= URAM_FIELD_CONTACT:
			update_actors(actor_delta+elapsed)
			actor_delta = 0.0
			actors_sampled = true
			var uram := hunters[1] as Frontline.Uram
			var shield_mark := uram.position-Vector2(0,25)
			if uram.has_shield_anchor():shield_mark = _stone_render_point(_shield_metric(uram).origin)
			_land_uram_field(true,shield_mark)
			impact_pending = false
			hunt_audio.cue("S18",2)
		if impact_pending and not han_basic_pending and pose != URAM_FIELD_CAST and pose != "rally" and not _is_native_manual(pose) and pose_clock >= (JumpMotion.JUMP_CONTACT_SECONDS if pose=="thrust" else IMPACT_SECONDS):
			var before_hp := rules.hunter_hp if pose == "counter" else rules.deer_hp
			rules.resolve_attack()
			hit_damage = before_hp - (rules.hunter_hp if pose == "counter" else rules.deer_hp)
			if hit_damage > 0:
				hit_age = 0.0
				hit_kind = pose
				hit_on_hunter = pose == "counter"
				var attacker := hunters[rules.attacker]
				hit_origin = _hunter_contact_canvas(attacker)
				hit_point = hit_origin if hit_on_hunter else deer.position+Vector2(-18,-37)
			impact_pending = false
			if pose=="thrust": hunt_audio.cue("S15",2)
			if pose=="strike": hunt_audio.cue("S18",2)
			if pose=="team": hunt_audio.cue("S20",2)
			if pose=="counter":
				hunt_audio.cue("S21",2)
				if hit_damage > 0 and _prey_is_adult():
					manual_effects.append({"kind":"prey_hit","age":0.0,"pos":hit_point,"floor":hunters[rules.attacker].position,"axis":Vector2.ZERO})
			else:
				basic_recoil = BASIC_RECOIL_TIME
				if pose=="auto_thrust":
					hunt_audio.cue("S16",3)
					hunt_audio.cue("S22",1)
		var independent := _uses_independent_first_hunt()
		if independent:_tick_first_hunt_deer(elapsed)
		var move := rules.advance(elapsed, false, independent or not manual_pending.is_empty() or uram_field_reserved)
		if rally_releases:
			var positions: Array[Vector2] = []
			for hunter in hunters:
				positions.append(hunter.position)
			if rules.apply_rally(positions):
				rally_cloud_origin=positions[RULES.SAEBOM]
				rally_cloud_at=manual_combat_clock
				var affected: Array[int] = []
				for i in hunters.size():
					if rules.party_hp[i] > 0 and positions[RULES.SAEBOM].distance_squared_to(positions[i]) <= RULES.RALLY_RADIUS*RULES.RALLY_RADIUS:
						affected.append(i)
				rally_art.release(affected)
				var veil_recipients := PackedVector2Array()
				for i in affected:
					veil_recipients.append(positions[i])
				rally_veil.launch(veil_recipients, positions[RULES.SAEBOM])
			impact_pending = false
			hunt_audio.cue("S20",2)
		if not move.is_empty():play_pose(move)
		if independent and pose == "auto_thrust" and not impact_pending and rules.action_lock <= 0.0 and _solo_r7():
			pose = ""
		_execute_reserved_followup()
		if independent:_queue_first_hunt_han()
		_execute_uram_field_reserve()
	if running:
		update_combat_ui(elapsed)
		if not result_shown and not rules.outcome.is_empty():
			if stage_one_one and rules.outcome == "win" and rules.hunter_hp > 0:
				_tick_first_hunt_drop(delta)
				return
			elif _finish_visual_ready():
				show_result()
	if result_shown: return
	if not actors_sampled:
		actor_delta += elapsed
	if actor_delta>=1.0/30.0:
		update_actors(actor_delta)
		actor_delta = 0.0
	update_camera(delta)
	if running:
		_tick_native_hud(elapsed)
		_update_native_hunt_art(elapsed, previous_pose_clock)
	stone_hit_age += elapsed
	stone_trail_age += elapsed
	if is_instance_valid(stone_overlay): stone_overlay.queue_redraw()
	battlefield.queue_redraw()

## Do not alter target selection, incoming counter HP, attack clocks or AI.
## Only an already scheduled counter into a genuinely near Saebom may occupy
## the safe finish pocket; the next different target releases it smoothly.
static func _saebom_hop_envelope(phase:float) -> float:
	return smoothstep(.09,.34,phase)*(1.0-smoothstep(.81,1.0,phase))

func _stone_metric_point(camera:Camera3D, display:Sprite2D, world_point:Vector3) -> Vector3:
	var inv := battlefield.get_global_transform().affine_inverse()
	var visual := inv * display.to_global(camera.unproject_position(world_point))
	var floor_point := inv * display.to_global(camera.unproject_position(Vector3(world_point.x,0.0,world_point.z)))
	# Collision uses the pre-enlargement projection about each actor's feet.
	# Models, their textures, and the overhead UI can grow independently.
	var owner_node := display.get_parent() as Node2D
	if is_instance_valid(owner_node):
		var base := inv * owner_node.global_position
		visual = base + (visual-base)/BATTLEFIELD_MODEL_MULTIPLIER
		floor_point = base + (floor_point-base)/BATTLEFIELD_MODEL_MULTIPLIER
	return Vector3(visual.x, floor_point.y - visual.y, floor_point.y) / STONE_METRIC

func _stone_render_point(metric:Vector3) -> Vector2:
	return Vector2(metric.x,metric.z-metric.y)*STONE_METRIC

func _deer_stone_capsule() -> Dictionary:
	if not is_instance_valid(deer) or rules.deer_hp <= 0 or not is_instance_valid(deer.rig):
		return {}
	var rig: Skeleton3D = deer.rig
	var points:Dictionary = {}
	if deer is NativeBoar:
		points = deer.native_body_points()
	else:
		var rear := rig.find_bone("body")
		var front := rig.find_bone("neck")
		if rear < 0 or front < 0: return {}
		rig.force_update_all_bone_transforms()
		points = {"a":rig.to_global(rig.get_bone_global_pose(rear).origin),
			"b":rig.to_global(rig.get_bone_global_pose(front).origin)}
	if points.is_empty(): return {}
	var a := _stone_metric_point(deer.camera,deer.display,points.a)
	var b := _stone_metric_point(deer.camera,deer.display,points.b)
	if not a.is_finite() or not b.is_finite() or (a.y+b.y) <= .05:
		return {}
	var radius := clampf(a.distance_to(b)*.30,.32,.62) if _prey_is_adult() else clampf(a.distance_to(b)*.30,.21,.43)
	return {"a":a, "b":b, "radius":radius}

func update_combat_ui(delta := 0.0) -> void:
	var weight := 1.0-exp(-delta*15.0)
	hunter_bar.value = lerpf(hunter_bar.value,rules.hunter_hp,weight)
	deer_bar.value = lerpf(deer_bar.value,rules.deer_hp,weight)
	prey_hp.value = deer_bar.value
	for i in hunter_field_bars.size():
		hunter_field_bars[i].max_value = rules.party_max_hp[i]
		hunter_field_bars[i].value = rules.party_hp[i]
	hunter_health_text.text = str(rules.hunter_hp)
	deer_health_text.text = str(rules.deer_hp)
	for i in party_cards.size():
		var hud: Control = party_cards[i].hud
		hud.visible=i in prep_ally_indices
		hud.sync(rules.charges[i],rules.party_hp[i],rules.party_max_hp[i],rules.party_hp[i]>0,_can_take_hunt_input() and _can_hunt_2sp(i),delta,_can_submit_manual_chain(i),{
			"charge_rate":battle_speed*Engine.time_scale,"sound_enabled":hunt_audio.enabled and not hunt_audio.paused,
			"chain_focus":i<MANUAL_OWNERS.size() and chain_window.actionable()==MANUAL_OWNERS[i] and (chain_window.guard_confirmed or _guard_can_arm()),
			"chain_remaining":chain_window.deadline-manual_input_clock if chain_window.active() else -1.,
			"chain_actionable":i<MANUAL_OWNERS.size() and chain_window.active() and chain_window.guard_confirmed and chain_window.actionable()==MANUAL_OWNERS[i] and _can_submit_manual_chain(i),
			"normal_unlocked":rules.skills_enabled,
			"ultimate_unlocked":rules.skills_enabled and hud.chain_allowed,"ended":not rules.outcome.is_empty(),
			"paused":is_instance_valid(exit_popup) or app.modal or not app.application_active})

const CAMERA_ACCENT_S := .54
const CAMERA_ACCENT_LOCK_S := .69
var camera_accent_age := INF
var camera_accent_point := Vector2.ZERO
var camera_accent_source := ""


func _start_camera_accent(source:String,point:Vector2) -> bool:
	if not running or result_shown or camera_accent_age<CAMERA_ACCENT_LOCK_S or not point.is_finite():
		return false
	camera_accent_age=0.0
	camera_accent_point=point
	camera_accent_source=source
	return true


func _meadow_art_rect(art_zoom: float) -> Rect2:
	var extent := ground.texture.get_size() if chapter_story_number>=41 else COMMON_MEADOW.get_size()
	var fit := maxf(size.y / extent.y, size.x / extent.x)
	var painted_size := extent * fit * MEADOW_OVERSCAN * art_zoom
	return Rect2((size - painted_size) * .5, painted_size)


func _clamp_meadow_pan(offset: Vector2, art: Rect2) -> Vector2:
	var low := size - art.end
	var high := -art.position
	if stage_one_one:
		var limit := size * FIRST_HUNT_PAN_LIMIT
		low = low.max(-limit)
		high = high.min(limit)
	return (offset * canvas.scale).clamp(low, high) / canvas.scale


func _battlefield_camera_center() -> Vector2:
	return DESIGN * .5 if pc_hunt_frame_locked else Vector2(480,285)

func _first_stage_formation_center() -> Vector2:
	return prep_cell_center(FRONT_MIDDLE_CELL, true).lerp(prep_cell_center(FRONT_MIDDLE_CELL, false), .5)

func _resting_battlefield_zoom() -> float:
	if keep_prepared_combat_frame: return prepared_neutral_scale.x
	var frame := PREP_PC_FRAME_ZOOM if pc_hunt_frame_locked else 1.0
	if (use_common_meadow and stage_one_one) or (not combat_layout and transition_elapsed < 0.0):
		frame *= PREP_VIEW_ZOOM
	return frame


func update_camera(delta: float) -> void:
	if keep_prepared_combat_frame:
		var cinematic_zoom:float=chapter_story_battle.han_cinema.zoom_factor() if is_instance_valid(chapter_story_battle) and chapter_story_battle.han_cinema_active() else 1.
		var camera_scale:=prepared_neutral_scale*zoom*cinematic_zoom
		var camera_rotation:=prepared_combat_transform.get_rotation()
		var center:Vector2=(size*.5-canvas.position)/canvas.scale
		var goal:=Transform2D(camera_rotation,camera_scale,0.,Vector2.ZERO)
		goal.origin=center-goal.basis_xform(_first_stage_formation_center())+pan
		var blend:=smoothstep(0.,VS_RECENTER_SECONDS,battle_recenter_age)
		var frame:=prepared_combat_transform.interpolate_with(goal,blend)
		# The painting uses the exact same affine change as actors/rings; no independent zoom pivot.
		var canvas_frame:=canvas.get_transform()
		var change:=canvas_frame*frame*(canvas_frame*prepared_combat_transform).affine_inverse()
		var art:=Rect2(change*prepared_ground_rect.position,prepared_ground_rect.size*change.get_scale().abs())
		var correction:=art.position.clamp(size-art.size,Vector2.ZERO)-art.position
		frame.origin+=correction/canvas.scale
		if blend>=1.:pan+=correction/canvas.scale
		battlefield.position=frame.origin
		battlefield.scale=frame.get_scale()
		battlefield.rotation=frame.get_rotation()
		ground.position=art.position+correction;ground.size=art.size
		if is_instance_valid(chapter_story_battle):
			chapter_story_battle.transform=frame
			_apply_parry_camera()
		return
	var camera_center := _battlefield_camera_center()
	var keep_preparation_frame := use_common_meadow and stage_one_one
	# In 1-1 the approach moves the actors through the same prepared view.
	var resting_zoom := _resting_battlefield_zoom()
	var neutral_focus := camera_center if keep_preparation_frame or pc_hunt_frame_locked else camera_center.lerp(Vector2(495,305),approach)
	var center_weight := 0.0
	if keep_preparation_frame:
		var recenter_time := battle_recenter_age if running or combat_layout else transition_elapsed
		center_weight = smoothstep(0.0, VS_RECENTER_SECONDS, recenter_time)
	var focus := neutral_focus.lerp(_first_stage_formation_center(), center_weight) if center_weight > 0.0 else neutral_focus
	var cinema_zoom := 1.0
	if solo_han_cinema != null and solo_han_cinema.active():
		cinema_zoom = solo_han_cinema.zoom_factor()
	elif is_instance_valid(chapter_story_battle) and chapter_story_battle.han_cinema_active():
		cinema_zoom = chapter_story_battle.han_cinema.zoom_factor()
	var target := zoom * resting_zoom * cinema_zoom
	if not keep_preparation_frame and not pc_hunt_frame_locked and transition_elapsed>=0:
		target += .12*sin(approach*PI*.5)
	if camera_accent_age<CAMERA_ACCENT_S and not pc_hunt_frame_locked:
		var accent := smoothstep(0.0,.12,camera_accent_age)*(1.0-smoothstep(.18,CAMERA_ACCENT_S,camera_accent_age))
		focus=focus.lerp(camera_accent_point,.33*accent)
		target+=.065*accent
	var weight := 1.0 if delta==0.0 or not arrival_finished or transition_elapsed>=0 else 1.0-exp(-delta*11.0)
	battlefield.scale = battlefield.scale.lerp(Vector2.ONE*target,weight)
	var anchor_weight := clampf((battlefield.scale.x-1.0)*2.0,0.0,1.0)
	var screen_center := (size * .5 - canvas.position) / canvas.scale
	var anchor := camera_center.lerp(focus,anchor_weight).lerp(screen_center,center_weight)
	var meadow_art := Rect2()
	if use_common_meadow:
		meadow_art = _meadow_art_rect(battlefield.scale.x / resting_zoom)
		pan = _clamp_meadow_pan(pan, meadow_art)
	var entry_offset := battle_entry_pan * (1.0 - center_weight) if keep_preparation_frame and running else Vector2.ZERO
	battlefield.position = battlefield.position.lerp(anchor-focus*battlefield.scale+pan+entry_offset,weight)
	if is_instance_valid(chapter_story_battle):
		if pc_hunt_frame_locked or stage_one_one:
			chapter_story_battle.scale = battlefield.scale
			chapter_story_battle.position = battlefield.position
		else:
			# The mobile squad has a separate neutral canvas. Zoom that canvas about
			# the same screen centre while leaving its original layout at 1×.
			chapter_story_battle.scale = Vector2.ONE * cinema_zoom
			chapter_story_battle.position = screen_center * (1.0 - cinema_zoom)
	var background_scale := battlefield.scale*1.10
	var background_pan := (battlefield.position + DESIGN*(battlefield.scale-Vector2.ONE)*.5)*canvas.scale
	if use_common_meadow:
		# Transform the artwork from the same neutral world frame as the grid.
		# Use the eased position, so even an in-flight pinch has one shared pivot.
		var neutral_origin := camera_center * (1.0 - resting_zoom)
		var local_center := (screen_center - neutral_origin) / resting_zoom
		var art_center := canvas.get_transform() * (battlefield.get_transform() * local_center)
		var art_origin := art_center - meadow_art.size * .5
		var bounded := art_origin.clamp(size - meadow_art.size, Vector2.ZERO)
		battlefield.position += (bounded - art_origin) / canvas.scale
		ground.size = meadow_art.size
		ground.position = bounded
	elif hunt_map != null and ground.material == hunt_map:
		ground.scale = Vector2.ONE
		ground.position = Vector2.ZERO
		var map_zoom := background_scale.x * PC_HUNT_MAP_ZOOM if OS.has_feature("windows") else maxf(background_scale.x,1.0) * .704
		hunt_map.set_shader_parameter("scene_zoom",map_zoom)
		var cover := maxf(size.x/float(CLEARING.get_width()),size.y/float(CLEARING.get_height()))
		var source_canvas := CLEARING.get_size()*maxf(cover,.001)
		hunt_map.set_shader_parameter("scene_pan",background_pan/source_canvas)
		hunt_map.set_shader_parameter("prep_source_metric",source_canvas/source_canvas.y)
	else:
		ground.scale = background_scale.max(Vector2.ONE)
		ground.position = ((size-size*ground.scale)*.5+background_pan).clamp(size-size*ground.scale,Vector2.ZERO)

	_apply_parry_camera()

func _apply_parry_camera() -> void:
	if not is_instance_valid(chapter_story_battle):return
	var push:Vector2=chapter_story_battle.parry_offset()
	if push.is_zero_approx():return
	# Camera calculations above restore a clean transform each step. UI lives outside this node.
	chapter_story_battle.position += push
	var room := size-ground.size*ground.scale
	if room.x<=0. and room.y<=0.:
		ground.position=(ground.position+push*canvas.scale).clamp(room,Vector2.ZERO)

func _uses_approved_han_hunt() -> bool:
	return first_hunt_crescents != null and _uses_forest_duel_spacing()


func _first_hunt_entry_duration() -> float:
	if _solo_r7():return .10
	if battle_han_view != null and battle_han_view.hunt137:return 0.0
	return HanHuntGrip.DURATION if _uses_approved_han_hunt() else HanEntryDraw.DURATION


func _approved_han_basic_span() -> float:
	if _solo_r7(): return HanBasicClock.ATTACK_LENGTH / HanBasicClock.attack_rate()
	return HanHuntBasicTrail.span(ManualHunt.recurring_attack_period(hunters[0].clip_duration("basic")))/Tempo.rate("hangyeol","attack")


func _han_hunt_contact_effect() -> HanHuntCutContact:
	if han_hunt_contact == null:
		han_hunt_contact = HanHuntCutContact.new()
		battlefield.add_child(han_hunt_contact)
		han_hunt_contact.z_index = 6
	return han_hunt_contact


func _resolve_han_hunt_basic() -> void:
	if _solo_r7():
		# One combat hit at the first cut. The return cut is visual only.
		if (manual_combat_clock - han_hunt_basic_at) * solo_blade.rate < HanBasicClock.FIRST_CONTACT: return
		var point := _first_hunt_crescent_target()
		if point.is_finite():
			_finish_forest_duel_hit(point,0.,true,false)
		else:
			rules.pending_damage = 0
			impact_pending = false
		return
	var phase := HanHuntBasicTrail.phase(manual_combat_clock - han_hunt_basic_at, _approved_han_basic_span())
	if phase < .31:
		return
	var target := _first_hunt_crescent_target()
	if not target.is_finite():
		if phase >= HanHuntBasicTrail.CONTACT:
			rules.pending_damage = 0
			impact_pending = false
		return
	if not han_hunt_basic_origin.is_finite():
		han_hunt_basic_origin = _project_first_hunt_han(battle_han_view.v3_adapter.blade_transform()*HanModel.APPROVED_BLADE_TIP if _solo_r7() else battle_han_view.approved_weapon.to_global(HanModel.APPROVED_BLADE_TIP))
	var flight := clampf(inverse_lerp(.31, HanHuntBasicTrail.CONTACT, phase), 0.0, 1.0)
	_han_hunt_contact_effect().sweep(han_hunt_basic_origin, target, flight)
	if flight >= 1.0:
		_han_hunt_contact_effect().mark(target, false)
		_finish_forest_duel_hit(target, 0.0, true, false)


func _resolve_han_hunt_cast() -> void:
	if not is_instance_valid(first_hunt_res070):
		return
	var age := first_hunt_res070.action_age(manual_combat_clock)
	var ultimate := first_hunt_res070.ultimate
	var fractions := HanHuntCastMotion.ULTIMATE_FRACTIONS if ultimate else HanHuntCastMotion.SKILL_FRACTIONS
	var count := fractions.size() - 1
	while han_hunt_next_hit < count and rules.deer_hp > 0:
		var index := han_hunt_next_hit
		if age + .000001 < HanHuntCastMotion.hit_time(ultimate, index):
			break
		if index == 0:
			han_hunt_total_damage = rules.resolve_attack(manual_ordered_han_finisher, 0.0, true)
			manual_ordered_han_finisher = false
			if not ultimate:
				first_hunt_res070.hit(manual_combat_clock)
		var portion := HanHuntCastMotion.hit_damage(han_hunt_total_damage, fractions, index)
		if not ultimate:
			han_hunt_number_index = index
		rules.damage_deer(portion)
		han_hunt_number_index = -1
		han_hunt_next_hit += 1
	impact_pending = han_hunt_next_hit < count and rules.deer_hp > 0
	if ultimate and not impact_pending:
		first_hunt_res070.hit(manual_combat_clock)


func _han_hunt_skill_pose_active() -> bool:
	return is_instance_valid(first_hunt_res070) and first_hunt_res070.active and not first_hunt_res070.ultimate and first_hunt_res070.action_age(manual_combat_clock) <= HanHuntCastMotion.DASH_END


func _han_hunt_ultimate_pose_active() -> bool:
	return is_instance_valid(first_hunt_res070) and first_hunt_res070.active and first_hunt_res070.ultimate and first_hunt_res070.action_age(manual_combat_clock) <= HanHuntCastMotion.ULTIMATE_POSE_END


func _han_hunt_dash_age() -> float:
	return first_hunt_res070.action_age(manual_combat_clock) - HanHuntCastMotion.DASH_START


func _present_han_hunt_dash(hunter: Node2D) -> void:
	var age := _han_hunt_dash_age()
	han_hunt_grip.sample_dash_return(age, manual_combat_clock)
	hunter.position = HanHuntCastMotion.dash_position(first_hunt_han_ground, first_hunt_prey_ground, age)
	hunter.modulate.a = HanHuntCastMotion.dash_alpha(age)
	if han_hunt_echo == null:
		han_hunt_echo = HanHuntDashEcho.new()
		battlefield.add_child(han_hunt_echo)
		han_hunt_echo.z_index = 5
	han_hunt_echo.t = age
	han_hunt_echo.home = first_hunt_han_ground
	han_hunt_echo.prey = first_hunt_prey_ground
	han_hunt_echo.runner = hunter.position
	han_hunt_echo.queue_redraw()
	if age >= .245 and not han_hunt_dash_sound:
		han_hunt_dash_sound = true
		hunt_audio.cue(HanRes070.BASIC_SOUND)


func _solo_r7() -> bool:
	return battle_han_view!=null and battle_han_view.hunt137 and is_instance_valid(battle_han_view.v3_adapter) and battle_han_view.v3_adapter.has_method("pose")

func _pose_solo_han(delta:float,walking:bool)->void:
	if not _solo_r7():return
	var adapter=battle_han_view.v3_adapter
	adapter.battle=true
	if walking:
		adapter.pose("walk",delta,han_approach.phase)
	elif is_instance_valid(first_hunt_res070) and first_hunt_res070.active and not first_hunt_res070.ultimate:
		adapter.pose("skill",delta,first_hunt_res070.action_age(manual_combat_clock))
	elif pose=="auto_thrust":
		var age := clampf((manual_combat_clock-han_hunt_basic_at)*solo_blade.rate,0.,HanBasicClock.ATTACK_LENGTH)
		adapter.pose("attack",delta,age,solo_blade.units[0].pattern)
	else:
		adapter.pose("idle",delta,0.)
	_sample_solo_blade(adapter)

func _sample_solo_blade(adapter) -> void:
	var stage := solo_blade
	stage.elapsed = manual_combat_clock
	stage.ended = not rules.outcome.is_empty()
	var u: Dictionary = stage.units[0]
	u.hp = rules.party_hp[0]
	u.move = "attack" if pose=="auto_thrust" and is_finite(han_hunt_basic_at) else "idle"
	if u.move=="attack" and not stage.ended:
		u.age = clampf((manual_combat_clock-han_hunt_basic_at)*stage.rate,0.,HanBasicClock.ATTACK_LENGTH)
		u.feet = first_hunt_han_ground
		u.shoulder = _project_first_hunt_han(adapter.rig.to_global(adapter.rig.get_bone_global_pose(adapter.ids.Spine).origin))
		stage.units[1].feet = deer.position
		var target := _first_hunt_crescent_target()
		stage.units[1].shoulder = target if target.is_finite() else deer.position
		stage.edge.track_swing(adapter, _project_first_hunt_han, stage.previous_age, u.age, stage.rate)
		stage.previous_age = u.age
	elif stage.edge.prior_phase >= 0.:
		stage.edge.clear()
	stage.edge.sample()


func _present_han_hunt_basic() -> void:
	var age := HanHuntBasicTrail.phase(manual_combat_clock - han_hunt_basic_at, _approved_han_basic_span())
	han_hunt_grip.show_single_cut(age, manual_combat_clock)
	if han_hunt_trace == null:
		han_hunt_trace = HanHuntBasicTrail.new()
		han_hunt_trace.z_index = 5
		battlefield.add_child(han_hunt_trace)
	han_hunt_trace.sample_weapon(age, battle_han_view, _project_first_hunt_han)
	if age >= HanHuntBasicTrail.SOUND and not han_hunt_basic_sound:
		han_hunt_basic_sound = true
		hunt_audio.cue(HanRes070.BASIC_SOUND)


func _present_han_hunt_ultimate() -> void:
	var age := first_hunt_res070.action_age(manual_combat_clock)
	if han_hunt_cast_motion.sample_ultimate(battle_han_view, han_hunt_grip, first_hunt_blade,
			first_hunt_crescents, manual_combat_clock, age, _first_hunt_crescent_target()):
		hunt_audio.cue(HanRes070.BASIC_SOUND)


func _present_approved_han_hunt(hunter: Node2D, walking: bool, waiting: bool, base: Vector2) -> void:
	if han_hunt_grip == null:
		han_hunt_grip = HanHuntGrip.new(battle_han_view, hunter.camera)
		han_hunt_grip.screen_point = func(world: Vector3) -> Vector2:
			return get_viewport().get_final_transform() * (battlefield.get_global_transform_with_canvas() * _project_first_hunt_han(world))
	if walking:
		han_approach.sample(battle_han_view, base, base.distance_to(first_hunt_attack_ground), FIRST_HUNT_WALK_SPEED, _project_first_hunt_han)
		han_hunt_grip.walk_pose(han_approach.phase, manual_combat_clock)
		return
	if waiting or not is_finite(han_entry_draw_at):
		HanHuntGrip.ordinary_idle(battle_han_view, manual_combat_clock)
		return
	var entry_age := manual_combat_clock - han_entry_draw_at
	if entry_age < _first_hunt_entry_duration():
		han_hunt_grip.sample(entry_age, manual_combat_clock)
		return
	hunter.position = first_hunt_han_ground
	hunter.modulate.a = 1.0
	if pose != "auto_thrust" and han_hunt_trace != null:
		han_hunt_trace.clear()
	if _han_hunt_skill_pose_active():
		_present_han_hunt_dash(hunter)
		return
	if han_hunt_echo != null and han_hunt_echo.t >= 0.0:
		han_hunt_echo.t = -1.0
		han_hunt_echo.queue_redraw()
	if _han_hunt_ultimate_pose_active():
		_present_han_hunt_ultimate()
	elif pose == "auto_thrust":
		if not _solo_r7(): _present_han_hunt_basic()
	else:
		han_hunt_grip.sample(2.0, manual_combat_clock)


func _hunter_contact_canvas(actor:HybridCharacter) -> Vector2:
	var world:Vector2 = actor.tool_contact_world()
	if actor is Frontline.Han or actor is Frontline.Uram:
		world = actor.contact_point()
	elif actor is SaebomRig:
		world = actor.stone_world()
	return battlefield.get_global_transform().affine_inverse()*world

func update_actors(delta: float) -> void:
	if is_instance_valid(prep_han_view):prep_han_view.v14_attacking=false
	if is_instance_valid(battle_han_view):
		battle_han_view.v14_attacking=running and (pose=="auto_thrust" or _han_hunt_skill_pose_active() or _han_hunt_ultimate_pose_active())
	if is_instance_valid(chapter_story_battle):
		for actor in hunters: actor.hide()
		for head in head_headers: head.panel.hide()
		deer.hide()
		return
	var movement_beat := sin(clampf(pose_clock/RULES.POSE_SECONDS,0,1)*PI)
	var smooth_ordinary := running and ((rules.first_hunt and pose in ["auto_thrust","counter"]) or (_uses_independent_first_hunt() and pose=="auto_thrust"))
	if smooth_ordinary:movement_beat*=movement_beat
	var basic_attack := pose in ["thrust","auto_thrust"]
	# Heads track the sustained approach path; transient combat animation offsets never feed HUD positions.
	var independent_first_hunt := _uses_independent_first_hunt()
	var steady_first_hunt_heads := independent_first_hunt and (running or transition_elapsed>=0.0)
	var entry_walking:=keep_prepared_combat_frame and transition_elapsed>=0.0
	var waiting_for_melee := independent_first_hunt and (running or entry_walking) and not _first_hunt_has_melee_range()
	var han_walking := waiting_for_melee and (entry_walking or manual_combat_clock > first_hunt_han_ready)
	var forest_duel := _uses_forest_duel_spacing()
	var han_head_ground := Vector2.INF
	for i in hunters.size():
		var hunter := hunters[i]
		if i not in prep_ally_indices or (not running and transition_elapsed < 0.0 and assigned_cells[i] < 0):
			hunter.hide()
			hunter.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
			continue
		var side_han_jump := i == 0 and running and pose in ["thrust",ManualHunt.HAN_SPEAR_3] and pose_clock < (JumpMotion.JUMP_SECONDS if pose == "thrust" else _manual_duration(pose))
		var native_manual := running and i == rules.attacker and _is_native_manual(pose) and pose_clock < _manual_duration(pose)
		var tutorial_lunge := i==0 and native_manual and _uses_independent_first_hunt() and pose==ManualHunt.HAN_SPEAR_2
		var use_guard_pose := running and i == 1 and guard_active
		var use_field_pose := running and i == 1 and pose == URAM_FIELD_CAST and pose_clock < URAM_FIELD_POSE
		var attack := running and pose_clock<RULES.POSE_SECONDS and pose in ["thrust","auto_thrust","strike","team"] and i == rules.attacker
		var dodge := running and pose=="counter" and pose_clock<RULES.POSE_SECONDS and i == rules.attacker
		var stage_han := i == 0 and independent_first_hunt
		var keep_formation_pose := not running and (transition_elapsed < 0.0 or stage_han)
		var placed: Vector2 = prep_cell_center(assigned_cells[i], true) if keep_formation_pose else ALLY_CELLS[assigned_cells[i]]
		var battle_target := HUNTER_BATTLE_CENTER+(placed-FORMATION_CENTER)*.62
		var base := placed.lerp(battle_target,approach)
		if stage_han and (running or entry_walking):
			base = first_hunt_han_ground
		if i==0 and steady_first_hunt_heads: han_head_ground=base
		var preview_scale := PREP_HAN_SCALE if i == 0 and (chapter_story_number > 0 or chapter_one_solo) else .60
		var actor_scale := PREP_HAN_SCALE if chapter_one_solo and i == 0 else lerpf(preview_scale,.56,approach)
		var base_visual_scale := actor_scale * (1.0 if i == RULES.SAEBOM else FRONTLINE_VISUAL_SCALE)
		hunter.scale = Vector2.ONE * base_visual_scale * BATTLEFIELD_MODEL_MULTIPLIER
		if (pc_hunt_frame_locked or keep_prepared_combat_frame) and pc_prepared_actor_scales.size() > i:
			hunter.scale = Vector2.ONE * pc_prepared_actor_scales[i]
		var lunge := 42 if basic_attack else 24
		var assisting := running and pose == "team" and pose_clock < RULES.POSE_SECONDS and not attack and rules.party_hp[i]>0
		var attack_direction := base.direction_to(DEER_SLOT)
		var previous_position := hunter.position
		var shift := 0.0
		if not side_han_jump and i != RULES.SAEBOM:
			if attack: shift = 0.0 if stage_han and pose=="auto_thrust" else lunge
			elif assisting: shift = 10.0
		if native_manual and not side_han_jump and not tutorial_lunge: shift = 34.0
		if dodge and not use_guard_pose: shift = -18.0
		hunter.position = base + attack_direction*shift*movement_beat
		if transition_elapsed<0.0 and not running:
			if dragging and i==selected_hunter:hunter.position=drag_feet
			elif settle_from.size()==hunters.size() and settle_age<.18:hunter.position=settle_from[i].lerp(placed,smoothstep(0.,.18,settle_age))
		if forest_duel and stage_han and running:
			hunter.position = base + first_hunt_duel_direction * _forest_duel_attack_travel()
		elif tutorial_lunge:
			hunter.position+=first_hunt_travel*smoothstep(.025,.27,pose_clock)*(1.-smoothstep(.51,.68,pose_clock))
		if native_manual and not side_han_jump and not tutorial_lunge and not _prey_is_adult():
			hunter.position.y -= (17.0 if i == 0 else 13.0)*sin(PI*clampf(pose_clock/_manual_duration(pose),0.,1.))
		if native_manual and side_han_jump and not forest_duel:
			var travel_beat:=smoothstep(.05,.52,pose_clock)*(1.0-smoothstep(.64,.96,pose_clock))
			hunter.position+=han_chain_travel*travel_beat
		var arrival_heading := Vector2(1,.55).lerp(Vector2(1,.28),approach)
		var approaching := transition_elapsed >= 0.0 and approach > 0.0 and approach < 1.0
		var close_phase := clampf(pose_clock / RULES.POSE_SECONDS, 0.0, 1.0)
		if approaching:
			var travel := previous_position.distance_to(hunter.position)
			hunt_stride_phases[i] = fposmod(hunt_stride_phases[i]+travel/maxf(1.0,42.0*base_visual_scale)*TAU,TAU)
		var approach_phase := hunt_stride_phases[i] if approaching else pose_clock*12.0
		var facing := first_hunt_facing if tutorial_lunge else han_chain_facing if native_manual and side_han_jump else hunter.position.direction_to(deer.position) if approach >= 1.0 else hunter.position.direction_to(deer.position) if approach<=0.0 else arrival_heading
		if stage_han and forest_duel and running:
			facing = first_hunt_duel_direction
		if keep_formation_pose or (stage_han and waiting_for_melee and not han_walking):
			var heading:=battlefield_ground_heading(hunter.camera,prep_global_projection.basis_xform(PREP_ALLY_FORWARD))
			facing=Vector2(sin(heading),cos(heading))
			hunter.heading=heading
			hunter.target_heading=heading
		elif stage_han and han_walking:
			var heading := battlefield_ground_heading(hunter.camera, base.direction_to(first_hunt_attack_ground))
			facing = Vector2(sin(heading),cos(heading))
		elif stage_han and running and not native_manual and not side_han_jump:
			# Compensate the authored spear angle in the split actor camera, not the body location.
			facing=facing.rotated(-.36)
		if i==0 and running and rules.party_hp[0]<=0 and hunter is Frontline.Han:
			HanCombatIdleVisual.restore(hunter)
			var fall_span:float=hunter.clip_duration("death")
			han_fall_age+=maxf(0.0,delta)
			hunter.resident_sample("death",minf(han_fall_age,fall_span-.00001))
			if battle_han_view != null:
				han_grounded_death.sample(battle_han_view, hunter.camera, han_fall_age, fall_span)
			if han_fall_age >= fall_span:
				if han_grave == null:
					han_grave = FirstHuntDrop.new()
					han_grave.name = "HanTombstone"
					han_grave.position = hunter.position
					han_grave.z_index = 2
					battlefield.add_child(han_grave)
				var grave_age := han_fall_age - fall_span
				hunter.modulate.a = FirstHuntDrop.model_alpha(grave_age)
				han_grave.sample(grave_age)
			hunter.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
			continue
		if hunter is GuestActor:
			hunter.animate(delta,facing,approach_phase,approaching,"idle",pose_clock,false)
		elif i != RULES.SAEBOM:
			var motion := ""
			if use_guard_pose or use_field_pose: motion = "counter"
			elif side_han_jump: motion = "chain"
			elif native_manual: motion = "skill"
			elif attack: motion = "skill" if pose == "strike" else "basic"
			elif assisting: motion = "basic"
			elif dodge: motion = "hit" if hit_on_hunter and hit_age < .26 else "guard"
			var duration:float = hunter.clip_duration(motion)
			var motion_time := duration*clampf(pose_clock/JumpMotion.JUMP_SECONDS,0.0,1.0) if side_han_jump and not native_manual else duration*close_phase
			if native_manual: motion_time = duration*clampf(pose_clock/_manual_duration(pose),0.0,1.0)
			if use_guard_pose: motion_time = duration*clampf((manual_combat_clock-guard_started)/ManualHunt.GUARD_CLOSE,0.0,1.0)
			elif use_field_pose: motion_time = duration*clampf(pose_clock/URAM_FIELD_POSE,0.0,1.0)
			if stage_han and han_walking:
				hunter.animate(delta,facing,approach_phase,false,"walk",manual_combat_clock-first_hunt_han_ready,false)
			elif smooth_ordinary and i==0 and motion in ["basic","guard","hit"]:
				var weight:=smoothstep(0.,.10,pose_clock)*(1.-smoothstep(.37,RULES.POSE_SECONDS,pose_clock))
				var rig:Skeleton3D=hunter.skeleton
				if is_instance_valid(rig) and weight<.999:
					hunter.resident_sample("idle",hunter.clock)
					var idle_pose:=_snapshot_local_bones(rig)
					hunter.animate(delta,facing,approach_phase,approaching,motion,motion_time,false)
					_blend_local_bones(rig,idle_pose,weight)
				else:hunter.animate(delta,facing,approach_phase,approaching,motion,motion_time,false)
			else:hunter.animate(delta,facing,approach_phase,approaching,motion,motion_time,false)
			if i==0 and approaching and not stage_han and hunter is Frontline.Han:
				hunter.present_han_approach_finish((approach-.73)/.27,maxf(0.,approach-.96)*VS_APPROACH_POSE_SECONDS)
			if stage_han and running and motion in ["basic",""] and hunter is Frontline.Han:
				_plant_first_hunt_basic_root(hunter.skeleton,hunter.root_bone)
			if stage_han and battle_han_view != null:
				if _uses_approved_han_hunt() and running:
					_present_approved_han_hunt(hunter, han_walking, waiting_for_melee, base)
					_pose_solo_han(delta,han_walking)
					han_head_ground = hunter.position
				elif han_walking:
					han_approach.sample(battle_han_view,base,base.distance_to(first_hunt_attack_ground),FIRST_HUNT_WALK_SPEED,_project_first_hunt_han)
				elif is_finite(first_hunt_combo_at) and _first_hunt_combo_clock() < HanModel.DUEL_COMBO_RECOVERY.length:
					var combo_clock := _first_hunt_combo_clock()
					if first_hunt_crescents != null:
						var capsule := _forest_deer_head_capsule()
						var target := Vector2.INF if capsule.is_empty() else _stone_render_point(capsule.a)
						first_hunt_crescents.sample_skill(battle_han_view, hunter.camera, manual_combat_clock, manual_combat_clock, combo_clock, target)
					else:
						battle_han_view.show_battle_combo(combo_clock)
						_sample_first_hunt_blade(combo_clock, true)
				elif motion.is_empty():
					var hit_age_now := manual_combat_clock - first_hunt_han_hit_at
					if hit_age_now < .24:
						battle_han_view.show_duel_motion("hit", hit_age_now, .24, true)
					elif running and is_finite(han_entry_draw_at):
						if han_entry_draw == null:
							han_entry_draw = HanEntryDraw.new(battle_han_view, hunter.camera)
						han_entry_draw.sample(manual_combat_clock - han_entry_draw_at)
					else:
						battle_han_view.show_battle_ready(manual_combat_clock)
					if is_instance_valid(first_hunt_hit_strokes) and hit_age_now < .49:
						HanContactPose.recoil(battle_han_view, hunter.camera, hit_age_now)
					if is_instance_valid(first_hunt_blade):
						first_hunt_blade.clear_history()
				elif HanModel.HUNT_ATTACK_CLIPS.has(motion):
					var action_span := _manual_duration(pose) if native_manual else JumpMotion.JUMP_SECONDS if side_han_jump else RULES.POSE_SECONDS
					if motion == "basic" and forest_duel and is_instance_valid(first_hunt_blade):
						_aim_first_hunt_slash()
					battle_han_view.show_hunt_attack(motion, pose_clock, action_span, manual_combat_clock)
					if motion == "basic":
						_sample_first_hunt_blade(pose_clock, false)
				else:
					battle_han_view.show_duel_motion(motion, motion_time, duration, true)
				if solo_han_cinema != null and solo_han_cinema.active():
					HanContactPose.land(battle_han_view, hunter.camera, _project_first_hunt_han, _first_hunt_crescent_target(), solo_han_cinema.wall)
			elif i==0 and hunter is Frontline.Han:
				if stage_han and running and not approaching and approach>=1.0 and motion=="basic" and pose=="auto_thrust" and rules.outcome.is_empty():
					HanCombatIdleVisual.basic(hunter,pose_clock)
				elif stage_han and running and not approaching and approach>=1.0 and motion.is_empty() and rules.outcome.is_empty():
					HanCombatIdleVisual.combat_idle(hunter,manual_combat_clock)
				else:HanCombatIdleVisual.restore(hunter)
		elif hunter is SaebomRig:
			hunter.animate(delta,facing,approach_phase,false,"idle",pose_clock,false)
		hunter.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		if i!=0 or not steady_first_hunt_heads:
			hunter_markers[i].position = hunter.position+Vector2(0,-63*BATTLEFIELD_MODEL_MULTIPLIER)
		hunter.visible=i in prep_ally_indices
		hunter_markers[i].visible = arrival_finished and hunter.visible
		hunter_field_bars[i].get_parent().visible = approach>=1.0
	if prep_han_view != null:
		if entry_walking and han_walking:
			han_approach.sample(prep_han_view,first_hunt_han_ground,first_hunt_han_ground.distance_to(first_hunt_attack_ground),FIRST_HUNT_WALK_SPEED,_project_first_hunt_han)
		elif chapter_story_number > 0 or _uses_forest_duel_spacing():
			HanHuntGrip.ordinary_idle(prep_han_view, pose_clock)
		else:
			prep_han_view.show_duel_motion("idle", pose_clock, 1.0, true)
		if forest_duel:
			_sync_first_hunt_visual_origin(hunters[0].display)
			_sync_first_hunt_visual_origin(deer.display)
	if prep_saebom_view != null:
		prep_saebom_view.sync("rest", pose_clock)
	for i in prep_ally_indices:
		ActorSize.apply(hunters[i], FORMATION_HERO_IDS[i], _resting_battlefield_zoom(),hunters[i].silhouette if hunters[i] is GuestActor else 0.0)
	if is_instance_valid(prep_saebom_knife): prep_saebom_knife.queue_redraw()
	var independent_prey := independent_first_hunt
	if is_instance_valid(flower_view):flower_view.restore()
	var charge_clock := first_hunt_deer_age if independent_prey else pose_clock
	var charge := running and (charge_clock<RULES.POSE_SECONDS if independent_prey else pose=="counter")
	var deer_motion := Vector2(-29,-8) if charge else Vector2.ZERO if independent_prey or basic_attack or (_uses_independent_first_hunt() and pose==ManualHunt.HAN_SPEAR_2) or rules.prey_stun_remaining>0.0 else Vector2(23,-8)
	if independent_prey:
		deer_motion=Vector2.ZERO
	var prey_start := prep_cell_center(4, false) if not running and (transition_elapsed < 0.0 or independent_prey) else ENEMY_CELLS[4]
	deer.position = first_hunt_prey_ground if independent_prey and running else prey_start.lerp(DEER_SLOT,approach)+(deer_motion*movement_beat if running else Vector2.ZERO)
	var deer_close_travel := false
	if running and bom_prey_pocket.is_finite():
		var close_progress := smoothstep(.06,.70,pose_clock/RULES.POSE_SECONDS) if charge and rules.attacker == RULES.SAEBOM else 1.0
		deer.position = bom_prey_travel_from.lerp(bom_prey_pocket,close_progress)
		deer_close_travel = close_progress > 0.0 and close_progress < 1.0
	elif running and bom_prey_depart.is_finite() and charge:
		var leave := smoothstep(.04,.93,pose_clock/RULES.POSE_SECONDS)
		deer.position = bom_prey_depart.lerp(deer.position,leave)
		deer_close_travel = leave > 0.0 and leave < 1.0
		if leave >= 1.0: bom_prey_depart = Vector2.INF
	ordinary_prey_visual_offset=Vector2.ZERO
	if basic_recoil>0 and not independent_prey:
		var recoil := Vector2(13,-3)*basic_recoil/BASIC_RECOIL_TIME
		deer.position += recoil
		if pose=="auto_thrust" and hit_kind=="auto_thrust" and hit_damage>0 and not hit_on_hunter:
			ordinary_prey_visual_offset=-recoil*.80
	var prey_start_scale := PREP_PREY_SCALE if chapter_story_number > 0 else .60
	deer.scale = Vector2.ONE * (PREP_PREY_SCALE if chapter_one_solo and not _prey_is_adult() else lerpf(prey_start_scale,.63,approach)) * BATTLEFIELD_MODEL_MULTIPLIER
	if deer is NativeBoar and deer.native_species==ChapterOneCatalog.JUVENILE:
		deer.scale *= HUNT_JUVENILE_BOAR_MODEL_SCALE
	elif not running and transition_elapsed < 0.0 and not chapter_prep_setup_ok and not _presented_prey_is_boar():
		deer.scale *= PREP_DEER_MODEL_SCALE
	if (pc_hunt_frame_locked or keep_prepared_combat_frame) and not chapter_story_preview and pc_prepared_actor_scales.size() > hunters.size():
		deer.scale = Vector2.ONE * pc_prepared_actor_scales[hunters.size()]
	# Sprite vertices only: keep transform, rig sample and physical sweep unchanged.
	deer.display.offset=ordinary_prey_visual_offset/(deer.scale*deer.display.scale)
	if deer is NativeBoar:
		ActorSize.apply(deer, deer.native_species, _resting_battlefield_zoom(),_prey_idle_size(deer.native_species))
	deer.walking = 1.0 if transition_elapsed>=0 and approach>0.0 and approach<1.0 else (movement_beat if running and (charge or basic_recoil>0.0) else 0.0)
	if deer_close_travel: deer.walking = maxf(deer.walking,.74)
	deer.heading = battlefield_ground_heading(deer.camera,deer.position.direction_to(hunters[0].position))
	if (not running and (transition_elapsed < 0.0 or independent_prey)) or waiting_for_melee:
		deer.heading=battlefield_ground_heading(deer.camera,-prep_global_projection.basis_xform(PREP_ALLY_FORWARD))
	elif forest_duel and running:
		deer.heading = battlefield_ground_heading(deer.camera, -first_hunt_duel_direction)
	deer.gait_phase = pose_clock*14.0
	deer.clock += delta
	# During the short counter, keep the visible body separation even from a wide prep cell.
	if running and independent_prey and not forest_duel and deer.position.distance_to(hunters[0].position)<FIRST_HUNT_BODY_CLEARANCE:
		var separation:=hunters[0].position.direction_to(deer.position)
		if separation.is_zero_approx():separation=Vector2.RIGHT
		deer.position=hunters[0].position+separation*FIRST_HUNT_BODY_CLEARANCE
	if deer is NativeBoar:
		if transition_elapsed < 0.0 and not running and not adult_markers.is_empty():
			var idle_age: float = deer.clock * PREP_PREY_IDLE_RATE
			deer.sample_native_phase("idle", fposmod(idle_age, float(adult_markers.idle)))
			if (independent_prey or smooth_ordinary) and ApprovedDeerPose.supports(deer.native_species):
				ApprovedDeerPose.apply(deer.rig, "idle", idle_age)
			if independent_prey and is_instance_valid(deer.native):
				_plant_first_hunt_basic_root(deer.rig, deer.native.root_index)
		elif forest_duel:
			_present_first_hunt_flower_deer(deer, charge, charge_clock)
			if is_instance_valid(first_hunt_deer_pearl):
				first_hunt_deer_pearl.advance_tail(delta)
				if charge and first_hunt_deer_hit_pending:
					var rig: Skeleton3D = deer.rig
					var head := rig.find_bone("head")
					var joint := rig.get_bone_global_pose(head)
					var rotation := joint.basis * rig.get_bone_global_rest(head).basis.inverse()
					var tip := rig.to_global(joint.origin + rotation * Vector3(.07, .32, -.085))
					var raw := _project_first_hunt_actor(deer, tip)
					var emitter := Vector2(deer.position) + (raw - Vector2(deer.position)) * ally_display_correction(deer.display)
					first_hunt_deer_pearl.sample_bite(charge_clock, IMPACT_SECONDS, emitter, _first_hunt_deer_bite_target(), false)
		elif independent_prey:
			if charge:_pose_planted_first_hunt_deer_basic(deer,charge_clock)
			else:
				_pose_first_hunt_deer(deer,false,charge_clock)
				if is_instance_valid(deer.native):_plant_first_hunt_basic_root(deer.rig,deer.native.root_index)
		elif smooth_ordinary:_pose_first_hunt_deer(deer,charge,charge_clock)
		else:_pose_adult_boar(deer,charge)
	else: deer.animate_rig(delta)
	if charge and rules.attacker == 1 and guard_prey_origin.is_finite(): _align_uram_guard()
	if is_instance_valid(first_hunt_hit_strokes):
		first_hunt_hit_strokes.sample(manual_combat_clock - first_hunt_han_hit_at, first_hunt_hit_point, first_hunt_hit_direction)
	if forest_duel and independent_prey and running and is_instance_valid(deer.native) and first_hunt_end_age<0.:
		if not is_instance_valid(flower_view):
			flower_view=preload("res://scripts/wildlife164/presentation.gd").new()
			deer.get_parent().add_child(flower_view)
			flower_view.setup(deer,deer.native,"forest",0,true)
		var movement="walk" if deer.position.distance_to(flower_view.d.last)>.05 else "idle"
		flower_view.sample(manual_combat_clock,"attack" if charge else movement,charge_clock,IMPACT_SECONDS,_first_hunt_deer_bite_target()+Vector2(0,37),app.battle_effect_level()<2)
	var prey_visual_anchor := deer.position+ordinary_prey_visual_offset
	prey_hud.position = prey_visual_anchor + Vector2(0,-deer.world_height*deer.scale.y-15)
	prey_hud.visible = arrival_finished
	var points:Array=[]
	var transform:=combat_controls.get_global_transform().affine_inverse()*battlefield.get_global_transform()
	for i in hunters.size():
		var anchor := han_head_ground if i==0 and han_head_ground.is_finite() else hunters[i].position
		var rise := _forest_duel_gap() * .67 if i==0 and forest_duel and running else 63.0*BATTLEFIELD_MODEL_MULTIPLIER
		points.append(transform*(anchor+Vector2(0,-rise*ally_display_correction(hunters[i].display))))
	var head_prey := prey_start if independent_prey and not running else first_hunt_prey_ground if independent_prey else prey_visual_anchor
	points.append(transform*(head_prey+Vector2(0,-deer.world_height*deer.scale.y*ally_display_correction(deer.display)-15)))
	var reveal := NativeHud.HP_FADE_SECONDS if arrival_finished and (transition_elapsed>=0.0 or running) else -INF
	if chapter_one_solo:
		# Only the two visible markers take part in spacing.
		NativeHud.sync_heads([head_headers[0],head_headers[-1]],[points[0],points[-1]-Vector2(0,5)],transform*Rect2(8,70,944,350),reveal,[],40. if running else 0.)
	else:
		NativeHud.sync_heads(head_headers,points,transform*Rect2(8,70,944,350),reveal,[],17. if forest_duel and running else 0.)
	if first_hunt_end_age >= 0.0:
		prey_hud.hide()
	for i in prep_tags.size():
		var tag:=prep_tags[i]
		var actor=hunters[i] if i<hunters.size() else deer
		tag.position=actor.position+Vector2(0,-63*BATTLEFIELD_MODEL_MULTIPLIER*ally_display_correction(actor.display)+PREP_ALLY_LEVEL_NUDGE if i<hunters.size() else -deer.world_height*deer.scale.y*ally_display_correction(deer.display)-PREP_PREY_LEVEL_CLEARANCE)
		tag.visible=arrival_finished and transition_elapsed<0.0 and not running and (i==hunters.size() or (i in prep_ally_indices and assigned_cells[i]>=0))
	if chapter_one_solo:
		for i in [1,2]:head_headers[i].panel.hide()
	_sync_chapter_preparation_foes()
	battle_vfx_under.queue_redraw()
	battle_vfx_front.queue_redraw()
	hunter_bar.hide()
	deer_bar.hide()

## Align authored wildlife windup/execute to the existing production strike clock.
func _native_contact_mark() -> float:
	if adult_markers.is_empty(): return IMPACT_SECONDS
	var lead := .14 if _prey_is_adult() else .22
	return clampf(maxf(float(adult_markers.charge_release)+lead,float(adult_markers.charge_contact_reference)),0.0,float(adult_markers.charge_end))

func _native_takeoff_clock() -> float:
	if adult_markers.is_empty(): return .122
	return clampf(IMPACT_SECONDS*float(adult_markers.charge_release)/maxf(.01,_native_contact_mark()),.09,.194 if _prey_is_adult() else .180)

func _native_charge_elapsed(seconds:float) -> float:
	var launch_t := _native_takeoff_clock()
	var release := float(adult_markers.charge_release)
	var contact := _native_contact_mark()
	if seconds <= launch_t: return release*clampf(seconds/launch_t,0.0,1.0)
	if seconds <= IMPACT_SECONDS: return lerpf(release,contact,inverse_lerp(launch_t,IMPACT_SECONDS,seconds))
	return lerpf(contact,float(adult_markers.charge_end),clampf(inverse_lerp(IMPACT_SECONDS,RULES.POSE_SECONDS,seconds),0.0,1.0))

## Uses the real visible shield plane. For a given muzzle height and signed
## depth, solve for the nearest point on that plane with that fixed height.
func _shield_reference_at_height(face:Transform3D,y:float,z:float) -> Vector3:
	var half := Vector2(.305,.38)
	var weight := Vector2(face.basis.x.y*half.x,face.basis.y.y*half.y)
	if weight.length_squared() < .0001: return Vector3.INF
	var local := weight*(y-face.origin.y-face.basis.z.y*z)/weight.length_squared()
	if local.length() > .95: return Vector3.INF
	return face*Vector3(local.x*half.x,local.y*half.y,z)

func _align_uram_guard() -> void:
	var uram := hunters[1] as Frontline.Uram
	if not is_instance_valid(uram) or not uram.has_shield_anchor(): return
	var bow := smoothstep(.02,.14,pose_clock)*(1.0-smoothstep(.27,.45,pose_clock))
	if bow <= .001: return
	var toward := uram.position.direction_to(guard_prey_origin)
	if toward.is_zero_approx(): return
	var pose_span := uram.clip_duration("counter")
	var brace := .88 if _prey_is_adult() else .66
	if pose_span > 0.0: uram.sample_native("counter",pose_span*lerpf(clampf(pose_clock/.32,0.0,1.0),brace,bow))
	var muzzle := _counter_muzzle()
	if not muzzle.is_finite(): return
	var shield:Node3D=uram.shield
	var raw:Transform3D=shield.global_transform
	var old_face := _shield_metric(uram)
	var vertical := (_stone_metric_point(uram.camera,uram.display,raw.origin+Vector3.UP)-old_face.origin).y
	if absf(vertical) < .001: return
	var desired_lift := clampf((muzzle.y-old_face.origin.y)/vertical,-.34,.55)*bow
	# Nudge the real elbow/wrist in its existing pose before orienting the shield.
	var rig:Skeleton3D=uram.skeleton
	var wrist: int = uram.left_hand_bone
	var elbow: int = uram.shield_bone
	var upper := rig.get_bone_parent(elbow) if elbow >= 0 else -1
	if wrist >= 0 and upper >= 0 and elbow >= 0:
		var want := rig.to_local(rig.to_global(rig.get_bone_global_pose(wrist).origin)+Vector3.UP*desired_lift)
		for repeat in range(3):
			for joint in [upper,elbow]:
				var t := rig.get_bone_global_pose(joint)
				var now := rig.get_bone_global_pose(wrist).origin-t.origin
				var goal := want-t.origin
				if now.length_squared()<.0001 or goal.length_squared()<.0001: continue
				t.basis=Basis(Quaternion.IDENTITY.slerp(Quaternion(now.normalized(),goal.normalized()),.62))*t.basis
				rig.set_bone_global_pose(joint,t)
				rig.force_update_all_bone_transforms()
		uram.update_equipment()
		raw=shield.global_transform
	var normal := Vector3(toward.x,.12,toward.y/.65).normalized()
	var right := Vector3.UP.cross(normal).normalized()
	var up := normal.cross(right).normalized()
	shield.global_transform=raw.interpolate_with(Transform3D(Basis(right,up,normal),raw.origin),bow)
	var face:=_shield_metric(uram)
	var takeoff:=_native_takeoff_clock()
	var punch:=smoothstep(takeoff-.013,IMPACT_SECONDS-.022,pose_clock)
	var z:=lerpf(.48,-.055,punch)
	var reference:=_shield_reference_at_height(face,muzzle.y,z)
	if not reference.is_finite(): return
	var correction:=Vector2(reference.x-muzzle.x,reference.z-muzzle.z)*STONE_METRIC
	var endpoint:=deer.position+correction
	var steering:=smoothstep(.055,takeoff+.005,pose_clock)*(1.0-smoothstep(.27,.50,pose_clock))
	if endpoint.distance_to(guard_prey_origin)>54.0 or endpoint.distance_to(uram.position)<24.0: return
	for i in [0,2]:
		if rules.party_hp[i]>0 and endpoint.distance_to(hunters[i].position)<25.0: return
	deer.position=deer.position.lerp(endpoint,steering)

func _snapshot_local_bones(rig:Skeleton3D)->Array[Transform3D]:
	var saved:Array[Transform3D]=[]
	for i in rig.get_bone_count():saved.append(rig.get_bone_pose(i))
	return saved

func _blend_local_bones(rig:Skeleton3D, resting:Array[Transform3D], weight:float)->void:
	for i in resting.size():rig.set_bone_pose(i,resting[i].interpolate_with(rig.get_bone_pose(i),weight))
	rig.force_update_all_bone_transforms()

func _present_first_hunt_flower_deer(actor: NativeBoar, striking: bool, strike_age: float) -> void:
	if adult_markers.is_empty() or not is_instance_valid(actor.native):
		return
	var height := actor.pivot.position.y
	actor.sample_native_phase("idle", fposmod(actor.clock, float(adult_markers.idle)))
	ApprovedDeerPose.apply(actor.rig, "hunt_idle", actor.clock)
	if striking:
		var guard := _snapshot_local_bones(actor.rig)
		var impact := ApprovedDeerPose.FOREST_HEADBUTT_IMPACT
		var phase := lerpf(0.0, impact, strike_age / IMPACT_SECONDS) if strike_age < IMPACT_SECONDS else lerpf(impact, 1.0, inverse_lerp(IMPACT_SECONDS, RULES.POSE_SECONDS, strike_age))
		ApprovedDeerPose.forest_headbutt(actor.rig, phase)
		var weight := smoothstep(0.0, .10, strike_age) * (1.0 - smoothstep(.38, RULES.POSE_SECONDS, strike_age))
		_blend_local_bones(actor.rig, guard, weight)
		DeerMotionRetouch.flower_basic(actor.rig, strike_age, IMPACT_SECONDS)
	actor.pivot.position.y = height
	_plant_first_hunt_basic_root(actor.rig, actor.native.root_index)
	if _uses_approved_han_hunt():
		if is_instance_valid(first_hunt_res070) and first_hunt_res070.active and not first_hunt_res070.ultimate and rules.deer_hp > 0:
			var age: float = first_hunt_res070.action_age(manual_combat_clock) - HanRes070.HuntQuickdraw.FIRST_CUT_TIME
			if age >= 0.0 and age < .43: HanBasicPose.receive(actor.rig, actor.camera, age + .023)
	elif first_hunt_crescents != null and first_hunt_crescents.basic_burst_at >= 0.0 and rules.deer_hp > 0 and running:
		HanBasicPose.receive(actor.rig, actor.camera, manual_combat_clock - first_hunt_crescents.basic_burst_at)

func _first_hunt_deer_bite_target() -> Vector2:
	if battle_han_view != null:
		var shoulder := battle_han_view.rig.find_bone("RightShoulder")
		return _project_first_hunt_han(battle_han_view.bone_world(shoulder).origin)
	return hunters[0].position - Vector2(0, 25)


func _pose_planted_first_hunt_deer_basic(actor:NativeBoar,age:float) -> void:
	if adult_markers.is_empty() or not is_instance_valid(actor.native):return
	# Same native basic clip as the lab. Hold the hind-foot ground anchor;
	# only native joint motion supplies the short head strike.
	var duration:=float(adult_markers.basic)
	var idle_time:=fposmod(actor.clock,float(adult_markers.idle))
	actor.sample_native_phase("idle",idle_time)
	var idle:=_snapshot_local_bones(actor.rig)
	var stationary_height:=actor.pivot.position.y
	actor.sample_native_phase("basic",duration*clampf(age/RULES.POSE_SECONDS,0.0,1.0))
	var w:=smoothstep(0.,.095,age)*(1.-smoothstep(.37,RULES.POSE_SECONDS,age))
	actor.pivot.position.y=stationary_height
	_blend_local_bones(actor.rig,idle,w)
	_plant_first_hunt_basic_root(actor.rig,actor.native.root_index)


const ApprovedDeerPose := preload("res://scripts/hunt_deer_approved_pose.gd")
const DeerMotionRetouch := preload("res://scripts/res067/motion.gd")
const DeerPearlArt := preload("res://scripts/res067/pearl_fx.gd")
var first_hunt_deer_pearl: DeerPearlArt

func _pose_first_hunt_deer(actor:NativeBoar, charging:bool, charge_clock:float)->void:
	if adult_markers.is_empty():return
	var action:=""
	var frame:=0.
	var weight:=0.
	if charging and charge_clock<RULES.POSE_SECONDS:
		action="charge"
		frame=_native_charge_elapsed(charge_clock)
		weight=smoothstep(0.,.095,charge_clock)*(1.-smoothstep(.38,RULES.POSE_SECONDS,charge_clock))
	elif basic_recoil>0.:
		action="hit"
		var spent:=BASIC_RECOIL_TIME-basic_recoil
		frame=spent/BASIC_RECOIL_TIME*float(adult_markers.hit)
		weight=smoothstep(0.,.038,spent)*(1.-smoothstep(.105,BASIC_RECOIL_TIME,spent))
	var idle_time:=fposmod(actor.clock,float(adult_markers.idle))
	if action.is_empty():
		actor.sample_native_phase("idle",idle_time)
		if ApprovedDeerPose.supports(actor.native_species):ApprovedDeerPose.apply(actor.rig,"hunt_idle",actor.clock)
	elif weight>=.999:
		actor.sample_native_phase(action,frame)
	else:
		actor.sample_native_phase("idle",idle_time)
		if ApprovedDeerPose.supports(actor.native_species):ApprovedDeerPose.apply(actor.rig,"hunt_idle",actor.clock)
		var rested:=_snapshot_local_bones(actor.rig)
		var idle_height:=actor.pivot.position.y
		actor.sample_native_phase(action,frame)
		actor.pivot.position.y=lerpf(idle_height,actor.pivot.position.y,weight)
		_blend_local_bones(actor.rig,rested,weight)

	if action=="charge" and ApprovedDeerPose.supports(actor.native_species):
		ApprovedDeerPose.ram_landing(actor.rig,frame-float(adult_markers.charge_release))
	elif action=="hit" and ApprovedDeerPose.supports(actor.native_species):
		var heavy:=not hit_on_hunter and hit_kind in ["native_manual"]
		var deer_hit_age:=BASIC_RECOIL_TIME-basic_recoil
		ApprovedDeerPose.apply(actor.rig,"heavy_hit" if heavy else "hit",deer_hit_age/BASIC_RECOIL_TIME*.74 if heavy else deer_hit_age,weight*.8,true)

## Marks drive clips, never damage or scheduling.
func _pose_adult_boar(adult:NativeBoar, charge:bool) -> void:
	if adult_markers.is_empty():
		return
	if charge and pose_clock < RULES.POSE_SECONDS:
		adult.sample_native_phase("charge",_native_charge_elapsed(pose_clock))
	elif basic_recoil>0.0:
		adult.sample_native_phase("hit", (1.0-basic_recoil/BASIC_RECOIL_TIME)*float(adult_markers.hit))
	elif deer.walking>.20:
		adult.sample_native_phase("approach",fposmod(deer.clock,float(adult_markers.approach)))
	else:
		adult.sample_native_phase("idle",fposmod(deer.clock,float(adult_markers.idle)))

func draw_stage() -> void:
	if arrival_finished and not combat_layout and not is_instance_valid(stone_opening) and assigned_cells[selected_hunter] >= 0 and (transition_elapsed < 0.0 or formation_vs != null):
		var cell := drag_cell if dragging and drag_cell>=0 else assigned_cells[selected_hunter]
		var center := prep_cell_center(cell, true)
		var corners := _prep_cell_polygon(center)
		battlefield.draw_colored_polygon(corners,Color(.1,.55,1,.35))
		corners.append(corners[0])
		battlefield.draw_polyline(corners,Color(.32,.78,1),2,true)
	if not combat_layout or app.battle_effect_level() == 2:return
	if hit_on_hunter or hit_damage <= 0 or hit_kind in ["native_manual",URAM_FIELD_CAST]: return
	if hit_kind == "auto_thrust" and _uses_forest_duel_spacing() and is_instance_valid(first_hunt_blade):
		return
	var duration := .28 if hit_kind == "team" else .24 if hit_kind == "strike" else .16
	if hit_age >= duration: return
	var fade := 1.0-hit_age/duration
	if hit_kind == "team":
		for hunter in hunters:
			var from: Vector2 = _hunter_contact_canvas(hunter)
			var direction := from.direction_to(hit_point)
			var tail := hit_point-direction*minf(50,from.distance_to(hit_point))
			battlefield.draw_line(tail,hit_point,Color(.25,.91,.87,.26*fade),6,true)
			battlefield.draw_line(tail,hit_point,Color(.7,1,.96,.8*fade),2,true)
	elif hit_kind == "strike":
		var pulse_size := Vector2(84,29)*lerpf(.5,1.2,1.0-fade)
		battlefield.draw_texture_rect(GROUND_PULSE,Rect2(deer.position-pulse_size*.5,pulse_size),false,Color(1,1,1,fade))
		battlefield.draw_set_transform(hit_point,hit_origin.angle_to_point(hit_point))
		battlefield.draw_texture_rect(HEAVY_HIT,Rect2(-48.5,-33,103,67.5),false,Color(1,1,1,fade))
		battlefield.draw_set_transform(Vector2.ZERO)
	else:
		battlefield.draw_texture_rect(BASIC_HIT,Rect2(hit_point-Vector2(17,20),Vector2(44.5,34.5)),false,Color(1,1,1,fade))


func _tick_first_hunt_drop(delta: float) -> void:
	var han:=hunters[0]
	if first_hunt_end_age < 0.0:
		first_hunt_end_age = 0.0
		if is_instance_valid(first_hunt_res070): first_hunt_res070.cancel()
		rally_cast_notice.clear()
		rally_veil.clear()
		if first_hunt_crescents != null: first_hunt_crescents.clear_cast_effects()
		if is_instance_valid(han_hunt_trace):
			han_hunt_trace.clear()
		first_hunt_victory_pose=NativeHud.snapshot_pose(han.skeleton)
		first_hunt_victory_yaw=han.pivot.rotation.y
		first_hunt_victory_pivot=han.pivot.position
		touch_points.clear()
		impact_pending=false
		prey_hud.hide()
		battle_settings_button.clear()
		battle_settings_button.hide()
		first_hunt_drop = FirstHuntDrop.new(false)
		battlefield.add_child(first_hunt_drop)
		first_hunt_drop.position = deer.position
		hunt_audio.cue("enemy_death", 4)
	else:
		first_hunt_end_age += delta
	if first_hunt_crescents != null:
		first_hunt_crescents.clear_cast_effects()
	if is_instance_valid(flower_view):
		flower_view.death(first_hunt_end_age,first_hunt_drop)
	else:
		first_hunt_drop.sample(first_hunt_end_age)
		deer.modulate.a = FirstHuntDrop.model_alpha(first_hunt_end_age)
	var progress:=smoothstep(0.0,NativeHud.VICTORY_IDLE_BLEND,first_hunt_end_age)
	han.resident_sample("idle",han.clock+first_hunt_end_age)
	if progress<1.0:NativeHud.blend_pose(han.skeleton,first_hunt_victory_pose,progress)
	han.pivot.position=first_hunt_victory_pivot.lerp(han.pivot.position,progress)
	if battle_han_view != null:
		battle_han_view.show_battle_ready(first_hunt_end_age)
	_sample_first_hunt_res070(manual_combat_clock + first_hunt_end_age)
	# Keep facing the last opponent while the battle pose settles.
	han.pivot.rotation.y=first_hunt_victory_yaw
	han.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	hit_age+=delta
	_update_native_hunt_art(delta,pose_clock)
	battlefield.queue_redraw()
	if first_hunt_end_age >= VICTORY_RESULT_HOLD:
		show_result()


func _finish_visual_ready() -> bool:
	if rules.party_hp[0]<=0 and not hunters.is_empty() and hunters[0] is Frontline.Han:
		if han_fall_age < float(hunters[0].clip_duration("death")) + FirstHuntDrop.ALLY_RESULT_HOLD:return false
	if not impact_pending and pose == "thrust" and pose_clock < JumpMotion.JUMP_SECONDS:
		return false
	if rules.outcome != "win":
		return not impact_pending
	if pose=="rally" and manual_combat_clock-rally_cloud_at<RallyCloud.SPAN:
		return false
	var span := 0.0
	var age := hit_age
	if hit_kind == URAM_FIELD_CAST: span = ShieldWave.FIELD_SECONDS
	match pose:
		ManualHunt.HAN_SPEAR_3: span = 1.20
		ManualHunt.HAN_SPEAR_2: span = .56
		ManualHunt.URAM_CLUB_2: span = 1.90
		URAM_FIELD_CAST: span = ShieldWave.FIELD_SECONDS
	if span > 0.0:
		deer.modulate.a=1.0-smoothstep(maxf(.16,span-.5),span,age)
		var visual_end := span
		if pose == ManualHunt.HAN_SPEAR_3 and manual_art_ready:
			visual_end = maxf(span, 1.30)
		elif hit_kind == URAM_FIELD_CAST and uram_nonparry_art_ready and uram_last_field_ordinary:
			visual_end = UramCombined.SECONDS
		return not impact_pending and age>=visual_end
	return not impact_pending


var chapter_closing: Control

func _stone_status()->void:
	if not is_instance_valid(stone_display):
		stone_display=Control.new()
		add_child(stone_display)
		stone_display.name="StoneBattleReadout"
		stone_display.mouse_filter=Control.MOUSE_FILTER_IGNORE
		stone_display.position=Vector2.ZERO
		stone_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stone_display.z_index=1090
		stone_display.draw.connect(StoneUI.status.bind(stone_display,stone_run,chapter_story_battle))
	stone_display.visible=not chapter_story_battle.han_cinema_active() and not is_instance_valid(stone_opening)
	if chapter_story_battle.elapsed>=stone_refresh_at or chapter_story_battle.victory_age>=0.:
		stone_refresh_at=chapter_story_battle.elapsed+.1
		stone_display.queue_redraw()

func show_result() -> void:
	if result_shown: return
	if not stone_run.is_empty():
		result_shown=true
		StoneUI.result.call_deferred(app,chapter_story_battle,rules.outcome=="win")
		return
	result_shown = true
	if is_instance_valid(han_hunt_trace):
		han_hunt_trace.clear()
	ground.self_modulate = Color.WHITE
	app.sync_audio()
	rally_art.cancel()
	rally_veil.clear()
	rally_cloud_at=-INF
	rally_cast_notice.clear()
	manual_guard.cancel()
	chain_window.reset()
	manual_pending.clear()
	manual_ordered_han_finisher = false
	uram_field_reserved = false
	var previous_progress := int(app.model.state.get("hunt_cleared",0))
	var previous_story: Dictionary = app.chapter_one_story_completions() if chapter_story_preview else {}
	if rules.outcome == "win" and rules.hunter_hp<=0:
		rules.outcome="loss"
	var key18:String=ChapterOneCatalog.ALL_KEYS[chapter_story_number-1] if chapter_story_number>0 else ""
	var old18:=int(app.model.state.get(ChapterOneCatalog.BEST_STARS_KEY,{}).get(key18,0))
	var was_auto153:=used_auto153()
	var mastery18=preload("res://scripts/auto_mastery158.gd")
	var rank18:int=mastery18.effective(app.model.state,chapter_story_number)
	app.note_hunt_result(app.hunt_stage,rules.outcome,app.hunt_auto.locked,chapter_record_entry)
	var earned_stars:=3
	var reward:Dictionary={}
	if rules.outcome == "win":
		if stage_one_one and rules.first_hunt:
			earned_stars=int(ChapterOneCatalog.encounter(1).first_clear_stars)
		elif is_instance_valid(chapter_story_battle):
			earned_stars=ChapterOneCatalog.victory_stars(chapter_story_battle.battle_elapsed(),chapter_story_battle.story_encounter.seconds)
		if auto_seconds>0:earned_stars=auto_rank
		elif _has_fallen_ally():
			earned_stars = mini(2, earned_stars)
		reward=app.record_hunt_win(earned_stars,self)
		if first_hunt_end_age < 0.0 and (not is_instance_valid(chapter_story_battle) or chapter_story_battle.victory_age < 0.0):
			hunt_audio.cue("enemy_death" if chapter_story_number>0 else "monster_death",4)
	rules.set_auto(false)
	update_toggles()
	running = false
	battle_settings_button.hide()
	battle_countdown.hide()
	# Commit once and leave the final battle frame visible for one render.
	# A retry or exit must never receive this screen's pending presentation.
	if is_processing() and not reward.get("show_closing",false):
		await get_tree().process_frame
		if not is_inside_tree() or is_queued_for_deletion() or app.hunt!=self:return
	# The result is composed over the same ground node and camera crop.
	canvas.hide()
	for hunter in hunters: hunter.set_enabled(false)
	deer.hide()
	deer.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# Only a successful, durable first clear can request the film. Never re-enter the payout path.
	if reward.has("end158"):
		hunt_audio.update(false,true)
		await app.recap158(reward.end158)
		if not is_inside_tree() or app.hunt!=self:return
		if reward.get("prize158","")!="":app.show_craft_reward(reward.prize158)
	if reward.get("show_closing",false):
		if app.hunt_auto.locked:app.unlock_hunt_power_lock()
		hunt_audio.update(false,true)
		chapter_closing=preload("res://scripts/river_closing.gd").new()
		chapter_closing.app=app
		chapter_closing.chapter=ceili(app.chapter_one_story_number(app.hunt_stage)/10.)
		add_child(chapter_closing)
		chapter_closing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# A closed window or a discarded battle also removes the movie.
		# Release the continuation in both cases, but only show results on finish.
		await chapter_closing.tree_exited
		var finished_movie:bool=chapter_closing.done
		chapter_closing=null
		if not finished_movie or not is_inside_tree() or is_queued_for_deletion() or app.hunt!=self:return
		app.sync_audio()
	var result := preload("res://scripts/hunt_result.gd").new()
	result.app = app
	result.first_story_attempt=chapter_story_number>=1 and chapter_story_number<=4 and not bool(previous_story.get(ChapterOneCatalog.STAGE_KEYS[chapter_story_number-1],false))
	if is_instance_valid(chapter_story_battle):
		for i in chapter_story_battle.ally_slots:
			var unit:Dictionary=chapter_story_battle.units[i]
			if unit.get("story_dormant",false):continue
			var id:=str(unit.id);id="han" if id=="hangyeol" else id
			result.participants.append({"id":id,"dead":unit.hp<=0,"name":{"han":"한결","uram":"우람","saebom":"새봄","gahui":"가희","bau":"바우"}.get(id,id)})
	else:
		for i in prep_ally_indices:
			result.participants.append({"id":FORMATION_HERO_IDS[i],"dead":rules.party_hp[i]<=0,"name":["한결","우람","새봄","가희","바우"][i]})
	result.won = rules.outcome == "win"
	if result.won:
		result.meat_tier153=earned_stars
		result.stars=0 if was_auto153 else earned_stars
		result.reward=reward
	result.progression_advanced=app.chapter_one_story_completions()!=previous_story if chapter_story_preview else int(app.model.state.get("hunt_cleared",0))>previous_progress
	result.previous_stars=old18
	result.auto_rank=auto_rank if auto_seconds>0 else 0
	result.assisted153=was_auto153
	result.show_source153=chapter_story_number>0
	result.rank_before=rank18
	result.rank_after=mastery18.effective(app.model.state,chapter_story_number)
	result.saved_stars=int(app.model.state.get(ChapterOneCatalog.BEST_STARS_KEY,{}).get(key18,0))
	result.story_number=chapter_story_number
	if is_instance_valid(chapter_story_battle):
		var combat=chapter_story_battle
		result.clock=combat.battle_elapsed()
		result.limit_sec=float(combat.story_encounter.seconds)
		result.fallen=_has_fallen_ally()
		if combat.assist_count==0 and not combat.assist_used and not combat.auto_skills:
			result.guard_log.assign(combat.result_guard_log)
			result.missed_openings=combat.missed_openings
			result.missed_sp=combat.missed_sp
			result.unused_break=combat.break_seen and not combat.break_cast and combat.elapsed>=combat.break_until
		if auto_seconds==0 and combat.units.size()==combat.ally_slots+1 and chapter_story_number%5==0:
			var foe:Dictionary=combat.units[combat.ally_slots]
			result.hp_left=clampi(roundi(100.*foe.hp/maxf(1.,foe.max_hp)),1,100) if foe.hp>0 else 0
	if result.won and is_instance_valid(prepared_victory):
		result.result_video = prepared_victory
	power_result = result
	add_child(result)
	result.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _has_fallen_ally() -> bool:
	if is_instance_valid(chapter_story_battle):
		for i in mini(chapter_story_battle.ally_slots, chapter_story_battle.units.size()):
			var ally: Dictionary = chapter_story_battle.units[i]
			if not ally.get("story_dormant", false) and ally.hp <= 0:
				return true
	else:
		for i in prep_ally_indices:
			if rules.party_hp[i] <= 0:
				return true
	return false


func _exit_tree()->void:
	if prepare_during_record and is_instance_valid(rally_veil) and not rally_veil.get_parent():
		rally_veil.free()
	if is_instance_valid(branch_video):
		branch_video.stop()


func _vs_hunter_portrait(index:int)->Texture2D:
	return hunter_portrait(index)
func _vs_prey_portrait()->Texture2D:
	if chapter_story_number>10 or Stone.modern(stone_run) or _presented_prey_is_boar():return _portrait_for_prey()
	var source:=load(ReadinessArt.ART+"vs/Deer-Bust-Extended.png") as Texture2D
	var used:=source.get_image().get_used_rect()
	var rect:=Rect2(used)
	var fitted_height:=minf(410.,380.*rect.size.y/rect.size.x)
	rect.size.y*=minf(1.,329./fitted_height)
	return crop(source,rect)

func _prey_idle_size(species: String) -> float:
	if not chapter_story_preview:
		return 0.0
	if chapter_story_number == 10 and species == "adult":
		return 2.086 / 1.1
	return float(ActorSize.SQUAD_PREY_IDLE.get(species, 0.0))
