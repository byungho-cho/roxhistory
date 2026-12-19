extends Node2D
const BASE=preload("res://assets/fonts/NotoSansKR.ttf")
const PRINT=preload("res://assets/ui/s40800-relic-codex/ChosunGs.ttf")
const BRUSH=preload("res://assets/fonts/NanumBrushScript-Regular.ttf")
const FACE=preload("res://assets/ui/hunt-party-02f/NotoSerifKR-Black.ttf")
const paper=preload("res://assets/ui/haedong-study/open-book-paper.png")
const shelf=preload("res://assets/ui/haedong-study/study-background.png")
const cast=[preload("res://assets/ui/hunt-roster-00110/uram_roster.png"),preload("res://assets/ui/hunt-roster-00110/saebom_roster.png"),preload("res://assets/ui/hunt-roster-00110/han_roster.png")]
const GOLD=Color("ffda8b")
const INK=Color("321e17")
const MUTED=Color("694633")
const RUBY=Color("9c3021")
const TEAL=Color("10413f")
const CREAM=Color("fff2cf")
var SER=FontVariation.new()
var pic
var t=0.
var tex=GradientTexture2D.new()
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
 draw_texture_rect(pic,Rect2(Vector2(640,360)-Vector2(647,362.)*zoom,Vector2(1294,724.)*zoom),false)
 glow(Vector2(794,99),Vector2(225,113),Color(1,.85,.38,.27+.09*sin(3*t)))
 var a=Color("120d18")
 shade(0,0,1280,128,a,.38,0.)
 shade(0,435,1280,182,a,0.,.56)
 shade(0,617,1280,103,a,.56,.93)
 for i in 38:particle(i)
 for i in 67:
  var p=Vector2(fmod(i*139.15,1280.)+26.*sin(i+t),fposmod(680.-float(i)*18.-t*(13.+i%25),720.))
  var r=pow(.5+.5*sin(i*39.+t*3.),3.)
  glow(p,Vector2(9,9),Color(1.,.69,.22,r*.48))
  gem(p,2.2*r,Color(1.,1.,.76,r))
 var open=smoothstep(.12,.76,t)*(1.-smoothstep(2.4,2.83,t))
 if open>0.:
  var y=554.+15.*(1.-open)
  line(456,y-7.,560,Color(GOLD,open),5.)
  line(824,y-7.,720,Color(GOLD,open),5.)
  label(PRINT,"수 호 의   맹 세",640,y,24,Color(GOLD,open),.5,true)
  label(BRUSH,"수호삼결",640,y+108.,126,Color(CREAM,open),.5,true)
 for j in 3:
  var age=t-2.63-j*1.49
  var w=smoothstep(0.,.19,age)*(1.-smoothstep(1.31,1.54,age))
  if w<=.001:continue
  var y=596.+6.*(1.-w)
  line(513,y-7,593,Color(GOLD,w))
  line(767,y-7,687,Color(GOLD,w))
  label(SER,["우람","새봄","한결"][j],640,y,24,Color(GOLD,w),.5,true)
  label(PRINT,["내가 앞을 지키마.","내 힘을 보탤게.","그럼, 길은 내가 열게."][j],640,y+59,35,Color("fff9ed",w),.5,true)
 var light=smoothstep(6.53,7.22,t)
 if light>0.:
  var p=Vector2(632,554)
  glow(p,Vector2(245,137)*light,Color(1.,.79,.25,light))
  glow(p,Vector2(540,12)*light,Color(1.,.95,.74,light))
  glow(p,Vector2(88,82)*light,Color(1.,1.,.87,light))
 draw_rect(Rect2(0,0,1280,720),Color("0b101e",1.-smoothstep(0.,.51,t)))
func _draw():
 film()
