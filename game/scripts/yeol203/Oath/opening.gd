extends Node2D
const BASE=preload("res://assets/fonts/NotoSansKR.ttf")
const PRINT=preload("res://assets/ui/s40800-relic-codex/ChosunGs.ttf")
const GOLD=Color("ffda8b")
const CREAM=Color("fff2cf")
var SER=FontVariation.new()
var pic
var t=0.
var ink=preload("res://scripts/yeol203/Oath/ink.gd").new()
var tex=GradientTexture2D.new()
const END = 23.76
func _ready():
 SER.base_font=BASE
 SER.variation_opentype={2003265652:535.0}
 pic=preload("res://assets/links211/Oath/oath.png")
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
 draw_colored_polygon(poly,Color("ffce68",a))
 draw_line(Vector2(-.81,-.03)*r,Vector2(.48,.22)*r,Color("fff4bd",a),1.4,true)
 draw_set_transform(Vector2.ZERO)
func film():
 var zoom=1.055-.055*smoothstep(-1.,7.,t)
 draw_texture_rect(pic,Rect2(Vector2(640,360)-Vector2(647,362.)*zoom,Vector2(1294,724.)*zoom),false)
 glow(Vector2(908,137),Vector2(225,113),Color(1,.85,.38,.27+.09*sin(3*t)))
 var a=Color("120d18")
 shade(0,0,1280,128,a,.38,0.)
 shade(0,333,1280,284,a,0.,.80)
 shade(0,617,1280,103,a,.80,.93)
 for i in 17:particle(i)
 for i in 67:
  var p=Vector2(fmod(i*139.15,1280.)+26.*sin(i+t),fposmod(680.-float(i)*18.-t*(13.+i%25),720.))
  var r=pow(.5+.5*sin(i*39.+t*3.),3.)
  glow(p,Vector2(9,9),Color(1.,.69,.22,r*.48))
  gem(p,2.2*r,Color(1.,1.,.76,r))
 var sun=Vector2(640,360)+Vector2(137,-52)*zoom
 glow(sun,Vector2(76,76),Color(1.,.70,.18,.38+.12*sin(5*t)))
 var open=smoothstep(.12,.76,t)*(1.-smoothstep(3.4,3.83,t))
 if open>0.:
  label(SER,"6-10 첫 승리   ·   단군왕검 합류",640,76,24,Color(CREAM,open),.5,true)
  var y=442.+15.*(1.-open)
  line(456,y-7.,560,Color(GOLD,open),5.)
  line(824,y-7.,720,Color(GOLD,open),5.)
  label(PRINT,"인 연 개 방",640,y,24,Color(GOLD,open),.5,true)
  ink.paint(self,0,Vector2(640,535),1.,t-.6,.267,open)
 var cue=[3.65,5.58,7.86,10.02,13.00,15.20,18.63,20.96,23.57]
 var reply=["하나 된 이 나라를 위해","온 힘을 다해 앞장서겠습니다.","저도 백성들과 함께하며","나라에 보탬이 되는 일꾼이 되겠습니다.","여러 마을이 하나가 되었듯,","이제 우리의 마음도 하나가 되어야 한다.","널리 사람을 이롭게 하는 그 뜻을","고조선의 근본으로 삼으리라."]
 for j in 3:
  var first=cue[2*j]
  var last=cue[[2,4,8][j]]-.09
  var v=smoothstep(first,first+.16,t)*(1.-smoothstep(last-.16,last,t))
  if v<=.001:continue
  var y=598.+4.*(1.-v)
  line(481,y-7,571,Color(GOLD,v))
  line(799,y-7,709,Color(GOLD,v))
  label(SER,["우람","새봄","단군왕검"][j],640,y,24,Color(GOLD,v),.5,true)
 for j in 8:
  var age=t-cue[j]
  var hold=cue[j+1]-cue[j]-(.50 if j==5 else (.09 if j==1 or j==3 else .025))
  var w=smoothstep(0.,.15,age)*(1.-smoothstep(hold-.18,hold,age))
  if w<=.001:continue
  label(PRINT,reply[j],640,657.+3.*(1.-w),38 if j==7 else 35,Color("ffebae" if j==7 else "fff9ed",w),.5,true)
 var bloom=smoothstep(20.96,21.26,t)*(1.-smoothstep(21.26,22.19,t))
 if bloom>0.:
  var core=Vector2(777,306)
  var r=smoothstep(20.96,22.19,t)
  glow(core,Vector2(95.+r*146.,55.+r*57.),Color(1.,.64,.13,.65*bloom))
  glow(core,Vector2(52,44),Color(1.,.96,.71,bloom*.88))
  glow(core,Vector2(95.+r*290.,4.),Color(1.,.93,.67,.88*bloom))
  for i in 22:
   var theta=-PI*(i+.35)/22.
   var k=.48+.52*(.5+.5*cos(18.3*i))
   var pt=core+Vector2(cos(theta),sin(theta)*.67)*((12.+260.*r)*k)
   gem(pt,(1.2+2.4*k)*bloom,Color(1.,.88,.51,.87*bloom))
 var light=smoothstep(23.03,23.72,t)
 if light>0.:
  var p=Vector2(777,306)
  glow(p,Vector2(245,137)*light,Color(1.,.79,.25,light))
  glow(p,Vector2(540,12)*light,Color(1.,.95,.74,light))
  glow(p,Vector2(88,82)*light,Color(1.,1.,.87,light))
 draw_rect(Rect2(0,0,1280,720),Color("0b101e",1.-smoothstep(0.,.51,t)))
func _draw():
 film()
 draw_rect(Rect2(0,0,1280,720),Color("ffedc4",smoothstep(END-.24,END,t)))
