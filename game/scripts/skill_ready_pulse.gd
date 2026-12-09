extends Control
## One interior energy expansion, below the unchanged icon artwork.
var radius:=30.0
var age:=INF
var blue:=false
var tint:=Color("ffbe4e")
func _ready()->void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
func sample(seconds:float)->void:
 age=seconds;visible=is_finite(age) and age>=0. and age<.55
 if visible:queue_redraw()
func _draw()->void:
 var t:=clampf(age/.55,0.,1.)
 var r:=radius*(1.-pow(1.-t,3.))
 var power:=sin(PI*t)*(1.-t)*.5
 for i in range(12,0,-1):
  draw_circle(Vector2.ZERO,r*float(i)/12.,Color(tint,power/12.),true,-1.,true)
 draw_arc(Vector2.ZERO,minf(radius-1.,r),0.,TAU,96,Color(tint,.60*sin(PI*t)),2.2,true)
