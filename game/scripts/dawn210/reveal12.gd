extends Control
const TITLE=preload("res://assets/ui/s40800-relic-codex/ChosunGs.ttf")

var body=DemoArt.theme().default_font
var at=0.
var focus=Vector2.ZERO
var tf=Transform2D.IDENTITY
var points=[]
var hits=[]
var radius=0.
var wave=false
var viewport_size=Vector2(960,540)
var dim=0.
var back
var gold
var center
var front
var flare
var appear
var title_pos
func _ready():
 center=viewport_size*.5-Vector2(0.,61.)
 back=ColorRect.new()
 back.size=viewport_size
 back.material=ShaderMaterial.new()
 back.material.shader=load("res://scripts/dawn210/dawn12.gdshader")
 back.material.set_shader_parameter("extent",viewport_size)
 back.material.set_shader_parameter("painting",preload("res://scripts/dawn210/art/dawn.png"))
 back.show_behind_parent=true
 add_child(back)
 gold=Control.new()
 gold.size=viewport_size
 gold.material=ShaderMaterial.new()
 gold.material.shader=load("res://scripts/dawn210/gold12.gdshader")
 gold.material.set_shader_parameter("extent",viewport_size)
 add_child(gold)
 gold.draw.connect(ink)
 front=Control.new()
 front.size=viewport_size
 add_child(front)
 front.draw.connect(glints)
func fit(screen_size:Vector2,safe:Rect2):
 var factor=screen_size.y/540.
 viewport_size=screen_size/factor
 scale=Vector2.ONE*factor
 center=viewport_size*.5-Vector2(0,61)
 center.x=clampf(center.x,safe.position.x/factor+210.,safe.end.x/factor-210.)
 for layer in [back,gold,front]:
  layer.size=viewport_size
  if layer.material:layer.material.set_shader_parameter("extent",viewport_size)
func tick():
 var t=at-hits[0]
 var progress=maxf(t,0.)/2.63
 var r=radius*tf.x.length()*pow(progress,1./1.13) if wave else 960.*(1.-pow(1.-clampf(t/1.26,0.,1.),2.))
 var reach=smoothstep(-.005,.125,t)*(1.-smoothstep(2.66,3.32,t) if wave else 1.-smoothstep(.46,1.17,t))
 dim=smoothstep(4.90,5.70,at)*(1.-smoothstep(8.37,9.43,at))
 var power=smoothstep(-.89,-.03,t)*(1.-smoothstep(0.,.43,t))
 flare=exp(-pow(absf(t-.043)/.149,2.))
 back.material.set_shader_parameter("t",at)
 back.material.set_shader_parameter("src",focus)
 back.material.set_shader_parameter("dim",dim)
 back.material.set_shader_parameter("pulse",power)
 back.material.set_shader_parameter("burst",flare)
 back.material.set_shader_parameter("reach",reach)
 back.material.set_shader_parameter("radius",r)
 back.material.set_shader_parameter("wake",smoothstep(.6,1.58,at)*(1.-smoothstep(4.42,5.4,at)))
 appear=smoothstep(6.18,6.65,at)*(1.-smoothstep(8.4,9.03,at))
 gold.material.set_shader_parameter("age",at)
 title_pos=center+Vector2(0,-11.-10.*(1.-appear))
 queue_redraw()
 gold.queue_redraw()
 front.queue_redraw()
func caption(s,c,px,tint,font=TITLE):
 var pos=(c-Vector2(font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5,-px*.34)).round()
 draw_string_outline(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,3,Color(.045,.024,.01,.44*tint.a))
 draw_string(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)
func jewel(c,r,col):
 draw_colored_polygon(PackedVector2Array([c-Vector2(r,0),c-Vector2(0,r),c+Vector2(r,0),c+Vector2(0,r)]),col)
func star(layer,p,r,a):
 var col=Color(1.,.84,.42,a*.3)
 layer.draw_circle(p,r*1.26,col,true,-1,true)
 layer.draw_circle(p,r*.57,Color(1.,.91,.54,a*.75),true,-1,true)
 layer.draw_line(p-Vector2(r*1.32,0),p+Vector2(r*1.32,0),Color(1.,.9,.6,a),.85,true)
 layer.draw_line(p-Vector2(0,r*1.9),p+Vector2(0,r*1.9),Color(1.,.95,.81,a),.84,true)
func stamp(p,t,k):
 if t<-.46 or t>.95:return
 var size=1.78 if k==0 else 1.
 var x=tf.x.length()/.45*size
 var rise=smoothstep(-.4,-.03,t)*(1.-smoothstep(0.,.24,t))
 for j in range(1,11):
  draw_circle(p-Vector2(0,29.*x),6.9*x*j,Color(1.,.75,.25,rise*.050*(1.-j/12.)))
 var spark=1.-smoothstep(.0,.35,t)
 for j in 14:
  var dx=sin(j*37.3)*44.*x
  var height=(.12+.88*fmod(j*.629,1.))*84.*x*rise
  var foot=p+Vector2(dx,4-absf(dx)*.29)
  draw_line(foot,foot-Vector2(0,height),Color(1,.864,.44,rise*.20),1.26,true)
 if t<0.:return
 var push=1.-exp(-t*6.)
 draw_set_transform(p,0.,Vector2(1.,.45))
 for a in range(3):
  draw_arc(Vector2.ZERO,x*(21.+push*51.+a*2.),0,TAU,64,Color(1,.842,.375,spark*(.56-.16*a)),1.65,true)
 draw_set_transform(Vector2.ZERO)
 var fade=1.-smoothstep(.03,.86,t)
 for j in 26:
  var theta=TAU*(j/26.+k*.02)
  var q=fmod((j+18)*.618,1.)
  var v=Vector2.from_angle(theta)*Vector2(1.,.40)
  var loc=p+v*x*(27.+push*(20.+q*27.))-Vector2(0,9.*t)
  for d in 3:draw_circle(loc,x*(3.+q*3.+d*1.62)*(.68+push*.56),Color(.97,.717,.366,fade*.105),true,-1,true)
  var start=p+v*32.*x
  var tip=start+v*(9.+31.*q)*x*push-Vector2(0,(q*50.+13.)*x*4.*t*(.72-t))
  if t<.72:
   draw_line(tip,tip.lerp(start,.15),Color(1,.781,.268,fade*.7),.74,true)
   jewel(tip,1.1+q*1.28,Color(1.,.908,.573,fade))
  if j%7==0:star(self,loc-Vector2(0,push*31.),3.6,fade)
func crest(c,alpha):
 var col=Color(1.,.738,.347,alpha*.66)
 var ash=Color(.95,.70,.305,alpha*.25)
 var clock=clampf(at-5.,0.,5.)
 draw_set_transform(c,clock*.027,Vector2.ONE*(.862+.081*smoothstep(4.95,5.93,at)))
 for r in [141.,147.,171.,174.,183.]:
  draw_arc(Vector2.ZERO,r,0,TAU,220,ash,1. if r!=174 else 1.42,true)
 for j in 72:
  var dir=Vector2.from_angle(j*TAU/72)
  var perp=dir.orthogonal()
  var tip=dir*(164. if j%2==0 else 157.)
  var u=dir*148.
  draw_polyline(PackedVector2Array([u-perp*6.,tip,u+perp*6.]),ash,1.,true)
  draw_line(dir*175.,dir*(182. if j%3==0 else 178.),ash,.91,true)
  if j%6==0:
   jewel(dir*170.,2.8,col)
 draw_set_transform(c,-clock*.032,Vector2.ONE*.943)
 for j in 16:
  var dir=Vector2.from_angle(j*TAU/16)
  var a=dir*134.;var b=dir*101.;var v=dir.orthogonal()*15.
  draw_polyline(PackedVector2Array([a-v,b,a+v]),Color(.97,.774,.39,alpha*.13),1.,true)
 draw_set_transform(Vector2.ZERO)
 var sweep=1.-pow(1.-smoothstep(6.19,7.23,at),1.65)
 var glint=smoothstep(6.19,6.36,at)*(1.-smoothstep(6.94,7.5,at))*alpha
 if glint>.0:
  for side in [-1.,1.]:
   var angle=PI*.5+side*PI*sweep
   var trail=angle-side*minf(sweep*PI,.98)
   for width in [12.,6.,1.4]:
    draw_arc(c,172.,minf(trail,angle),maxf(trail,angle),52,Color(1.,.74,.31,glint*.92/width),width,true)
   star(self,c+Vector2.from_angle(angle)*172.,5.,glint)
func frame_trim(side,edge,col):
 var pivot=Vector2(center.x+(center.x-21.)*side,21. if edge==-1 else viewport_size.y-21.)
 draw_set_transform(pivot,0.,Vector2(-side,-edge))
 draw_line(Vector2(22.,0),Vector2(center.x-21.,0),Color(col,col.a*.63),1.,true)
 draw_line(Vector2(0,21.),Vector2(0,64.),Color(col,col.a*.4),1.,true)
 draw_polyline(PackedVector2Array([Vector2(0,24),Vector2(0,0),Vector2(24,0),Vector2(24,8),Vector2(8,8),Vector2(8,24),Vector2(0,24)]),col,.94,true)
 draw_polyline(PackedVector2Array([Vector2(13,13),Vector2(32,13),Vector2(39,6),Vector2(91,6)]),Color(col,col.a*.65),.9,true)
 jewel(Vector2(17,17),2.8,col)
 jewel(Vector2(94,6),2.,col)
 draw_set_transform(Vector2.ZERO)
func _draw():
 if at<5.6:
  for i in points.size():stamp(tf*points[i],at-hits[i],i)
  var t=at-hits[0]
  if t>-.98 and t<.03:
   for i in 57:
    var v=fposmod(i*.618+t*1.5,1.)
    var angle=i*2.4+t*.76
    var p=focus+Vector2(0,-17)+Vector2.from_angle(angle)*Vector2(1.,.68)*(11.+130.*(1.-v))
    jewel(p,2.2,Color(1.,.9,.49,sin(PI*v)*smoothstep(-.98,-.4,t)))
 if dim<.002:return
 var fade=1.-smoothstep(8.4,9.03,at)
 var alpha=smoothstep(5.01,5.61,at)*fade
 crest(center,alpha*.575)
 var col=Color(1.,.817,.49,alpha)
 for side in [-1,1]:
  for edge in [-1,1]:frame_trim(side,edge,col)
  var a=center+Vector2(82.*side,-111.)
  draw_line(a,a+Vector2(113.*side*alpha,0),col,.99,true)
  jewel(a-Vector2(side*8.,0),3.6,col)
  var b=center+Vector2(0,64)
  draw_line(b,b+Vector2(184.*side*appear,0),Color(1.,.764,.38,appear*.785),1.,true)
  jewel(b+Vector2(190.*side*appear,0),3.,Color(col,appear))
 jewel(center+Vector2(0,64),5.5,Color(col,appear))
 caption("새 시대 개막",center+Vector2(0,-111),22,col)
 var sub=smoothstep(6.44,6.96,at)*(1.-smoothstep(8.43,9.,at))
 caption("마을을 넘어, 나라의 시대로",center+Vector2(0,102.+7.*(1.-sub)),26,Color(1.,.949,.825,sub))
 for i in 3:
  var a=opacity(i)
  if a<=.001:continue
  pose(self,i)
  for d in [6,4,2]:
   draw_string_outline(TITLE,loc(i)+Vector2(0,d),"고조선"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,125,4,Color(.057,.019,.008,a*.68))
   draw_string(TITLE,loc(i)+Vector2(0,d),"고조선"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,125,Color(.57-.048*d,.27-.02*d,.062,a))
  draw_set_transform(Vector2.ZERO)
func age(i):return at-5.6-i*.30
func opacity(i):return smoothstep(-.098,-.012,age(i))*(1.-smoothstep(8.43,9.04,at))
func anchor(i):return center+Vector2((i-1)*128.,-13.)
func pose(layer,i):
 var d=age(i)
 var push=1.-smoothstep(-.118,.004,d)
 var f=1.+push*.265-.041*exp(-pow(absf(d-.016)*24.,2.))+.009*exp(-pow(absf(d-.087)*16.,2.))
 layer.draw_set_transform(anchor(i)+Vector2(0,1.9*exp(-pow(absf(d-.021)*17.,2.))-push*12.),0.,Vector2.ONE*f)
func loc(i):
 var w=TITLE.get_string_size("고조선"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,125).x
 return Vector2(-w*.5,40.).round()
func ink():
 for i in 3:
  var a=opacity(i)
  if a<=.001:continue
  pose(gold,i)
  gold.draw_string_outline(TITLE,loc(i),"고조선"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,125,1,Color(1.,1.,1.,a))
  gold.draw_string(TITLE,loc(i),"고조선"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,125,Color(1.,1.,1.,a))
  gold.draw_set_transform(Vector2.ZERO)
func glints():
 if dim<.002:return
 for i in 73:
  var x=fposmod(i*.6180339,1.)
  var q=fposmod(i*.4142,1.)
  var p=Vector2(x*viewport_size.x+10.*sin(at*.7+q*18.),fposmod(q*viewport_size.y-at*(7.+x*13.),viewport_size.y))
  if absf(p.x-center.x)<199. and absf(p.y-center.y)<125.:continue
  var a=dim*(.34+.325*sin(i+at*2.))*(1.-smoothstep(275.,354.,p.y))*smoothstep(0.,33.,p.y)
  if i%12==0:star(front,p,2.86,a)
  else:front.draw_circle(p,.43+1.06*q,Color(.985,.754,.413,a),true,-1,true)
 var j=clampf((at-6.24)/1.01,0.,1.)
 star(front,center+Vector2(-185.+370.*j,64),5.3,sin(j*PI)*dim)
 for i in 3:
  var d=age(i)
  if d<0. or d>.68:continue
  var c=anchor(i)
  for k in 32:
   var q=fposmod(k*.618+i*.39,1.)
   var v=Vector2.from_angle(k*2.399+i)*Vector2(1.,.84)
   var p=c+v*(27.+(1.-exp(-d*7.))*(25.+52.*q))+Vector2(0,64.*d*d)
   var a=(1.-smoothstep(.02,.31+q*.33,d))*(.46+q*.53)
   front.draw_line(p-v*(2.+9.*q)*exp(-d*8.),p,Color(1.,.778,.314,a),1.28,true)
   if k%7==0:star(front,p,1.78,a)
