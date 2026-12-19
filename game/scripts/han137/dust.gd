extends Node2D
var frame=0
var guard=false
var start=Vector2.ZERO
var end=Vector2.ZERO
var puff
func _ready():
 var grad=Gradient.new()
 grad.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
 var tex=GradientTexture2D.new()
 tex.gradient=grad;tex.fill=GradientTexture2D.FILL_RADIAL;tex.fill_from=Vector2(.5,.5);tex.fill_to=Vector2(1,.5)
 puff=tex
func _draw():
 if frame<0:return
 var fade=1.-smoothstep(144.,226.,frame)
 var rng=RandomNumberGenerator.new()
 var f=mini(frame,103)
 for side in [-1,1]:
  var foot=Vector2(-10,5)
  if absf(end.y-start.y)>10.:
   foot=start.direction_to(end)*7.-start.direction_to(end).orthogonal()*6.
  var origin=start+foot*side
  var prev=origin
  rng.seed=184+side
  for i in range(1,f+1):
   var pt=origin.lerp(end+foot*side,progress[i])
   pt.y+=rng.randf_range(-.45,.45)
   var depth=smoothstep(0.,9.,i)*(1.+.26*smoothstep(30.,70.,i))
   var width=(3.2+rng.randf_range(-.6,.8))*depth
   if width>.1:
    draw_line(prev,pt,Color(.55,.26,.08,.36*fade),width+2.5,true)
    draw_line(prev,pt,Color(.31,.13,.048,.72*fade),width,true)
    draw_line(prev+Vector2.DOWN,pt+Vector2.DOWN,Color(.72,.38,.13,.64*fade),width*.52,true)
    draw_line(prev+Vector2.DOWN*2.6,pt+Vector2.DOWN*2.6,Color(1,.79,.44,.83*fade),1.15,true)
    for j in 2:
     var c=pt+Vector2(rng.randf_range(-2,2),(-1 if j==0 else 1)*rng.randf_range(2,4.6))
     var r=rng.randf_range(.35,1.3)
     draw_circle(c,r,Color(.53,.26,.09,.58*fade))
     draw_circle(c+Vector2.UP*.6,r*.65,Color(.99,.68,.31,.72*fade))
   prev=pt
  if f>40:
   for j in 14:
    var c=prev+Vector2(rng.randf_range(-4,1),rng.randf_range(-4,4))
    var r=rng.randf_range(.8,2.5)*smoothstep(40.,85.,f)
    draw_circle(c,r,Color(.47,.22,.055,.7*fade))
    draw_circle(c+Vector2.UP*.8,r*.74,Color(.87,.51,.2,.8*fade))
 rng.seed=325
 for e in range(0,91,3):
  if frame<e:break
  var impact=e==0
  var p=start.lerp(end,progress[e])
  if impact:p+=Vector2(18,-3)
  for j in (55 if impact else 13):
   var a=(frame-e)/rng.randf_range(18,41)
   var pos=p+Vector2(rng.randf_range(-9,9),rng.randf_range(-5,4))+Vector2(rng.randf_range(-33,38),rng.randf_range(-34,-7))*a
   var r=rng.randf_range(8.,20.)*(.68+a)
   if a>=1.:continue
   if j%4==0:
    if a<.64:draw_circle(pos+Vector2.DOWN*a*(a-.48)*96,1.33-a,Color(.53,.25,.065,.85-a))
   else:
    var size=Vector2(r,r*.68)
    draw_texture_rect(puff,Rect2(pos-size,size*2),false,Color(1,.84,.58,(.28 if impact else .22)*pow(1.-a,1.5)))

const progress=[0.0, 0.0329671, 0.0650827, 0.0963625, 0.1268218, 0.1564759, 0.18534, 0.2134289, 0.2407577, 0.2673408, 0.2931928, 0.3183281, 0.3427608, 0.3665051, 0.3895747, 0.4119835, 0.4337451, 0.4548727, 0.4753799, 0.4952796, 0.5145848, 0.5333084, 0.5514631, 0.5690613, 0.5861154, 0.6026376, 0.61864, 0.6341345, 0.6491327, 0.6636463, 0.6776868, 0.6912654, 0.7043932, 0.7170813, 0.7293404, 0.7411813, 0.7526144, 0.7636501, 0.7742985, 0.7845699, 0.7944741, 0.8040207, 0.8132195, 0.8220798, 0.830611, 0.8388222, 0.8467223, 0.8543202, 0.8616246, 0.868644, 0.8753867, 0.881861, 0.8880749, 0.8940364, 0.8997531, 0.9052327, 0.9104827, 0.9155103, 0.9203227, 0.9249268, 0.9293295, 0.9335374, 0.9375572, 0.9413951, 0.9450574, 0.9485501, 0.9518792, 0.9550504, 0.9580693, 0.9609414, 0.9636719, 0.966266, 0.9687288, 0.9710649, 0.9732792, 0.9753761, 0.9773601, 0.9792352, 0.9810057, 0.9826754, 0.9842481, 0.9857274, 0.9871167, 0.9884194, 0.9896386, 0.9907773, 0.9918382, 0.9928243, 0.9937378, 0.9945813, 0.9953569, 0.9960668, 0.9967128, 0.9972968, 0.9978202, 0.9982846, 0.9986914, 0.9990416, 0.9993362, 0.9995761, 0.9997619, 0.9998943, 0.9999736, 1.0]
