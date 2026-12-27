extends Node2D

# Independent input cue. No hit tests or combat state live in this layer.
static var clips := {}
var note := AudioStreamPlayer.new()
var metal := AudioStreamPlayer.new()
var slam := AudioStreamPlayer.new()
var front := ColorRect.new()
var light := ShaderMaterial.new()
var released := -1.0
var axis := Vector2.RIGHT
var target_pos := Vector2.ZERO
var last_note := -1
var lead := -1.0
var grade := 0
var heavy := true
var burst := -1.0
var now := 0.0
var field := Node2D.new()
var radius := 46.0
var duck_db := 0.0
var saved_db := 0.0
var wrote_db := 0.0
var mix_clock := 0.0

static func tone(impact: bool) -> AudioStreamWAV:
	if clips.has(impact): return clips[impact]
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 24000
	var count := 12480 if impact else 6000
	var pcm := PackedByteArray()
	pcm.resize(2*count)
	for i in count:
		var t := float(i)/wav.mix_rate
		var w := t*TAU
		var x: float
		if impact:
			x = .51*sin(w*94.+5.3*(1.-exp(-63.*t)))*exp(-14.*t)
			x += .24*sin(w*194.+1.6*(1.-exp(-72.*t)))*exp(-18.*t)
			x += (.165*sin(558.*w)+.089*sin(839.*w)+.06*sin(1442.*w))*exp(-9.5*t)
		else:
			x = (.46*sin(836.*w)+.23*sin(1253.*w)+.13*sin(2088.*w))*exp(-21.*t)
			x += .14*sin(1670.*w)*exp(-32.*t)
		x *= smoothstep(0.,.003,t)*smoothstep(0.,520.,float(count-i))
		pcm.encode_s16(i*2,roundi(clampf(x,-1.,1.)*32760.))
	wav.data = pcm
	clips[impact] = wav
	return wav

func setup(b: Node, hud: Node) -> void:
	hud.add_child(self)
	z_index = 11
	field.z_index = 600
	b.add_child(field)
	field.draw.connect(_paint_contact)
	front.position = Vector2(-460,-256)
	front.size = Vector2(920,512)
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.shader = preload("res://scripts/parry158.gdshader")
	front.material = light
	field.add_child(front)
	note.stream = tone(false)
	metal.stream = preload("res://scripts/parry158_block.res")
	slam.stream = preload("res://scripts/parry158_rupture.res")
	note.volume_db = -14.
	metal.volume_db = -6.0
	slam.volume_db = -7.5
	for a in [note,metal,slam]:
		a.bus = &"Combat"
		add_child(a)
	field.hide()
	hide()

# Only touch BGM during the cue. If settings took ownership, never restore a stale gain.
func _mix(db: float) -> void:
	var bus := AudioServer.get_bus_index(&"BGM")
	if bus < 0: return
	var cur := AudioServer.get_bus_volume_db(bus)
	if duck_db != 0. and absf(cur-wrote_db) > .01:
		duck_db = 0.
		return
	if is_equal_approx(duck_db, db): return
	if duck_db == 0.: saved_db = cur
	duck_db = db
	wrote_db = saved_db + db
	AudioServer.set_bus_volume_db(bus,wrote_db)

func _exit_tree() -> void:
	_mix(0.)

func strike(point: Vector2, clock: float, sound: bool, fx: int, direction := Vector2.RIGHT, armored := true) -> void:
	heavy=armored
	field.scale=Vector2.ONE*(1. if heavy else .64)
	metal.volume_db=-6. if heavy else -8.5
	slam.volume_db=-7.5 if heavy else -12.
	released = -1.
	axis = direction if direction.length_squared() > .01 else Vector2.RIGHT
	light.set_shader_parameter("aim",axis)
	light.set_shader_parameter("intensity",(1.0 if fx==0 else .64)*(1. if heavy else .68))
	burst = clock
	now = clock
	field.position = point
	grade = fx
	if sound: metal.play()

func shatter(point: Vector2, clock: float, sound: bool) -> void:
	if burst < 0. or released >= 0.: return
	released = clock
	target_pos = (point - field.position)/field.scale
	light.set_shader_parameter("target",target_pos)
	if sound: slam.play()

func sync(b, left: float, serial: int, can_tap: bool, active: bool) -> void:
	now = b.input_seconds
	var stopped: bool = b.input_paused or b.ended or b.story_controls_locked()
	var sound: bool = not stopped and b.hud_sound_enabled
	if not sound:
		note.stop()
		metal.stop()
		slam.stop()
	var pre := clampf(.46 * float(b.hud_charge_rate),.46,1.)
	lead = (left-b.URAM_GUARD_EARLIEST)/pre
	visible = not stopped and can_tap and lead>0. and lead<=1.
	if visible:
		var r: Rect2 = b.huds[1].portrait_button.get_rect()
		position = r.get_center()
		radius = r.size.x*.5
		queue_redraw()
	if active and can_tap and serial != last_note and not stopped:
		last_note = serial
		if sound: note.play()
	var dt := clampf(now-mix_clock,0.,.10)
	mix_clock = now
	if stopped or not sound: _mix(0.)
	elif burst>=0. and now-burst<.54: _mix(move_toward(duck_db,-4.5 if heavy else -2.8,dt*80.))
	elif visible or active: _mix(move_toward(duck_db,-3.6,dt*34.))
	elif duck_db != 0.: _mix(move_toward(duck_db,0.,dt*13.))
	var age := now-burst
	var echo := now-released if released>=0. else -1.
	field.visible = not stopped and grade<2 and burst>=0. and age>=0. and (age<.55 or (echo>=0. and echo<.76))
	if field.visible:
		light.set_shader_parameter("age",age)
		light.set_shader_parameter("release",echo)
		field.queue_redraw()

func _draw() -> void:
	var a := smoothstep(0.,.25,1.-lead)
	var r := radius*(1.12+lead*.33)
	for side in [0.,PI]:
		var arc := .43+.60*(1.-lead)
		draw_arc(Vector2.ZERO,r,side-arc,side+arc,36,Color("32251b",.76*a),6.,true)
		draw_arc(Vector2.ZERO,r,side-arc,side+arc,36,Color("ffd683",a),2.8,true)
		var n := Vector2.from_angle(side)
		var q := n*(r+7.)
		var v := n.orthogonal()*6.
		draw_colored_polygon(PackedVector2Array([q+v,q-n*8.,q-v,q-n*3.]),Color("fff5c9",a))

func _paint_contact() -> void:
	var age := now-burst
	if age < .52:
		_sparks(Vector2.ZERO, age, false)
	if released>=0. and now>=released:
		_sparks(target_pos, now-released, true)

func _sparks(origin: Vector2, seconds: float, armor: bool) -> void:
	var count := (23 if grade==0 else 10) if heavy else (10 if grade==0 else 5)
	for k in count:
		var life := (.40 if armor else .29)+fmod(k*.181, .21)
		var t := (seconds-fmod(k*.0357,.073))/life
		if t<0. or t>=1.: continue
		var d := axis.rotated(k*2.39996)
		if armor: d=(d+axis*.46).normalized()
		var q := 1.-pow(1.-t,3.)
		var span := (60.+fmod(k*73.21,137.))*(1. if armor else .76)
		var tip := origin+d*(8.+q*span)+Vector2(0.,(95.*t-47.)*t)
		var side := d.orthogonal()*(1.+fmod(k*.82,1.85))*(1.-t)
		# Drop subpixel tails before the two flank vertices round to the same point.
		if side.length_squared()<.0025:continue
		var tail := d*(5.+(34.+fmod(k*11.,45.))*pow(1.-t,5.))
		var fill := Color("80c4d1" if armor and k%3!=0 else "eaae57",1.-t*t)
		var mid := tip-tail*.22
		field.draw_colored_polygon(PackedVector2Array([tip,mid+side,tip-tail,mid-side]),fill)
		if grade==0 and t<.55:
			field.draw_line(tip,tip-tail*.60,Color(1.,.88,.62,.65*(1.-t)),1.15,true)
