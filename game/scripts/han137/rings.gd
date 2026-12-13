extends RefCounted
const BASE_RING_SCALE = 1.30 * 1.20
const MASK=preload("mask.png")
const BLOOM=preload("bloom.gdshader")
static var materials={}
var sprites=[]
var used=0

static func team_material(ally:bool)->ShaderMaterial:
 if not materials.has(ally):
  var shader=ShaderMaterial.new()
  shader.shader=BLOOM
  shader.set_shader_parameter("team",Vector3(.025,.54,.98) if ally else Vector3(.96,.126,.09))
  shader.set_shader_parameter("light_color",Vector3(.76,.98,1.) if ally else Vector3(1.,.77,.66))
  materials[ally]=shader
 return materials[ally]

static func create(ally:bool)->Sprite2D:
 var sprite=Sprite2D.new()
 sprite.texture=MASK
 sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 sprite.material=team_material(ally)
 return sprite

static func place(sprite:Sprite2D,bounds:Rect2):
 sprite.position=bounds.get_center()
 sprite.scale=bounds.size*BASE_RING_SCALE*1.90/MASK.get_size()

func reset():
 used=0
 for item in sprites:
  if is_instance_valid(item):item.hide()

func draw(layer,bounds,ally):
 if used==sprites.size():sprites.append(null)
 var sprite=sprites[used]
 if not is_instance_valid(sprite) or sprite.get_parent()!=layer:
  sprite=create(ally)
  sprites[used]=sprite
  layer.add_child(sprite)
 sprite.material=team_material(ally)
 place(sprite,bounds)
 sprite.show()
 used+=1
