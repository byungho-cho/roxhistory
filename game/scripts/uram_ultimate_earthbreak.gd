extends Node2D
var b
const GROUND = preload("res://assets/uram501/earth.png")
const DEBRIS = preload("res://assets/uram501/chips.png")
var layers := []

func _ready():
	for shader in [preload("res://scripts/uram_00129/earth.gdshader"),preload("res://scripts/uram_00129/bloom.gdshader")]:
		var layer := Sprite2D.new()
		layer.texture = GROUND
		layer.material = ShaderMaterial.new()
		layer.material.shader = shader
		layer.scale = Vector2.ONE / .96
		layer.hide()
		add_child(layer)
		layers.append(layer)

func sync():
	var cast:Dictionary = b.uram_res072.slam
	var age:float = b.elapsed - float(cast.get("hit_at",INF))
	visible = b.effect_level==0 and age>=0 and age<1.02
	if not visible:return
	position = cast.get("wave_origin",cast.origin)
	for layer in layers:
		layer.show()
		layer.material.set_shader_parameter("t",age)
	queue_redraw()

func _draw():
	if not visible or not is_instance_valid(b):return
	var age:float = b.elapsed - float(b.uram_res072.slam.get("hit_at",INF))
	if age<0 or age>=1.:return
	var frame := int(age*30.)
	draw_texture_rect_region(DEBRIS,Rect2(-375,-187.5,750,375),Rect2(frame%6*336,floori(frame/6.)*168,336,168))
