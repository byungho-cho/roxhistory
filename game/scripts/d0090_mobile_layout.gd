extends RefCounted
## Android preparation geometry without constructing a hidden preparation scene.
const Hunt := preload("res://scripts/deer_hunt_screen.gd")
const CameraGuide := preload("res://scripts/hunt_prep_camera_guide.gd")
const Orbit := preload("res://scripts/battlefield_camera.gd")

static func capture(state: Dictionary) -> Dictionary:
	var config := ConfigFile.new()
	var loaded := config.load("user://hunt-prep-camera-mobile.cfg") == OK
	var angles := Vector2(config.get_value("camera","pitch",Orbit.DEFAULT_ANGLES.x),config.get_value("camera","yaw",Orbit.DEFAULT_ANGLES.y))
	if loaded and int(config.get_value("camera","angle_revision",0)) < CameraGuide.ANGLE_REVISION and angles == CameraGuide.PREVIOUS_DEFAULT:
		angles = Orbit.DEFAULT_ANGLES
	angles = Vector2(roundf(clampf(angles.x,15,70)),roundf(clampf(angles.y,-45,45)))
	var pitch := sin(deg_to_rad(angles.x))
	var reference := sin(deg_to_rad(Hunt.PREP_ELEVATION))
	var yaw := deg_to_rad(angles.y-Hunt.PREP_CAMERA_YAW)
	var projection := Transform2D(Vector2(cos(yaw),pitch*sin(yaw)),Vector2(-sin(yaw)/reference,pitch*cos(yaw)/reference),Vector2.ZERO)
	var raw: Variant = state.get(Hunt.FORMATION_SAVE_KEY,{})
	var saved: Dictionary = raw if raw is Dictionary else {}
	var cells := [-1,-1,-1]
	var reserved := []
	for hero in 3:
		var value: Variant = saved.get(Hunt.FORMATION_HERO_IDS[hero],-1)
		if not (value is int or value is float) or not is_finite(float(value)): continue
		var cell := int(value)
		if float(cell)==float(value) and cell>=0 and cell<Hunt.ALLY_CELLS.size() and cell not in reserved:
			cells[hero]=cell
			reserved.append(cell)
	for hero in 3:
		if cells[hero]>=0: continue
		var preferred: Vector2 = Hunt.ALLY_CELLS[Hunt.FORMATION_DEFAULT_CELLS[hero]]
		var distance := INF
		for cell in Hunt.ALLY_CELLS.size():
			if cell in reserved: continue
			var next: float = preferred.distance_squared_to(Hunt.ALLY_CELLS[cell])
			if next<distance:
				cells[hero]=cell
				distance=next
		reserved.append(cells[hero])
	var result := {"allies":[],"enemies":[],"scales":[],"heights":[],"angles":angles,"forward":projection.basis_xform(Hunt.PREP_ALLY_FORWARD),"frame":1.0,"walk_speed":Hunt.FIRST_HUNT_WALK_SPEED*Hunt.PREP_VIEW_ZOOM}
	for cell in cells: result.allies.append(_cell(cell,true,projection))
	result.enemies.append(_cell(Hunt.ENEMY_FRONT_FILL[0],false,projection))
	return result

static func _cell(index: int, allied: bool, projection: Transform2D) -> Vector2:
	var center := Hunt.DESIGN*.5
	return center+projection.basis_xform(Hunt._prep_reference_cell(index,allied)-center)+Hunt.PREP_CELL_OFFSET/Hunt.PREP_VIEW_ZOOM
