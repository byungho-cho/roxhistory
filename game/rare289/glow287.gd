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
 var f=float({"Wonhyo":54,"Wanggeon":86,"GangGamchan":82,"KimYunhu":62}[hero])+video.stream_position*24. if is_instance_valid(video) and video.is_playing() and video.visible else -1.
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
 if hero=="Wonhyo":
  var rise=pulse(t,82.,106.,128.,156.)
  var amber=Color("ff9226")
  if rear:
   if rise<=.001:return
   var base=Vector2(480,368)
   for j in 2:
    var r=Vector2.ONE*(129.+j*6.+smoothstep(85.,123.,t)*8.)
    ellipse(base,r,0.,-3.77,-2.05,amber,rise*.43,1.45)
    ellipse(base,r,0.,-.86,.63,amber,rise*.46,1.45)
   for i in 16:
    var f=fposmod(i*.612+t*.014,1.)
    var p=Vector2(480.+(154.+i%6*22.)*cos(i*3.97+.45*f),842.-f*(560.+i*5.))
    var intensity=sin(PI*f)*rise
    halo(p,24.,gold,intensity*.69)
    glint(p,8.+(i%3)*2.,silk,intensity,.031*t)
   return
  if t<=93. or t>=146.:return
  var light=pulse(t,93.,108.,128.,146.)
  var bloom_scale=smoothstep(99.,118.,t)*(1.-smoothstep(128.,145.,t))
  var stem=v-Vector2(0.,9.+41.*bloom_scale)
  halo(v,85.,amber,light,.23)
  halo(stem,74.,gold,light*.72)
  glint(stem,13.,silk,light*.9,.014*t)
  if bloom_scale<.01:return
  for j in range(-3,4):
   var len1=(84.-abs(j)*9.)*bloom_scale
   var axis=Vector2.from_angle(-PI*.5+j*.47)
   var across=axis.orthogonal()
   var petal=PackedVector2Array()
   for i in 33:
    var phi=TAU*i/32.
    var f=1.-abs(i-16.)/16.
    var x=sin(phi)*(.148-.056*f)
    petal.push_back(stem+(axis*f+across*x)*len1)
   draw_colored_polygon(petal.slice(0,32),Color(amber,.095*light))
   ribbon(petal,Color("ffba32") if j%2==0 else amber,.74*light,1.6)
   halo(stem+axis*len1*.48,len1*.46,amber,.33*light)
  for i in 8:
   var phi=TAU*i/8.+.046*t
   var d=Vector2(cos(phi)*46.,sin(phi)*9.)
   glint(v+d*bloom_scale,5.,gold,.8*bloom_scale,phi)
 elif hero=="Wanggeon":
  var red=Color("ff5824")
  if rear:
   var wind=pulse(t,116.,125.,132.,156.)
   if wind<.001:return
   for i in 24:
    var f=clampf((t-116.-i*.25)/28.,0.,1.)
    var intensity=sin(PI*f)*wind
    var p=Vector2(636.-f*490.+cos(i*11.)*94.,728.+sin(i*4.7)*129.-f*f*252.)
    var d=Vector2(37.+i%5*7.,f*59.)
    halo(p,32.,red,intensity*.51,.34)
    ray(p,p+d*intensity,gold,intensity*.88,1.85)
   return
  if t<124. or t>=155.:return
  # The original sweep runs through frame 123. Only reflect light on the held blade.
  var strength=pulse(t,124.,129.,142.,155.)
  var gleam=smoothstep(124.,138.,t)
  var p=Vector2(296.,301.).lerp(v,gleam)
  var flash=pulse(t,133.,138.,140.,148.)
  glint(p,21.+13.*flash,silk,strength,t*.022)
  halo(p,76.,gold,strength*.8)
  halo(p,124.,red,flash*.81,.105)
  spray(Vector2(126.,120.),1.21,1.47,21,159.,t-138.,17.,gold)
 elif hero=="GangGamchan":
  if t<92. or t>=181.:return
  var azure=Color("3b95ff")
  var ice=Color("9cedff")
  var power=pulse(t,92.,104.,151.,181.)
  var flash=pulse(t,117.,126.,129.,144.)
  if rear:
   var ward=pulse(t,106.,127.,145.,171.)
   if ward<=.001:return
   for j in 3:
    var r=Vector2.ONE*(232.+j*12.+31.*smoothstep(109.,145.,t))
    ellipse(Vector2(478.,503.),r,0.,0.,TAU,azure,ward*.48,2.2)
   for i in 20:
    var theta=TAU*i/20.-.008*t
    var p=Vector2(478.,503.)+Vector2.from_angle(theta)*(244.+31.*smoothstep(109.,145.,t))
    glint(p,11.,ice,ward*.87,theta)
   return
  halo(v,78.+flash*17.,azure,.87*power)
  glint(v,21.+10.*flash,ice,power,.023*t)
  for j in 2:
   var r=92.+j*7.
   ellipse(v,Vector2.ONE*r,0.,0.,TAU,azure,power*.8,2.1)
  for i in 8:
   var theta=TAU*i/8.+.02*(t-132.)
   var d=Vector2.from_angle(theta)
   var p=v+d*96.
   ray(v+d*88.,p+d*11.,ice,power*.88,1.9)
   glint(p,9.,silk,power,theta)
  if t>=124. and t<=169.:
   var sword=pulse(t,124.,129.,151.,169.)
   glint(w,20.,ice,sword,.026*t)
   halo(w,63.,azure,.8*sword)
   halo(w,107.,ice,.8*flash,.105)
  for j in 2:
   var f=clampf((t-118.-j*4.)/25.,0.,1.)
   if f<=0. or f>=1.:continue
   ellipse(v,Vector2.ONE*(87.+f*67.),0.,-1.49,3.84,ice,.82*sin(PI*f),2.25)
 elif hero=="KimYunhu":
  if t<94. or t>=152.:return
  var green=Color("32ffb7")
  var focus=pulse(t,94.,118.,126.,143.)
  var flash=pulse(t,121.,125.,127.,135.)
  if rear:
   spray(Vector2(310.,306.),-.1,1.51,19,139.,t-125.,15.,green)
   return
  halo(v,55.,green,focus*.9)
  glint(v,16.,pearl,.9*focus,t*.018)
  if t<125.:
   if t>=124.:w=Vector2(236.,329.)
   var tension=smoothstep(96.,123.,t)
   var arrow=w.lerp(Vector2(513.,346.),1.-tension)
   halo(arrow,44.,green,focus*.76)
   glint(w,18.+flash*11.,pearl,focus,t*.03)
   ray(w,Vector2(508.,344.),green,focus*.8,2.9)
   for j in 3:
    var f=clampf((t-97.-j*6.)/16.,0.,1.)
    if f<=0. or f>=1.:continue
    var pos=w.lerp(Vector2(495.,340.),1.-f)
    ellipse(pos,Vector2(8.,30.)*(1.2-f*.73),.06,0.,TAU,green,sin(PI*f)*.76,1.7)
  if t>=125. and t<138.:
   var f=clampf((t-125.)/1.66,0.,1.)
   var p=Vector2(235.-f*258.,329.-f*17.)
   var vis=pulse(t,125.,126.,127.,137.)
   ray(p,Vector2(339.,336.),green,.84*vis,4.)
   ray(p,Vector2(339.,336.),pearl,.85*vis,1.8)
   halo(p,65.,green,.86*flash,.23)
   glint(p,18.,pearl,flash,.02)
   for j in 2:
    var d=clampf((t-125.-j*1.5)/10.,0.,1.)
    if d>0. and d<1.:
     ellipse(Vector2(290.-d*96.,329.-d*6.),Vector2(7.+d*21.,16.+d*64.),.06,0.,TAU,green,sin(PI*d)*.82,2.)
