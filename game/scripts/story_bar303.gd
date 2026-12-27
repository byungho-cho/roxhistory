extends Control

const Layout=preload("res://scripts/runtime_viewport_layout.gd")
# All dimensions are in the 1280 x 720 design space. Keep the entire 84-high hit box on screen.
const MIN_BOTTOM_PX := 60.0
const MARK_RADIUS := 4.2
const CAPTION_GAP := 48.0
const SKIP_MARGIN := 46.0
const LINE_Y := 30.0

static func screen_bounds(view:Vector2)->Rect2:
	return Layout.startup_controls_rect(view)

static func picture_rect(view:Vector2,source:=Vector2(1280,720),centered:=false)->Rect2:
	# Only controls need to avoid the camera cutout.
	var bounds:=Layout.content_rect(view)
	var extent:=source*minf(bounds.size.x/source.x,bounds.size.y/source.y)
	if centered:
		return Rect2(bounds.get_center()-extent*.5,extent)
	# The subtitles and sources are part of the movie. Keep their original distance from its bottom edge.
	return Rect2(Vector2(bounds.get_center().x-extent.x*.5,bounds.end.y-extent.y),extent)

func caption_bottom()->float:
	return position.y+(LINE_Y-CAPTION_GAP)*scale.y

const GUIDE=preload("res://assets/ui/village-guidance/guide-next.svg")
const GOLD=Color("ffda87")
var fraction:=0.
var age:=0.
var reduced:=false
var pointer:=-1
var allow_seek:=false
var next_button:HoldArea
signal seek_to(value:float)

func setup(parent:Control,low:bool,action:Callable=Callable(),seekable:=false):
	name="StoryProgress303"
	reduced=low
	mouse_filter=MOUSE_FILTER_STOP
	allow_seek=seekable
	if seekable:
		mouse_default_cursor_shape=CURSOR_POINTING_HAND
		accessibility_name="재생 위치 이동"
	parent.add_child(self)
	if action.is_valid():
		next_button=HoldArea.new()
		next_button.enabled=true
		next_button.name="StoryNext"
		next_button.accessibility_name="다음 구간, 길게 눌러 2배속"
		next_button.released.connect(_release.bind(action))
		add_child(next_button)

signal refit_requested
var output_size:=Vector2i.ZERO

func fit(bounds:Rect2):
	if not bounds.has_area():return
	if is_inside_tree():output_size=get_window().size
	var factor=minf(bounds.size.x/1280.,bounds.size.y/720.)
	scale=Vector2.ONE*factor
	caption_line=bounds.position+Vector2(52.,59.)*factor
	if is_instance_valid(skip_button):
		skip_button.scale=scale
		skip_button.size=Vector2(204,104)
		var ink:=button_text_ink_bounds(skip_button,skip_button.get_theme_font("font"),skip_button.get_theme_font_size("font_size"))
		var safe:=bounds.grow(-SKIP_MARGIN*factor)
		# Compensate for the font’s transparent top row and baseline snapping.
		skip_button.position=Vector2(safe.end.x-ink.end.x*factor,safe.position.y-(ink.position.y+1.25)*factor)
		caption_line=Vector2(safe.position.x,safe.position.y+ink.size.y*.5*factor)
	size=Vector2(bounds.size.x/factor-180.,60.)
	# Include the diamond on scaled canvases.
	var pixels_per_unit:float = get_global_transform_with_canvas().y.length() / factor if is_inside_tree() else 1.0
	if is_inside_tree():pixels_per_unit *= get_window().size.y / maxf(1.,get_viewport_rect().size.y)
	var inset:float = MIN_BOTTOM_PX/maxf(.01,pixels_per_unit)+MARK_RADIUS*factor
	position=Vector2(bounds.position.x+64.*factor,bounds.end.y-inset-LINE_Y*factor)
	if next_button:
		fit_next(next_button)

func fit_next(button:Control):
	var local := button.get_parent_control().get_global_transform_with_canvas().affine_inverse() * get_global_transform_with_canvas()
	button.position=local * Vector2(size.x,-44)
	button.size=Vector2(116.,minf(148.,(get_parent_control().size.y-position.y)/scale.y+44.)) * local.get_scale()

func update_time(value:float,delta:float):
	fraction=clampf(value,0.,1.)
	age=fposmod(age+delta,1.35)
	queue_redraw()

func _has_point(point:Vector2)->bool:
	return Rect2(0,-44,size.x,148).has_point(point)

func _gui_input(event):
	if not allow_seek:
		accept_event()
		return
	var mouse=event is InputEventMouseButton or event is InputEventMouseMotion
	if not mouse and not (event is InputEventScreenTouch or event is InputEventScreenDrag):return
	var id=-2 if mouse else event.index
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.pressed and pointer==-1:pointer=id
		elif not event.pressed and pointer==id:
			pointer=-1
			if event.canceled:return
			seek_to.emit(clampf(event.position.x/size.x,0.,1.))
			return
	if pointer==id:
		fraction=clampf(event.position.x/size.x,0.,1.)
		queue_redraw()

func _draw():
	var a=Vector2(0,LINE_Y)
	var b=a+Vector2(size.x*fraction,0)
	draw_line(a,a+Vector2(size.x,0),Color("e4c48268"),1.3,true)
	draw_line(a,b,GOLD,2.,true)
	draw_colored_polygon(PackedVector2Array([b+Vector2.LEFT*MARK_RADIUS,b+Vector2.UP*MARK_RADIUS,b+Vector2.RIGHT*MARK_RADIUS,b+Vector2.DOWN*MARK_RADIUS]),GOLD)
	var fade=clampf((.80-age)/.18,0.,1.)
	var offset=0. if reduced else -3.+3.*smoothstep(0.,.62,age)*smoothstep(0.,1.,fade)
	for i in 2:
		var alpha=1. if reduced else .29+.71*clampf((age-i*.23)/.12,0.,1.)*fade
		var src=Rect2(GUIDE.get_size()*Vector2(i*.5,0),GUIDE.get_size()*Vector2(.5,1.))
		draw_texture_rect_region(GUIDE,Rect2(size.x+30.+offset+i*20,10,20,40),src,Color(2,3,5,alpha))

class HoldArea extends Control:
	signal released(tap: bool)
	const NONE := -2
	const MOUSE := -1
	var pointer := NONE
	var enabled := false
	var arrows: Control

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if enabled and event.pressed and not event.canceled and pointer == NONE:
				pointer = event.index
			accept_event()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if enabled and event.pressed and pointer == NONE:
				pointer = MOUSE
			accept_event()

	func _input(event: InputEvent) -> void:
		if pointer == NONE:
			return
		if event is InputEventScreenTouch and event.index == pointer and (event.canceled or not event.pressed):
			clear_hold(not event.canceled and _inside(event.position))
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and pointer == MOUSE and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			clear_hold(_inside(event.position))
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenDrag and event.index == pointer and not _inside(event.position):
			clear_hold()
		elif event is InputEventMouseMotion and pointer == MOUSE:
			if event.button_mask & MOUSE_BUTTON_MASK_LEFT == 0 or not _inside(event.position):
				clear_hold()

	func _inside(point: Vector2) -> bool:
		return Rect2(Vector2.ZERO, size).has_point(get_global_transform_with_canvas().affine_inverse() * point)

	func _notification(what: int) -> void:
		if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
			clear_hold()

	func clear_hold(tap := false) -> void:
		var was_pressed := pointer != NONE
		pointer = NONE
		if was_pressed:
			released.emit(tap)



signal speed_changed(rate:float)
var elapsed:=0.
var rate:=1.
var skip_button:Button
var dialog:Control
var host:Node
var closing_action:Callable
var freeze_action:Callable
var message:String
var caption_line:=Vector2.ZERO

func _process(dt):
	# A resolution-only change may leave the logical Control size unchanged.
	if output_size!=Vector2i.ZERO and output_size!=get_window().size:
		output_size=get_window().size
		refit_requested.emit()
	if next_button and next_button.pointer!=HoldArea.NONE:
		elapsed+=dt
		if elapsed>=.35 and rate==1. and pending_cut<0.:
			rate=2.
			speed_changed.emit(rate)

func _release(tap,action):
	var short_press=elapsed<.35
	elapsed=0.
	if rate!=1.:
		rate=1.
		speed_changed.emit(rate)
	if tap and short_press and not is_instance_valid(dialog) and action.is_valid():action.call()

func cancel_hold():
	if next_button:next_button.clear_hold()
	pointer=-1

# Each timeline uses -1 for normal playback and the pending cut (or duration) while reading.
const READ_SECONDS := 1.0
var read_left := 0.0
var pending_cut := -1.0:
	set(value):
		pending_cut=value
		read_left=READ_SECONDS if value>=0. else 0.

func read_elapsed(delta:float, surface:Control)->bool:
	if pending_cut<0. or pointer!=-1 or is_instance_valid(dialog):return false
	if surface.show_play or surface.pointer!=-1:return false
	if is_instance_valid(next_button) and next_button.pointer!=HoldArea.NONE:return false
	read_left-=delta
	return read_left<=0. or is_zero_approx(read_left)


static func read_frame(current:float,boundary:float,complete:float=-1.)->float:
	# Leave the transition out of the held frame on baked video tracks.
	var frame:=complete if complete>=0. else boundary-.72
	return maxf(current,minf(frame,boundary-.05))

static func next_cut(points:Array,at:float)->float:
	for point in points:
		if float(point)>at+.001:return float(point)
	return -1.

const OPENINGS={
 1:[3.75,10.,18.75,23.75,28.75,37.5,40.5,48.25,55.75,60.5,66.75,75.,79.75,88.75,92.75,99.5,110.,120.,131.,140.],
 2:[4.5,11.25,17.75,21.25,31.25,35.75,42.25,51.5,63.25,67.,73.25,78.25,88.25,96.25,105.],
 3:[4.5,8.5,12.75,17.75,30.25,36.25,40.75,55.,62.75,80.75,85.,93.,100.75,109.75,120.],
 4:[4.5,13.25,21.5,30.5,33.5,38.75,45.75,50.25,57.75,62.25,70.75,76.75,84.,90.25],
 5:[5.5,11.667,18.292,27.458,32.417,40.625,49.875,56.375,65.833,71.458,76.292,80.458,85.792,91.375,97.875,102.5],
 6:[5.5,13.25,21.25,33.25,40.25,51.25,58.25,65.75,73.75],
 7:[5.5,18.208,30.583,43.042,56.292],
 8:[5.5,12.917,25.25,38.417,45.167]}
const ENDINGS={
 1:[6.5,14.5],2:[5.5,10.5,23.,29.5,34.],3:[4.5,11.75,17.,31.],4:[8.,13.75,20.5,26.75,33.25,41.75],
 5:[7.75,14.25,19.75,24.,28.75],6:[10.,17.5,35.],7:[12.958,20.708,35.292],8:[12.458,20.792,28.167,41.792]}

static func button_text_ink_bounds(button:Button,font:Font,px:int)->Rect2:
	var width:=font.get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var start:=Vector2(button.size.x-width,(button.size.y-font.get_height(px))*.5+font.get_ascent(px))
	var box:=Rect2()
	var has_ink:=false
	var cursor:=0.0
	for character in button.text:
		var rid:RID=font.get_rids()[0]
		var ts:=TextServerManager.get_primary_interface()
		var index:int=ts.font_get_glyph_index(rid,px,character.unicode_at(0),0)
		ts.font_render_glyph(rid,Vector2i(px,0),index)
		var glyph:=Rect2(start+Vector2(cursor,0)+ts.font_get_glyph_offset(rid,Vector2i(px,0),index),ts.font_get_glyph_size(rid,Vector2i(px,0),index))
		if glyph.has_area():box=glyph if not has_ink else box.merge(glyph);has_ink=true
		cursor+=font.get_char_size(character.unicode_at(0),px).x
	return box if has_ink else Rect2(start-Vector2(0,font.get_ascent(px)),Vector2(width,font.get_height(px)))

func add_skip(app:Node,close:Callable,freeze:Callable,detail:String):
	host=app
	closing_action=close
	freeze_action=freeze
	message=detail
	skip_button=DemoButton.new()
	skip_button.name="StorySkip"
	skip_button.text="건너뛰기"
	skip_button.add_theme_font_override("font",FigmaArt.BODY)
	skip_button.flat=true

	skip_button.alignment=HORIZONTAL_ALIGNMENT_RIGHT
	for state in ["normal","hover","pressed","disabled","focus"]:
		skip_button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	skip_button.focus_mode=Control.FOCUS_NONE
	skip_button.add_theme_font_size_override("font_size",26)
	skip_button.add_theme_color_override("font_color",Color("fff3d5"))
	skip_button.add_theme_color_override("font_outline_color",Color("211708"))
	skip_button.add_theme_constant_override("outline_size",6)
	get_parent().add_child(skip_button)
	skip_button.set_meta("prompt_still",true)
	skip_button.set_process(false)
	skip_button.pressed.connect(ask_skip)
	fit(screen_bounds(get_parent_control().size))

func ask_skip():
	if is_instance_valid(dialog) or not closing_action.is_valid():return
	cancel_hold()
	dialog=Control.new()
	dialog.name="ConfirmFilmSkip"
	dialog.z_index=100
	dialog.mouse_filter=MOUSE_FILTER_STOP
	get_parent().add_child(dialog)
	dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	freeze_action.call(true)
	var shade=ColorRect.new()
	shade.name="ModalBackdrop"
	dialog.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.audio.cue("prompt_page")
	preload("res://scripts/story_dialog.gd").new().open(host,"cinema","영상을 건너뛸까요?",message,[
		{"text":"계속 보기","action":answer.bind(false)},
		{"text":"건너뛰기","action":answer.bind(true)}],answer.bind(false),dialog)

func answer(yes:bool):
	if not is_instance_valid(dialog):return
	dialog.hide()
	dialog.queue_free()
	dialog=null
	freeze_action.call(false)
	if yes and closing_action.is_valid():closing_action.call()
