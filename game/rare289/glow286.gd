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
 var f=float({"Munmu":42,"Yeon":34,"Jangbogo":68,"Daejoyeong":62}[hero])+video.stream_position*24. if is_instance_valid(video) and video.is_playing() and video.visible else -1.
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
 if hero=="Daejoyeong":t-=1.0
 var k=clampi(int(t),0,gems.size()-2)
 var a=gems[k]
 var b=gems[k+1]
 var u=t-floorf(t)
 var v=Vector2(a[0],a[1]).lerp(Vector2(b[0],b[1]),u)
 var w=Vector2(a[2],a[3]).lerp(Vector2(b[2],b[3]),u)
 if hero=="Munmu":
  var sea=Color("4abaff")
  var crest=pulse(t,78.,92.,114.,145.)
  if rear:
   if crest<.001:return
   for j in 3:
    var f=clampf((t-78.-j*4.)/41.,0.,1.)
    if f<=0. or f>=1.:continue
    var r=Vector2(50.+f*349.,11.+f*54.)
    var base=Vector2(461.,823.)
    ellipse(base,r,0.,-PI,PI,sea,sin(PI*f)*.9,2.65)
    for h in 3:
     var g=h*2.094-f*1.3
     ellipse(base,r+Vector2(5,2),0.,g,g+.9,pearl,sin(PI*f)*.91,1.8)
     halo(base+r*Vector2.from_angle(g),42.,sea,sin(PI*f)*.86,.29)
   for i in 23:
    var s=fposmod(i*.637+t*.022,1.)
    var p=Vector2(467.+sin(i*3.47+s*.38)*(169.+i*7.),829.-s*(210.+i*8.))
    glint(p,9.,pearl,sin(PI*s)*crest,s+i)
   return
  if t<84. or t>144.:return
  var glow=pulse(t,84.,89.,123.,144.)
  var l=smoothstep(84.,101.,t)
  var p=w.lerp(v,l)
  ray(w,v,sea,.85*glow,5.)
  ray(w,v,pearl,.93*glow,1.8)
  halo(p,80.,sea,glow*.9)
  glint(p,24.+10.*l,pearl,glow,t*.027)
  halo(p,136.,sea,pulse(t,97.,101.,102.,117.),.11)
  var center=Vector2(686,388)
  var light=pulse(t,95.,108.,125.,139.)
  halo(center,63.,sea,light*.8)
  glint(center,17.,pearl,.9*light,t*.03)
  for j in 2:
   var angle=PI*j+t*.088
   ellipse(center,Vector2(27.,13.),angle,0.,PI*1.1,sea,light,1.8)
  spray(Vector2(137.,263.),-.84,1.42,15,116.,t-101.,19.,pearl)
 elif hero=="Yeon":
  var fire=Color("ff4925")
  var blaze=Color("ffa73c")
  if rear:
   var hit=pulse(t,113.,117.,119.,137.)
   if hit<=.001:return
   for i in 17:
    var f=clampf((t-114.-i*.17)/20.,0.,1.)
    var point=Vector2(147.+f*(134.+i*19.),823.+cos(1.3*i)*18.-sin(PI*f)*(6.+i%5*9.))
    halo(point,48.,fire,.41*hit,.16)
    ray(point,point+Vector2(67.,6.*sin(i)),blaze,hit*sin(PI*f),1.38)
   return
  if (t>82. and t<112.) or (t>116. and t<151.):
   var power=pulse(t,82.,85.,102.,112.)+pulse(t,116.,118.,133.,151.)
   var light=pulse(t,82.,84.,87.,94.)+pulse(t,116.,120.,123.,132.)
   var p=w.lerp(v,smoothstep(82.,86.,t) if t<112. else smoothstep(116.,121.,t))
   ray(w,v,fire,power,6.)
   ray(w,v,silk,power,1.4)
   halo(p,92.,fire,.87*power)
   glint(p,22.+light*8.,silk,power,.022*t)
   halo(p,137.,blaze,light*.86,.09)
  if t>112. and t<127.:
   var swing=pulse(t,112.,116.,117.,127.)
   for j in 3:
    var path=PackedVector2Array()
    for i in 35:
     var s=smoothstep(112.,117.,t)*i/34.
     var x=lerpf(326.,128.,s)-132.*sin(PI*s)+j*13.
     path.append(Vector2(x,229.+531.*s))
    ribbon(path,fire if j>0 else blaze,swing*(1.-.25*j),3.5 if j==0 else 1.8)
  spray(Vector2(128,758),-.78,1.07,28,195.,t-117.,21.,blaze)
 elif hero=="Jangbogo":
  var blue=Color("36bbff")
  var foam=Color("6dffed")
  var wind=pulse(t,103.,113.,131.,158.)
  if wind<.001:return
  if rear:
   for j in 3:
    var f=clampf((t-102.-4.*j)/37.,0.,1.)
    if f<=0. or f>=1.:continue
    var path=PackedVector2Array()
    for i in 59:
     var s=i/58.*smoothstep(0.,.59,f)
     var p=Vector2(856.-s*733.,760.+sin(s*TAU+f*2.)*39.-s*s*348.+j*18.)
     path.append(p)
     if i%7==0:halo(p,41.,blue,.38*sin(PI*f),.39)
    ribbon(path,foam if j==1 else blue,sin(PI*f)*.88,2.9)
   return
  if t<105.:return
  var shine=pulse(t,106.,113.,131.,152.)
  halo(v,75.,jade,.94*shine)
  glint(v,21.,pearl,shine,t*.021)
  var f=smoothstep(109.,127.,t)
  var p=v+Vector2(94.,-39.)*Vector2.from_angle(PI*(1.-f))
  glint(p,15.,silk,shine,t*.04)
  for j in 3:
   var s=clampf((t-108.-j*4.)/31.,0.,1.)
   if s<=0. or s>=1.:continue
   var path=PackedVector2Array()
   for i in 47:
    var h=i/46.*smoothstep(0.,.75,s)
    var angle=h*TAU*1.04+.59
    var d=Vector2.from_angle(angle)*Vector2(156,105)*(1.-.93*h)
    path.append(Vector2(172.-s*29.+j*17.,245.+j*14.-25.*s)+d)
   ribbon(path,foam if j==1 else blue,sin(PI*s)*.92,2.6)
   glint(path[-1],11.,pearl,sin(PI*s),s*2.8)
  spray(Vector2(308,315),-2.17,.93,20,219.,t-114.,27.,foam)
 elif hero=="Daejoyeong":
  var warm=Color("ff5910")
  var heat=pulse(t,87.,98.,117.,143.)
  if heat<.001:return
  if rear:
   var s=clampf((t-107.)/24.,0.,1.)
   if s<=.0 or s>=1.:return
   var base=Vector2(455,808)
   for j in 3:
    var r=Vector2(85.+s*299.-j*32.,25.+s*31.-j*9.)
    ellipse(base,r,0.,0.,TAU,warm,sin(PI*s)*.87,2.8)
   for i in 19:
    var p=base+Vector2.from_angle(i*TAU/19.)*Vector2(85.+s*295.,25.+s*30.)
    var d=Vector2(cos(i*TAU/19.)*54.,-122.*abs(sin(i*1.7)))
    ray(p,p+d*sin(s*PI),gold,sin(PI*s)*.64,2.15)
    halo(p,54.,warm,.74*sin(PI*s),.25)
   return
  if t>=99. and t<120.:
   for j in 3:
    var trail=PackedVector2Array()
    var begin=maxf(99.,t-10.)
    var end=minf(110.,t)
    if begin>=end:continue
    for i in 46:
     var z=lerpf(begin,end,i/45.)
     var k0=floori(z)
     var row=gems[k0]
     var next=gems[k0+1]
     var before=gems[k0-1]
     var after=gems[k0+2]
     var pos=Vector2(row[0],row[1]).cubic_interpolate(Vector2(next[0],next[1]),Vector2(before[0],before[1]),Vector2(after[0],after[1]),z-k0)
     trail.append(pos.lerp(Vector2(420.,427.),j*.084))
    ribbon(trail,Color("ff9d28") if j==0 else warm,pulse(t,99.,104.,109.,119.)*(.81-.22*j),4.-j)
  var light=pulse(t,88.,93.,97.,101.)+pulse(t,106.,108.,110.,119.)
  halo(v,91.,warm,.92*heat)
  glint(v,20.+13.*light,silk,heat,t*.026)
  halo(v,147.,gold,light*.84,.17)
  spray(Vector2(242,678),-.61,1.46,32,197.,t-108.,21.,gold)
