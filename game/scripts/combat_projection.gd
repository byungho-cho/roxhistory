extends RefCounted
## Projection math and the approved overlay origin, without laboratory scene dependencies.
const APPROVED_OVERLAY_ORIGIN := Vector2(392,310)
static func floor_point(camera:Camera3D,pixel:Vector2)->Vector3:
	var origin:=camera.project_ray_origin(pixel)
	var ray:=camera.project_ray_normal(pixel)
	return origin+ray*(-origin.y/ray.y)
