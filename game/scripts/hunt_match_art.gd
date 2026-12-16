extends RefCounted

const ROOT := "res://assets/ui/hunting-match/"
const BRUSH := preload("res://assets/ui/building-menu-v001/brush-black-v003.png")
const SPEAR := preload("res://assets/ui/hunting-match/png/vs/stone-spear-source.png")
const MASK_CODE := """
shader_type canvas_item;
uniform sampler2D brush_mask : source_color, filter_linear, repeat_disable;
uniform vec4 region;
void fragment() {
	COLOR.a *= texture(brush_mask, region.xy + UV * region.zw).a;
}
"""

static func picture(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var art := TextureRect.new()
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.position = rect.position
	art.size = rect.size
	parent.add_child(art)
	return art

static func layer(parent: Control, at: Vector2) -> Control:
	var result := Control.new()
	result.position = at
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	return result

static func backdrop(parent: Control) -> Control:
	var panel := layer(parent,Vector2(62,3))
	panel.size = Vector2(356,89)
	picture(panel,BRUSH,Rect2(Vector2.ZERO,panel.size)).modulate.a = .70
	var shader := Shader.new()
	shader.code = MASK_CODE
	var art := {"stone-axe":[Rect2(13,20,24,24),Rect2(224,20,24,24)],
		"pottery":[Rect2(37,53.5,22,22),Rect2(305,16,24,24)],
		"tripitaka-woodblock":[Rect2(107.5,21,23,23),Rect2(314,55,24,24)],
		"fibres":[Rect2(3,0,347,83.5)]}
	for key in art:
		var group := layer(panel,Vector2.ZERO)
		group.name = key
		var texture: Texture2D = load(ROOT+("svg/power/fine-fibres.svg" if key=="fibres" else "svg/motifs/"+key+".svg"))
		for rect: Rect2 in art[key]:
			var item := picture(group,texture,rect)
			item.modulate.a = 1.0 if key=="fibres" else .75
			var material := ShaderMaterial.new()
			material.shader = shader
			material.set_shader_parameter("brush_mask",BRUSH)
			material.set_shader_parameter("region",Vector4(rect.position.x/panel.size.x,rect.position.y/panel.size.y,rect.size.x/panel.size.x,rect.size.y/panel.size.y))
			item.material = material
	return panel

static func versus(parent: Control, center: Vector2, span: float) -> Dictionary:
	var factor := span/164.0
	var root := layer(parent,center-Vector2(82,82))
	root.pivot_offset = Vector2(82,82)
	var spears: Array[TextureRect] = []
	for index in 2:
		var spear := picture(root,SPEAR,Rect2(Vector2.ONE*-18,Vector2.ONE*200))
		spear.flip_h = index==1
		spear.pivot_offset = spear.size*.5
		spears.append(spear)
	var letter_layer := layer(root,Vector2.ZERO)
	letter_layer.pivot_offset = Vector2(82,82)
	var letters: Array[TextureRect] = [
		picture(letter_layer,preload("res://assets/ui/hunting-match/svg/vs/v.svg"),Rect2(5,32,83.64,86.92)),
		picture(letter_layer,preload("res://assets/ui/hunting-match/svg/vs/s.svg"),Rect2(71.5,56,83.64,86.92))
	]
	for letter in letters:letter.pivot_offset = Vector2(41,42.64)
	root.scale = Vector2.ONE*factor
	return {"root":root,"spears":spears,"letter_layer":letter_layer}

static func format_power(value: int) -> String:
	if value<0:return "—"
	var digits := str(value)
	var formatted := ""
	for index in digits.length():
		if index>0 and (digits.length()-index)%3==0:formatted += ","
		formatted += digits[index]
	return formatted

static func power(parent: Control, center: Vector2, value: int, mirrored := false) -> void:
	var group := layer(parent,center)
	picture(group,BRUSH,Rect2(-55,6,110,16)).modulate.a = .8
	var axe := picture(group,preload("res://assets/ui/s40000/craft-axe-v001.png"),Rect2(-58,-11,48,48))
	axe.pivot_offset = axe.size*.5
	axe.rotation = -2.45 if not mirrored else 2.45
	if mirrored:
		axe.flip_h = true
		axe.position.x = 10
	var digits := Label.new()
	digits.text = format_power(value)
	digits.position = Vector2(-55 if mirrored else -27,-6.5)
	digits.size = Vector2(82,32)
	digits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	digits.add_theme_font_size_override("font_size",22)
	digits.add_theme_color_override("font_color",Color("ffd278"))
	digits.add_theme_color_override("font_outline_color",Color("35200e"))
	digits.add_theme_constant_override("outline_size",4)
	group.add_child(digits)
