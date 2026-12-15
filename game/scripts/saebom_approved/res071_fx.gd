extends RefCounted
## Transparent effect plates from RES-071 at their authored 30 fps.

const FPS := 30.0
const RALLY_MOTION_START := 11.0 / FPS
const RALLY_CONTACT := 77.0 / FPS
const SKILL_SECONDS := 90.0 / FPS
const SKILL_RELEASE := 66.0 / FPS
const SKILL_GROUND_FRAME := 72
const ASSETS := "res://assets/characters/saebom-approved/res071/"
const SKILL_SPIRIT := [
	preload(ASSETS + "skill-spirit-0.png"), preload(ASSETS + "skill-spirit-1.png"), preload(ASSETS + "skill-spirit-2.png"),
]
const SKILL_BLADE := [preload(ASSETS + "skill-blade-0.png")]
const SKILL_GROUND := [preload(ASSETS + "skill-ground-0.png")]
const RALLY_SPIRIT := [
	preload(ASSETS + "rally-spirit-0.png"), preload(ASSETS + "rally-spirit-1.png"),
	preload(ASSETS + "rally-spirit-2.png"), preload(ASSETS + "rally-spirit-3.png"),
]
const RALLY_GUST := [
	preload(ASSETS + "rally-gust-0.png"), preload(ASSETS + "rally-gust-1.png"), preload(ASSETS + "rally-gust-2.png"),
]

static func frame_at(age: float) -> int:
	return floori(age * FPS + .0001)

static func dim(skill_age: float, rally_age: float) -> float:
	var skill := skill_age * FPS
	var rally := rally_age * FPS
	var skill_dim := .21 * smoothstep(0.0, 7.0, skill) * (1.0 - smoothstep(77.0, 89.0, skill))
	var rally_dim := (.29 - .12 * smoothstep(71.0, 91.0, rally)) * smoothstep(20.0, 40.0, rally) * (1.0 - smoothstep(112.0, 124.0, rally))
	return maxf(skill_dim, rally_dim)

static func spirit_palm(head: Vector2, frame: float, scale: float, facing: float) -> Vector2:
	var poised := smoothstep(47.0, 59.0, frame) * (1.0 - smoothstep(65.0, 72.0, frame))
	var height := 1.30 * (114.0 + 14.0 * poised)
	var angle := deg_to_rad(6.0 * sin(frame * .19) - 12.0 * poised)
	var offset := Vector2(.59, -.25).rotated(angle) * height + Vector2(0, 53)
	return head + offset * Vector2(facing, 1.0) * scale

static func draw_skill(layer: Node2D, age: float, head: Vector2, scale: float, facing: float) -> void:
	var frame := frame_at(age)
	if frame < 0 or frame >= 90: return
	_atlas(layer, SKILL_SPIRIT, frame, Vector2i(320, 224), Vector2i(6, 7),
		head, Vector2(160, 139), scale, facing)

static func draw_knife(layer: Node2D, frame: int, from: Vector2, target: Vector2, scale: float) -> void:
	if frame < 62 or frame > SKILL_GROUND_FRAME: return
	var phase := clampf((frame - 65.0) / 7.0, 0.0, 1.0)
	var tip := from.lerp(target, phase) - Vector2(0, 10.0 * sin(PI * phase) * scale)
	var length := (35.0 + 105.0 * smoothstep(0.0, 1.0, phase * 1.7)) * smoothstep(61.0, 65.0, frame) * scale
	var size := Vector2(length, length * .38)
	var cell := Vector2((frame - 62) % 4 * 384, floori((frame - 62) / 4.0) * 128)
	layer.draw_set_transform(tip, (target - from).angle())
	layer.draw_texture_rect_region(SKILL_BLADE[0], Rect2(Vector2(-size.x, -size.y * .5), size), Rect2(cell, Vector2(384, 128)))
	layer.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_ground_hit(layer: Node2D, age: float, floor_point: Vector2, scale: float) -> void:
	var frame := frame_at(age)
	if frame < 0 or frame >= 18: return
	_atlas(layer, SKILL_GROUND, frame, Vector2i(240, 160), Vector2i(6, 3),
		floor_point, Vector2(120, 104), scale)

static func draw_rally(layer: Node2D, age: float, feet: Vector2, scale: float, facing: float) -> void:
	var frame := frame_at(age)
	if frame < 20 or frame >= 124:
		return
	# Pose time is local to the skeletal clip; the 11 frame lead-in belongs to the cast.
	var pose_frame := (age - RALLY_MOTION_START) * FPS
	draw_charge_lines(layer,pose_frame,feet,scale)
	var open := smoothstep(60., 66., pose_frame)
	var crest_frame := roundi(RALLY_CONTACT * FPS)
	var gust := frame - crest_frame
	if gust >= 0 and gust < 27:
		_atlas(layer, RALLY_GUST, gust, Vector2i(1344, 672), Vector2i(3, 3),
			feet, Vector2(672, 336), scale)
	var lift := smoothstep(20., 47., frame)
	var anchor := feet + Vector2(-17. * facing, -28. - 108. * smoothstep(35., 60., pose_frame)) * lift * scale + Vector2(0,10)*scale
	var cell := mini(frame - 20, 41)
	if pose_frame >= 60. and pose_frame <= 66.:
		cell = roundi(lerpf(41., 48., open))
	elif pose_frame > 66.:
		cell = mini(103, 48 + roundi((frame - crest_frame) * 55. / (123. - crest_frame)))
	var opacity := .80 + .20 * open
	_atlas(layer, RALLY_SPIRIT, cell, Vector2i(424, 240), Vector2i(4, 8),
		anchor, Vector2(266, 261), scale, facing, opacity)
	# Feather glints sweep out from the unfolding tips; the field wave is born at full extension.
	if pose_frame >= 60. and pose_frame < 83.:
		layer.draw_set_transform(anchor, 0., Vector2(facing, 1.) * scale)
		var release := clampf((pose_frame - 66.) / 15., 0., 1.)
		var lift_glow := smoothstep(60.,66.,pose_frame) * (1. - smoothstep(66.,82.,pose_frame))
		for side in [-1., 1.]:
			var rail := float(side)
			var root := Vector2(rail*27., -136.)
			var tip := Vector2(rail*(113. if side<0. else 104.), -215.)
			var leading := root.lerp(tip,open) + Vector2(rail*44.,-13.)*release
			for i in 6:
				var u := float(i)/5.
				var center := leading + Vector2(rail*(-14.+u*26.), 7.*sin(u*PI)+12.*u)
				var drift := Vector2(rail*(16.+18.*u), -8.-16.*u)
				var p := center+drift*release
				var axis := drift.normalized()
				var width := 1.2+1.9*sin(u*PI)
				var n := axis.orthogonal()*width*lift_glow
				var l := axis*(4.+6.*sin(PI*u))*lift_glow
				if lift_glow>.02:
					layer.draw_colored_polygon(PackedVector2Array([p-l, p+n, p+l*1.8, p-n*.58]), Color(1.,.91,.62,.83*lift_glow))
			if gust>=0 and gust<8:
				var k:=1.-smoothstep(0.,8.,gust)
				for angle in [0.10,1.67]:
					var ray:=Vector2.from_angle(angle)*k
					layer.draw_line(leading-ray*11.,leading+ray*11.,Color(1.,.97,.82,k*.93),maxf(.65,1.9*k),true)
		layer.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _atlas(layer: Node2D, pages: Array, frame: int, cell: Vector2i, grid: Vector2i,
		anchor: Vector2, origin: Vector2, scale: float, facing := 1.0, opacity:=1.0) -> void:
	var per_page := grid.x * grid.y
	var slot := frame % per_page
	var source := Vector2(slot % grid.x, floori(float(slot) / grid.x)) * Vector2(cell)
	layer.draw_set_transform(anchor, 0.0, Vector2(facing, 1.0) * scale)
	layer.draw_texture_rect_region(pages[floori(float(frame) / per_page)],
		Rect2(-origin, Vector2(cell)), Rect2(source, Vector2(cell)),Color(1.,1.,1.,opacity))
	layer.draw_set_transform_matrix(Transform2D.IDENTITY)

static func draw_charge_lines(layer:Node2D, pose_frame:float, feet:Vector2, scale:float) -> void:
	if pose_frame<5. or pose_frame>=54.:return
	var body:=smoothstep(5.,26.,pose_frame)*(1.-smoothstep(42.,51.,pose_frame))
	var squeeze:=smoothstep(19.,42.,pose_frame)
	layer.draw_set_transform(feet,0.,Vector2.ONE*scale)
	var batch := preload("res://scripts/combat_stroke_batch.gd").new()
	for i in 14:
		var seed:=fposmod(float(i)*.618034,1.)
		var phase:=fposmod(pose_frame/(14.+float(i%4)*1.8)+seed,1.)
		var spread:=float(i%7)/6.
		var sign_x:=-1. if i%2==0 else 1.
		var x:=sign_x*(31.+spread*43.)*(1.-.25*squeeze)
		var y0:=3.+sin(float(i)*2.4)*6.
		var rise:=56.+seed*79.
		var head:=Vector2(x*(1.-phase*.27),y0-phase*rise)
		var extent:=(12.+26.*squeeze+seed*13.)*sin(phase*PI)
		var tail:=head+Vector2(sign_x*extent*.10,extent)
		var brightness:=body*pow(sin(PI*phase),.75)*(.71+.28*seed)
		var bend:=Vector2(sign_x*.8,0)
		var pts:=PackedVector2Array([tail,tail.lerp(head,.52)+bend,head])
		batch.stroke(pts,4.4,Color(1.,.64,.06,brightness*.44))
		batch.stroke(pts,2.15,Color(1.,.88,.22,brightness))
		batch.stroke(PackedVector2Array([head,head.lerp(tail,.20)]),1.25,Color(1.,.99,.73,brightness))
	batch.submit(layer)
	var flare:=smoothstep(41.,45.,pose_frame)*(1.-smoothstep(46.,54.,pose_frame))
	if flare>.001:
		for i in 5:
			var x:=float([-45,24,-15,47,-28][i])
			var h:=float([78,98,114,81,62][i])
			var travel:=smoothstep(41.,54.,pose_frame)
			var tail:=Vector2(x*(1.-.13*travel),-6.-travel*h*.83)
			var tip:=tail+Vector2(-x*.13,-(12.+.46*h)*flare)
			layer.draw_line(tail,tip,Color(1.,.71,.12,flare*.45),3.,true)
			layer.draw_line(tail,tip,Color(1.,.97,.51,flare*.94),1.35,true)
	layer.draw_set_transform_matrix(Transform2D.IDENTITY)
