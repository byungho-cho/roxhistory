extends Node2D
# 960 x 960 hero-local coordinates. All effects follow the action player's own clock.
var hero=""
var king:bool:
 get:return hero=="Jinheung"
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
 var f=40.+video.stream_position*24. if is_instance_valid(video) and video.is_playing() and video.visible else -1.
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
 if t<41. or t>=134. or gems.is_empty():return
 var k=clampi(int(t),0,143)
 var a=gems[k]
 var b=gems[k+1]
 var u=t-floorf(t)
 var v=Vector2(a[0],a[1]).lerp(Vector2(b[0],b[1]),u)
 var w=Vector2(a[2],a[3]).lerp(Vector2(b[2],b[3]),u)
 if king:
  if rear:
   var wind=pulse(t,73.,78.,80.,100.)
   if wind<.001:return
   for i in 19:
    var step=clampf((t-75.-i*.172)/20.,0.,1.)
    var q=Vector2(657.-step*531.-i*11.,812.+sin(i*2.71)*29.-step*step*(i%5)*24.)
    halo(q,40.,gold,.26*wind,.19)
    ray(q,q+Vector2(58.*step,4.),silk,.61*wind,1.6)
   return
  if t>71. and t<80.:return # baked sword sweep
  var tip=v if t<72. else w
  var guard=w if t<72. else v
  var warm=Color("ff8228")
  var before=pulse(t,49.,58.,65.,70.)
  var after=pulse(t,80.,82.,95.,114.)
  var glimmer=before+after
  var s=smoothstep(50.,65.,t) if t<72. else smoothstep(80.,93.,t)
  var edge=guard.lerp(tip,s)
  var n=(tip-guard).normalized().orthogonal()
  ray(guard+n*5.,tip+n*2.,gold,.8*glimmer,4.)
  ray(guard+n*5.,tip+n*2.,silk,.9*glimmer,1.4)
  halo(edge,78.,warm,glimmer*.75,.36)
  glint(edge,24.+12.*s,silk,.94*glimmer,.23+t*.013)
  if t>=80.:
   var flare=pulse(t,80.,81.,83.,93.)
   halo(tip,117.,gold,.72*flare,.13)
   glint(tip,29.,silk,flare,.24)
   for i in 21:
    var f=clampf((t-80.-i*.14)/17.,0.,1.)
    var point=Vector2(90,357)+Vector2.from_angle(.62-sin(1.62*i)*1.51)*(f*(80.+i*9.))
    var intensity=sin(PI*f)
    ray(point,point+Vector2(12.,6.-sin(i)*12.)*intensity,gold,.84*intensity,1.55)
    halo(point,12.,warm,.82*intensity)
 else:
  var power=pulse(t,51.,71.,106.,124.)
  var sky=pulse(t,66.,80.,101.,115.)
  if rear:
   var pivot=Vector2(475,397)
   for i in 22:
    var s=fposmod(i*.627+t*.021,1.)
    var pt=Vector2(476.+sin(i*3.47+s*.78)*(242.+i*9.),813.-s*(437.+i*6.))
    var bright=sin(PI*s)*power
    halo(pt,20.,jade,.69*bright)
    glint(pt,9.,pearl,.8*bright,t*.024+i)
   if sky<.001:return
   for i in 2:
    ellipse(pivot,Vector2.ONE*(354.+i*9.),0.,-2.58,-.54,gold,.54*sky,1.65)
   for i in 23:
    var direction=Vector2.from_angle(-2.56+i*.09)
    ray(pivot+direction*356.,pivot+direction*(383. if i%4==3 else 369.),silk,.58*sky,1.55)
   return
  halo(v,84.,jade,.86*power)
  glint(v,19.+7.*cos(t*.25),pearl,.96*power,t*.03)
  if sky<.001:return
  var stars=[Vector2(208,95),Vector2(284,49),Vector2(387,58),Vector2(463,21),Vector2(578,43),Vector2(694,22),Vector2(795,52)]
  for i in stars.size():
   var f=smoothstep(66.+i*2.3,70.+i*2.3,t)*sky
   var p=stars[i]
   var last=stars[i-1] if i>0 else v
   ray(last,last.lerp(p,f),pearl,f*.78,1.95)
   halo(p,31.,jade,f*.65)
   glint(p,12.+5.*sin(t*.19+i),silk,f,.021*t)
  if t>80. and t<114.:
   var light=pulse(t,81.,88.,104.,113.)
   var palm=w+Vector2(-38.,-54.)
   ray(stars[6],palm,silk,.62*light,1.3)
   halo(palm,89.,jade,.82*light)
   glint(palm,29.,silk,light,.034*t)
   for j in 6:
    var phi=TAU*j/6.+.036*t
    var d=Vector2.from_angle(phi)
    ellipse(palm+d*20.,Vector2(20.,7.8),phi,0.,TAU,gold,light*.77,1.7)
