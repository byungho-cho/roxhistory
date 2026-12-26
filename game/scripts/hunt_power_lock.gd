extends Control
const Trim=preload("res://scripts/popup_trim.gd")

const ViewportLayout := preload("res://scripts/runtime_viewport_layout.gd")
const Automation := preload("res://scripts/hunt_automation.gd")
const AssetPath := "res://assets/ui/hunt-lock/"
const Field=preload("res://scripts/field_skin.gd")
const GrainArt := preload("res://assets/ui/resource-bars/corn.png")
const Gold := Color("edc27a")
const White := Color("edf0f2")
const Gray := Color("a8adb5")
const Red := Color("ff7068")
const PanelSize := Vector2(540, 449)
const TrackSize := Vector2(286, 47)
const HandleSize := 37.0
const HandleInset := 5.0
const NoPointer := -2

class LockButton extends DemoButton:
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch and event.canceled:
			clear()
			accept_event()
			return
		super._gui_input(event)

var app
var configuring := false
var locked := false
var selected_mode := Automation.Mode.ADVANCE
var count := 3
var stage_key := ""

var _shade: ColorRect
var _surface: Control
var _settings: Control
var _sleep: Control
var _panels: Array[Panel] = []
var _headings: Array[Label] = []
var _mode_icons: Array[Button] = []
var _detail: Control
var _count_label: Label
var _chance:Label
var _daily_label: Label
var _grain_label: Label
var _minus: Button
var _plus: Button
var _confirm: Button
var _confirm_plate: Panel
var _balance:Label
var _stage_label: Label
var _status_label: Label
var _status_badge: Panel
var _track: TextureRect
var _handle: TextureRect
var _pointer := NoPointer
var _drag_start := 0.0
var _progress := 0.0
var _textures: Dictionary = {}


func _ready() -> void:
	name = "HuntPowerLock"
	mouse_filter = MOUSE_FILTER_STOP
	hide()
	_shade = ColorRect.new()
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_surface = _group(self, Vector2.ZERO)
	_build_settings()
	_build_sleep()
	resized.connect(_layout)
	_layout()


func open_settings(key: String) -> void:
	stage_key = key
	var plans: Dictionary = app.model.state.get("hunt_auto_settings", {})
	var plan: Dictionary = plans.get(key, {})
	selected_mode = int(plan.get("mode", Automation.Mode.ADVANCE))
	count = clampi(int(plan.get("count", 3)), 1, Automation.MAX_RUNS)
	configuring = true
	_shade.color = Color("020c1b9e")
	_settings.show()
	_sleep.hide()
	show()
	_refresh_settings()


func close_settings() -> void:
	configuring = false
	hide()


func show_lock() -> void:
	configuring = false
	locked = true
	_settings.hide()
	_sleep.show()
	_shade.color = Color(0.026, 0.028, 0.036, 0.88)
	cancel_drag()
	show()


func hide_lock() -> void:
	locked = false
	configuring = false
	cancel_drag()
	hide()


func present_status(status: String, stage_text: String) -> void:
	if _stage_label.text != stage_text:
		_stage_label.text = stage_text
	if _status_label.text != status:
		_status_label.text = status
		_status_label.add_theme_color_override("font_color", Red if status == "곡식이 부족합니다." else Color("bec4ca"))
		var badge_width := 150.0 if status.length() <= 14 else 265.0
		_status_badge.position.x = -badge_width * .5
		_status_badge.size.x = badge_width
		_status_label.size.x = badge_width - 6.0


func cancel_drag() -> void:
	_pointer = NoPointer
	_update_handle(0.0)


func _layout() -> void:
	var safe := ViewportLayout.startup_controls_rect(size)
	var fit := maxf(0.1, minf(safe.size.x / 960.0, safe.size.y / 540.0))
	_surface.position = safe.get_center()
	_surface.scale = Vector2.ONE * fit
	if locked: cancel_drag()


func _build_settings() -> void:
	_settings = _group(_surface, -PanelSize * 0.5)
	var font := FontVariation.new()
	font.base_font = preload("res://assets/fonts/NotoSansKR.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700.0}
	_settings.theme = Theme.new()
	_settings.theme.default_font = font
	var plate:=Field.metal(_settings,Rect2(Vector2.ZERO,PanelSize),1.,66.)
	_label(plate,"자동사냥",Rect2(0,8,540,51),24,Field.WHITE,true)
	var close:=_button(plate,"CloseHuntPowerSettings",Rect2(504,-15,52,52),close_settings)
	close.accessibility_name="닫기"
	Field.cross(close,21.)
	for i in 2:
		var tile:=_panel(plate,Rect2(24+i*252,82,240,108),Field.NAVY,Field.STEEL,10)
		var key:String=["HuntAutoAdvance","HuntAutoRepeat"][i]
		var b:=_button(tile,key,Rect2(0,0,240,108),_select.bind(i))
		var title:String=["자동 진행","자동 반복"][i]
		var desc:String=["승리하면 다음 단계로","현재 단계에서 반복"][i]
		b.accessibility_name=title+" "+desc
		_headings.append(_label(b,title,Rect2(70,16,130,39),20,Gold))
		_label(b,desc,Rect2(8,58,224,36),15,Field.SILVER,true)
		_mode_icons.append(b)
		_panels.append(tile)
		b.draw.connect(func():draw_mode(b,i))
	_detail=_group(plate,Vector2(24,204))
	_label(_detail,"사냥 횟수",Rect2(6,0,141,46),18,Field.WHITE)
	_minus=_button(_detail,"HuntCountMinus",Rect2(286,0,53,46),_change_count.bind(-1))
	_plus=_button(_detail,"HuntCountPlus",Rect2(435,0,53,46),_change_count.bind(1))
	for button in [_minus,_plus]:
		button.accessibility_name="횟수 줄이기" if button==_minus else "횟수 늘리기"
		button.draw.connect(func():
			var mid:Vector2=button.size*.5
			var c:=Color("62778e") if button.disabled else Field.ICE
			button.draw_circle(mid,19.,Color("203853"),true,-1,true)
			button.draw_arc(mid,18.,0.,TAU,60,c,1.25,true)
			button.draw_line(mid-Vector2(8,0),mid+Vector2(8,0),c,2.3,true)
			if button==_plus:button.draw_line(mid-Vector2(0,8),mid+Vector2(0,8),c,2.3,true))
	_count_label=_label(_detail,"",Rect2(340,0,94,46),21,Field.WHITE,true)
	_count_label.name="HuntRequestedCount"
	var stats:=_panel(_detail,Rect2(0,61,492,54),Color("091a30"),Color("47607d"),8)
	_daily_label=_label(stats,"",Rect2(16,0,172,54),15,White)
	_daily_label.name="HuntDailyCount"
	_art(stats,GrainArt,Rect2(185,14,28,26))
	_grain_label=_label(stats,"",Rect2(221,0,108,54),15,Gold)
	_grain_label.name="HuntExpectedGrain"
	_balance=_label(stats,"",Rect2(319,0,155,54),15,Field.SILVER)
	_balance.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	_chance=_label(plate,"",Rect2(16,320,508,24),15,Gold,true)
	_label(plate,"별 기록과 숙련도는 수동 전투에서만 올라요",Rect2(12,344,516,24),13,Field.SILVER,true)
	_confirm_plate=_gradient_panel(plate,Rect2(24,373,492,51),PackedColorArray([Color("ffe4a1"),Color("e4ad51"),Color("bd8335")]),PackedFloat32Array([0,.64,1]),Color("ffe0a0"),10)
	_confirm=_button(plate,"ConfirmHuntPowerLock",Rect2(24,373,492,51),_confirm_settings)
	_confirm.add_theme_font_size_override("font_size",18)
	for st in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:_confirm.add_theme_color_override(st,Color("37200d"))
	_confirm_plate.hide()
	Trim.face(_confirm,"gold")

func draw_mode(b:Button,i:int):
	var on:=selected_mode==i
	var c:=Field.GOLD if on else Field.STEEL
	var mid:=Vector2(42,35)
	if i==0:
		for j in [-6,6]:
			b.draw_polyline(PackedVector2Array([mid+Vector2(j-4,-10),mid+Vector2(j+5,0),mid+Vector2(j-4,10)]),c,3.,true)
	else:
		b.draw_arc(mid,12,-1.65,3.53,48,c,2.7,true)
		b.draw_polyline(PackedVector2Array([mid+Vector2(-5,-18),mid+Vector2(2,-12),mid+Vector2(-5,-6)]),c,2.6,true)
	var pt:=Vector2(211,30)
	b.draw_circle(pt,11,Field.GOLD if on else Field.NAVY,true,-1,true)
	b.draw_arc(pt,11,0,TAU,36,c,1.4,true)
	if on:b.draw_polyline(PackedVector2Array([pt+Vector2(-6,0),pt+Vector2(-2,4),pt+Vector2(6,-5)]),Field.NAVY,2.4,true)


func _build_sleep() -> void:
	_sleep = _group(_surface, Vector2.ZERO)
	_art(_sleep, _texture("lock-screen-seal"), Rect2(-75, -185, 150, 150))
	_label(_sleep, "화면 잠금", Rect2(-165, -36, 330, 30), 24, Color("f4f4f6"), true)
	_status_badge = _panel(_sleep, Rect2(-75, -5, 150, 21), Color("bec4ca22"), Color.TRANSPARENT, 10)
	_status_label = _label(_status_badge, "", Rect2(3, 0, 144, 21), 10, Color("bec4ca"), true)
	_stage_label = _label(_sleep, "", Rect2(-160, 25, 320, 22), 14, Gray, true)
	_track = _art(_sleep, _texture("unlock-track"), Rect2(-143, 67, TrackSize.x, TrackSize.y))
	_track.name = "HuntUnlockTrack"
	_label(_track, "밀어서 잠금 해제  ›", Rect2(40, 0, 236, 47), 15, Color("f4f4f6"), true)
	_handle = _art(_track, _texture("unlock-handle"), Rect2(HandleInset, HandleInset, HandleSize, HandleSize))
	_handle.name = "HuntUnlockHandle"


func _select(mode: int) -> void:
	if selected_mode!=mode:app.audio.cue("ui")
	selected_mode = mode
	_refresh_settings()


func _change_count(change: int) -> void:
	app.audio.cue("ui")
	count = clampi(count + change, 1, Automation.MAX_RUNS)
	_refresh_settings()


func _refresh_settings() -> void:
	var mastery=preload("res://scripts/auto_mastery158.gd")
	var n:int=preload("res://scripts/hunt_chapter_one_catalog.gd").ALL_KEYS.find(stage_key)+1
	var tier:int=mastery.effective(app.model.state,n)
	_chance.text="일반 스킬 자동 사용" if not tier else "AUTO Lv.%d  ·  성공 %d%%  ·  고기 %s  ·  %d초"%[tier,mastery.odds(n,tier),mastery.PAYOUT_TEXT[tier],mastery.duration(n,tier)]
	for i in _panels.size():
		var active:=i==selected_mode
		_panels[i].add_theme_stylebox_override("panel",Field.V.plate(Color("284365") if active else Color("142940"),Field.GOLD if active else Color("45617c"),10))
		_headings[i].add_theme_color_override("font_color",Field.GOLD if active else Field.SILVER)
		_mode_icons[i].queue_redraw()

	var available := int(app.model.state.get("grain", 0))
	var required := count * Automation.ENTRY_GRAIN
	var shortage := available < required
	var daily := Automation.remaining_today(app.model.state, stage_key)
	_count_label.text = "%d회" % count
	_daily_label.text="오늘 남은 횟수  %d회"%daily
	_grain_label.text="필요  %d"%required
	_balance.text="보유  %d"%available
	_balance.add_theme_font_size_override("font_size",13 if available>99999999 else 15)
	_grain_label.add_theme_color_override("font_color",Red if shortage else Gold)
	_minus.disabled=count==1
	_plus.disabled=count>=mini(daily,mini(Automation.MAX_RUNS,available / Automation.ENTRY_GRAIN))
	_confirm.disabled=shortage or count>daily
	_confirm.text="오늘 횟수 소진" if daily<=0 else "남은 횟수 초과" if count>daily else "곡식 %d개 부족"%(required-available) if shortage else ("자동 진행" if selected_mode==0 else "자동 반복")+("  ·  %d회 시작" if tier>0 else "  ·  %d회 설정")%count
	_confirm_plate.modulate.a=.15 if _confirm.disabled else 1.
	_confirm.accessibility_name=_confirm.text
	_minus.queue_redraw()
	_plus.queue_redraw()


func _confirm_settings() -> void:
	_refresh_settings()
	if not _confirm.disabled:
		app.begin_hunt_power_lock(selected_mode, count)


func _input(event: InputEvent) -> void:
	if not locked:
		return
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventGesture or event.is_action("ui_cancel") or event.is_action("ui_accept"):
		get_viewport().set_input_as_handled()
	if not app.application_active:
		cancel_drag()
		return
	if event is InputEventScreenTouch:
		_press(event.index, event.position, event.pressed, event.canceled)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_press(-1, event.position, event.pressed, event.canceled)
	elif event is InputEventMouseMotion:
		_drag(-1, event.position)


func _press(pointer: int, at: Vector2, down: bool, cancelled: bool) -> void:
	if down:
		var handle_hit := _handle.get_global_rect().grow(6.0 * _surface.scale.x)
		if _pointer == NoPointer and not cancelled and handle_hit.has_point(at):
			_pointer = pointer
			_drag_start = at.x
		return
	if pointer != _pointer:
		return
	if not cancelled:
		_drag(pointer, at)
	var complete := not cancelled and _progress >= .98
	cancel_drag()
	if complete:
		app.unlock_hunt_power_lock()


func _drag(pointer: int, at: Vector2) -> void:
	if pointer != _pointer:
		return
	var track_hit := _track.get_global_rect().grow(20.0 * _surface.scale.x)
	if at.y < track_hit.position.y or at.y > track_hit.end.y:
		cancel_drag()
		return
	_update_handle((at.x - _drag_start) / (_handle_travel() * _surface.scale.x))


func _handle_travel() -> float:
	return TrackSize.x - 2.0 * HandleInset - HandleSize


func _update_handle(value: float) -> void:
	_progress = clampf(value, 0.0, 1.0)
	_handle.position.x = HandleInset + _handle_travel() * _progress


func _texture(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = load(AssetPath + id + ".png")
	return _textures[id]


func _group(parent: Control, at: Vector2) -> Control:
	var node := Control.new()
	node.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(node)
	node.position = at
	return node


func _art(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.texture = texture
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	return node


func _label(parent: Control, copy: String, rect: Rect2, font_size: int, color: Color, centered := false) -> Label:
	var node := Label.new()
	node.text = copy
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered:
		node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	return node


func _button(parent: Control, id: String, rect: Rect2, action: Callable) -> Button:
	var node := LockButton.new()
	node.name = id
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		node.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	node.pressed.connect(action)
	return node


func _style(fill: Color, edge: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style


func _panel(parent: Control, rect: Rect2, fill: Color, edge: Color, radius: int) -> Panel:
	var node := Panel.new()
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("panel", _style(fill, edge, radius))
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	return node

func _gradient_panel(parent: Control, rect: Rect2, colors: PackedColorArray, offsets: PackedFloat32Array, edge: Color, radius: int) -> Panel:
	var wrapper := _panel(parent, rect, Color.TRANSPARENT, Color.TRANSPARENT, radius)
	var mask := _panel(wrapper, Rect2(Vector2.ZERO, rect.size), Color.WHITE, Color.TRANSPARENT, radius)
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var texture := GradientTexture2D.new()
	texture.gradient = Gradient.new()
	texture.gradient.colors = colors
	texture.gradient.offsets = offsets
	texture.fill_from = Vector2(.5, 0)
	texture.fill_to = Vector2(.5, 1)
	var fill := _art(mask, texture, Rect2(Vector2.ZERO, rect.size))
	fill.stretch_mode = TextureRect.STRETCH_SCALE
	_panel(wrapper, Rect2(Vector2.ZERO, rect.size), Color.TRANSPARENT, edge, radius)
	return wrapper
