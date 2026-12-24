extends DemoButton
# Gold-rimmed playback controls. The visual medallion sits inside the touch target.
var skip_icon:=false
var resume_icon:=false
var quiet:Tween

func configure(key:String,callback:Callable):
	name=key
	skip_icon=key=="Skip"
	set_meta("prompt_still",true)
	accessibility_name="건너뛰기" if skip_icon else "일시정지"
	focus_mode=Control.FOCUS_ALL
	text=""
	for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	pressed.connect(callback)
	for sig in [mouse_entered,mouse_exited,focus_entered,focus_exited,button_up,button_down,resized]:
		sig.connect(queue_redraw)
	mouse_entered.connect(wake)
	mouse_exited.connect(fade)
	focus_entered.connect(wake)
	focus_exited.connect(fade)
	prompt_contact.connect(wake)
	button_down.connect(wake)
	button_up.connect(fade)
	fade()

func wake():
	if quiet and quiet.is_valid():quiet.kill()
	modulate.a=1.
	queue_redraw()

func fade():
	wake()
	if resume_icon or has_focus() or is_hovered():return
	quiet=create_tween()
	quiet.tween_interval(1.9)
	quiet.tween_property(self,"modulate:a",.71,.52)

func set_paused(value:bool):
	resume_icon=not skip_icon and value
	if not skip_icon:accessibility_name="재생" if value else "일시정지"
	if value:wake()
	else:fade()

func _gui_input(event:InputEvent):
	if event is InputEventScreenTouch and event.canceled and event.index==finger:
		clear()
		fade()
		accept_event()
		return
	super._gui_input(event)
	queue_redraw()

func _draw():
	var down=is_pressed() or finger>=0
	var over=is_hovered() or has_focus()
	var lit=resume_icon or down
	var s=size.x/76.*(.92 if down else 1.)
	draw_set_transform(size*.5,0.,Vector2.ONE*s)
	var q=Vector2.ZERO
	var gold=Color("f8d991")
	var ink=Color("fff1c8") if not lit else Color("3e2511")
	draw_circle(Vector2(0,2),28.,Color("030e1685"),true,-1,true)
	draw_circle(q,26.5,Color("ecc078") if lit else Color("112932ed") if over else Color("051a23d8"),true,-1,true)
	draw_arc(q,26.,0.,TAU,80,Color("c09353"),1.55,true)
	draw_arc(q,26.,-2.9,-.32,40,Color("ffebad"),1.6,true)
	draw_arc(q,23.1,0.,TAU,72,Color("97683795") if lit else Color("ffe6ab59"),.9,true)
	if has_focus():draw_arc(q,30.,0.,TAU,80,gold,1.8,true)
	if skip_icon or resume_icon:
		var off=-3.5 if skip_icon else 1.
		var p=PackedVector2Array([Vector2(-7.1+off,-9.6),Vector2(-5.1+off,-10.6),Vector2(9.8+off,-1.15),Vector2(9.8+off,1.15),Vector2(-5.1+off,10.6),Vector2(-7.1+off,9.6)])
		draw_colored_polygon(p,ink)
		p.append(p[0])
		draw_polyline(p,ink,.9,true)
		if skip_icon:draw_line(Vector2(10,-10.8),Vector2(10,10.8),ink,4.,true)
	else:
		for x in [-5.4,5.4]:
			draw_line(Vector2(x,-10.6),Vector2(x,10.6),ink,5.9,true)

static func arrange(pause_key,skip_key,rect:Rect2,lower:bool):
	var k=minf(rect.size.x/1280.,rect.size.y/720.)
	var side=clampf(76.*k,48.,maxf(48.,rect.size.x*.23))
	var top=rect.position.y+(90. if lower else 36.)*k
	var right=rect.end.x-35.*k
	for b in [pause_key,skip_key]:
		b.size=Vector2.ONE*side
		b.position=Vector2(right-(side if b==skip_key else side*2.+k*5.),top).round()
