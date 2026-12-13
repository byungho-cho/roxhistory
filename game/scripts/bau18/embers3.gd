extends "res://design_bau_v38/basic/Bau-Orb-Impact-FX.gd"
var side=1.
var lightmap
var launch=Vector2.ZERO
const RUBY=Color("bb1530")
const FIRE=Color("ff4812")
const SUN=Color("ffb924")
const WHITE=Color("fffbc6")
func _ready():
 super()
 add_child(spray)
 spray.draw.connect(burst)
 light.set_shader_parameter("body_alpha",.96)
 lightmap=GradientTexture2D.new()
 lightmap.width=128
 lightmap.height=128
 lightmap.fill=GradientTexture2D.FILL_RADIAL
 lightmap.fill_from=Vector2(.5,.5)
 lightmap.fill_to=Vector2(1,.5)
 lightmap.gradient=Gradient.new()
 lightmap.gradient.offsets=PackedFloat32Array([0.,.26,.65,1.])
 lightmap.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.72),Color(1,1,1,.12),Color(1,1,1,0)])
func flare(p,r,c,a):
 draw_texture_rect(lightmap,Rect2(p-Vector2.ONE*r,Vector2.ONE*2.*r),false,Color(c,a))
func curve(f):
 var d=impact-launch
 if pattern==1:return launch+d*f+Vector2.UP*sin(PI*f)*(63.+side*16.)*(.78+.45*f)
 if pattern==2:return launch+d*f+Vector2.DOWN*sin(PI*f)*(42.+side*12.)*(1.25-.5*f)
 return launch+d*f+d.orthogonal().normalized()*sin(PI*f)*side*12.
func aim_flame():
 if age<0. or launch==Vector2.ZERO:launch=origin
 var u=clampf((age+.13)/.205,0.,1.)
 veil.visible=age>=-.24 and age<.075
 if not veil.visible:return
 veil.position=curve(u) if u>0 else origin
 veil.rotation=age*8.
 veil.scale=Vector2.ONE*(1.1+1.5*smoothstep(-.24,-.055,age))
 light.set_shader_parameter("phase",age*1.55)
func _draw():
 if age<-.24 or age>.68:return
 var u=clampf((age+.13)/.205,0.,1.)
 var hit=age-.075
 var d=(impact-launch).normalized()
 var normal=d.orthogonal()
 var p=curve(u) if u>0 else origin
 if hit<0.:
  flare(p,45.,FIRE,.72)
  for j in 2:
   var a=j*PI+age*15.
   draw_arc(p,11.+9.*u,a,a+2.4,18,WHITE,1.7,true)
 if u>0. and hit<.39:
  var low=pow(clampf(hit/.37,0.,1.),.74)
  for j in 44:
   var f=j/44.
   if f>u or f<low:continue
   var k=smoothstep(low-.02,low+.24,f)*(1.-smoothstep(.05,.39,hit))
   var w=(.32+.68*f)*(1.+.18*sin(f*27.+age*27.))
   var a=curve(f)
   var b=curve(minf(u,f+.026))
   flare(a,26.*w,FIRE,.11*k)
   for layer in 3:
    var shift=normal*layer*2.5*sin(10.*f+layer*2.+12.*age)*side
    var tailshift=normal*layer*2.5*sin(10.*minf(u,f+.026)+layer*2.+12.*age)*side
    draw_line(a+shift,b+tailshift,Color([RUBY,FIRE,WHITE][layer],k*[.8,1.,.96][layer]),maxf(.6,w*k*[21.,13.,4.][layer]),true)
   if j%2==0:
    var off=normal*(1. if j%4==0 else -1.)*(4.+sin(21.*f+age*12.)*3.+f*6.)
    var tooth=off*(1.35+.85*sin(j*71.+age*12.))
    draw_colored_polygon(PackedVector2Array([a,b+off,a+tooth-d*(12.+8.*cos(j))]),Color(FIRE,k*.72))
   if j%3==0:
    var q=a+normal*sin(j*15.)*(9.+hit*46.)+Vector2.UP*maxf(hit,0.)*45.
    draw_line(q,q-d*6.,Color(SUN,k),2.,true)
 if hit<0.:return
 var a=1.-smoothstep(.0,.45,hit)
 var r=1.-pow(1.-clampf(hit/.35,0.,1.),3.)
 flare(impact,60.*a,FIRE,a)
 flare(impact,32.*a,WHITE,a)
 for j in 27:
  var v=Vector2.from_angle(j*2.4+side)*Vector2(1.,.82)
  var dist=(18.+52.*fposmod(j*.617,1.))*r
  var q=impact+v*dist+Vector2.DOWN*hit*hit*82.
  var k=(1.-smoothstep(.08,.35+fposmod(j*.24,.28),hit))
  if k<.02:continue
  var l=1.+k*(2.+3.*cos(j*3.)*cos(j*3.))
  flare(q,l*2.3,FIRE,k*.84)
  draw_line(q-v*l*1.75,q,Color(RUBY,k),l*.86,true)
  draw_line(q-v*l,q,Color(WHITE if j%3==0 else SUN,k),l*.48,true)


var pattern=0
var spray=Node2D.new()
func present(source:Vector2,target:Vector2,seconds:float,size_ratio:float=1.):
 super(source,target,seconds,size_ratio)
 spray.queue_redraw()
func burst():
 var h=age-FLIGHT
 if h<0. or h>.68:return
 var flash=1.-smoothstep(.0,.21,h)
 var boost=1.12 if side>0 else 1.
 var radius=boost*flash*46.
 spray.draw_texture_rect(lightmap,Rect2(impact-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,Color(WHITE,flash*.88))
 for j in 52:
  var seed0=side*11.3+j*37.23+pattern*3.79
  var rand0=fposmod(sin(seed0)*327.44,1.)
  var rand1=fposmod(cos(seed0*2.4)*567.11,1.)
  var sec=h-.054*rand1
  if sec<0.:continue
  var dir=Vector2.from_angle(j*2.39996+side*.41+rand0*.42)
  var heavy=j%4==0
  var age0=sec/(.31+.31*rand0)
  if age0>=1.:continue
  var fade=1.-smoothstep(.34,1.,age0)
  var travel=(1.-exp(-6.2*sec))*(32.+76.*rand1)*boost
  var path=dir*Vector2(1.,.82)*travel+Vector2(12.*sec,-65.*sec+139.*sec*sec)
  var pt=impact+path
  var w=(5.6 if heavy else 2.1)*(.72+.7*rand0)*fade
  if w<.55:continue
  var length0=w*(1.25+3.3*exp(-7.*sec))
  var axis=dir.rotated(sin(sec*11.+j)*.42)
  var wing=axis.orthogonal()*w
  var tip=pt+axis*length0*.45
  var root=pt-axis*length0
  var sz=w*3.4
  spray.draw_texture_rect(lightmap,Rect2(pt-Vector2.ONE*sz,Vector2.ONE*sz*2.),false,Color(FIRE,fade*.87))
  spray.draw_colored_polygon(PackedVector2Array([root,pt+wing,tip,pt-wing]),Color(RUBY,fade*.9))
  spray.draw_line(root.lerp(pt,.28),tip,Color(SUN,fade),w*1.03,true)
  spray.draw_line(pt,tip,Color(WHITE,fade),w*.68,true)
