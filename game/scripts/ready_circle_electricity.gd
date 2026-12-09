extends Control
## Procedural port of the approved SVG rim; no raster video and no input capture.
const ROTATION_SPEED:=4.19
var radius:=30.0
var age:=0.0
var burst_age:=INF
var tint:=Color("54d0ff")
var head_tint:=Color("a7ecff")
var peak_tint:=Color("d7faff")
var kind:=0
var strength:=1.0
var cached_palette:=PackedColorArray()
var palette_key:=PackedColorArray()
func _ready()->void:
 mouse_filter=MOUSE_FILTER_IGNORE
func update_ready(active:bool,seconds:float,flash_seconds:=INF)->void:
 visible=active;age=seconds;burst_age=flash_seconds
 if active:queue_redraw()
func gradient(f:float,power:float)->Color:
 var stops=[0.,.28,.62,.84,1.]
 var colours=[tint.lerp(Color("30202c"),.35),tint.lerp(Color("353037"),.10),tint,head_tint,peak_tint]
 var opacity=[.025,.32,.74,1.,1.]
 for i in range(1,5):
  if f<=stops[i]:
   var t:float=(f-stops[i-1])/(stops[i]-stops[i-1])
   var colour:Color=colours[i-1].lerp(colours[i],t)
   colour.a=lerpf(opacity[i-1],opacity[i],t)*power
   return colour
 return Color(peak_tint,power)
func _draw()->void:
 var key:=PackedColorArray([tint,head_tint,peak_tint])
 if key!=palette_key:
  palette_key=key;cached_palette.clear()
  for sample_index in 59:cached_palette.append(gradient(float(sample_index)/58.,1.))
 var ref_r:float=[105.,49.9,76.3][kind]
 var offset:=3.6 if kind==0 else 2.8
 var unit:=radius/(ref_r+offset)
 var pulse:=exp(-pow((burst_age-.12),2.)/.035) if is_finite(burst_age) else 0.
 var power:float=[.78,.88,1.][kind]*strength*(.92+.08*sin(age*6.+kind))
 draw_arc(Vector2.ZERO,radius,0.,TAU,128,Color(tint,power*(.10+.50*pulse)),(1.1+1.8*pulse)*unit,true)
 for k in 2:
  var phase:=age*ROTATION_SPEED+kind*1.08+k*PI
  var span:float=(2.40 if k==0 else 2.28)+( .25 if k==0 else .24)*pulse
  var seed:=2. if k==0 else 5.
  var amount:=power*(1. if k==0 else .82)
  var outer:=PackedVector2Array();var inner:=PackedVector2Array();var mid:=PackedVector2Array();var thread:=PackedVector2Array()
  var colours:=PackedColorArray()
  for j in 59:
   var f:=float(j)/58.;var a:=phase+span*(f-1.)
   var taper:=pow(maxf(0.,sin(PI*f)),.52)
   var wave:=taper*(1.12*sin(f*22.-age*11.+seed)+.8*sin(f*58.+age*17.)+.36*sin(f*123.-age*22.))
   var r:=radius+wave*unit
   var width:float=(taper*(.56+3.9*f*f+.88*pow(sin(2.1+f*23.+age*12.),2.)*f)+.9*pulse*taper)*unit
   var flare:=1.1*taper*pow(sin(f*16.-age*10.+seed),4.)*unit
   var direction:=Vector2.from_angle(a)
   outer.append(direction*(r+width+flare));inner.append(direction*(r-width*.70));mid.append(direction*r)
   thread.append(Vector2.from_angle(a+.004)*(r+width*.86+1.8*unit*taper*sin(f*10.+age*6.)))
   var colour:=cached_palette[j];colour.a*=amount;colours.append(colour)
  # A broad soft trail underneath the coloured ribbon replaces a costly blur pass.
  draw_polyline(mid,Color(tint,.16*amount),11.*unit,true)
  var polygon:=PackedVector2Array();var vertex_colours:=PackedColorArray()
  for j in 59:
   polygon.append(outer[j]);vertex_colours.append(colours[j])
  for j in range(57,0,-1):
   polygon.append(inner[j]);vertex_colours.append(colours[j])
  draw_polygon(polygon,vertex_colours)
  draw_polyline_colors(mid,colours,2.4*unit,true)
  draw_polyline(thread.slice(12,47),Color(head_tint,.64*amount),1.05*unit,true)
  for gleam in [[.55,.045],[.70,.09],[.86,.114]]:
   var start:=roundi((gleam[0]+.024*sin(age*12.+gleam[0]*10.))*58.)
   var finish:=roundi((gleam[0]+gleam[1])*58.)
   var path:=mid.slice(start,maxi(start+2,finish))
   if path.size()>1:draw_polyline(path,Color(peak_tint,.9*amount),1.7*unit,true)
