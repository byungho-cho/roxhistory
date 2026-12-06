extends Control
## First 1-1 only. Observe the real skill cost; never grant SP, pause or cast.
const RECEIPT := "first_combat_controls_learned"
var field: Control
var panel := PanelContainer.new()
var copy := Label.new()
var heading := Label.new()
var arrow := TextureRect.new()
var watched: Control
var previous_sp := 0.0
var age := 0.0

func _init(owner_field: Control) -> void:
	field=owner_field
	name="FirstCombatGuide"
	mouse_filter=MOUSE_FILTER_IGNORE
	z_index=1001

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(panel)
	var skin:=StyleBoxFlat.new()
	skin.bg_color=Color("211b14",.92)
	skin.border_color=Color("bd9553")
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(10)
	skin.content_margin_left=16;skin.content_margin_right=16
	skin.content_margin_top=12;skin.content_margin_bottom=12
	panel.add_theme_stylebox_override("panel",skin)
	var lines:=VBoxContainer.new()
	lines.mouse_filter=MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation",8)
	panel.add_child(lines)
	var font:=FontVariation.new()
	font.base_font=FigmaArt.NOTO
	font.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):650.0}
	heading.mouse_filter=MOUSE_FILTER_IGNORE
	heading.add_theme_font_override("font",font)
	heading.add_theme_font_size_override("font_size",18)
	heading.add_theme_color_override("font_color",Color("ffda87"))
	lines.add_child(heading)
	copy.name="CombatInstructions"
	copy.mouse_filter=MOUSE_FILTER_IGNORE
	copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	copy.add_theme_font_override("font",font)
	copy.add_theme_font_size_override("font_size",16)
	copy.add_theme_color_override("font_color",Color("fff1cf"))
	lines.add_child(copy)
	arrow.texture=preload("res://assets/ui/village-guidance/guide-next.svg")
	arrow.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	arrow.mouse_filter=MOUSE_FILTER_IGNORE
	arrow.size=Vector2(28,28)
	add_child(arrow)
	hide()

func charge() -> float:
	if is_instance_valid(field.chapter_story_battle):return float(field.chapter_story_battle.units[0].sp)
	return float(field.rules.charges[0])

func _process(delta: float) -> void:
	age+=delta
	if bool(field.app.model.state.get(RECEIPT,false)):
		hide();return
	var hud: Control
	if is_instance_valid(field.chapter_story_battle):hud=field.chapter_story_battle.huds[0]
	elif not field.party_cards.is_empty():hud=field.party_cards[0].hud
	if not is_instance_valid(hud):hide();return
	if watched!=hud:
		watched=hud
		hud.requested.connect(_requested)
	previous_sp=charge()
	visible=field.running and not field.result_shown and not field.app.modal and not is_instance_valid(field.exit_popup) and field.app.application_active
	if not visible:return
	heading.text="전투 조작 안내"
	copy.text="평타는 자동으로 공격해요.\n구슬 2개가 차면\n한결 초상화를 눌러 보세요.\n구슬이 다시 차면 또 써요."
	if not hud.portrait_button.disabled:
		heading.text="구슬 2개가 찼어요!"
		copy.text="한결 초상화를 눌러 보세요.\n평타는 자동으로 공격해요.\n구슬이 다시 차면 또 써요."
	var rect:Rect2=get_global_transform().affine_inverse()*hud.portrait_button.get_global_rect()
	var width:=minf(260.0,field.size.x*.32)
	copy.custom_minimum_size.x=width-32.0
	panel.size=Vector2(width,0)
	panel.position=Vector2(clampf(rect.position.x-width-40.0,46.0,maxf(46.0,field.size.x-width-46.0)),clampf(rect.end.y+24.0,145.0,maxf(145.0,field.size.y-panel.size.y-46.0)))
	arrow.position=Vector2(rect.position.x-34.0+sin(age*3.0)*3.0,rect.get_center().y-14.0)

func _requested(action: String) -> void:
	if bool(field.app.model.state.get(RECEIPT,false)):return
	if action!="skill" or charge()>previous_sp-1.99:return
	var next:Dictionary=field.app.model.state.duplicate(true)
	next[RECEIPT]=true
	if field.app.model.commit(next):hide()
