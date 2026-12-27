extends Node2D
var rig
var t=0.
var sky=true
var front=false
var amber=Color("ffc15b")
var hot=Color("fff5b4")
var fire=Color("ff5123")
var ice=Color("88dfff")
static var glowtex:GradientTexture2D
func _ready():
 if not glowtex:
  var grad=Gradient.new()
  grad.offsets=PackedFloat32Array([0.,.09,.25,.58,1.])
  grad.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.67),Color(1,1,1,.31),Color(1,1,1,.073),Color(1,1,1,0.)])
  glowtex=GradientTexture2D.new()
  glowtex.width=192
  glowtex.height=192
  glowtex.fill=GradientTexture2D.FILL_RADIAL
  glowtex.fill_from=Vector2(.5,.5)
  glowtex.fill_to=Vector2(1,.5)
  glowtex.gradient=grad
 if front:
  material=CanvasItemMaterial.new()
  material.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
func haze(p,r,col,op):
 if op<=.002:return
 var s=Vector2.ONE*r if typeof(r)==TYPE_FLOAT or typeof(r)==TYPE_INT else r
 draw_texture_rect(glowtex,Rect2(p-s,s*2.),false,Color(col,op))
func flare(p,r,col,a,angle=0.):
 if a<=.001:return
 haze(p,r*3,col,a*.76)
 var pts=PackedVector2Array()
 for i in 8:
  pts.append(p+Vector2.from_angle(angle+i*PI/4.)*r*(.135 if i%2 else 1. if i%4 else .72))
 draw_colored_polygon(pts,Color(hot,a))
