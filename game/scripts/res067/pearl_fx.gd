extends Node2D

const MIST := Color("#acd8ca")
const GLOW := Color("#e8faf3")
const PEARL := Color("#fffdf6")
const Contact := preload("res://scripts/res056/contact_gradient.gd")
const ART := "res://assets/animals/res067/"
const HEAD := preload(ART + "head.svg")
const JAW := preload(ART + "jaw.svg")
const RIM := preload(ART + "rim.svg")
const GROUND := preload(ART + "hoof-charge.png")
const IMPACT := preload(ART + "pearl-impact.png")
const SOLE_OFFSETS := [Vector3(.017961, .101720, .044667), Vector3(-.013698, .100596, .045906)]
const SOLE_BONES := ["front_foot.L", "front_foot.R"]
const RETREAT_TRACE_SECONDS := 80.0 / 60.0

var rim := Sprite2D.new()
var face_mist: Texture2D
var halo: Texture2D
var hoof_mark: Texture2D
var born := Vector2.INF
var head := Vector2.ZERO
var target := Vector2.ZERO
var tip := Vector2.ZERO
var direction := Vector2.LEFT
var flight := -1.0
var charge := 0.0
var fade := -1.0
var released_at := 0.0
var live_skill := false
var skill_age := -1.0
var skill_ground := Vector2.ZERO
var charge_hit := Vector2.ZERO
var charge_impact_age := -1.0
var last_sample := -1.0
var prints: Array[Dictionary] = []
var tracks: Dictionary[int, Dictionary] = {}


func _ready() -> void:
	halo = Contact.make_contact_glow()
	var vapor := HEAD.get_image()
	vapor.clear_mipmaps()
	vapor.resize(28, 24, Image.INTERPOLATE_LANCZOS)
	face_mist = ImageTexture.create_from_image(vapor)
	hoof_mark = make_hoof_mark()
	rim.texture = RIM
	rim.centered = false
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	rim.material = light
	rim.hide()
	add_child(rim)


func reset(keep_impact := false) -> void:
	if not keep_impact:
		charge_impact_age = -1.0
	born = Vector2.INF
	flight = -1.0
	charge = 0.0
	fade = -1.0
	skill_age = -1.0
	live_skill = false
	last_sample = -1.0
	prints.clear()
	tracks.clear()
	rim.hide()
	queue_redraw()


func sample_bite(age: float, contact: float, from_point: Vector2, to_point: Vector2, stag: bool) -> void:
	if age < last_sample: reset()
	last_sample = age
	var phase := clampf(age / contact, 0.0, 1.0)
	var release := (6.0 / 13.0) if stag else .18
	head = from_point
	charge = sin(PI * clampf(phase / (.70 if stag else .78), 0.0, 1.0))
	if phase >= release and fade < 0.0:
		if not born.is_finite():
			born = head
			released_at = phase
			direction = born.direction_to(to_point)
		flight = clampf(inverse_lerp(minf(released_at, .999), 1.0, phase), 0.0, 1.0)
		tip = born.lerp(to_point, flight) + Vector2.UP * 4.0 * sin(PI * flight)
	queue_redraw()


func sample_charge(age: float, view: HybridCharacter, floor_point: Vector2, project: Callable) -> void:
	if age < last_sample: reset()
	last_sample = age
	live_skill = true
	skill_age = age
	skill_ground = floor_point
	if age < RETREAT_TRACE_SECONDS:
		for side in SOLE_BONES.size():
			var joint: int = view.skeleton.find_bone(SOLE_BONES[side])
			var sole: Vector3 = view.skeleton.to_global(view.skeleton.get_bone_global_pose(joint) * SOLE_OFFSETS[side])
			var planted: Vector3 = view.skeleton.to_global(view.skeleton.get_bone_global_rest(joint) * SOLE_OFFSETS[side])
			var height: float = (sole.y - planted.y) / view.skeleton.global_basis.y.length()
			_track_sole(side, height, project.call(view, sole), project.call(view, Vector3(sole.x, planted.y, sole.z)))
	queue_redraw()


func contact(point: Vector2, skill: bool) -> void:
	if skill:
		charge_hit = point
		charge_impact_age = 0.0
	else:
		fade = 0.0
		target = point
		tip = target
		flight = 1.0
	charge = 0.0
	fade = 0.0
	queue_redraw()


func _track_sole(side: int, height: float, point: Vector2, floor_point: Vector2) -> void:
	if not tracks.has(side):
		tracks[side] = {"height": height, "armed": false, "glow": 0.0, "point": point}
	var trail: Dictionary = tracks[side]
	if height > .045:
		trail.armed = true
	var glow := 0.0
	if trail.armed and height < float(trail.height) - .001:
		glow = .56 * (1.0 - smoothstep(.010, .085, height))
		if height <= .012 and prints.size() < 4:
			prints.append({"at": skill_age, "point": floor_point})
			trail.armed = false
			glow = .55
	trail.glow = maxf(glow, float(trail.glow) * .63)
	trail.point = point
	trail.height = height


func advance_tail(delta: float) -> void:
	if fade >= 0.0 and fade <= .24:
		fade += delta
		queue_redraw()
	if charge_impact_age >= 0.0:
		charge_impact_age += delta
		if charge_impact_age >= 32.0 / 30.0:
			charge_impact_age = -1.0
		queue_redraw()


func make_hoof_mark()->Texture2D:
	var image:=Image.create(48,40,false,Image.FORMAT_RGBA8)
	for y in 40:
		for x in 48:
			var dx:=(x-23.5)/2.
			var dy:=(y-19.5)/2.
			var u:=.83*dx-.56*dy
			var v:=.56*dx+.83*dy
			var edge:=(absf(u+.25*v)-2.25)/1.22
			var toe:=exp(-edge*edge-pow(v/3.,2))
			var halo:=.32*exp(-dx*dx/30.-dy*dy/12.)
			var color:=Color(.73,.95,.85).lerp(Color(.965,1.,.95),toe)
			color.a=clampf(.95*toe+halo,0.,1.)
			image.set_pixel(x,y,color)
	return ImageTexture.create_from_image(image)

func _draw() -> void:
	rim.visible = not live_skill and flight >= 0.0 and fade <= 0.0
	if charge_impact_age >= 0.0:
		_draw_frame(IMPACT, floori(charge_impact_age * 30.0), 32, charge_hit)
	if live_skill:
		_draw_charge()
		return
	if charge>.01:
		var size:=Vector2(15,12)*(1.+charge*.45)
		draw_texture_rect(halo,Rect2(head-size*.5,size),false,Color(MIST,charge*.83))
		draw_texture_rect(halo,Rect2(head-size*.20,size*.40),false,Color(PEARL,charge))
	if flight<0. or fade>.24 or not born.is_finite():return
	if fade>0.:
		draw_pop(fade/.24)
		return
	var alpha:=.86
	var scale_factor:=lerpf(.12,.54,smoothstep(0.,1.,flight))
	var scale2:=Vector2.ONE*scale_factor
	# Artwork faces left. Align its muzzle to the flight tangent, keeping antlers up.
	var angle:=wrapf(direction.angle()-PI,-PI,PI)*.55
	var anchor:=Vector2(26,100)
	var hinge:=Vector2(86,93)
	var open:float=smoothstep(0.,.48,flight)*(1.-smoothstep(.62,1.,flight))
	var gape:=-.42*open
	var origin:=tip-(anchor*scale_factor).rotated(angle)
	rim.position=origin
	rim.rotation=angle
	rim.scale=scale2
	rim.modulate.a=.62
	var tint:=Color(1.,1.,1.,alpha*(.51+.27*smoothstep(0.,.40,flight)))
	draw_set_transform(origin,angle,scale2)
	draw_texture_rect(face_mist,Rect2(-5,-5,195,166),false,Color(.90,1.,.96,.16))
	var mist:=Vector2(108,66)
	draw_texture_rect(halo,Rect2(Vector2(77,81)-mist*.5,mist),false,Color(MIST,.15*alpha))
	var jaw_origin:=origin+((hinge-hinge.rotated(gape))*scale_factor).rotated(angle)
	draw_set_transform(jaw_origin,angle+gape,scale2)
	draw_texture_rect(JAW,Rect2(0,0,180,154),false,tint)
	draw_set_transform(origin,angle,scale2)
	draw_texture_rect(HEAD,Rect2(0,0,180,154),false,tint)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	if fade==0.:
		draw_pop(0.)

func draw_pop(progress:float):
	var spread:=1.-pow(1.-progress,2.)
	var opacity:=1.-smoothstep(.17,1.,progress)
	var diameter:=lerpf(21.,39.,spread)
	var size:=Vector2.ONE*diameter
	draw_texture_rect(halo,Rect2(target-size*.5,size),false,Color(GLOW,opacity*.80))
	if opacity<.075:return
	for i in 9:
		var ray:=Vector2.from_angle(TAU*i/9.+.19+.10*sin(i*5.))
		var outer:=lerpf(7.,24.+5.*sin(i*4.),spread)
		var inner:=maxf(2.,outer-(8.+3.*sin(i))*opacity)
		var width:=ray.orthogonal()*2.4*opacity
		var base:=target+ray*inner
		var peak:=target+ray*outer
		draw_colored_polygon(PackedVector2Array([base,base.lerp(peak,.35)+width,peak,base.lerp(peak,.35)-width]),Color(MIST.lerp(GLOW,.54),opacity))
		draw_line(base,base.lerp(peak,.72),Color(PEARL,opacity*.92),1.1,true)


func _draw_charge() -> void:
	if skill_age < RETREAT_TRACE_SECONDS:
		var finish := 1.0 - smoothstep(71.0 / 60.0, RETREAT_TRACE_SECONDS, skill_age)
		for entry in prints:
			var age: float = skill_age - float(entry.at)
			var opacity := smoothstep(0.0, .055, age) * (1.0 - smoothstep(.075, .34, age)) * finish
			var extent := Vector2(22.0, 18.0) * lerpf(.76, 1.0, smoothstep(0.0, .10, age))
			draw_texture_rect(hoof_mark, Rect2(entry.point - extent * .5, extent), false, Color(1, 1, 1, .82 * opacity))
		for trail in tracks.values():
			var extent := Vector2(17.0, 14.0)
			draw_texture_rect(hoof_mark, Rect2(trail.point - extent * .5, extent), false, Color(1, 1, 1, float(trail.glow) * finish))
	_draw_frame(GROUND, floori(skill_age * 30.0) - 40, 31, skill_ground)


func _draw_frame(sheet: Texture2D, frame: int, count: int, center: Vector2) -> void:
	if frame < 0 or frame >= count:
		return
	var cell := Vector2(frame % 8, floori(float(frame) / 8.0)) * 192.0
	draw_texture_rect_region(sheet, Rect2(center - Vector2(56, 56), Vector2(112, 112)), Rect2(cell, Vector2(192, 192)))
