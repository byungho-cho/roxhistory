extends RefCounted

const DEFAULT_ANGLES := Vector2(35.0, 25.0)

static func orbit(camera: Camera3D, aim: Vector3, distance: float, angles := DEFAULT_ANGLES) -> Vector3:
	var elevation := deg_to_rad(angles.x)
	var heading := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(angles.y))
	var direction := heading * cos(elevation) + Vector3.UP * sin(elevation)
	camera.position = aim + direction * distance
	camera.look_at(aim)
	return direction
