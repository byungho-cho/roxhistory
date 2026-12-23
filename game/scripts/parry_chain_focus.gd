extends Node2D
var left:=0.
var full:=2.
var age:=0.
var font:=FontVariation.new()
var badge:=StyleBoxFlat.new()
var radius:=40.
var guarding:=false
var link_step:=0
var link_total:=0
var ack:Node2D
var ack_at:=-1.
var ack_clock:=0.
var ack_radius:=0.
# A short ring on the accepted portrait, separate from the next input target.
func confirm_link():
 if not visible or guarding:return
 if not is_instance_valid(ack):
  ack=Node2D.new()
  ack.z_index=z_index
  get_parent().add_child(ack)
  ack.draw.connect(draw_ack)
 ack.position=position
 ack_radius=radius*scale.x
 ack_at=ack_clock
 ack.show()
 ack.queue_redraw()

func update_ack(now:float,cancel:bool):
 ack_clock=now
 if ack_at<0.:return
 if cancel or now-ack_at>=.17 or now<ack_at:
  ack.hide()
  ack_at=-1.
 else:ack.queue_redraw()

func draw_ack():
 var phase:=clampf((ack_clock-ack_at)/.17,0.,1.)
 var r:=ack_radius*(1.+.19*(1.-pow(1.-phase,2.)))
 ack.draw_arc(Vector2.ZERO,r,0.,TAU,48,Color("ffdb86",.88*(1.-phase)),4.-2.*phase,true)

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
 if not guarding and link_step>0:
  zoom=1.+(.235+.044*(1.-smoothstep(.10,.24,age)))*smoothstep(0.,.082,age+.03)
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
 var step_cue:=not guarding and link_step>0
 var c=Color("ffcd42") if guarding or left>.5 else Color("ff9050")
 if step_cue:
  pulse=.45+.3*cos(age*TAU)
  f=clampf(f,0.,1.)
 # Pair adjacent glow shells. The three input/timer strokes below stay exact.
 for j in [7.5,5.5,3.5,1.5]:
  var a=(.08+.095*pulse)*(9.-j)/8.
  draw_arc(Vector2.ZERO,radius+j*.63,0.,TAU,56,Color(c,a*(2.-a)),j*1.6,true)
 draw_arc(Vector2.ZERO,radius,0.,TAU,96,Color("402615da"),4.5,true)
 var end=-PI*.5+TAU*f
 draw_arc(Vector2.ZERO,radius,-PI*.5,end,96,c,3.5,true)
 draw_arc(Vector2.ZERO,radius-1.,-PI*.5,end,96,Color("fff6c9"),1.2,true)
 if not guarding:draw_circle(Vector2.RIGHT.rotated(end)*radius,2.45,Color.WHITE)
 for k in (1 if step_cue else 3):
  var u=age*1.65+k*.36
  var r=(.5+.5*sin(TAU*u))*7.+1.
  gleam(Vector2.RIGHT.rotated([-0.68,-2.65,0.52][k]+.14*sin(u*TAU))*radius,r)
 var top=-radius-29.-(0. if step_cue else 1.5*pulse)
 if step_cue:
  var label:="연계 %d/%d" % [link_step,link_total]
  draw_style_box(badge,Rect2(-34.,top,68.,21.))
  draw_string(font,Vector2(-34.,top+15.),label,HORIZONTAL_ALIGNMENT_CENTER,68.,14,Color("fff4c9"))
  draw_colored_polygon([Vector2(-5.,top+20.),Vector2(5.,top+20.),Vector2(0.,top+25.)],c)
  return
 draw_style_box(badge,Rect2(-34.,top,68.,21.))
 draw_string(font,Vector2(-34.,top+15.),"패링" if guarding else "연계 %.1f"%(ceilf(left*10.)*.1),HORIZONTAL_ALIGNMENT_CENTER,68.,14,Color("fff4c9"))
 draw_colored_polygon([Vector2(-5.,top+20.),Vector2(5.,top+20.),Vector2(0.,top+25.)],c)
