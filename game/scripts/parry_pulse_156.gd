extends Node2D

# Independent input cue. No hit tests or combat state live in this layer.
static var clips := {}
var note := AudioStreamPlayer.new()
var metal := AudioStreamPlayer.new()
var last_note := -1
var lead := -1.0
var grade := 0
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
	field.z_index = 1802
	b.add_child(field)
	field.draw.connect(_paint_contact)
	for a in [note,metal]:
		a.bus = &"Combat"
		a.stream = tone(a == metal)
		a.volume_db = -12.5 if a == metal else -14.0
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

func strike(point: Vector2, clock: float, sound: bool, fx: int) -> void:
	burst = clock
	now = clock
	field.position = point
	grade = fx
	if sound: metal.play()

func sync(b, left: float, serial: int, can_tap: bool, active: bool) -> void:
	now = b.input_seconds
	var stopped: bool = b.input_paused or b.ended or b.story_controls_locked()
	var sound: bool = not stopped and b.hud_sound_enabled
	if not sound:
		note.stop()
		metal.stop()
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
	elif visible or active: _mix(move_toward(duck_db,-3.6,dt*34.))
	elif duck_db != 0.: _mix(move_toward(duck_db,0.,dt*13.))
	var age := now-burst
	field.visible = not stopped and grade<2 and burst>=0. and age>=0. and age<.40
	if field.visible: field.queue_redraw()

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
	var t := clampf((now-burst)/.40,0.,1.)
	var fade := pow(1.-t,2.)
	var q := 1.-pow(1.-t,3.)
	var core := Vector2.ZERO
	var tint := Color("ffe59a",fade)
	var r := 10.+47.*q
	for k in 6:
		field.draw_circle(core,3.+k*4.,Color(1.,.71,.19,.115*fade),true,-1.,true)
	for side in [0.,PI]:
		var w := 1.25-.72*q
		field.draw_arc(core,r,side-w,side+w,36,Color(1.,.74,.29,.36*fade),6.,true)
		field.draw_arc(core,r,side-w,side+w,36,Color(1.,.96,.81,fade),2.,true)
	for k in (12 if grade==0 else 6):
		var d := Vector2.from_angle(k*2.4+.3)
		var v := d.orthogonal()*(2. if k%3==0 else 1.1)
		var p := d*(9.+q*(22.+fmod(float(k)*17.3,41.)))
		var length := (1.-q)*17.+2.
		field.draw_colored_polygon(PackedVector2Array([p-v,p+d*length,p+v,p-d*length*.4]),tint)
	var u := Vector2.from_angle(-.44)*(1.-q)
	for j in 2:
		var v := u.orthogonal()
		var l := 47. if j==0 else 25.
		field.draw_colored_polygon(PackedVector2Array([u*l,v*3.5,-u*l,-v*3.5]),Color(1.,1.,.93,fade))
		u = v
