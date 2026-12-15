extends Node2D
var left:=0.
var full:=2.
var age:=0.
var font:=FontVariation.new()
var badge:=StyleBoxFlat.new()
var radius:=40.
var guarding:=false
func _ready():
 hide()
 z_index=12
 font.base_font=preload("res://assets/fonts/NotoSansKR.ttf")
 font.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):800.0}
 badge.bg_color=Color("301d10fa")
 badge.border_color=Color("ffda75")
 badge.set_border_width_all(1)
 badge.set_corner_radius_all(10)
 badge.shadow_size=3
 badge.shadow_color=Color("120a0488")

func clear(icon:Control):
 if not visible:return
 hide()
 age=0.
 icon.scale=Vector2.ONE
 icon.position=Vector2.ZERO
 icon.modulate=Color.WHITE

func present(icon:Control,rect:Rect2,remaining:float,dt:float):
 show()
 guarding=remaining<0.
 left=maxf(0.,remaining)
 age+=dt
 var pulse=.5+.5*cos(age*TAU*2.)
 var zoom=1.+(.275+.025*pulse+.08*(1.-smoothstep(.08,.21,age)))*smoothstep(0.,.075,age+.025)
 var center=rect.get_center()
 icon.pivot_offset=center
 icon.scale=Vector2.ONE*zoom
 icon.position=Vector2(0.,-16.*smoothstep(0.,.10,age))
 icon.modulate=Color(1.+.22*pulse,1.+.22*pulse,1.+.22*pulse,1.)
 position=center+icon.position
 radius=rect.size.x*.5*zoom+6.
 scale=Vector2.ONE*2.
 radius*=.5
 queue_redraw()

func gleam(p:Vector2,r:float):
 for n in 3:
  var pts:=PackedVector2Array()
  for k in 8:
   pts.append(p+Vector2.RIGHT.rotated(PI*k/4.)*(r if k%2==0 else r*.24)*[1.6,1.15,.84][n])
  draw_colored_polygon(pts,[Color(1.,.65,.08,.32),Color(1.,.89,.45,.86),Color.WHITE][n])
func _draw():
 var f=1. if guarding else left/full
 var pulse=.5+.5*cos(age*TAU*2.)
 var c=Color("ffcd42") if guarding or left>.5 else Color("ff9050")
 # Pair adjacent glow shells. The three input/timer strokes below stay exact.
 for j in [7.5,5.5,3.5,1.5]:
  var a=(.08+.095*pulse)*(9.-j)/8.
  draw_arc(Vector2.ZERO,radius+j*.63,0.,TAU,56,Color(c,a*(2.-a)),j*1.6,true)
 draw_arc(Vector2.ZERO,radius,0.,TAU,96,Color("402615da"),4.5,true)
 var end=-PI*.5+TAU*f
 draw_arc(Vector2.ZERO,radius,-PI*.5,end,96,c,3.5,true)
 draw_arc(Vector2.ZERO,radius-1.,-PI*.5,end,96,Color("fff6c9"),1.2,true)
 if not guarding:draw_circle(Vector2.RIGHT.rotated(end)*radius,2.45,Color.WHITE)
 for k in 3:
  var u=age*1.65+k*.36
  var r=(.5+.5*sin(TAU*u))*7.+1.
  gleam(Vector2.RIGHT.rotated([-0.68,-2.65,0.52][k]+.14*sin(u*TAU))*radius,r)
 var top=-radius-29.-1.5*pulse
 draw_style_box(badge,Rect2(-34.,top,68.,21.))
 draw_string(font,Vector2(-34.,top+15.),"패링" if guarding else "연계 %.1f"%(ceilf(left*10.)*.1),HORIZONTAL_ALIGNMENT_CENTER,68.,14,Color("fff4c9"))
 draw_colored_polygon([Vector2(-5.,top+20.),Vector2(5.,top+20.),Vector2(0.,top+25.)],c)
