extends Control
var clock := 0.
const DIR = "res://assets/ui/forest-selection-preview/"
var sheets: Array[Texture2D] = []
var mist: GradientTexture2D
var bear: bool
var landing := 42.

func configure(is_bear: bool):
 bear=is_bear
 show_behind_parent=true
 var name_prefix="bear" if bear else "tiger"
 for i in 5:
  sheets.append(load(DIR+name_prefix+str(i)+".webp"))

func _ready():
 mouse_filter=MOUSE_FILTER_IGNORE
 material=ShaderMaterial.new()
 material.shader=preload(DIR+"boss_rim.gdshader")
 var g=Gradient.new()
 g.offsets=PackedFloat32Array([0.,.32,.64,1.])
 g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.72),Color(1,1,1,.26),Color(1,1,1,0)])
 mist=GradientTexture2D.new()
 mist.width=128
 mist.height=128
 mist.gradient=g
 mist.fill=GradientTexture2D.FILL_RADIAL
 mist.fill_from=Vector2(.5,.5)
 mist.fill_to=Vector2(1.,.5)
func glow(c:Vector2,w:float,h:float,col:Color):
 draw_texture_rect(mist,Rect2(c-Vector2(w,h),Vector2(w,h)*2.),false,col)
func ring(c:Vector2,rad:float,flat:float,begin:float,end:float,alpha:float):
 for j in 4:
  var pts:=PackedVector2Array()
  var cols:=PackedColorArray()
  for i in 41:
   var t:=i/40.
   var a:=lerpf(begin,end,t)
   pts.append(c+Vector2(cos(a),sin(a)*flat)*(rad+j*1.6))
   cols.append(Color(1.,.91,.62,alpha*sin(t*PI)*(1. if j==0 else .16)))
  draw_polyline_colors(pts,cols,1.8 if j==0 else 3.,true)
func scatter(pos:Vector2,t:float,amount:int,force:float):
 if t<0 or t>1.3:return
 for i in amount:
  var u:=clampf((t-fmod(i*.037,0.14))/(.47+fmod(i*.317,.65)),0.,1.)
  if u<=0 or u>=1:continue
  var side:=1. if i%2==0 else -1.
  var plume:=pos+Vector2(side*(8.+(1.-pow(1.-u,3.))*(24.+fmod(i*23.,44.))),-u*(16.+fmod(i*11.,22.))+sin(i*9.)*6.)*force
  var r:=force*(8.+22.*u)
  glow(plume,r*1.28,r,Color(1.,.84,.51,.24*sin(PI*pow(u,.65))))
  var bit:=pos+Vector2(side*(4.+(35.+fmod(i*39.,62.))*u),-sin(PI*u)*(8.+fmod(i*23.,49.)))*force
  var d:=Vector2.from_angle(5.*i+6.*u)*force*(2.+i%4)
  var color:=Color("d7dd56") if i%3 else Color("758a19")
  color.a=sin(PI*sqrt(u))
  draw_colored_polygon(PackedVector2Array([bit-d,bit+d.orthogonal()*.38,bit+d,bit-d.orthogonal()*.38]),color)
func _draw():
 if clock<15:return
 var unit:float=get_parent()._scale()
 if unit<=0.:return
 var ratio:=.69 if bear else .59
 var base_x:=minf(392. if bear else 329.,size.x*.5/unit-164.)
 var base_y:=395. if bear else 417.
 draw_set_transform(size*.5-Vector2(0,360)*unit,0,Vector2.ONE*unit)
 var f:=int(clock)-15
 if f>=348:f=48+(f-48)%300
 # First 48 poses at 30 fps, then a 150-pose idle loop at 15 fps.
 var idx:=f if f<48 else 48+((f-48)>>1)
 var region:=Rect2((idx%6)*320,((idx%42)/6)*240,320,240)
 var u:=clampf((clock-15.)/27.,0.,1.)
 var edge:=size.x*.5/unit
 var travel:=(edge+164.-base_x)*(1.-u)*(1.-.74*u)
 var altitude:=(1.-u)*((51.+214.*u) if bear else (37.+320.*u))
 var foot:=Vector2(base_x,base_y)
 var center:=foot+Vector2(travel,-altitude-(153. if bear else 141.)*ratio)
 var ground:=clampf(1.-altitude/125.,0.,1.)
 var a:=(clock-landing)/30.
 var roar:=(f-150.)/30.
 var strength:=smoothstep(-.22,.23,roar)*(1.-smoothstep(.8,1.47,roar)) if f>=120 else 0.
 glow(foot+Vector2(travel,-7),123.-19.*ground,26.-6.*ground,Color(.115,.073,.012,.66*ground))
 for pos in [Vector2(-80,-6),Vector2(-52,1),Vector2(11,-14),Vector2(39,-9)]:
  var contact:=smoothstep(-.1,.04,a-(.28 if pos.x>0 else 0.))
  glow(foot+pos,23.,6.6,Color(.09,.045,.01,.8*contact))
 glow(center+Vector2(-16,-12),150,121,Color(1.,.67,.21,.065+.15*strength))
 for j in 2:
  var dust:=clampf((a-j*.28)/.71,0.,1.)
  if dust>0. and dust<1.:
   for k in 8:
    var pos:=foot+Vector2(-62.+j*89.+(k-3.5)*(5.+dust*12.),-4.-j*7.-dust*(8.+k%3*6.))
    glow(pos,12.+dust*19.,6.+dust*11.,Color(.97,.76,.39,.19*sin(PI*sqrt(dust))))
 if a>=0. and a<.53:
  var prog:=a/.53
  ring(foot+Vector2(-62.,-5.),82.*(1.-pow(1.-prog,3.)),.23,.08,PI-.1,.64*pow(1.-prog,1.4))
 scatter(foot+Vector2(24,-13),a-.26,12,.81)
 var span:=Vector2(640,480)*ratio
 draw_texture_rect_region(sheets[idx/42],Rect2(center-span*.5,span),region)
 if a>0.15:
  for i in 18:
   var leaf:=foot+Vector2((i*79)%155-102,-1.-(i*11)%6)
   var height:=3.+(i%5)*.85
   var dx:=leaf.x-foot.x+50.
   var delay:=absf(dx)/225.
   var bend:=clampf((roar-delay)/.64,0.,1.)
   var land:=clampf((a-delay)/.46,0.,1.)
   var lint:=sin(i*22.4+clock*.087)*1.3+signf(dx)*(sin(PI*bend)*5.8+sin(PI*land)*3.8)
   draw_colored_polygon(PackedVector2Array([leaf,leaf+Vector2(1.9+lint,-height),leaf+Vector2(1.9,.5)]),Color(.75,.79,.16,.62*smoothstep(.15,.54,a)))
  for i in 17:
   var age:=fposmod(i*.736+clock*.011,1.)
   var at:=foot+Vector2(-123.+fposmod(i*87.5,241.)+9.*sin(6.*age+i),-8.-age*(48.+i%4*13.))
   glow(at,3.,3.,Color(1.,.92,.52,.67*pow(sin(PI*age),3)))
 scatter(foot+Vector2(-66,-4),a,16,.93)
 if bear:
  var stamp:=(f-148.)/30.
  if stamp>=0. and stamp<.68:
   var p:=stamp/.68
   var paw:=foot+Vector2(-20,1)
   scatter(paw,stamp,13,1.22)
   ring(paw,97.*(1.-pow(1.-p,3.)),.19,.06,PI-.08,.57*pow(1.-p,2.))
   for j in 7:
    glow(paw+Vector2((j-3)*(6.+p*17.),-p*(8.+(j%3)*9.)),12.+24.*p,11.+p*9.,Color(.93,.66,.35,.27*sin(PI*sqrt(p))))
 if strength>0.:
  var mouth:=center+(Vector2(-104,-43) if bear else Vector2(-88,-54))
  scatter(foot+Vector2(-49.,-4.),roar,9,1.12)
  glow(mouth,44,28,Color(1.,.73,.29,.12*strength))
  for i in 3:
   var p:=(roar-i*.19)/.74
   if p<0. or p>1.:continue
   ring(mouth,11.+78.*p,.94,2.68-.34*p,4.26+.18*p,.31*sin(PI*sqrt(p)))
   glow(mouth+Vector2(-34.*p,-17.*p),20.+23.*p,10.+18.*p,Color(1.,.93,.74,.21*sin(PI*p)))
  for i in 13:
   var p:=fposmod(roar+i*.63,1.)
   var c:=mouth+Vector2.from_angle(2.72+fmod(i*.917,1.57))*(10.+p*83.)
   glow(c,2.2,2.2,Color(1.,.90,.57,strength*sin(p*PI)))
