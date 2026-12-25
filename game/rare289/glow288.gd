extends Node2D
# 960 x 960 hero-local coordinates. All effects follow the action player's own clock.
var hero=""
var rear=false
var video:VideoStreamPlayer
var gems=[]
var bloom:GradientTexture2D
var frame=-1.
var gold=Color("ffb027")
var silk=Color("fff4b0")
var jade=Color("2cfca6")
var pearl=Color("b9ffed")
func _ready():
 var mat=CanvasItemMaterial.new()
 mat.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
 material=mat
 var gr=Gradient.new()
 gr.offsets=PackedFloat32Array([0.,.095,.3,.58,1.])
 gr.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.78),Color(1,1,1,.28),Color(1,1,1,.073),Color.TRANSPARENT])
 bloom=GradientTexture2D.new()
 bloom.width=192
 bloom.height=192
 bloom.fill=GradientTexture2D.FILL_RADIAL
 bloom.fill_from=Vector2(.5,.5)
 bloom.fill_to=Vector2(1.,.5)
 bloom.gradient=gr
func _process(_delta):
 var f=float({"Gongmin":56,"ChoeYeong":54}[hero])+video.stream_position*24. if is_instance_valid(video) and video.is_playing() and video.visible else -1.
 if f!=frame:
  frame=f
  queue_redraw()
func halo(p,r,c,a,aspect=1.):
 if a<=.001:return
 var ext=Vector2(r,r*aspect)
 draw_texture_rect(bloom,Rect2(p-ext,ext*2.),false,Color(c,a))
func glint(p,r,c,a,phi=0.):
 if a<=.001:return
 halo(p,r*1.3,c,.61*a)
 var vs=PackedVector2Array()
 for k in 8:
  vs.push_back(p+Vector2.from_angle(phi+PI*k/4.)*r*([1.,.115,.62,.115][k%4]))
 draw_colored_polygon(vs,Color(c,a))
 draw_circle(p,2.6,Color(Color.WHITE,a),true,-1,true)
func ray(p,q,c,a,width):
 if a<=.003:return
 for k in [5.,2.,1.]:
  draw_line(p,q,Color(c,a/(k*k*1.05+.32)),k*width,true)
func ellipse(p,r,rot,start,end,c,a,width):
 if a<=.003:return
 var pts=PackedVector2Array()
 for k in 73:
  var d=lerpf(start,end,k/72.)
  pts.push_back(p+(Vector2.from_angle(d)*r).rotated(rot))
 draw_polyline(pts,Color(c,a),width,true)
func pulse(t,a,b,c,d):
 return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))
func ribbon(points,c,a,size):
 if a<.006 or points.size()<2:return
 for i in [4.,1.9,1.]:
  draw_polyline(points,Color(c,a/(i*i*.87+.49)),i*size,true)

func spray(center,angle,spread,count,travel,t,life,c):
 if t<0. or t>life+5.:return
 for n in count:
  var s=clampf((t-fposmod(n*.87,4.))/life,0.,1.)
  if s<=0. or s>=1.:continue
  var d=Vector2.from_angle(angle+sin(n*8.98)*spread)
  var p=center+d*travel*(.43+.56*abs(cos(21.3*n)))*s+Vector2(0.,travel*.39*s*s)
  var a=sin(PI*s)
  halo(p,13.,c,.74*a)
  ray(p,p+d*(3.+n%4*3.)*a,c,a,1.65)
  if n%4==0:glint(p,7.,silk,.9*a,s*2.)

func _draw():
 var t=frame
 if t<1. or gems.is_empty():return
 t-=1.
 var k=clampi(int(t),0,gems.size()-2)
 var a=gems[k]
 var b=gems[k+1]
 var u=t-floorf(t)
 var v=Vector2(a[0],a[1]).lerp(Vector2(b[0],b[1]),u)
 var w=Vector2(a[2],a[3]).lerp(Vector2(b[2],b[3]),u)
 if hero=="Gongmin":
  var seal=pulse(t,110.,120.,134.,146.)
  var amber=Color("ff9722")
  if rear:
   if seal<=.001:return
   var radius=56.+smoothstep(110.,125.,t)*36.
   halo(v,152.,amber,.85*seal)
   for r in [radius,radius-5.,radius-23.]:
    ellipse(v,Vector2.ONE*r,0.,0.,TAU,gold,.78*seal,1.7)
   for n in 12:
    var d=Vector2.from_angle(TAU*n/12.+t*.013)
    var pt=v+d*(radius-14.)
    var tangent=d.orthogonal()
    ribbon(PackedVector2Array([pt+d*8.,pt+tangent*5.,pt-d*8.,pt-tangent*5.,pt+d*8.]),silk,.89*seal,1.6)
    if n%3==0:glint(v+d*radius,12.,silk,.73*seal,.3)
   return
  var a1=pulse(t,78.,91.,96.,108.)
  var tip=w.lerp(w+Vector2(-99,111),1.-smoothstep(82.,100.,t))
  glint(tip,24.,silk,a1,t*.08)
  halo(tip,61.,gold,a1)
  glint(v+Vector2(-15,-26),24.,silk,seal*.89,.03*t)
  spray(Vector2(290,290),-2.05,1.55,22,186.,t-115.,22.,gold)
  var aura=pulse(t,111.,121.,132.,153.)
  if aura>.001:
   for i in 17:
    var f=fposmod(i*.629+.019*t,1.)
    var p=Vector2(482.+(168.+i%6*21.)*cos(i*3.97+.28*f),837.-f*(485.+i*6.))
    halo(p,16.,gold,sin(PI*f)*aura)
    glint(p,6.+(i%3)*3.,silk,sin(PI*f)*aura,.031*t)
 elif hero=="ChoeYeong":
  var ice=Color("88ccff")
  if rear:
   var surge=pulse(t,94.,99.,101.,115.)
   if surge>.001:
    var f=smoothstep(94.,116.,t)
    for j in 2:
     var radii=Vector2(120.+f*159.+j*25.,24.+f*36.)
     ellipse(Vector2(477,827),radii,.015,2.8+j*.31,5.82+j*.39,gold,surge*.75,2.7-j)
    spray(Vector2(436,831),-1.9,1.4,26,210.,t-94.,17.,gold)
   return
  var light=pulse(t,80.,86.,90.,93.)
  var streak=pulse(t,98.,102.,116.,131.)
  var dir=(v-w).normalized()
  var tip=w.lerp(v,.09+.88*smoothstep(81.,91.,t))
  glint(tip,26.,pearl,light,t*.065)
  halo(tip,72.,ice,light*.7)
  ray(w+dir*18.,v,ice,streak*.69,3.2)
  var pt=v.lerp(w,smoothstep(103.,121.,t)*.91)
  glint(pt,30.,pearl,streak,.21+t*.044)
  halo(pt,66.,ice,streak*.89)
  spray(Vector2(146,183),.72,1.9,21,183.,t-99.,22.,ice)
  spray(Vector2(390,491),2.76,.57,17,213.,t-95.,13.,silk)
  halo(v,82.,ice,streak*.6)
  glint(v,16.,pearl,streak*.91,t*.081)
