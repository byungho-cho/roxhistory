extends Node2D
var amount=-1.
var aim=Vector2.LEFT
var reach=160.
var clock=0.
func update_mark(phase:float,delta:Vector2,t:float):
 amount=phase
 clock=t
 aim=delta.normalized()
 reach=delta.length()
 queue_redraw()
func _draw():
 var p=clampf(amount,0.,1.)
 var fade=smoothstep(0.,.10,p)*(1.-smoothstep(.91,1.,p))
 var heat=fade*(.44+.48*p+.08*cos(21.*p))
 var red=Color("ff3515")
 var gold=Color("ffce76")
 if heat>0. and reach>72.:
  draw_set_transform(Vector2.ZERO,aim.angle())
  var span=reach-42.
  for j in 32:
   var q=j/32.
   var x=42.+span*q
   var w=14.+q*4.
   var k=sin(PI*q)
   draw_rect(Rect2(x,-w,span/32.+.5,w*2.),Color(.74,.095,.018,heat*.33*k))
  var r=.12+.78*smoothstep(.1,.91,p)
  var x=42.+span*r
  var path=PackedVector2Array([Vector2(x-10.,-11.),Vector2(x,0.),Vector2(x-10.,11.)])
  draw_polyline(path,Color(.54,.09,.01,heat*.6),6.,true)
  draw_polyline(path,Color(1.,.85,.45,heat),3.,true)
  draw_set_transform(Vector2.ZERO)
 draw_set_transform(Vector2.ZERO,0.,Vector2(1.,.44))
 if heat>0.:
  draw_arc(Vector2.ZERO,55.+14.*(1.-p),0.,TAU,90,Color(1.,.66,.22,heat*.8),2.6,true)
