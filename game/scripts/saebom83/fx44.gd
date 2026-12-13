extends "res://scripts/saebom83/base44.gd"
func wave(ev):
 var age=(float(battle.elapsed)-float(ev.at))*battle.basic_rate
 var a:Vector2=ev.a;var b:Vector2=ev.b
 var axis=a.direction_to(b);var side=axis.orthogonal()
 var end=minf(1.,age/.10)
 if end<=0.:return
 # A broad low-opacity atmosphere sits behind the bright, legible cut.
 var atmosphere=(1.-smoothstep(.08,.54,age))*smoothstep(0.,.035,age)
 var center=cutpath(ev,end*.48)
 gleam(center,Vector2(a.distance_to(b)*.55,59.),Color(1.,.69,.10,.075*atmosphere))
 for lane in 2:
  var pts=PackedVector2Array();var widths=PackedFloat32Array();var alpha=PackedFloat32Array()
  for i in 31:
   var u=float(i)/30.*end
   var local_age=age-u*.10
   var life=(1.-smoothstep(.06,.44+u*.10,local_age))*pow(maxf(.0,sin(PI*u)),.45)
   var sign_side=-1. if lane==0 else 1.
   var offset=sign_side*sin(PI*u)*(8.+age*12.)+sin(u*9.+lane*2.)*4.
   pts.append(cutpath(ev,u)+side*offset-Vector2(0.,age*6.))
   widths.append((8.+7.*sin(PI*u))*(1.+age*.6));alpha.append(.31*life)
  feather(pts,widths,alpha,Color(1.,.73,.16,.65))
  for i in widths.size():widths[i]*=.22
  feather(pts,widths,alpha,Color(1.,.98,.77,.84))
 super.wave(ev)
 # Two expanding crescent afterimages continue separating as the main cut fades.
 for echo in 2:
  var lag=float(echo)*.045
  var t=age-lag
  if t<0.:continue
  var life=smoothstep(0.,.035,t)*(1.-smoothstep(.14,.46+echo*.06,t))
  if life<.005:continue
  var front=cutpath(ev,minf(1.,t/.10))-axis*(8.+echo*12.+t*7.)
  var points=PackedVector2Array();var widths=PackedFloat32Array();var alphas=PackedFloat32Array()
  var span=(46. if ev.style==1 else 36.)+echo*7.+t*26.
  for i in 33:
   var f=(float(i)-16.)/16.
   points.append(front+axis*(8.-27.*f*f+(-22. if ev.second != (ev.style==2) else 22.)*f)+side*f*span)
   widths.append((8.+t*8.)*pow(maxf(0.,1.-f*f),.65));alphas.append((1.-f*f)*life*.48)
  feather(points,widths,alphas,Color(1.,.84,.37,.70))
  for i in widths.size():widths[i]*=.25
  feather(points,widths,alphas,Color(1.,1.,.87,.80))
 # Sparks travel outward from individually-aged sections instead of blinking off together.
 for i in 24:
  var u=.04+float(i%12)*.081
  if u>end:continue
  var t=age-u*.10
  var life=smoothstep(0.,.025,t)*(1.-smoothstep(.14,.48+float(i%3)*.035,t))
  var sign_side=-1. if i%2==0 else 1.
  var radius=8.+float(i%5)*4.+t*(28.+float(i%4)*10.)
  var point=cutpath(ev,u)+side*sign_side*radius+axis*sin(i*3.7)*t*22.-Vector2(0.,t*19.)
  var size=(1.4+float(i%3)*.48)*life
  gleam(point,Vector2(6.,6.)*maxf(.2,life),Color(1.,.74,.16,.27*life))
  if size>.08:
   fx_canvas.draw_colored_polygon(PackedVector2Array([point+Vector2(-size,0.),point+Vector2(0.,-size*2.1),point+Vector2(size,0.),point+Vector2(0.,size*2.1)]),Color(1.,.98,.73,.80*life))
 if age>=.10:
  var t=age-.10;var life=1.-smoothstep(.02,.30,t)
  var opening=1.-pow(1.-clampf(t/.30,0.,1.),2.)
  for ring in 2:
   var points=PackedVector2Array();var widths=PackedFloat32Array();var alphas=PackedFloat32Array()
   for i in 37:
    var f=float(i)/36.;var angle=TAU*f
    var radial=Vector2(cos(angle),sin(angle)*.48)
    points.append(b+radial*(17.+opening*(30.+ring*14.)))
    widths.append(3.+2.*life);alphas.append(life*(.32 if ring==0 else .18))
   feather(points,widths,alphas,Color(1.,.86,.39,.75))
  gleam(b,Vector2(52.,45.),Color(1.,.70,.12,.13*life))
  if life>.02:
   for ray in 5:
    var direction=Vector2.from_angle(.32+float(ray)*TAU/5.)
    var reach=lerpf(16.,49.+float(ray%2)*10.,opening)
    var side_ray=direction.orthogonal()
    var mid=b+direction*reach*.58
    var tip=b+direction*reach
    fx_canvas.draw_colored_polygon(PackedVector2Array([b,mid+side_ray*2.4*life,tip,mid-side_ray*2.4*life]),Color(1.,.97,.70,.52*life))
func ground(ev,age,end):
 super.ground(ev,age,end)
 var axis=Vector2(ev.a).direction_to(ev.b);var side=axis.orthogonal()
 var a=Vector2(battle.units[2].feet)+axis*14.;var b=Vector2(battle.units[maxi(battle.ally_slots,int(battle.units[2].victim))].feet)-axis*10.
 for i in 7:
  var u=.10+float(i)*.13
  if u>end:continue
  var t=age-u*.10
  var life=(1.-smoothstep(.06,.42,t))*smoothstep(0.,.025,t)
  var point=cutpath(ev,u)+side*sin(i*4.1)*(10.+t*14.)-Vector2(0.,t*9.)
  gleam(point,Vector2(21.,10.)*(.8+t),Color(.68,.43,.16,.055*life))
  gleam(point,Vector2(13.,6.),Color(1.,.72,.16,.06*life))
