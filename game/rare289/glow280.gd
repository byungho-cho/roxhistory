extends Node2D
# 960 x 960 hero-local coordinates. All effects follow the action player's own clock.
var hero=""
var spear:bool:
 get:return hero=="Hyeokgeose"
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
 var f=60.+video.stream_position*24. if is_instance_valid(video) and video.is_playing() and video.visible else -1.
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
func floor_light(t,ground,tint,color,power):
 halo(ground,431.,tint,power*.32,.18)
 for k in 27:
  var s=fposmod(k*.618+(t-66.)/38.,1.)
  var p=ground+Vector2(315.*sin(k*2.29+s*.55),-13.-s*(180.+170.*sin(k*1.62)*.84))
  var a=power*sin(s*PI)*.81
  ray(p,p+Vector2(1.,-5.-8.*s),color,a,1.7)
  halo(p,11.,tint,a*.65)
 var spread=smoothstep(69.,87.,t)
 for k in 3:
  var st=t*.047+k*TAU/3.
  ellipse(ground,Vector2(310.,39.)*spread,0.,st,st+1.57,tint,.7*power,2.)
func _draw():
 var t=frame
 if t<61 or t>140 or gems.size()==0:return
 var j=clampi(floori(t)-60,0,gems.size()-2)
 var u=t-floorf(t)
 var a=gems[j]
 var b=gems[j+1]
 var tip=Vector2(a[0],a[1]).lerp(Vector2(b[0],b[1]),u)
 var hand=Vector2(a[2],a[3]).lerp(Vector2(b[2],b[3]),u)
 var power=pulse(t,63.,80.,113.,131.)
 var ground=Vector2(458 if spear else 434,862)
 if rear:
  floor_light(t,ground,gold if spear else jade,silk if spear else pearl,power)
 if spear:
  sunrise(t,tip,power)
 else:
  orb(t,tip,hand,power)

func sunrise(t,tip,power):
 var crown=tip+Vector2(2,55)
 var blow=pulse(t,76.,81.,83.,91.)
 var warm=Color("ff661f")
 var second=pulse(t,114.,126.,128.,134.)
 if rear:
  # Six spokes, split by rays. Expand behind the hero as the fist settles.
  var mid=Vector2(458,315)
  var lit=pulse(t,77.,89.,94.,117.)
  var r=182.+123.*smoothstep(77.,109.,t)
  if lit>.003:
   halo(mid,400.,warm,.39*lit)
   for k in 6:
    var th=-PI*.5+TAU*k/6.+.18*smoothstep(82.,112.,t)
    var vec=Vector2.from_angle(th)
    ellipse(mid,Vector2.ONE*r,0,th-.48,th+.48,gold,.66*lit,2.3)
    ellipse(mid,Vector2.ONE*(r-9.),0,th-.34,th+.34,silk,.55*lit,1.35)
    glint(mid+vec*r,15.,silk,.84*lit,th)
    for l in range(-2,3):
     var d=vec.rotated(.166*l)
     ray(mid+d*(r-48.),mid+d*(r+(61. if l==0 else 12.)),gold,lit*(.4 if l==0 else .19),3.2)
  for k in 14:
   var f=fposmod(t*.031+k*.71,1.)
   var z=Vector2(458.+sin(4.*k+f*1.6)*(201.+k*10.),830.-f*713.)
   glint(z,6.+3.*sin(k),silk,sin(PI*f)*power*.77,k+f)
  return
 var spark=pulse(t,65.,77.,111.,123.)
 halo(crown,128.,warm,.57*spark)
 halo(crown,84.,gold,.67*spark)
 var shaft=tip+Vector2(11,721)
 var s=smoothstep(64.,79.,t)
 var gleam=pulse(t,63.,68.,76.,81.)
 for k in 2:
  var q=shaft.lerp(crown,s)
  q.x+=sin(s*TAU*2.4+PI*k)*27.
  glint(q,18.,gold,gleam,.21*k)
 glint(crown,24.+blow*38.,silk,spark,.018*t)
 halo(crown,176.,gold,.77*blow,.115)
 ray(tip+Vector2(0,7),crown+Vector2(1,33),silk,spark*.6,2.2)
 var fist=Vector2(340,119)
 var shine=pulse(t,81.,86.,88.,104.)
 glint(fist+Vector2(-13,5),21.,silk,shine,.4)
 halo(fist,78.,warm,shine*.52)
 var impact=Vector2(630.,857.)
 var impact_scale=smoothstep(124.,137.,t)
 if second>.01:
  halo(impact,174.,gold,.77*second,.28)
  ellipse(impact,Vector2(178.,26.)*impact_scale,0.,0.,TAU,silk,second*.74,2.)
  for k in 9:
   var v=Vector2.from_angle(-.25-k*.326)
   ray(impact+v*impact_scale*43.,impact+v*impact_scale*(58.+(k%3)*25.),gold,second*.71,2.2)

func orb(t,gem,hand,power):
 var emit=pulse(t,64.,75.,78.,89.)
 var arrive=pulse(t,91.,97.,101.,112.)
 var p=hand+Vector2(43.,-67.)
 var shape=pulse(t,90.,97.,111.,120.)
 if rear:
  halo(gem,119.,jade,.52*power)
  var travel=pulse(t,73.,79.,96.,100.)
  if travel>.003:
   for i in 3:
    var pts=PackedVector2Array()
    for k in 69:
     var z=clampf((t-73.-i*1.2)/20.-.49*k/68.,0.,1.)
     var pt=Vector2(680.,126.).lerp(Vector2(176.,182.),z)
     pt.y-=sin(PI*z)*(119.+i*13.)
     pts.push_back(pt)
    draw_polyline(pts,jade if i!=1 else silk,travel*(2.9 if i==0 else 1.5),true)
    halo(pts[0],34.,jade,.76*travel)
    glint(pts[0],14.,pearl,travel,.2*t)
  return
 halo(gem,81.,jade,power*.85)
 glint(gem,19.+emit*17.,pearl,power,.05*t)
 if emit>.005:
  var r=smoothstep(67.,87.,t)
  ellipse(gem,Vector2.ONE*(34.+r*71.),0.,0.,TAU,jade,.72*emit,2.7)
  for i in 8:
   var pt=gem+Vector2.from_angle(i*PI*.25+r*.35)*(40.+r*69.)
   glint(pt,8.,gold,emit,.2)
 if shape<.005:return
 var rad=53.*(.52+.48*smoothstep(90.,99.,t))*(1.-.55*smoothstep(111.,120.,t))
 p.y+=sin(t*.35)*4.
 halo(p,109.,jade,.72*shape)
 halo(p,58.,pearl,.82*shape)
 glint(p,18.+10.*arrive,pearl,shape,t*.08)
 for i in 3:
  var th=PI*i/3.+.029*t
  ellipse(p,Vector2(rad*1.13,rad*.42),th,0.,TAU,jade if i!=1 else silk,shape*.9,2.)
  var s=t*.13+i*PI*.75
  glint(p+(Vector2.from_angle(s)*Vector2(rad*1.13,rad*.42)).rotated(th),10.,silk,shape,.3)
 for i in 15:
  var s=fposmod(t*.042+i*.712,1.)
  var z=p+Vector2(sin(45.*i+.88*s)*(27.+s*82.),34.-s*(105.+(i%4)*13.))
  glint(z,6.+3.*s,pearl,shape*sin(s*PI),s*.72)
