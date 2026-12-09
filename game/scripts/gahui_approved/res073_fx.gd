extends RefCounted

const Atlas := preload("res://scripts/res073_atlas.gd")
const Frames := preload("res://assets/characters/res073/gahui/frames.gd")
const FPS := 30.0
const RELEASES := [18, 30, 42, 74]
const CONTACTS := [24, 36, 48, 77]
const HEAL_CONTACT := 1.72
const SPEAR_OFFSET := Vector2(13.37, -63.34)
const SPEAR_REFERENCE_DISTANCE := 137.481
const POSE_TIMES := [0.0, 18.0, 30.0, 42.0, 71.0, 89.0]
const POSE_FRAMES := [20.0, 54.0, 67.0, 54.0, 105.0, 126.0]

static func source_pose(frame: float, motion: Array) -> float:
	for i in range(1, POSE_TIMES.size()):
		if frame <= POSE_TIMES[i]:
			var phase := inverse_lerp(POSE_TIMES[i - 1], POSE_TIMES[i], frame)
			var mapped := lerpf(POSE_FRAMES[i - 1], POSE_FRAMES[i], phase)
			var index := floori(mapped)
			return lerpf(motion[index], motion[mini(index + 1, motion.size() - 1)], mapped - index)
	return motion.back()

static func spear_origin(head: Vector2) -> Vector2:
	return head + SPEAR_OFFSET

static func draw_barrage(layer: Node2D, age: float, head: Vector2, aim: Vector2,
		launches: Dictionary, hits: Dictionary, staff_tip:=Vector2.INF) -> void:
	var frame := floori(age * FPS + .0001)
	if staff_tip.is_finite():draw_reservoir(layer,staff_tip,age,aim)
	Atlas.draw(layer, Frames.SPIRIT_PAGES, Frames.SPIRIT_FRAMES, frame, head)
	for i in range(3):
		if not launches.has(i):
			continue
		var local_frame: int = frame - RELEASES[i]
		var start: Vector2 = launches[i]
		var target: Vector2 = hits.get(i, aim)
		if frame < CONTACTS[i]:
			var point := start.lerp(target, (local_frame + .32) / 6.0)
			Atlas.draw(layer, Frames.ARROW_PAGES, Frames.ARROW_FRAMES, local_frame, point, 1.0, 1.0, (target - start).angle())
		else:
			Atlas.draw(layer, Frames.SPLASH_PAGES, Frames.SPLASH_FRAMES, frame - CONTACTS[i], target)
	var start: Vector2 = launches.get(3, spear_origin(head))
	var target: Vector2 = hits.get(3, aim)
	var direction := start.direction_to(target)
	var distance_offset := start.distance_to(target) - SPEAR_REFERENCE_DISTANCE
	var flight := maxf(0.0, (frame - float(RELEASES[3])) / 3.0)
	Atlas.draw(layer, Frames.SPEAR_PAGES, Frames.SPEAR_FRAMES, frame - 49,
		start + direction * distance_offset * flight, 1.0, 1.0, direction.angle())
	if hits.has(3):
		Atlas.draw(layer, Frames.SPEAR_SPLASH_PAGES, Frames.SPEAR_SPLASH_FRAMES, frame - CONTACTS[3], target)

static func draw_heal(layer: Node2D, age: float, head: Vector2, feet: PackedVector2Array) -> void:
	var frame := floori(age * FPS + .0001)
	var center := Vector2.ZERO
	for foot in feet:
		center += foot
	center /= maxf(1.0, feet.size())
	Atlas.draw(layer, Frames.RAIN_PAGES, Frames.RAIN_FRAMES, frame, center)
	Atlas.draw(layer, Frames.SKY_SPIRIT_PAGES, Frames.SKY_SPIRIT_FRAMES, frame, head)
	for foot in feet:
		var arrival_frame := floori((age - HEAL_CONTACT) * FPS + .0001)
		Atlas.draw(layer, Frames.BLESSING_PAGES, Frames.BLESSING_FRAMES, arrival_frame, foot)


static func draw_reservoir(layer:Node2D,tip:Vector2,age:float,aim:Vector2)->void:
	if age<0. or age>1.60:return
	var fill:=smoothstep(0.,.53,age)
	var volume:=1.
	for release:float in [.60,1.0,1.40]:volume-=smoothstep(release,release+.12,age)/3.
	volume=maxf(0.,volume)
	var radius:float=(4.+12.*sqrt(volume))*fill
	var fade:=fill*minf(1.,volume*4.)
	if fade>.001:
		for shell in range(4,0,-1):layer.draw_circle(tip,radius*(.40+float(shell)*.19),Color(.20,.69,.91,.055*fade),true,-1,true)
		# Three fluid strata converge into one shared volume. It does not refill.
		for k in 3:
			var pts:=PackedVector2Array()
			for j in 24:
				var u:=float(j)/23.
				var angle:=TAU*u+float(k)*2.09+age*3.2
				var rr:=radius*(.72+.15*sin(angle*2.+age*4.+k))
				pts.append(tip+Vector2(cos(angle)*rr,sin(angle)*rr*.72))
			layer.draw_polyline(pts,Color(.30,.83,1.,fade*.38),1.4,true)
		layer.draw_circle(tip,radius*.61,Color(.12,.59,.88,fade*.30),true,-1,true)
		layer.draw_circle(tip+Vector2(-radius*.20,-radius*.18),radius*.27,Color(.80,.98,1.,fade*.70),true,-1,true)
		if age<.54:
			for k in 9:
				var angle:=float(k)*2.3999+age*4.
				var distance:=radius+(1.-fill)*25.
				var p:=tip+Vector2(cos(angle),sin(angle)*.72)*distance
				layer.draw_line(p,p.lerp(tip,.18),Color(.50,.90,1.,fill*.55),1.2,true)
	for release:float in [.60,1.,1.40]:
		var phase:=age-release
		if phase<0. or phase>.14:continue
		var direction:=tip.direction_to(aim)
		var strength:=1.-phase/.14
		layer.draw_line(tip-direction*3.,tip+direction*(10.+phase*100.),Color(.36,.88,1.,strength*.75),5.*strength+.8,true)
