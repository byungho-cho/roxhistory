extends Control

const DESIGN := Vector2(1672, 941)
const PAPER := preload("res://assets/ui/haedong-study/open-book-paper.png")
const BOOK := Rect2(160, 83, 1323, 787)
const SPINE := 833.0
const NAMES := ["해동실록", "해동보감", "해동도감", "해동열전", "해동국록"]
const BOOK_ART := [
	preload("res://assets/ui/haedong-study/cover-sillok-lectern.png"),
	preload("res://assets/ui/haedong-study/cover-bogam.png"),
	preload("res://assets/ui/haedong-study/cover-dogam.png"),
	preload("res://assets/ui/haedong-study/cover-yeoljeon.png"),
	preload("res://assets/ui/haedong-study/cover-gungnok.png"),
]
const SILLOK_LIFT := preload("res://assets/ui/haedong-study/cover-sillok-motion.png")
const LECTERN := Rect2(195, 428, 253, 212)
const SHELF_CROP := Rect2(60, 42, 229, 231)
const LECTERN_CROP := Rect2(71, 63, 253, 212)

var books: Array[TextureRect] = []
var back: DemoButton
var book_buttons: Array[DemoButton] = []


func build(codex: Control, open_book: Callable, leave: Callable) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = DESIGN
	art(self, preload("res://assets/ui/haedong-study/study-background.png"), Rect2(Vector2.ZERO, DESIGN))
	var title: Label = codex._text(self, "해동편찬", Rect2(603, 34, 466, 84), 64, Color("f5d6a3"), false, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_override("font", codex.BOOK_FONT)
	codex._text(self, "책을 골라 기록을 열람하세요.", Rect2(578, 117, 516, 32), 19, Color("dec7a8"), false, HORIZONTAL_ALIGNMENT_CENTER)
	art(self, preload("res://assets/ui/haedong-study/cabinet-plaque.png"), Rect2(938, 186, 265, 60))
	var plaque: Label = codex._text(self, "해동편찬록", Rect2(963, 195, 215, 41), 24, Color("e8c28a"), false, HORIZONTAL_ALIGNMENT_CENTER)
	plaque.add_theme_font_override("font", codex.BOOK_FONT)
	back = codex._hit(self, "HaedongStudyBack", "마을로 돌아가기", Rect2(42, 42, 62, 62), leave)
	art(back, preload("res://assets/ui/haedong-study/back-arrow.png"), Rect2(21, 21, 20, 20))

	for index in BOOK_ART.size():
		var rect := LECTERN if index == 0 else Rect2(584 + 238*(index-1), 419, 229, 231)
		var cover := AtlasTexture.new()
		cover.atlas = BOOK_ART[index]
		cover.region = LECTERN_CROP if index == 0 else SHELF_CROP
		cover.filter_clip = true
		books.append(art(self, cover, rect))
		if index < 2:
			var hit := rect.grow(10.0)
			if index == 1: hit.size.y = 742.0-hit.position.y
			book_buttons.append(codex._hit(self, ["HaedongSillok", "HaedongBogam"][index], NAMES[index], hit, open_book.bind(index)))
		if index > 0:
			var caption := "열기  ›" if index == 1 else "준비 중"
			var text_rect := Rect2(rect.position.x, 695, rect.size.x, 34)
			codex._text(self, caption, text_rect, 19 if index == 1 else 17, Color("e0caad"), index == 1, HORIZONTAL_ALIGNMENT_CENTER)


func set_book_open(index: int) -> void:
	for i in books.size(): books[i].visible = i != index
	var interactive := index < 0
	back.mouse_filter = MOUSE_FILTER_STOP if interactive else MOUSE_FILTER_IGNORE
	for button in book_buttons:
		button.clear()
		button.mouse_filter = MOUSE_FILTER_STOP if interactive else MOUSE_FILTER_IGNORE


func art(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var sprite := TextureRect.new()
	sprite.texture = texture
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_SCALE
	sprite.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(sprite)
	sprite.position = rect.position
	sprite.size = rect.size
	return sprite


class Opening extends Control:
	var shelved: Texture2D
	var cover: Texture2D
	var page: Texture2D
	var rect: Rect2
	var straighten := 0.0
	var rotation_progress := 0.0

	func _draw() -> void:
		if rotation_progress <= 0.0:
			draw_texture_rect(shelved,rect,false,Color(1,1,1,1-straighten))
			if straighten > 0.0: draw_texture_rect(cover,rect,false,Color(1,1,1,straighten))
			return

		var angle := PI * rotation_progress
		var right_width := BOOK.end.x - SPINE
		var left_width := SPINE - BOOK.position.x
		var reach := cos(angle)
		var right_start := SPINE + maxf(0.0, reach) * right_width
		var right := Rect2(right_start,BOOK.position.y,BOOK.end.x-right_start,BOOK.size.y)
		if right.size.x > 0.0: draw_texture_rect_region(page,right,right)
		if reach < 0.0:
			var width := -reach * left_width
			var left := Rect2(SPINE-width,BOOK.position.y,width,BOOK.size.y)
			draw_texture_rect_region(page,left,left)
		elif reach > 0.0:
			var lift := sin(angle) * 23.0
			var top := Vector2(SPINE, BOOK.position.y)
			var bottom := Vector2(SPINE, BOOK.end.y)
			var edge := right_start
			var texture := cover
			var uv := Rect2(Vector2.ZERO,Vector2.ONE)
			if cover is AtlasTexture:
				texture = cover.atlas
				uv = Rect2(cover.region.position/texture.get_size(),cover.region.size/texture.get_size())
			draw_polygon(PackedVector2Array([top,Vector2(edge,top.y-lift),Vector2(edge,bottom.y+lift*.25),bottom]),
				PackedColorArray([Color.WHITE.darkened(sin(angle)*.19)]),
				PackedVector2Array([uv.position,Vector2(uv.end.x,uv.position.y),uv.end,Vector2(uv.position.x,uv.end.y)]),texture)
		var depth := sin(angle)
		if depth > 0.03:
			draw_line(Vector2(SPINE, BOOK.position.y),Vector2(SPINE, BOOK.end.y),Color(0.30,0.17,0.10,depth*.45),2.0,true)


func open_motion(owner: Control, target_canvas: Control, index: int, shade: ColorRect) -> void:
	var opening := Opening.new()
	opening.name = "HaedongBookOpening"
	opening.size = DESIGN
	opening.mouse_filter = MOUSE_FILTER_STOP
	opening.shelved = books[index].texture
	opening.cover = SILLOK_LIFT if index == 0 else books[index].texture
	opening.rect = Rect2(books[index].position, books[index].size)
	owner.add_child(opening)
	opening.position = position
	opening.scale = scale
	owner.remove_child(target_canvas)
	var buffer: SubViewport = owner._page_buffer(target_canvas,opening)
	opening.page = buffer.get_texture()

	var start := opening.rect
	var closed_size := Vector2(BOOK.end.x - SPINE, BOOK.size.y)
	var centered := Rect2(Vector2((DESIGN.x-closed_size.x)*.5,BOOK.position.y),closed_size)
	var moved := Rect2(Vector2(SPINE,BOOK.position.y),closed_size)
	var travel := opening.create_tween()
	travel.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	travel.tween_method(func(t: float):
		opening.rect = Rect2(start.position.lerp(centered.position,t),start.size.lerp(centered.size,t))
		opening.straighten = t if index == 0 else 0.0
		shade.color.a = .27*t
		opening.queue_redraw()
	,0.0,1.0,.45)
	travel.tween_method(func(t: float):
		opening.rect.position = centered.position.lerp(moved.position,t)
		opening.queue_redraw()
	,0.0,1.0,.30)
	travel.tween_method(func(t: float):
		opening.rotation_progress = t
		opening.queue_redraw()
	,0.0,1.0,.64)
	await travel.finished
	target_canvas.reparent(owner,false)
	opening.hide()
	opening.queue_free()
