extends Control

const GUIDE=preload("res://assets/ui/village-guidance/guide-next.svg")
const GOLD=Color("ffda87")
var fraction:=0.
var age:=0.
var reduced:=false
var pointer:=-1
var next_button:Button
signal seek_to(value:float)

func setup(parent:Control,low:bool,action:Callable=Callable(),seekable:=false):
	name="StoryProgress303"
	reduced=low
	mouse_filter=MOUSE_FILTER_STOP if seekable else MOUSE_FILTER_IGNORE
	if seekable:
		mouse_default_cursor_shape=CURSOR_POINTING_HAND
		accessibility_name="재생 위치 이동"
	parent.add_child(self)
	if action.is_valid():
		next_button=DemoButton.new()
		next_button.set_meta("prompt_still",true)
		next_button.name="StoryNext"
		next_button.flat=true
		next_button.accessibility_name="마지막 장면 또는 다음 화면"
		for key in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
			next_button.add_theme_stylebox_override(key,StyleBoxEmpty.new())
		next_button.pressed.connect(action)
		add_child(next_button)

func fit(bounds:Rect2):
	if not bounds.has_area():return
	var factor=minf(bounds.size.x/1280.,bounds.size.y/720.)
	scale=Vector2.ONE*factor
	size=Vector2(bounds.size.x/factor-180.,60.)
	position=Vector2(bounds.position.x+64.*factor,bounds.end.y-94.*factor)
	if next_button:
		next_button.position=Vector2(size.x+2,-12)
		next_button.size=Vector2(96,84)

func update_time(value:float,delta:float):
	fraction=clampf(value,0.,1.)
	age=fposmod(age+delta,1.35)
	queue_redraw()

func _gui_input(event):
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
	var a=Vector2(0,30)
	var b=a+Vector2(size.x*fraction,0)
	draw_line(a,a+Vector2(size.x,0),Color("e4c48268"),1.3,true)
	draw_line(a,b,GOLD,2.,true)
	draw_colored_polygon(PackedVector2Array([b+Vector2.LEFT*4.2,b+Vector2.UP*4.2,b+Vector2.RIGHT*4.2,b+Vector2.DOWN*4.2]),GOLD)
	var fade=clampf((.80-age)/.18,0.,1.)
	var offset=0. if reduced else -3.+3.*smoothstep(0.,.62,age)*smoothstep(0.,1.,fade)
	for i in 2:
		var alpha=1. if reduced else .29+.71*clampf((age-i*.23)/.12,0.,1.)*fade
		var src=Rect2(GUIDE.get_size()*Vector2(i*.5,0),GUIDE.get_size()*Vector2(.5,1.))
		draw_texture_rect_region(GUIDE,Rect2(size.x+30.+offset+i*20,10,20,40),src,Color(2,3,5,alpha))
