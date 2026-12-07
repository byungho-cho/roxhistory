extends RefCounted
## Production phase adapter for the approved walk. No fixed stage distance.
const Source := preload("res://design_bau_v38/walk_sync.gd")
const SPEED := Source.AUTHORED_SPEED
const RAMP := Source.RAMP
var lab
var poses := Source.new()
var clip_length := 0.0
var origin := Vector3.ZERO
var direction := Vector3.FORWARD
var phase := 0.0
var start_pose := {}
var stop_pose := {}
var stop_phase := 0.0
var stop_origin := Vector3.ZERO
var brake_pose := {}
var rate := 0.0
var stop_rate := 0.0

func configure(owner_lab) -> void:
	lab = owner_lab
	poses.lab = lab
	clip_length = lab.players["Bau_Walk"].get_animation(lab.clip_names["Bau_Walk"]).length
	assert(clip_length > 0.0)

static func clock(t: float, duration := INF) -> float:
	t = clampf(t, 0.0, duration)
	if t < RAMP: return .5*t - .5*RAMP/PI*sin(PI*t/RAMP)
	if is_finite(duration) and t > duration-RAMP:
		var rest := duration-t
		return duration-RAMP-(.5*rest-.5*RAMP/PI*sin(PI*rest/RAMP))
	return t-RAMP*.5

func begin_walk(position: Vector3, before: Dictionary) -> void:
	origin = position
	direction = lab.actor.basis.z.normalized()
	phase = 0.0
	start_pose = before

func sample_walk(age: float, fixed := false) -> void:
	phase = clock(age)
	rate = .5-.5*cos(PI*clampf(age/RAMP,0.0,1.0))
	lab._set_pose("Bau_Walk", fposmod(phase, clip_length))
	poses.blend_from(start_pose, smoothstep(0.0, RAMP, age))
	lab.actor.position = origin if fixed else origin+direction*SPEED*phase

## A real route chooses its duration and rate from its own distance.
func sample_travel(age: float, from: Vector3, to: Vector3, before: Dictionary) -> void:
	var distance := from.distance_to(to)
	var duration := maxf(2.0*RAMP, distance/SPEED+RAMP)
	var rate := distance/(SPEED*(duration-RAMP))
	phase = clock(age, duration)*rate
	lab._set_pose("Bau_Walk", fposmod(phase, clip_length))
	poses.blend_from(before, smoothstep(0.0, RAMP, age))
	lab.actor.position = from+from.direction_to(to)*SPEED*phase
	self.rate = rate*(.5-.5*cos(PI*clampf(minf(age,duration-age)/RAMP,0.0,1.0)))

func begin_stop(before: Dictionary = {}) -> void:
	stop_phase = phase
	stop_origin = lab.actor.position
	brake_pose = before.duplicate() if not before.is_empty() else poses.snapshot()
	stop_rate = rate
	stop_pose.clear()

func sample_stop(age: float, fixed := false) -> void:
	if stop_rate <= .000001:
		lab._set_pose("Bau_Idle", age)
		poses.blend_from(brake_pose, smoothstep(0.0, Source.STOP_SECONDS, age))
		lab.actor.position = stop_origin
		return
	var t := clampf(age, 0.0, RAMP)
	var extra := stop_rate*(.5*t+.5*RAMP/PI*sin(PI*t/RAMP))
	phase = stop_phase+extra
	if age <= RAMP or stop_pose.is_empty():
		lab._set_pose("Bau_Walk", fposmod(phase, clip_length))
		poses.blend_from(brake_pose, smoothstep(0.0, RAMP, age))
		if age >= RAMP: stop_pose = poses.snapshot()
	if age > RAMP:
		lab._set_pose("Bau_Idle", age-RAMP)
		poses.blend_from(stop_pose, smoothstep(0.0, Source.STOP_SECONDS, age-RAMP))
	lab.actor.position = stop_origin if fixed else stop_origin+direction*SPEED*extra

func snapshot() -> Dictionary:
	return poses.snapshot()
