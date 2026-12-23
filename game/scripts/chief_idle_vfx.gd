extends Node2D
const BASE := preload("res://assets/ui/d0030/chief-l4-base.png")
const SHINE := preload("res://shaders/crest99.gdshader")
const ANCHOR := Vector2(256,424)
# Position and radii in each 512 x 560 source. Front crest, then flag.
const SYMBOLS = {
 36:[[294,341,18,21]],37:[[294,346,13,18]],
 39:[[279,241,23,28],[337,202,16,18]],
 40:[[257,224,36,34],[342,195,20,16]],
 41:[[258,221,36,34],[343,186,17,17]],
 42:[[260,205,36,39],[347,182,16,17]],
 43:[[280,212,23,28],[339,168,15,16]],
 44:[[258,197,35,32],[341,166,19,15]],
 45:[[259,191,36,33],[342,161,15,16]],
 46:[[262,175,37,38],[345,157,15,16]],
 47:[[280,239,26,22],[373,208,17,15]],
 48:[[283,248,26,18],[384,222,13,13]],
 49:[[283,224,29,25],[364,211,16,14]],
 50:[[278,203,29,25],[368,193,16,13]],
 51:[[267,223,34,25],[354,192,24,11]],
 52:[[273,198,34,26],[357,172,22,11]],
 53:[[270,194,33,23],[346,164,20,11]]
}
static var crest_mips:ImageTexture
var clock:=0.
var art_id:=-1

static func attach(sprite:Sprite2D, stage:int, art:int=-1)->void:
 var node=sprite.get_node_or_null("OxCrest")
 if stage<4 or (art!=3 and not SYMBOLS.has(art)):
  if node:
   node.hide()
   node.set_process(false)
  return
 if not node:
  node=new()
  node.name="OxCrest"
  sprite.add_child(node)
 node.visibility_layer=sprite.visibility_layer
 node.show()
 node.set_process(true)
 if node.art_id==art:return
 node.art_id=art
 node.clock=0.
 for child in node.get_children():
  node.remove_child(child)
  child.queue_free()
 node.scale=Vector2.ONE
 node.position=Vector2.ZERO
 if art==3:
  node.bone()
  node.ornament(Vector2(276,118),Vector2(166,145)/node.scale,0.,-1)
 else:
  var marks=SYMBOLS[art]
  for i in marks.size():
   var mark=marks[i]
   var kind=0 if art<39 else 1+i
   node.light(sprite.texture.atlas,mark,kind)
   node.ornament(Vector2(mark[0],mark[1])-ANCHOR,Vector2(208,192),.68*i,kind,Vector2(mark[2],mark[3]))

func light(atlas:Texture2D,b:Array,kind:int):
 var s=Sprite2D.new()
 s.texture=atlas
 s.centered=false
 s.region_enabled=true
 var p=Vector2(b[0],b[1])
 var r=Vector2(b[2],b[3])
 s.region_rect=Rect2(p-2.*r,4.*r)
 s.position=s.region_rect.position-ANCHOR
 s.material=ShaderMaterial.new()
 s.material.shader=SHINE
 s.material.set_shader_parameter("focus",p)
 s.material.set_shader_parameter("radius",r)
 s.material.set_shader_parameter("kind",kind)
 s.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 s.visibility_layer=visibility_layer
 s.set_meta("delay",.68 if kind==2 else 0.)
 s.visible=false
 add_child(s)

func ornament(at:Vector2,extent:Vector2,delay:float,kind:int,radius:=Vector2.ZERO):
 var fx=Sprite2D.new()
 fx.texture=BASE
 fx.position=at
 fx.scale=extent/BASE.get_size()
 fx.material=ShaderMaterial.new()
 fx.material.shader=preload("res://shaders/ox100.gdshader") if kind<0 else preload("res://shaders/aura100.gdshader")
 if kind>=0:
  fx.material.set_shader_parameter("radius",radius)
  fx.material.set_shader_parameter("gain",1.1 if kind==0 else .91 if kind==1 else .69)
 fx.set_meta("delay",delay)
 fx.visible=false
 fx.visibility_layer=visibility_layer
 add_child(fx)

func _process(delta):
 if not is_visible_in_tree():return
 var before=clock
 clock=fposmod(clock+delta,8.6)
 if clock>3.6 and before>3.6:return
 for s in get_children():
  if not s.has_meta("delay"):continue
  var t=clock-.19-s.get_meta("delay")
  s.visible=t>0 and t<2.67
  if s.visible:s.material.set_shader_parameter("phase",t)

func bone():
 scale=Vector2.ONE*.237
 position=Vector2(290,328)-ANCHOR-Vector2(276,271)*scale
 var skull := Polygon2D.new()
 skull.polygon = PackedVector2Array([
  Vector2(102,54),Vector2(90,57),Vector2(78,63),Vector2(64,73),Vector2(53,84),Vector2(44,98),
  Vector2(38,115),Vector2(34,129),Vector2(32,149),Vector2(34,166),Vector2(39,182),Vector2(46,198),
  Vector2(57,214),Vector2(73,229),Vector2(88,239),Vector2(108,248),Vector2(128,252),Vector2(137,253),
  Vector2(145,259),Vector2(157,261),Vector2(164,259),Vector2(177,262),Vector2(182,260),Vector2(185,268),
  Vector2(191,274),Vector2(194,286),Vector2(199,300),Vector2(206,307),Vector2(218,311),Vector2(226,311),
  Vector2(243,328),Vector2(253,351),Vector2(263,365),Vector2(275,375),Vector2(283,377),Vector2(288,374),
  Vector2(289,369),Vector2(296,372),Vector2(303,367),Vector2(311,372),Vector2(317,368),Vector2(322,358),
  Vector2(323,343),Vector2(319,317),Vector2(321,305),Vector2(331,295),Vector2(336,286),Vector2(334,270),
  Vector2(330,259),Vector2(331,244),Vector2(342,243),Vector2(351,238),Vector2(357,232),Vector2(371,226),
  Vector2(389,215),Vector2(402,203),Vector2(415,187),Vector2(423,171),Vector2(429,151),Vector2(431,132),
  Vector2(429,109),Vector2(422,87),Vector2(411,68),Vector2(398,54),Vector2(383,43),Vector2(367,35),
  Vector2(355,33),Vector2(350,36),Vector2(349,42),Vector2(356,51),Vector2(365,64),Vector2(371,80),
  Vector2(374,97),Vector2(374,112),Vector2(370,130),Vector2(361,144),Vector2(347,157),Vector2(323,167),
  Vector2(313,166),Vector2(304,170),Vector2(295,169),Vector2(285,177),Vector2(255,169),Vector2(246,168),
  Vector2(239,173),Vector2(231,173),Vector2(224,181),Vector2(214,183),Vector2(206,187),Vector2(191,186),
  Vector2(181,179),Vector2(170,179),Vector2(167,182),Vector2(156,177),Vector2(145,182),Vector2(124,176),
  Vector2(107,164),Vector2(96,147),Vector2(91,129),Vector2(90,110),Vector2(93,87),Vector2(98,76),
  Vector2(108,64),Vector2(108,58),
 ])
 var uv := skull.polygon
 if not crest_mips:
  var img:=BASE.get_image()
  if img.is_compressed():img.decompress()
  img=img.get_region(Rect2i(510,190,444,382))
  img.generate_mipmaps()
  crest_mips=ImageTexture.create_from_image(img)
 skull.uv = uv
 skull.texture = crest_mips
 skull.antialiased=true
 skull.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 skull.visibility_layer = visibility_layer
 var contact=skull.duplicate()
 contact.name="MountShadow"
 contact.modulate=Color(.23,.094,.025,.40)
 contact.position=Vector2(-3.,8.)
 add_child(contact)
 skull.modulate=Color(.985,.935,.84)
 add_child(skull)
