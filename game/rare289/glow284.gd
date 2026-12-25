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
 var f=float({"Yusin":56,"Gwanggaeto":56,"Eulji":40,"Geunchogo":36}[hero])+video.stream_position*24. if is_instance_valid(video) and video.is_playing() and video.visible else -1.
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
func _draw():
 var t=frame
 if t<1. or gems.is_empty():return
 var k=clampi(int(t),0,gems.size()-2)
 var a=gems[k]
 var b=gems[k+1]
 var u=t-floorf(t)
 var v=Vector2(a[0],a[1]).lerp(Vector2(b[0],b[1]),u)
 var w=Vector2(a[2],a[3]).lerp(Vector2(b[2],b[3]),u)
 if hero=="Yusin":
  var cross=pulse(t,103.,104.,105.,110.)
  var open=pulse(t,132.,135.,143.,158.)
  var steel=Color("9feeff")
  if rear:
   var amp=pulse(t,127.,133.,139.,157.)
   for j in 2:
    var dir=-1. if j==0 else 1.
    for i in 14:
     var f=clampf((t-129.-i*.31)/19.,0.,1.)
     var p=Vector2(440.+dir*(75.+f*(258.+i*4.)),820.-(24.+i%5*15.)*sin(PI*f)+14.*cos(i))
     ray(p,p+Vector2(72.*dir*(1.-f),10.*cos(i)),gold,amp*sin(PI*f),2.)
     halo(p,42.,gold,amp*.33,.31)
   return
  if cross>.002:
   glint(Vector2(482,55),47.,silk,cross,.85)
   halo(Vector2(482,55),129.,gold,cross*.84,.19)
  var charge=pulse(t,72.,88.,92.,96.)
  var hold=pulse(t,136.,145.,165.,179.)
  if charge+open+hold<.001:return
  for j in 2:
   var tip=v if j==0 else w
   glint(tip,18.+9.*open,steel,.87*charge+.98*open,t*.03)
   if t<135.:continue
   var h=Vector2(224,226) if j==0 else Vector2(653,526)
   var s=smoothstep(136.+j*4,159.+j*4,t)
   var p=h.lerp(tip,s)
   ray(h,tip,steel,.66*hold,2.4)
   halo(p,58.,steel,.74*hold)
   glint(p,27.,Color.WHITE,hold,t*.031)
   halo(tip,99.,steel,.72*open,.15)
 elif hero=="Gwanggaeto":
  var violet=Color("bd84ff")
  var rise=pulse(t,76.,98.,145.,185.)
  var flash=pulse(t,100.,107.,111.,131.)
  if rise<=0.:return
  if rear:
   var air=pulse(t,94.,109.,121.,157.)
   for i in 27:
    var s=fposmod(i*.647+t*.018,1.)
    var p=Vector2(460.+sin(i*3.47+s*.38)*(174.+i*7.),823.-s*(490.+i*5.))
    var intensity=sin(PI*s)*rise
    halo(p,19.,gold,.7*intensity)
    ray(p,p+Vector2(3.,17.),silk,.77*intensity,1.7)
   for j in 2:
    var x=-1. if j==0 else 1.
    for i in 7:
     var f=clampf((t-98.-i*.85)/30.,0.,1.)
     var start=Vector2(464.+x*118.,582.+i*12.)
     var end=start+Vector2(x*(133.+f*210.),-202.+i*29.)
     ray(start,start.lerp(end,f),gold,air*sin(f*PI)*.56,1.8)
   return
  var s=smoothstep(84.,108.,t)
  var edge=w.lerp(v,s)
  halo(w,76.,violet,.9*rise)
  ray(w-Vector2(3,15),v,violet,.82*rise,6.)
  ray(w-Vector2(3,15),v,silk,.78*rise,1.65)
  glint(edge,25.+flash*12.,silk,rise,t*.015)
  halo(edge,135.,violet,.8*flash)
  halo(edge,188.,gold,.88*flash,.095)
  halo(w,128.,gold,.53*flash,.14)
  for i in 15:
   var f=clampf((t-105.-i*.16)/21.,0.,1.)
   var p=v+Vector2.from_angle(.04+3.06*i/14.)*(19.+f*(104.+i%4*19.))
   glint(p,9.,silk,sin(PI*f),t*.042)
 elif hero=="Eulji":
  var wave=Color("27cbff")
  var amp=pulse(t,83.,87.,116.,134.)
  var focus=pulse(t,85.,89.,93.,107.)
  if rear:
   for j in 3:
    var s=clampf((t-81.-j*4.3)/34.,0.,1.)
    if s<=0. or s>=1.:continue
    var c=Vector2(487.,823.)
    var r=Vector2(42.+s*339.,11.+s*53.)
    ellipse(c,r,0.,0.,TAU,wave,sin(PI*s)*.86,2.4)
    ellipse(c,r+Vector2(9.,4.),0.,-.36*s,PI*.62,pearl,sin(PI*s)*.9,1.8)
    for i in 12:
     var theta=i*TAU/12.+s*.29
     var point=c+r*Vector2.from_angle(theta)
     halo(point,26.,wave,.75*sin(PI*s),.33)
   return
  if amp<.001:return
  var dir=Vector2(.84,-.54)
  halo(v,90.,wave,.9*amp)
  glint(v,24.+13.*focus,pearl,amp,t*.024)
  halo(v,140.,wave,.9*focus,.112)
  for j in 3:
   var s=clampf((t-85.-j*4.4)/25.,0.,1.)
   var center=v+dir*(36.+s*101.)
   var r=Vector2(10.+22.*s,30.+65.*s)
   ellipse(center,r,dir.angle(),0.,TAU,wave,.9*sin(PI*s),2.35)
   ellipse(center,r,dir.angle(),.71+j,2.3+j,pearl,sin(PI*s),2.25)
   ray(v,center,pearl,sin(PI*s)*.61,1.45)
 else:
  var ruby=Color("ff4031")
  var power=pulse(t,66.,76.,131.,156.)
  var sun=pulse(t,72.,91.,115.,149.)
  if power<.001:return
  if rear:
   var center=Vector2(469.,419.)
   var rad=208.+smoothstep(71.,99.,t)*37.
   for r in [rad,rad+8.,rad+29.]:
    ellipse(center,Vector2.ONE*r,0.,-3.41,.29,gold,sun*.66,1.9)
   for j in 33:
    var d=Vector2.from_angle(-PI+j*PI/32.)
    var p=center+d*(rad+17.)
    ray(p-d*6.,p+d*(34. if j%4==0 else 9.),silk,.82*sun,1.8)
    if j%4==0:
     glint(p+d*34.,13.,gold,sun,t*.018)
   for i in 22:
    var f=fposmod(i*.627+t*.016,1.)
    var p=Vector2(477.+sin(i*3.47+f*.48)*(215.+i*7.),803.-f*(423.+i*8.))
    glint(p,10.,gold,sin(f*PI)*power,t*.019+i)
   return
  halo(v,96.,ruby,power)
  glint(v,27.+8.*sin(.2*t),silk,power,t*.024)
  halo(v,164.,gold,pulse(t,68.,74.,77.,96.),.16)
  if t>88. and t<145.:
   var p=Vector2(697,281)
   var a1=pulse(t,88.,104.,125.,144.)
   halo(p,58.,gold,.56*a1)
   glint(p,16.,silk,.86*a1,t*.02)
