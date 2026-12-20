extends RefCounted
const KFONT=preload("res://assets/ui/s40800-relic-codex/ChosunGs.ttf")
var glyph=[]
var chop
var wash
var readings=[]
var halo
var shade=Color("150e12")
func asset(path):
 return load("res://assets/links211/Oath/"+path+".png")
func _init():
 for j in 8:glyph.append(asset("type"+str(j)))
 for j in 2:readings.append(asset("line"+str(j)))
 chop=preload("res://assets/links211/Trinity/seal.png")
 wash=preload("res://assets/links211/Trinity/sumi.png")
 var g=Gradient.new()
 g.offsets=PackedFloat32Array([0.,.14,.48,1.])
 g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.71),Color(1,1,1,.22),Color.TRANSPARENT])
 halo=GradientTexture2D.new()
 halo.gradient=g
 halo.width=192
 halo.height=192
 halo.fill=GradientTexture2D.FILL_RADIAL
 halo.fill_from=Vector2(.5,.5)
 halo.fill_to=Vector2(1.,.5)
func light(c,p,s,color):
 c.draw_texture_rect(halo,Rect2(p-s,2.*s),false,color)
func tile(c,p,r,color):
 c.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r*.61,0),p+Vector2(0,r),p+Vector2(-r*.61,0)]),color)
func dust(c,origin,rad,elapsed,index,fade):
 if elapsed<0. or elapsed>.55:return
 var q=elapsed/.55
 for j in (29 if index==4 else 15):
  var seed=j*48.4+index*9.7
  var a=seed+q*.11
  var z=.5+.5*cos(seed*17.2)
  var p=origin+Vector2(cos(a),sin(a)*.81)*rad*(.42+(.32+.74*z)*(1.-exp(-q*4.)))+Vector2(0,-q*rad*.31)
  var v=fade*pow(1.-q,1.7)
  var size=(1.+2.4*z)*(.48+.64*v)
  light(c,p,Vector2.ONE*size*2.7,Color(1.,.45,.03,.63*v))
  tile(c,p,size,Color(1.,.94,.64,v))
func stamp(c,at,size,age,fade,rot):
 if age<0.:return
 var w=smoothstep(.0,.082,age)
 var scale=1.+.82*(1.-w)
 var a=fade*smoothstep(0.,.044,age)
 var phase=age-.082
 var flash=0. if phase<0. else exp(-phase*9.)
 var dim=size*scale
 light(c,at,Vector2.ONE*size*1.42,Color(1.,.55,.09,a*flash))
 c.draw_set_transform(at,rot-.108*(1.-w))
 c.draw_texture_rect(chop,Rect2(Vector2.ONE*(-dim*.52)+Vector2(1,3),Vector2.ONE*dim*1.04),false,Color(shade,a*.7))
 c.draw_texture_rect(chop,Rect2(Vector2.ONE*(-dim*.5),Vector2.ONE*dim),false,Color(1.+flash,1.+flash,1.+flash,a))
 c.draw_set_transform(Vector2.ZERO)
 if phase>=0.:
  light(c,at,Vector2(size*2.2,size*.056),Color(1.,.91,.48,flash*a*.91))
  dust(c,at,size,phase,4,fade)
func brushed(c,im,dim,phase,modu):
 if phase>=1.:
  c.draw_texture_rect(im,Rect2(-dim*.5,dim),false,modu)
  return
 for j in 52:
  var m=(j+.5)/52.
  var h=clampf(phase*1.32-.32*m+.028*sin(j*12.87)+.019*sin(j*51.6),0.,1.)
  if h>0.:
   c.draw_texture_rect_region(im,Rect2((-0.5+j/52.)*dim.x,-dim.y*.5,dim.x/52.+.17,h*dim.y),Rect2(im.get_width()*j/52.,0.,im.get_width()/52.,h*im.get_height()),modu)
func paint(c,group,center,s,t,beat,fade):
 if fade<=0.:return
 var bg=smoothstep(-.26,.16,t)
 var d=Vector2(820,205)*s
 c.draw_texture_rect(wash,Rect2(center-d*.5,d),false,Color(1.,1.,1.,bg*fade*.78))
 var lightage=t/beat
 for j in 4:
  var delay=t-beat*j
  if delay<0.:continue
  var im=glyph[group*4+j]
  var hit=clampf(delay/(beat*.43),0.,1.)
  var wide=[1.005,.97,1.035,1.045][j]
  var haze=exp(-delay*11.)
  var pt=center+Vector2((j-1.5)*123.,[1.,-3.,2.,-2.][j])*s
  var sz=Vector2.ONE*132.*s*wide*(1.+.29*(1.-smoothstep(0.,.135,delay)))
  var r=[-.061,.044,-.044,.052][j]-.035*(1.-hit)
  var a=fade*smoothstep(0.,.038,delay)
  light(c,pt,Vector2(104,81)*s,Color(1.,.49,.095,haze*.72*a))
  c.draw_set_transform(pt+Vector2(0,4)*s,r)
  brushed(c,im,sz*1.042,hit,Color(.055,.012,.01,.9*a))
  c.draw_set_transform(pt,r)
  var glint=clampf(1.-abs(lightage-4.05-j*.68)*1.41,0.,1.)
  var e=1.+haze*.95+glint*.21
  brushed(c,im,sz,hit,Color(e,e,e,a))
  c.draw_set_transform(Vector2.ZERO)
  dust(c,pt,s*87.,delay-.043,j,fade)
  if glint>0.:
   var pos=pt+Vector2([-33.,26.,-4.,39.][j],[-38.,-42.,-16.,27.][j])*s
   light(c,pos,Vector2(51,3)*s,Color(1.,.92,.63,glint*fade))
   light(c,pos,Vector2(3,21)*s,Color(1.,1.,.89,glint*fade))
   tile(c,pos,6.*s,Color(1.,1.,.9,glint*fade))
 var inkage=t-4.*beat-.01
 stamp(c,center+Vector2(287,18)*s,68.*s,inkage,fade,-.106)
 var han=fade*smoothstep(-.06,.16,inkage)
 if han<.001:return
 var label="개 국 서 약" if group==0 else "천 손 가 호"
 var sz=roundi((44 if group==0 else 50)*s)
 var width=KFONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 var pos=center+Vector2(0.,110.+6.*(1.-han))*s
 var p=pos-Vector2(width*.5,0)
 c.draw_string_outline(KFONT,p+Vector2(0,1),label,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,roundi(7*s),Color(shade,han*.85))
 c.draw_string(KFONT,p,label,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color("fff6da",han))
 for k in [-1,1]:
  var v=pos+Vector2(k*(width*.5+21*s),-sz*.37)
  c.draw_line(v,v+Vector2(k*120.*s*han,0.),Color("f7c05f",han*.8),1.25,true)
  tile(c,v,5.*s,Color("ffe09b",han))
