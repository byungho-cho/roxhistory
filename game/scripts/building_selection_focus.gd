extends Control
## Presentation only: follows the existing foundation, never changes its footprint.
var app: Node
var key := ""
var stones: Node2D
var sprite: Sprite2D
var rest := Vector2.ZERO
var bounce: Tween
var rim:=PackedVector2Array()


func _init(owner: Node) -> void:
	app=owner;name="BuildingSelectionFocus";mouse_filter=Control.MOUSE_FILTER_IGNORE;z_index=-1
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=ShaderMaterial.new();shade.shader=preload("res://shaders/building_selection_dim.gdshader");material=shade

func release() -> void:
	if bounce and bounce.is_valid():bounce.kill()
	if is_instance_valid(sprite):sprite.position=rest
	if is_instance_valid(stones):stones.hide();stones.queue_free()
	stones=null;sprite=null;key="";hide();set_process(false)

func select(building: String) -> void:
	release();key=building;sprite=app.world.building_sprite(key)
	if not is_instance_valid(sprite):return
	rest=sprite.position
	stones=Node2D.new();stones.name="SelectedFoundationStoneRim";stones.z_index=-13
	app.world.add_child(stones)
	stones.position=app.model.building_position(key)
	var span:int=(app.world.dawn.span if is_instance_valid(app.world.dawn) else 6) if key=="chief" else 4
	var bounds:=VillageLayout.pad_rect(app.model,app.model.lookup_building(key).kind,span)
	if key=="chief" and is_instance_valid(app.world.dawn):bounds.position=app.world.dawn.focus-stones.position-bounds.size*.5
	# Rounded diamond follows the actual foundation instead of tracing the grass texture.
	var c:=bounds.get_center()
	var e:=bounds.size*.5+Vector2(5.,4.)
	var diamond:=[Vector2(0,-e.y),Vector2(e.x,0),Vector2(0,e.y),Vector2(-e.x,0)]
	rim.clear()
	for i in 4:
		var a:Vector2=diamond[i]
		var before:Vector2=a.lerp(diamond[(i+3)%4],.095)
		var after:Vector2=a.lerp(diamond[(i+1)%4],.095)
		for j in 9:
			var t:=j/8.
			rim.append(c+before.lerp(a,t).lerp(a.lerp(after,t),t))
	rim.append(rim[0])
	stones.draw.connect(draw_stones)
	stones.modulate.a=0.0;stones.create_tween().tween_property(stones,"modulate:a",1.0,.08)
	bounce=create_tween();bounce.tween_property(sprite,"position",rest+Vector2(0,-5),.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	bounce.tween_property(sprite,"position",rest,.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	show();set_process(true);_process(0.)

func draw_stones() -> void:
	stones.draw_polyline(rim,Color("41290865"),12.,true)
	stones.draw_polyline(rim,Color("ffbc3f86"),8.,true)
	stones.draw_polyline(rim,Color("ffe3a1"),3.5,true)
	for i in [4,13,22,31]:
		var at:=rim[i]
		stones.draw_colored_polygon(PackedVector2Array([at+Vector2(-8,0),at+Vector2(0,-6),at+Vector2(8,0),at+Vector2(0,6)]),Color("fff0ab"))

func _process(_delta: float) -> void:
	if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():release();return
	var bounds:Rect2=sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(sprite)
	var plot:=VillageLayout.pad_rect(app.model,app.model.lookup_building(key).kind,(app.world.dawn.span if is_instance_valid(app.world.dawn) else 6) if key=="chief" else 4)
	stones.position=app.model.building_position(key)
	var shape:=get_global_transform_with_canvas().affine_inverse() * bounds.merge(stones.get_global_transform_with_canvas()*plot)
	material.set_shader_parameter("focus",shape.get_center())
	material.set_shader_parameter("radius",(shape.size*.64).max(Vector2(48,42)))
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color.WHITE)

func _exit_tree() -> void:release()
