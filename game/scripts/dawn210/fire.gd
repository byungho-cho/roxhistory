extends Node2D
var t=0.
func _process(dt):
 if is_visible_in_tree() and not get_parent().get_parent().simulation_paused:
  t+=dt
  queue_redraw()
func _draw():
 draw_circle(Vector2(0,-6),23.+2.*sin(t*8.),Color(1,.57,.13,.15))
 for k in 7:
  var q=fposmod(k*.37+t*.5,1.)
  var p=Vector2(q*(11.*sin(q*4.-t*.6)+26.+4.*sin(t*.79)),-34.-q*103.)
  for j in 3:draw_circle(p,(6.+q*12.)*(.74+j*.3),Color(1,.97,.81,.056*sin(q*PI)*(1.-q*.38)),true,-1,true)
 for k in 6:
  var q=fposmod(k*.71+t*.93,1.)
  draw_circle(Vector2(sin(k+q*6.)*10.,-10.-q*39.),1.8,Color(1.,.82,.3,1.-q))
