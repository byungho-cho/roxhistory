extends Control
## Owned by the pause overlay; advances once per real display frame, never battle speed.
signal finished
signal canceled
var age := 0.0
var active := true
var last_tick_usec := 0
var caption: Label
var progress: ProgressBar
var cancel_button: Button

func _ready() -> void:
	last_tick_usec=Time.get_ticks_usec()
	mouse_filter=Control.MOUSE_FILTER_STOP
	caption=Label.new()
	var font:=FontVariation.new()
	font.base_font=preload("res://assets/fonts/NotoSansKR.ttf")
	font.variation_opentype={0x77676874:700.}
	caption.add_theme_font_override("font",font)
	caption.add_theme_font_size_override("font_size",24)
	caption.add_theme_color_override("font_color",Color("fff0ca"))
	caption.add_theme_color_override("font_outline_color",Color.BLACK)
	caption.add_theme_constant_override("outline_size",2)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.size=Vector2(440,48)
	caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	progress=ProgressBar.new()
	progress.position=Vector2(77,55)
	progress.size=Vector2(286,6)
	progress.max_value=3.0
	progress.show_percentage=false
	progress.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var track:=StyleBoxFlat.new()
	track.bg_color=Color("211d17")
	track.set_corner_radius_all(3)
	progress.add_theme_stylebox_override("background",track)
	var fill:=StyleBoxFlat.new()
	fill.bg_color=Color("BE4E25")
	fill.set_corner_radius_all(3)
	progress.add_theme_stylebox_override("fill",fill)
	add_child(progress)
	progress.size=Vector2(286,6)
	cancel_button=Button.new()
	cancel_button.text="눌러서 취소"
	cancel_button.position=Vector2(77,82)
	cancel_button.size=Vector2(286,48)
	cancel_button.add_theme_font_override("font",font)
	cancel_button.add_theme_font_size_override("font_size",21)
	for state in ["font_color","font_hover_color","font_pressed_color"]:cancel_button.add_theme_color_override(state,Color("fff0ca"))
	for state in ["normal","hover","pressed","focus"]:cancel_button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	cancel_button.pressed.connect(func():
		cancel()
		canceled.emit())
	add_child(cancel_button)
	advance(0.)

func cancel() -> void:
	active=false

func tick() -> void:
	var now:=Time.get_ticks_usec()
	var delta:=maxf(0.,float(now-last_tick_usec)/1000000.)
	last_tick_usec=now
	advance(delta)

func advance(delta:float) -> void:
	if not active:return
	age+=maxf(0.,delta)
	caption.text="%d초 후 전투 종료"%maxi(1,ceili(3.-age))
	progress.value=maxf(0.,3.-age)
	if age>=3.:
		active=false
		finished.emit()
