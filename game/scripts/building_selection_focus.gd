extends Control
## Presentation only: follows the existing foundation, never changes its footprint.
var app: Node
var key := ""
var stones: Node2D
var sprite: Sprite2D
var rest := Vector2.ZERO
var bounce: Tween
var stone_polygons: Array[PackedVector2Array] = []
static var contours: Dictionary = {}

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
	var span:=6 if key=="chief" else 4
	var bounds:=VillageLayout.foundation_rect(span)
	var entry:Dictionary=app.model.lookup_building(key)
	var level:=int(entry.get("data",{}).get("level",app.model.chief_level() if key=="chief" else 1))
	var id:="GROUND-PAD-L%d"%clampi(level,1,4)
	var texture:=AssetCatalog.texture(id)
	if not contours.has(id):
		var mask:=BitMap.new();mask.create_from_image_alpha(texture.get_image(),.5)
		var polygons:=mask.opaque_to_polygons(Rect2i(Vector2i.ZERO,mask.get_size()),3.0)
		var largest:=PackedVector2Array()
		var largest_area:=0.0
		for p in polygons:
			var area:=0.0
			for i in p.size():area+=p[i].cross(p[(i+1)%p.size()])
			if absf(area)>largest_area:largest=p;largest_area=absf(area)
		contours[id]=largest
	var alpha:Array=AssetCatalog.entry(id).alpha_bounds
	var outline:=PackedVector2Array()
	for point in contours[id]:outline.append(bounds.position+(point-Vector2(alpha[0],alpha[1]))/Vector2(alpha[2],alpha[3])*bounds.size)
	stone_polygons.clear()
	var expanded:=Geometry2D.offset_polygon(outline,5.0,Geometry2D.JOIN_MITER)
	if not expanded.is_empty():
		var outer:PackedVector2Array=expanded[0]
		for i in outer.size():
			var a:=outer[i];var b:=outer[(i+1)%outer.size()];var d:=b-a
			var n:=Vector2(d.y,-d.x).normalized()*4.5
			var count:=maxi(1,ceili(d.length()/17.0))
			for j in count:
				var start:=a.lerp(b,(j+.04)/count);var end:=a.lerp(b,(j+.94)/count)
				stone_polygons.append(PackedVector2Array([start-n,end-n,end+n,start+n]))
	stones.draw.connect(draw_stones)
	stones.modulate.a=0.0;stones.create_tween().tween_property(stones,"modulate:a",1.0,.08)
	bounce=create_tween();bounce.tween_property(sprite,"position",rest+Vector2(0,-5),.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	bounce.tween_property(sprite,"position",rest,.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	show();set_process(true);_process(0.)

func draw_stones() -> void:
	for i in stone_polygons.size():
		var poly:=stone_polygons[i]
		stones.draw_colored_polygon(poly,Color("23445e") if i%3 else Color("2e536a"))
		var edge:=poly.duplicate();edge.append(poly[0]);stones.draw_polyline(edge,Color("152c40"),1.2,true)

func _process(_delta: float) -> void:
	if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():release();return
	var bounds:Rect2=sprite.get_global_transform_with_canvas()*BuildingVisuals.visible_rect(sprite)
	var plot:=VillageLayout.foundation_rect(6 if key=="chief" else 4)
	stones.position=app.model.building_position(key)
	var shape:=get_global_transform_with_canvas().affine_inverse() * bounds.merge(stones.get_global_transform_with_canvas()*plot)
	material.set_shader_parameter("focus",shape.get_center())
	material.set_shader_parameter("radius",(shape.size*.64).max(Vector2(48,42)))
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color.WHITE)

func _exit_tree() -> void:release()
