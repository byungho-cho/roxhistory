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
 if bear:
  material.shader=preload(DIR+"mountain_coat.gdshader")
  material.set_shader_parameter("style",.95)
  material.set_shader_parameter("variant",2)
 else:
  material.shader=preload(DIR+"coat.gdshader")
  material.set_shader_parameter("animal",3)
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
 var ratio:=.728 if bear else .59
 var base_x:=minf(368. if bear else 329.,size.x*.5/unit-164.)
 var base_y:=395. if bear else 417.
 # On narrow layouts keep the standing silhouette clear of Rules.
 var edge:=size.x*.5/unit
 var fit:=lerpf(.83,1.,smoothstep(554.,630.,edge)) if bear else 1.
 var origin:=size*.5-Vector2(0,360)*unit+Vector2(base_x,base_y)*unit*(1.-fit)
 draw_set_transform(origin,0,Vector2.ONE*unit*fit)
 var f:=int(clock)-15
 if f>=348:f=48+(f-48)%300
 # First 48 poses at 30 fps, then a 150-pose idle loop at 15 fps.
 var idx:=f if f<48 else 48+((f-48)>>1)
 var region:=Rect2((idx%6)*400,((idx%42)/6)*300,400,300)
 var page:=idx/42
 if bear:
  # Full rate during entry and the windup/slam. Slow breathing uses every other pose.
  if f>=110:idx=79+f-110 if f<194 else 163+((f-194)>>1)
  page=idx/49
  region=Rect2((idx%7)*352,((idx%49)/7)*352,352,352)
 var u:=clampf((clock-15.)/27.,0.,1.)
 var travel:=((edge-base_x)/fit+(182. if bear else 164.))*(1.-u)*(1.-.74*u)
 var altitude:=(1.-u)*((58.+151.*u) if bear else (37.+320.*u))
 var foot:=Vector2(base_x,base_y)
 var center:=foot+Vector2(travel,-altitude-(248. if bear else 141.)*ratio)
 var ground:=clampf(1.-altitude/125.,0.,1.)
 var a:=(clock-landing)/30.
 var roar:=(f-(138. if bear else 150.))/30.
 var rise:float=smoothstep(111.,143.,f)*(1.-pow(smoothstep(156.,171.,f),1.7)) if bear else 0.
 var stamp:float=(f-170.)/30.
 var pad:=foot+Vector2(-51.,-11.)
 var strength:=smoothstep(-.22,.23,roar)*(1.-smoothstep(.8,1.47,roar)) if f>=120 else 0.
 if bear:
  glow(foot+Vector2(travel+35.*rise,-7),161.-19.*ground-40.*rise,34.-6.*ground,Color(.115,.073,.012,.665*ground))
  if stamp>=0. and stamp<1.:
   for j in 3:
    var ph:=clampf((stamp-j*.058)*1.72,0.,1.)
    if ph>0. and ph<1.:
     ring(pad,(158.-j*18.)*(1.-pow(1.-ph,3.)),.18,.02,TAU-.1,(.85-j*.18)*pow(1.-ph,1.45))
   glow(pad,164.,31.,Color(1.,.8,.39,.65*exp(-stamp*9.)))
  for pos in [Vector2(-82,-15),Vector2(-20,0),Vector2(54,-19),Vector2(112,-7)]:
   var contact:=smoothstep(-.1,.04,a-(.28 if pos.x>0 else 0.))
   if pos.x<0:contact*=1.-rise
   glow(foot+pos,34.,9.5,Color(.09,.045,.01,.72*contact))
  glow(center+Vector2(-16,93-76*rise),150,121,Color(1.,.67,.21,.028+.085*strength))
 else:
  glow(foot+Vector2(travel,-7),135.-19.*ground,30.-6.*ground,Color(.115,.073,.012,.57*ground))
  for pos in [Vector2(-80,-6),Vector2(-52,1),Vector2(11,-14),Vector2(39,-9)]:
   var contact:=smoothstep(-.1,.04,a-(.28 if pos.x>0 else 0.))
   glow(foot+pos,25.,7.3,Color(.09,.045,.01,.8*contact))
  glow(center+Vector2(-16,-12),150,121,Color(1.,.67,.21,.023+.095*strength))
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
 var span:=Vector2(640,640 if bear else 480)*ratio
 draw_texture_rect_region(sheets[page],Rect2(center-span*.5,span),region)
 if a>0.15:
  for i in 18:
   var leaf:=foot+Vector2((i*79)%155-102,-1.-(i*11)%6)
   var height:=3.+(i%5)*.85
   var dx:=leaf.x-foot.x+50.
   var delay:=absf(dx)/225.
   var bend:=clampf(((stamp if bear else roar)-delay)/.64,0.,1.)
   var land:=clampf((a-delay)/.46,0.,1.)
   var lint:=sin(i*22.4+clock*.087)*1.3+signf(dx)*(sin(PI*bend)*5.8+sin(PI*land)*3.8)
   draw_colored_polygon(PackedVector2Array([leaf,leaf+Vector2(1.9+lint,-height),leaf+Vector2(1.9,.5)]),Color(.75,.79,.16,.62*smoothstep(.15,.54,a)))
  for i in 17:
   var age:=fposmod(i*.736+clock*.011,1.)
   var at:=foot+Vector2(-123.+fposmod(i*87.5,241.)+9.*sin(6.*age+i),-8.-age*(48.+i%4*13.))
   glow(at,3.,3.,Color(1.,.92,.52,.67*pow(sin(PI*age),3)))
 scatter(foot+Vector2(-66,-4),a,16,.93)
 if bear and stamp>=0. and stamp<1.4:
  scatter(pad,stamp,14,1.21)
  for j in 36:
   var w:=clampf((stamp-fmod(j*.023,.124))/(.59+fmod(j*.314,.76)),0.,1.)
   if w<=0. or w>=1.:continue
   var side:=1. if j%2==0 else -1.
   var pos:=pad+Vector2(side*(22.+(1.-pow(1.-w,3.))*(49.+fmod(j*19.,101.))),-w*(23.+j%5*8.)+9.*cos(j*4.))
   var radius:=(11.+w*28.)
   glow(pos,1.61*radius,radius,Color(.97,.76,.46,.32*sin(PI*pow(w,.49))))
   glow(pos+Vector2(0,-4),radius,radius*.7,Color(1.,.88,.55,.23*sin(PI*pow(w,.39))))
   var b:=clampf(w*1.32,0.,1.)
   if b>=1.:continue
   var stone:=pad+Vector2(side*(11.+(58.+fmod(j*11.,97.))*b),-4.*b*(1.-b)*(13.+fmod(j*37.,58.))+j%9)
   var axis:=Vector2.from_angle(j*12.7+b*7.)*(2.1+j%4)
   var right:=axis.orthogonal()*.72
   var ink:=Color(.27,.145,.09,sin(PI*sqrt(b)))
   draw_colored_polygon(PackedVector2Array([stone-axis,stone+right,stone+axis,stone-right]),ink)
   draw_colored_polygon(PackedVector2Array([stone-axis,stone+right,stone+axis]),Color(.95,.69,.38,ink.a))
 if strength>0.:
  var mouth:=center+(Vector2(-105.+136.*rise,52.-174.*rise) if bear else Vector2(-88,-54))
  if bear:glow(mouth+Vector2(-18,-6),39.,13.,Color(.98,.91,.87,.18*strength))
  else:scatter(foot+Vector2(-49.,-4.),roar,9,1.12)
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
