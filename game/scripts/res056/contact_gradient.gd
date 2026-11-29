extends RefCounted

static func make_contact_glow() -> GradientTexture2D:
	var glow := GradientTexture2D.new()
	glow.width = 64
	glow.height = 64
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5, .5)
	glow.fill_to = Vector2(1, .5)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0, .18, .48, 1])
	gradient.colors = PackedColorArray([Color(1,1,1,.95), Color(1,1,1,.65), Color(1,1,1,.18), Color(1,1,1,0)])
	glow.gradient = gradient
	return glow
