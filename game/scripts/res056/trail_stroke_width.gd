extends RefCounted
## Across one uninterrupted trail: keep its origin at the original width
## and open towards its moving end. Length stays relative to the true origin
## even after the oldest samples have faded out of the render buffer.
static func multiplier(distance: float, total: float, emitted_seconds: float, ended: bool) -> float:
	if total <= 0.00001:
		return 1.0
	var progress := clampf(distance / total, 0.0, 1.0)
	var opening := 1.0 if ended else smoothstep(0.015, 0.085, emitted_seconds)
	return 1.0 + smoothstep(0.0, 0.94, progress) * opening
