extends Control
## Two continuous, masked rim streams; caller owns the animation clock.
const ROTATION_SPEED := 4.19
var radius := 30.0
var age := 0.0
var tint := Color("ffbe4e")
var strength := 1.0
func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
func update_ready(active:bool,seconds:float)->void:
 visible=active;age=seconds
 if active:queue_redraw()
func _draw()->void:
 # Same normalized shape for all ten skills, no particles or screen-wide bloom.
 var white:=tint.lerp(Color.WHITE,.68)
 for head_index in 2:
  var head:=age*ROTATION_SPEED+head_index*PI
  var path:=PackedVector2Array()
  for i in 33:
   var f:=float(i)/32.
   var a:=head-(1.-f)*1.25
   path.append(Vector2.from_angle(a-PI*.5)*radius)
  for i in range(1,path.size()):
   var power:=pow(float(i)/32.,1.8)*strength*(1. if head_index==0 else .82)
   var taper:=lerpf(.10,1.,pow(float(i)/32.,2.))
   # Aurora stays thin and attached behind each stream.
   draw_line(path[i-1],path[i],Color(tint,.075*power),7.0*taper,true)
   draw_line(path[i-1],path[i],Color(tint,.32*power),3.8*taper,true)
   draw_line(path[i-1],path[i],Color(white,.95*power),1.8*taper,true)
