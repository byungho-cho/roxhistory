extends Control
## Learn only from a real two-point spend. Never generate an action.
const RECEIPT := "first_combat_controls_learned"
var field: Control
var panel := preload("res://scripts/hunt_field_hint.gd").new()
var copy := panel.copy
var watched: Control
var previous_sp := 0.0
var confirmed := 0.0
var sounded:=false
var start: Control

func _init(owner_field: Control) -> void:
	field=owner_field
	name="FirstCombatGuide"
	mouse_filter=MOUSE_FILTER_IGNORE
	z_index=1001

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(panel)
	panel.quiet=field.app.settings.get_value("app","reduce_motion",false) or OS.get_cmdline_user_args().has("--reduce-motion")
	start=field.find_child("StartBattle",true,false)
	hide()

func charge() -> float:
	if is_instance_valid(field.chapter_story_battle):return float(field.chapter_story_battle.units[0].sp)
	return float(field.rules.charges[0])

func _process(delta: float) -> void:
	visible = _display(delta)

func _display(delta:float) -> bool:
	var app: Node = field.app
	if field.result_shown or app.modal or is_instance_valid(field.exit_popup) or not app.application_active or app.screen!="hunt":return false
	if not field.arrival_finished or field.chapter_record_entry or field.start_pending or (not field.running and field.transition_elapsed>=0):return false
	if is_instance_valid(field.prep_camera_guide) and field.prep_camera_guide.ui.visible:return false
	var inverse := get_global_transform().affine_inverse()
	if not field.running:
		if not is_instance_valid(start) or not start.is_visible_in_tree() or start.disabled or field.combat_layout:return false
		var r:Rect2 = inverse*start.get_global_rect()
		panel.present_step("deploy","한결  ·  출전 준비","전투 시작을 눌러 주세요","전투 시작",Vector2(clampf(r.get_center().x-202,24,size.x-348),r.position.y-106),r,start.is_pressed())
		return true
	if is_instance_valid(field.stone_opening):return false
	if is_instance_valid(field.formation_vs) and field.formation_vs.is_visible_in_tree() and field.formation_vs.modulate.a>.12:return false
	var hud:Control
	if is_instance_valid(field.chapter_story_battle):hud=field.chapter_story_battle.huds[0]
	elif not field.party_cards.is_empty():hud=field.party_cards[0].hud
	if not is_instance_valid(hud) or not hud.badge_button.is_visible_in_tree():return false
	if watched!=hud:
		if is_instance_valid(watched) and watched.requested.is_connected(_requested):watched.requested.disconnect(_requested)
		watched=hud
		hud.requested.connect(_requested)
	previous_sp=charge()
	var rect:Rect2=inverse*hud.badge_button.get_global_rect()
	var pos:=Vector2(rect.position.x-panel.size.x-31.0,minf(rect.get_center().y-39.0,size.y-92))
	if pos.x<12.:pos=Vector2(12,rect.position.y-106)
	panel.fade=1.
	if bool(app.model.state.get(RECEIPT,false)):
		if confirmed<=0:return false
		confirmed-=delta
		panel.fade=1. if panel.quiet else smoothstep(0.,.34,confirmed)
		panel.present_step("cast","일섬 발동","다시 빛나면 또 눌러요","다시 빛나면",pos)
	elif hud.badge_button.disabled:
		panel.present_step("auto","일섬 충전 중","기본 공격은 자동이에요","자동",pos,Rect2(),false,previous_sp)
	else:
		if not sounded:
			sounded=true
			app.audio.story_cue("lift")
		panel.present_step("ready","일섬 준비 완료","파란 스킬 버튼을 눌러요","파란 스킬",pos,rect,hud.badge_button.is_pressed())
	return true

func _requested(action: String) -> void:
	if bool(field.app.model.state.get(RECEIPT,false)):return
	if action!="skill" or charge()>previous_sp-1.99:return
	var next:Dictionary=field.app.model.state.duplicate(true)
	next[RECEIPT]=true
	if field.app.model.commit(next):confirmed=1.58
