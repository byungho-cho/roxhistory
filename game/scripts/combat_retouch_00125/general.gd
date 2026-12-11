extends "res://scripts/combat_retouch_00125/general_fx.gd"
func source_clock(t:float)->float:
 if t<.90:return t
 if t<1.25:return .90+(t-.90)*2.
 if t<1.35:return t+.35
 if t<1.60:return 1.70+(t-1.35)*2.
 return t+.60
func update():
 var clock=float(battle.elapsed)
 battle.elapsed=started+source_clock(clock-started)
 super.update()
 battle.elapsed=clock
func motion():
 if started<0.:return
 var clock=float(battle.elapsed)
 var t=clock-started
 battle.elapsed=started+source_clock(t)
 super.motion()
 battle.elapsed=clock
 fx_canvas=battle.paint;fx_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
 # Brief inward-moving, tapered gold filaments: air energy, rather than a solid ring.
 for phase in 2:
  var begin=.90 if phase==0 else 1.35
  var end=1.25 if phase==0 else 1.60
  if t<begin or t>=end:continue
  var age=(t-begin)/(end-begin)
  var center=battle.campaign_saebom.palm()
  for i in 13:
   var progress=fposmod(age*1.35+float(i)*.137,1.)
   var angle=float(i)*2.39996+phase*.43
   var ray=Vector2(cos(angle),sin(angle)*.72)
   var radius=lerpf(47.+float(i%4)*8.,4.,pow(progress,.8))
   var p=center+ray*radius-Vector2(0.,sin(PI*progress)*8.)
   var tangent=(-ray+Vector2(.1*sin(angle),-.2)).normalized()
   var life=sin(PI*progress)*smoothstep(0.,.14,age)*(1.-smoothstep(.83,1.,age))
   var pts=PackedVector2Array();var widths=PackedFloat32Array();var alphas=PackedFloat32Array()
   for k in 9:
    var u=float(k)/8.
    pts.append(p-tangent*(1.-u)*(8.+i%3*4.)+ray.orthogonal()*sin(PI*u)*2.)
    widths.append(.8*sin(PI*u));alphas.append(life*sin(PI*u)*.55)
   feather(pts,widths,alphas,Color(1.,.82,.26,.55))
   gleam(p,Vector2(2.,2.),Color(1.,.95,.61,life*.45))
 # Layered, individually fading dash wisps, spray and impact light.
 var axis=home.direction_to(prey);var side=axis.orthogonal();var far=prey+axis*85.
 for pass_index in 2:
  var at=1.25 if pass_index==0 else 1.60
  var age=t-at
  if age<0. or age>.62:continue
  var a=home+axis*34. if pass_index==0 else far
  var b=far if pass_index==0 else home
  var direction=a.direction_to(b);var normal=direction.orthogonal()
  var reach=clampf(age/.10,0.,1.)
  for lane in 5:
   var pts=PackedVector2Array();var widths=PackedFloat32Array();var alphas=PackedFloat32Array()
   for k in 31:
    var u=float(k)/30.*reach
    var local_age=age-u*.10
    var life=(1.-smoothstep(.04,.34+float(lane)*.045,local_age))*sin(PI*u)
    var spread=(float(lane)-2.)*(5.+local_age*18.)+sin(u*PI*2.+lane)*4.*sin(PI*u)
    pts.append(a.lerp(b,u)-Vector2(0.,32.+lane*2.)+normal*spread-Vector2(0.,local_age*6.))
    widths.append((3.+lane%2*2.)*sin(PI*u));alphas.append(life*.42)
   feather(pts,widths,alphas,Color(1.,.77,.22,.65))
  for i in 25:
   var u=.04+float(i%13)*.073
   if u>reach:continue
   var local_age=age-u*.10
   var life=(1.-smoothstep(.07,.31+float(i%4)*.045,local_age))*smoothstep(0.,.02,local_age)
   var sign_side=-1. if i%2 else 1.
   var p=a.lerp(b,u)-Vector2(0.,32.)+normal*sign_side*(3.+local_age*(29.+i%4*12.))-Vector2(0.,local_age*(8.+i%3*9.))
   gleam(p,Vector2(2.8,2.8)*life,Color(1.,.93,.50,.70*life))
   if life>.1:fx_canvas.draw_line(p-direction*3.*life,p+direction*3.*life,Color(1.,1.,.8,.55*life),.7,true)
func ground_effect(layer:Node2D):
 if started<0.:return
 var t=float(battle.elapsed)-started
 var axis=home.direction_to(prey);var far=prey+axis*85.
 var previous=fx_canvas;fx_canvas=layer
 for pass_index in 2:
  var at=1.25 if pass_index==0 else 1.60
  var age=t-at
  if age<0. or age>1.10:continue
  var a=home+axis*34. if pass_index==0 else far
  var b=far if pass_index==0 else home
  var direction=a.direction_to(b);var normal=direction.orthogonal();var reach=minf(1.,age/.10)
  # Soft, irregular charcoal wake stays on the ground, beneath the actors.
  for i in 19:
   var u=.025+float(i)*.05
   if u>reach:continue
   var local_age=age-u*.10
   var life=(1.-smoothstep(.25,1.05,local_age))*sin(PI*u)
   var center=a.lerp(b,u)+normal*sin(i*2.4+pass_index)*2.
   var radius=3.+float(i%4)*1.2
   for band in 4:
    var f=1.-float(band)*.20
    var p0=center-direction*5.-normal*radius*f
    var p1=center+direction*6.-normal*radius*f*.7
    var p2=center+direction*5.+normal*radius*f
    var p3=center-direction*6.+normal*radius*f*.65
    layer.draw_primitive(PackedVector2Array([p0,p1,p2]),PackedColorArray([Color(.17,.10,.055,.035*life)]),PackedVector2Array())
    layer.draw_primitive(PackedVector2Array([p0,p2,p3]),PackedColorArray([Color(.17,.10,.055,.035*life)]),PackedVector2Array())
   # Tiny gold embers; no large fire wall or opaque scorched strip.
   var ember=1.-smoothstep(.06,.42+float(i%3)*.05,local_age)
   if ember>.01:
    var p=center+normal*sin(i*4.)*3.-Vector2(0.,local_age*(10.+i%4*5.))
    gleam(p,Vector2(3.4,2.2),Color(1.,.59,.10,.24*ember))
    layer.draw_line(p-direction*1.7,p+direction*1.7,Color(1.,.90,.39,.60*ember),.85,true)
 fx_canvas=previous
