extends SceneTree
# Requires a renderer. Run with --rendering-method gl_compatibility --script res://tests/cast_icon_disc.gd
const Presentation = preload("res://scripts/hunt_production_hunt_presentation.gd")
var style = Presentation.new(null)
var layer := Node2D.new()
var texture: ImageTexture
var failures := 0

func _initialize():
	run.call_deferred()

func run():
	if DisplayServer.get_name() == "headless":
		push_error("This test needs a rendered viewport")
		quit(2)
		return
	var viewport := SubViewport.new()
	viewport.size = Vector2i(256,128)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(layer)
	var source := Image.create(32,32,false,Image.FORMAT_RGBA8)
	source.fill(Color.WHITE)
	texture = ImageTexture.create_from_image(source)
	layer.draw.connect(draw_pair)
	for i in 3:
		layer.queue_redraw()
		await RenderingServer.frame_post_draw
		var image := viewport.get_texture().get_image()
		check(image.get_pixel(64,64).a > .98, "opaque center")
		check(image.get_pixel(19,19).a < .01, "no square corners")
		check(image.get_pixel(110,64).a > .9, "inside rim")
		check(image.get_pixel(111,64).a > .05 and image.get_pixel(111,64).a < .95, "feathered rim")
		check(image.get_pixel(112,64).a < .01, "outside rim")
		check(absf(image.get_pixel(192,64).a - .5) < .02, "small icon opacity")
		check(image.get_pixel(181,53).a < .01, "small icon corner")
		style = Presentation.new(null)
	print("CAST DISC failures ",failures)
	quit(int(failures > 0))

func draw_pair():
	style._draw_icon_disc(layer, texture, Rect2(16,16,96,96), 1.)
	style._draw_icon_disc(layer, texture, Rect2(180,52,24,24), .5)

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)
