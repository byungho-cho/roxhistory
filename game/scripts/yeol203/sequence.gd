extends Node2D
const FACE=preload("res://assets/ui/s40800-relic-codex/ChosunGs.ttf")
const NOTO=preload("res://assets/fonts/NotoSansKR.ttf")
const BRUSH=preload("res://assets/fonts/NanumBrushScript-Regular.ttf")
const GLYPHS="ㄱㅋㆁㄷㅌㄴㅂㅍㅁㅈㅊㅅㆆㅎㅇㄹㅿㆍㅡㅣㅗㅏㅜㅓㅛㅑㅠㅕ"
const GOLD=Color("ffd183")
const PEARL=Color("fff3cd")
const SKY=Color("87d9f9")
const LAMP=Vector2(209,469)
const MID=Vector2(960,385)
var t=0.
var scene
var fog=GradientTexture2D.new()
var dark=FontVariation.new()
var title=Node2D.new()
var gold=ShaderMaterial.new()
func _ready():
 scene=preload("res://assets/yeol203/night.png")
 dark.base_font=NOTO
 dark.variation_opentype={2003265652:610.0}
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 fog.width=256
 fog.height=256
 fog.gradient=Gradient.new()
 fog.gradient.offsets=PackedFloat32Array([0.,.08,.22,.52,.99])
 fog.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.86),Color(1,1,1,.48),Color(1,1,1,.13),Color.TRANSPARENT])
 fog.fill=GradientTexture2D.FILL_RADIAL
 fog.fill_from=Vector2(.5,.5)
 fog.fill_to=Vector2(1.,.5)
 var sh=Shader.new()
 sh.code="""
shader_type canvas_item;
uniform float tm=0.;
float hash(vec2 q){return fract(sin(dot(q,vec2(143.18,76.28)))*4657.366);}
float noise(vec2 p){vec2 i=floor(p);vec2 st=smoothstep(vec2(0.),vec2(1.),fract(p));return mix(mix(hash(i),hash(i+vec2(1.,0.)),st.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),st.x),st.y);}
void fragment(){
 vec2 p=SCREEN_UV*vec2(1920.,1080.);
 float dust=hash(floor(p/1.6));
 float g=noise(p/17.)+.27*noise(p/5.);
 float k=(p.x-534.)/856.+(p.y-355.)*.0011+.13*g+.046*dust;
 float edge=(tm-4.54)*.86-k;
 float band=exp(-abs(edge)*14.)+exp(-abs((tm-5.89)*.93-k)*16.);
 float y=clamp((p.y-250.)/208.,0.,1.);
 vec3 col=mix(vec3(1.,.993,.876),vec3(.94,.59,.176),smoothstep(.24,.95,y));
 col+=.13*(g-.51)+.065*(dust-.49)+band*vec3(.31,.52,.71);
 COLOR=vec4(col,COLOR.a*smoothstep(-.08,.055,edge));
}"""
 gold.shader=sh
 title.material=gold
 title.draw.connect(gild)
 add_child(title)
 for ch in GLYPHS:
  if !NOTO.has_char(ch.unicode_at(0)):print("missing ",ch)
func word(n,font,s,pos,sz,col,edge=0):
 var p=pos-Vector2(roundf(font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5),0)
 if edge>0:n.draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,edge,Color("100f1f",col.a*.88))
 n.draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)
func gild():
 for i in 4:word(title,FACE,"세종대왕"[i],Vector2(651+206*i,436),191,Color.WHITE)
func frame(x):
 t=x
 title.visible=t>4.36
 gold.set_shader_parameter("tm",t)
 queue_redraw()
func g(p,w,h,c,b):
 if b<=.002:return
 draw_texture_rect(fog,Rect2(p-Vector2(w,h),Vector2(w*2,h*2)),false,Color(c,minf(1.,b)))
func streak(p,r,c,a):
 if a<.02:return
 g(p,r*3.,r*3.,c,a*.76)
 for dir in [Vector2(1,0),Vector2(0,.73)]:
  draw_line(p-dir*r,p+dir*r,Color(c,a),1.4,true)
 draw_circle(p,r*.18,Color(PEARL,a),true,-1,true)
func beat(a,b):
 return smoothstep(a,b,t)
func fly(p,q,r,z,u):
 return p.bezier_interpolate(q,r,z,u)
func star(s):
 return fposmod(sin(s*32.53+.41)*315.324,1.)
func approach(v):
 return fly(LAMP,Vector2(408,261),Vector2(388,917),Vector2(965,824),v)
func arc():
 if t>2.1:return
 var u=beat(.36,1.64)
 for i in 125:
  var f=i/125.
  var dt=u-f*.4
  if dt<=0.:continue
  var p=approach(dt)
  var a=(1.-f)*beat(.28,.66)*(1.-beat(1.5,1.99))
  g(p,12,12,Color("ffa136"),.13*a)
  draw_circle(p+Vector2(4.*sin(i*.74),cos(i)*4.)*f,1.9*(1.-f),Color(PEARL,a),true,-1,true)
  if i%3==0:
   var h=f*43
   var k=p+Vector2(sin(i*39.+t*3.),cos(i*.7+t*2.))*h
   g(k,8,8,GOLD,a*.74)
   draw_circle(k,1.6,Color(PEARL,a),true,-1,true)
 var p=approach(u)
 streak(p,31.,GOLD,beat(.29,.54)*(1.-beat(1.57,1.93)))
func pagepos(i):
 var left=i<14
 var k=i%14
 var x=(k%7-3.)*53.+(-229 if left else 229)
 return Vector2(960+x,822.+53.*floor(k/7.)+.000136*pow(absf(x)-196.,2))
func letters():
 for i in 28:
  var p=pagepos(i)
  var c=GLYPHS[i]
  var start=1.27+i*.027
  var ink=beat(start,start+.26)
  if ink>.01:
   draw_set_transform(p,0.,Vector2(1,.76))
   word(self,dark,c,Vector2(0,14),42,Color("512108",.84*ink))
   draw_set_transform(Vector2.ZERO)
  var angle=-PI*.5+TAU*i/28.
  var u=beat(1.82+i*.025,3.31+i*.023)
  var v=beat(4.03+i*.021,4.8+i*.033)
  var q=MID+Vector2(486*cos(angle),250*sin(angle))
  var pos=fly(p,p+Vector2((star(i)-.5)*290,-249),q+Vector2(sin(angle)*203,139),q,u)
  var end=Vector2(626+206*(i%4)+star(i+1)*52,329+star(i+2)*84)
  pos=fly(pos,pos+Vector2(-sin(angle)*129,cos(angle)*68),end+Vector2(-66,66),end,v)
  var a=ink*(1.-smoothstep(.18,.93,v))
  if a<.002:continue
  var col=GOLD.lerp(PEARL,u)
  g(pos,69,56,GOLD,(.65-.39*u)*a)
  for j in 9:
   var z=i*99+j
   var mote=pos+Vector2((star(z+2)-.5)*72,(star(z)-.5)*80)
   g(mote,8,7,GOLD,a*(.24+star(z)*.32))
   draw_circle(mote,1.45,Color(PEARL,a*star(z)),true,-1.,true)
  draw_set_transform(pos,0.,Vector2(1,.76+.24*u))
  word(self,dark,c,Vector2(0,15),42,Color(col,a))
  draw_set_transform(Vector2.ZERO)
func ambience():
 for i in 132:
  var z=star(i*4)
  var a=pow(.5+.5*sin(i+t*(1.5+z*2)),2.)
  var p=Vector2(340+1240*star(i+11),70+565*star(i+19))
  if i%11==0:streak(p,5.,SKY,a*.66)
  else:draw_circle(p,1.58*z,Color(PEARL,a*.8),true,-1.,true)
 for i in 148:
  var z=star(i+417)
  var p=Vector2(88+1750*star(i+183)+28.*sin(t+i*1.28),fposmod(1120*star(i+17)-t*(28.+55*z),985.))
  var a=sin(PI*p.y/985.)*pow(.5+.5*cos(t*2.9+i),2)*(.4+.6*z)
  g(p,14,14,GOLD,.49*a)
  draw_circle(p,z*2.7,Color(PEARL,a),true,-1.,true)
func reveal():
 var k=beat(2.68,3.61)*(1.-beat(4.05,4.65))
 if k>0:
  for r in [1.,1.034]:
   var seg=PackedVector2Array()
   for i in 171:
    var ang=TAU*i/170.*k
    seg.append(MID+Vector2(cos(ang)*531,sin(ang)*300)*r)
   draw_polyline(seg,Color(GOLD,.34*k/r),1.3,true)
 var b=beat(2.9,3.56)*(1.-beat(4.17,4.64))
 g(MID,361,172,Color("2757a0"),.45*b)
 if b>0:
  word(self,FACE,"훈민정음",MID+Vector2(0,35),119,Color(PEARL,b),4)
 var snap=beat(4.18,4.57)*(1.-beat(4.57,5.4))
 g(MID,757,106,GOLD,.52*snap)
 g(MID,450,270,PEARL,.48*snap)
 g(MID,878,9,PEARL,.82*snap)
 for i in 236:
  var d=star(i+92)
  var v=clampf((t-4.4-.21*d)/2.72,0.,1.)
  if v<=0. or v>=1.:continue
  var a=TAU*star(i+19)
  var r=(1.-pow(1.-v,4))*(408.+431.*star(i+12))
  var p=MID+Vector2(r*cos(a),r*sin(a)*.58-92.*v)
  var c=GOLD if i%3 else SKY
  var opacity=pow(1.-v,1.4)
  draw_line(p,p+Vector2(cos(a),sin(a)*.58)*(1.+21.*pow(1.-v,5)),Color(c,opacity),1.+d*1.6,true)
  g(p,14,14,c,opacity*.52)
 var reveal=beat(4.61,5.36)
 if reveal<.001:return
 var accent=beat(5.34,6.18)
 var y=198.
 word(self,FACE,"조 선   ·   제4대 왕",Vector2(960,y),36,Color(GOLD,reveal),3)
 for dx in [-1.,1.]:
  var p=Vector2(960+dx*193.,y-13)
  draw_line(p,p+Vector2(dx*143.*reveal,0),Color(GOLD,reveal*.77),1.5,true)
  draw_set_transform(p,PI/4.)
  draw_rect(Rect2(-4,-4,8,8),Color(GOLD,reveal))
  draw_set_transform(Vector2.ZERO)
 for i in 4:
  var x=651+i*206
  var m=beat(4.64+.2*i,4.98+.2*i)
  g(Vector2(x,362),184,167,Color("f9a238"),.17*m)
  word(self,FACE,"세종대왕"[i],Vector2(x+2,442),191,Color("36170a",beat(5.16+.204*i,5.42+.204*i)),5)
 var s=beat(5.71,5.85)
 if s>0.:
  var pos=Vector2(1441,393)
  draw_set_transform(pos,-.081,Vector2.ONE*(1.+(1.-s)*.79))
  var r=Rect2(-36,-48,72,96)
  draw_rect(r,Color("992727",s))
  draw_rect(r.grow(-4),Color(PEARL,s),false,2.3,true)
  word(self,FACE,"열",Vector2(0,-3),36,Color(PEARL,s))
  word(self,FACE,"전",Vector2(0,35),36,Color(PEARL,s))
  draw_set_transform(Vector2.ZERO)
  g(pos,159,144,GOLD,.58*s*(1.-beat(5.86,6.38)))
 word(self,FACE,"백성을 위해 새 글자 스물여덟 자를 짓다",Vector2(960,560+17*(1.-accent)),42,Color(PEARL,accent),4)
 var gl=beat(5.97,7.24)
 streak(Vector2(529+gl*878,400.-84.*gl),18.,PEARL,.95*sin(gl*PI))
func _draw():
 draw_texture_rect(scene,Rect2(0,0,1920,1080),false)
 var l=.75+.09*sin(t*14.)+.07*cos(28.*t)+.07*sin(8.*t)
 draw_rect(Rect2(0,0,1920,1080),Color("030e25",.43*(1.-beat(.14,1.76))+.1+.15*beat(3.94,5.68)))
 ambience()
 g(LAMP,260,282,Color("fc8e31"),l*.56)
 g(LAMP+Vector2(sin(18*t)*2.,7.*sin(17.*t)),23,53,PEARL,l)
 g(Vector2(231,878),104,145,GOLD,l*.28)
 var f=beat(1.19,1.87)*(1.-beat(1.91,3.47))
 g(Vector2(956,844),696,213,GOLD,f*.89)
 g(Vector2(954,843),529,90,PEARL,f*.79)
 arc()
 letters()
 reveal()
 draw_rect(Rect2(0,0,1920,1080),Color("070e19",1.-beat(0.,.52)))
