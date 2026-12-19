extends Node2D
var t=0.
func _process(dt):
 if is_visible_in_tree():
  t+=dt
  queue_redraw()
func _draw():
 draw_circle(Vector2(0,-6),23.+2.*sin(t*8.),Color(1,.57,.13,.15))
 for k in 7:
  var q=fposmod(k*.37+t*.5,1.)
  var p=Vector2(7.*sin(q*5.+k*.6)+q*22.,-34.-q*96.)
  for j in 5:draw_circle(p,(6.+q*12.)*(.7+j*.16),Color(1,.97,.81,.036*(1.-q*q)),true,-1,true)
 for k in 6:
  var q=fposmod(k*.71+t*.93,1.)
  draw_circle(Vector2(sin(k+q*6.)*10.,-10.-q*39.),1.8,Color(1.,.82,.3,1.-q))
