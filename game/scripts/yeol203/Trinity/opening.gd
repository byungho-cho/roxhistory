extends Node2D
const BASE=preload("res://assets/fonts/NotoSansKR.ttf")
const PRINT=preload("res://assets/ui/s40800-relic-codex/ChosunGs.ttf")
const GOLD=Color("ffda8b")
var SER=FontVariation.new()
var pic
var t=0.
var ink=preload("res://scripts/yeol203/Trinity/ink.gd").new()
var tex=GradientTexture2D.new()
const END = 12.76
func _ready():
 SER.base_font=BASE
 SER.variation_opentype={2003265652:535.0}
 pic=preload("res://assets/yeol203/dawn.png")
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 var g=Gradient.new()
 g.offsets=PackedFloat32Array([0.,.21,.48,1.])
 g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.62),Color(1,1,1,.24),Color.TRANSPARENT])
 tex.gradient=g
 tex.width=256
 tex.height=256
 tex.fill=GradientTexture2D.FILL_RADIAL
 tex.fill_from=Vector2(.5,.5)
 tex.fill_to=Vector2(1.,.5)
func label(font,s,x,y,sz,col,anchor=.5,shadow=false):
 var dx=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 var p=Vector2(roundf(x-anchor*dx),roundf(y))
 if shadow:
  draw_string_outline(font,p+Vector2(0,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,6,Color(.045,.018,.022,col.a*.59))
 draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)
func shade(x,y,w,h,c,a,b):
 draw_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)]),PackedColorArray([Color(c,a),Color(c,a),Color(c,b),Color(c,b)]))
func gem(p,r,c):
 if r<0.45:return
 draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r*.7,0),p+Vector2(0,r),p+Vector2(-r*.7,0)]),c)
func line(x,y,x2,c,r=3.):
 draw_line(Vector2(x,y),Vector2(x2,y),c,1.25,true)
 gem(Vector2(x2,y),r,c)
func glow(p,sz,c):
 draw_texture_rect(tex,Rect2(p-sz,2.*sz),false,c)
func particle(i):
 var seed=i*27.124
 var z=(1.+sin(i*5.117))*.5
 var p=Vector2(fposmod(seed*53.+(37.+47.*z)*t,1500.)-130.+cos(seed+1.34*t)*36.,fposmod(seed*127.+(46.+76.*z)*t,885.)-85.)
 var r=(4.+10.*z*z)
 var a=(.45+.42*z)*(1.-smoothstep(523.,641.,p.y))
 if p.distance_to(Vector2(640,280))<276.:a*=.32
 draw_set_transform(p,t*1.15+seed,Vector2(1.,.18+.68*abs(sin(t*2.6+seed))))
 var poly=PackedVector2Array()
 for j in 19:
  var ang=j*TAU/19.
  poly.append(Vector2(cos(ang),sin(ang)*(.5+.16*cos(ang)))*r)
 draw_colored_polygon(poly,Color("ffbad1",a))
 draw_line(Vector2(-.81,-.03)*r,Vector2(.48,.22)*r,Color("fff1e6",a),1.4,true)
 draw_set_transform(Vector2.ZERO)
func film():
 var zoom=1.055-.055*smoothstep(-1.,7.,t)
 var step=.34+.56*(1.-smoothstep(2.85,4.7,t))
 draw_rect(Rect2(0,0,1280,720),Color('120d18'))
 draw_texture_rect(pic,Rect2(Vector2(640,360-100*step)-Vector2(647,362.)*zoom,Vector2(1294,724.)*zoom),false)
 glow(Vector2(794,99),Vector2(225,113),Color(1,.85,.38,.27+.09*sin(3*t)))
 var a=Color("120d18")
 shade(0,0,1280,128,a,.38,0.)
 var edge=620.-16.*step
 var mid=570.-88.*step
 var dark=smoothstep(.34,.9,step)
 shade(0,mid-94,1280,94,a,0.,.22)
 shade(0,mid,1280,edge-mid,a,.22,.77+.23*dark)
 shade(0,edge,1280,696-edge,a,.77+.23*dark,1.)
 draw_rect(Rect2(0,696,1280,24),a)
 for i in 38:particle(i)
 for i in 67:
  var p=Vector2(fmod(i*139.15,1280.)+26.*sin(i+t),fposmod(680.-float(i)*18.-t*(13.+i%25),720.))
  var r=pow(.5+.5*sin(i*39.+t*3.),3.)
  glow(p,Vector2(9,9),Color(1.,.69,.22,r*.48))
  gem(p,2.2*r,Color(1.,1.,.76,r))
 var sun=Vector2(640,360-100*step)+Vector2(-8,194)*zoom
 glow(sun,Vector2(76,76),Color(1.,.70,.18,(.24+.09*sin(5*t))*smoothstep(3.5,4.6,t)))
 var open=smoothstep(.12,.76,t)*(1.-smoothstep(3.4,3.83,t))
 if open>0.:
  var y=68.+15.*(1.-open)
  glow(Vector2(640,59),Vector2(348,99),Color("26121c",.84*open))
  line(500,y-7.,560,Color(GOLD,open),5.)
  line(780,y-7.,720,Color(GOLD,open),5.)
  label(PRINT,"인 연 개 방",640,y,24,Color(GOLD,open),.5,true)
  ink.paint(self,0,Vector2(640,591),.88,t-.6,.267,open)
 var cue=[3.65,5.85,8.14,10.32]
 var hold=[2.14,2.22,2.08,2.25]
 var who=["우람","새봄","한결","한결"]
 var reply=["내가 이 방패로 모두를 지킬게!","우람이가 있으니 정말 든든한걸!","그래! 우리 셋이 힘을 합치면…","세상에 못 해낼 일은 없어!"]
 for j in 4:
  var age=t-cue[j]
  var w=smoothstep(0.,.15,age)*(1.-smoothstep(hold[j]-.18,hold[j],age))
  if w<=.001:continue
  var y=628.+4.*(1.-w)
  var v=w if j<2 else smoothstep(8.14,8.29,t)*(1.-smoothstep(12.39,12.57,t))
  if j>1:y=628.+4.*(1.-v)
  line(513,y-7,593,Color(GOLD,v))
  line(767,y-7,687,Color(GOLD,v))
  label(SER,who[j],640,y,24,Color(GOLD,v),.5,true)
  label(PRINT,reply[j],640,y+59,37 if j==3 else 35,Color("ffebae" if j==3 else "fff9ed",w),.5,true)
 if t>10.22 and t<10.32:
  line(513,621,593,GOLD)
  line(767,621,687,GOLD)
  label(SER,"한결",640,628,24,GOLD,.5,true)
 var bloom=smoothstep(10.26,10.56,t)*(1.-smoothstep(10.56,11.49,t))
 if bloom>0.:
  var core=Vector2(627,514)
  var r=smoothstep(10.26,11.49,t)
  glow(core,Vector2(95.+r*146.,55.+r*57.),Color(1.,.64,.13,.65*bloom))
  glow(core,Vector2(52,44),Color(1.,.96,.71,bloom*.88))
  glow(core,Vector2(95.+r*290.,4.),Color(1.,.93,.67,.88*bloom))
  for i in 22:
   var theta=-PI*(i+.35)/22.
   var k=.48+.52*(.5+.5*cos(18.3*i))
   var pt=core+Vector2(cos(theta),sin(theta)*.67)*((12.+260.*r)*k)
   gem(pt,(1.2+2.4*k)*bloom,Color(1.,.88,.51,.87*bloom))
 var light=smoothstep(11.80,12.72,t)
 if light>0.:
  var p=Vector2(632,520)
  glow(p,Vector2(245,137)*light,Color(1.,.79,.25,light))
  glow(p,Vector2(540,12)*light,Color(1.,.95,.74,light))
  glow(p,Vector2(88,82)*light,Color(1.,1.,.87,light))
 draw_rect(Rect2(0,0,1280,720),Color("0b101e",1.-smoothstep(0.,.51,t)))
func _draw():
 film()
 draw_rect(Rect2(0,0,1280,720),Color("ffedc4",smoothstep(END-.24,END,t)))
