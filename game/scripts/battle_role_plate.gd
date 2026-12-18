extends RefCounted

const Roles = preload("res://scripts/hunt_readiness_art.gd")
const Ink = preload("res://scripts/hunt_guide_ink.gd")

static func make(role: String, level: int) -> Dictionary:
	var title := "Lv.%d" % maxi(level,1)
	var font := Ink.typeface(850)
	var width := ceilf(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x)+2.
	return {"icon":Roles.role_texture(role),"level":title,"width":width,"font":font}

static func paint(layer: CanvasItem, edge: Vector2, info: Dictionary) -> void:
	var w: float=info.width
	var start := (edge-Vector2(w+18.,0.)).round()
	layer.draw_texture_rect(info.icon,Rect2(start-Vector2(0,7),Vector2(14,14)),false)
	var label := start+Vector2(15,4)
	layer.draw_string_outline(info.font,label,info.level,HORIZONTAL_ALIGNMENT_CENTER,w,11,3,Color("2b190e",.96))
	layer.draw_string(info.font,label,info.level,HORIZONTAL_ALIGNMENT_CENTER,w,11,Color("fff7db"))

static func attach(panel: Control, role: String, level: int) -> void:
	var plate := Node2D.new()
	plate.name="RoleAndLevel"
	plate.scale=Vector2.ONE*.86
	plate.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	panel.add_child(plate)
	plate.draw.connect(paint.bind(plate,Vector2(0,panel.size.y*.5),make(role,level)))
