extends Node2D
var t=0.
# One material and one texture for the hearth, smoke and embers.
static var disc:GradientTexture2D
const EXTENT=Rect2(-36,-168,108,196)
func _ready():
 if disc!=null:return
 var gradient=Gradient.new()
 gradient.offsets=PackedFloat32Array([0.,.91,1.])
 gradient.colors=PackedColorArray([Color.WHITE,Color.WHITE,Color(1,1,1,0)])
 disc=GradientTexture2D.new()
 disc.width=64
 disc.height=64
 disc.gradient=gradient
 disc.fill=GradientTexture2D.FILL_RADIAL
 disc.fill_from=Vector2(.5,.5)
 disc.fill_to=Vector2(1.,.5)

func puff(at:Vector2,r:float,ink:Color):
 var half=Vector2.ONE*(r*1.045)
 draw_texture_rect(disc,Rect2(at-half,half*2.),false,ink)

func _process(dt):
 if is_visible_in_tree() and not get_parent().get_parent().simulation_paused:
  t+=dt
  if (get_global_transform_with_canvas()*EXTENT).intersects(get_viewport_rect()):queue_redraw()
func _draw():
 puff(Vector2(0,-6),23.+2.*sin(t*8.),Color(1,.57,.13,.15))
 for k in 7:
  var q=fposmod(k*.37+t*.5,1.)
  var p=Vector2(q*(11.*sin(q*4.-t*.6)+26.+4.*sin(t*.79)),-34.-q*103.)
  for j in 3:puff(p,(6.+q*12.)*(.74+j*.3),Color(1,.97,.81,.056*sin(q*PI)*(1.-q*.38)))
 for k in 6:
  var q=fposmod(k*.71+t*.93,1.)
  puff(Vector2(sin(k+q*6.)*10.,-10.-q*39.),1.8,Color(1.,.82,.3,1.-q))
