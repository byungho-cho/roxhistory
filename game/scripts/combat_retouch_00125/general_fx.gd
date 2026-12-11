extends "res://scripts/combat_retouch_00125/general_pose.gd"
func motion():
 if started<0.:return
 var t=float(battle.elapsed)-started
 if t<0. or t>3.2:return
 fx_canvas=battle.paint;fx_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
 var axis=home.direction_to(prey);var side=axis.orthogonal()
 var donor=battle.campaign_saebom
 var gather=smoothstep(0.,.19,t)*(1.-smoothstep(.22,.43,t))
 gleam(donor.palm(),Vector2(28.,28.),Color(1.,.80,.26,.35*gather))
 gleam(current_ground,Vector2(42.,15.),Color(1.,.72,.18,.12*(1.-smoothstep(.65,.90,t))))
 # Three authored sweeping motions: horizontal launch, reverse cut, finishing thrust.
 for i in 2:
  var at=[.40,.78][i];var age=t-at
  if age>=0. and age<.90:
   var ev={"a":home-Vector2(0.,34.)+axis*20.,"b":prey-Vector2(0.,31.),"at":float(battle.elapsed)-age,"second":i==1}
   wave(ev)
   if age<.27:
    var head=smoothstep(0.,.16,age);var life=1.-smoothstep(.08,.27,age)
    var center=home+axis*25.-Vector2(0.,40.)
    var pts=PackedVector2Array();var widths=PackedFloat32Array();var alpha=PackedFloat32Array()
    for k in 41:
     var f=float(k)/40.;var angle=(-2.2+f*4.1*head)*(1. if i%2==0 else -1.)
     pts.append(center+Vector2(cos(angle)*65.,sin(angle)*36.))
     widths.append(15.*pow(maxf(0.,sin(PI*f)),.6));alpha.append(sin(PI*f)*life)
    feather(pts,widths,alpha,Color(1.,.80,.22,.80))
    for k in widths.size():widths[k]*=.24
    feather(pts,widths,alpha,Color(1.,1.,.86,.95))
 var far=prey+axis*85.
 for pass_index in 2:
  var at=1.60 if pass_index==0 else 2.20
  var age=t-at
  if age>=0. and age<.48:
   var a=home+axis*34. if pass_index==0 else far
   var b=far if pass_index==0 else home
   dash_ribbon(a,b,age,pass_index)
   Arc.departure(fx_canvas,a,a.direction_to(b),age*30.,pass_index,1.05)
 if (t>=1.60 and t<1.95) or (t>=2.20 and t<2.55):gleam(current_ground,Vector2(23.,6.),Color(.12,.075,.035,.12))
 # Expanding crossed sword sheets surround the receiver, like the reference's interwoven arcs.
 var spin=maxf(smoothstep(.72,.86,t)*(1.-smoothstep(.90,1.10,t))*.65,maxf(smoothstep(1.60,1.65,t)*(1.-smoothstep(1.75,1.98,t)),smoothstep(2.20,2.25,t)*(1.-smoothstep(2.40,2.70,t))))
 if spin>.005:
  for plane in 3:
   var pts=PackedVector2Array();var widths=PackedFloat32Array();var alpha=PackedFloat32Array()
   var rotate_angle=[-.45,.55,1.15][plane]
   var center=prey-Vector2(0.,31.)
   for k in 49:
    var u=float(k)/48.;var angle=u*TAU*.76+t*5.4+plane*1.9
    var ellipse=Vector2(cos(angle)*86.,sin(angle)*(24.+plane*8.)).rotated(rotate_angle)
    pts.append(center+ellipse);widths.append((10.+plane*2.)*pow(maxf(0.,sin(PI*u)),.55));alpha.append(sin(PI*u)*spin*.75)
   feather(pts,widths,alpha,Color(1.,.77,.18,.72))
   for k in widths.size():widths[k]*=.21
   feather(pts,widths,alpha,Color(1.,1.,.87,.95))
 # Gold energy facets replace the ice in the reference, then scatter on the finishing beat.
 var growing=smoothstep(.47,.80,t)
 var shatter=smoothstep(2.20,2.56,t)
 var life=(1.-smoothstep(2.40,2.78,t))*(.35+.65*spin)
 if growing*life>.01:
  for i in 21:
   var angle=float(i)*2.39996;var radius=13.+float(i%6)*6.+shatter*float(35+i%5*8)
   var foot=prey+Vector2(cos(angle)*radius,sin(angle)*radius*.37)-Vector2(0.,shatter*(10.+i%4*7.))
   var height=(11.+float(i%5)*6.)*growing*(1.-shatter*.45)
   var w=(3.+i%3)*growing
   var tip=foot+Vector2(cos(angle)*height*.25,-height)
   var middle=foot.lerp(tip,.5)
   var poly=PackedVector2Array([foot+Vector2(-w,0.),middle+Vector2(-w*.8,-w),tip,middle+Vector2(w*.8,w*.4),foot+Vector2(w,0.)])
   fx_canvas.draw_colored_polygon(poly,Color(.98,.66,.16,.32*life))
   fx_canvas.draw_colored_polygon(PackedVector2Array([foot,tip,middle+Vector2(w*.8,w*.4)]),Color(1.,.95,.64,.36*life))
   gleam(tip,Vector2(4.,4.),Color(1.,.94,.64,.42*life))
 # The existing Geumhak finisher enters only for the final beat.
 if t>=1.65:Arc.crane_cast(fx_canvas,(t-1.65)*(64./(2.4333333333-1.65)),home,prey,1.)
 if t>=2.4333333333 and t<2.95:cut(prey-Vector2(0.,31.),-.55,t-2.4333333333,1.6)
 # Both planted charge phases retain a restrained, rising light at the hand.
 for charge_start in [.90,1.70]:
  var charge_end=1.60 if charge_start<1. else 2.20
  if t>=charge_start and t<charge_end:
   var power=smoothstep(charge_start,charge_end,t)
   gleam(donor.palm(),Vector2(12.,12.)*(.65+.5*power),Color(1.,.82,.31,.10+.15*power))
 # One consolidated review damage number at Geumhak's final contact.
 var damage_age=t-2.4333333333
 if damage_age>=0. and damage_age<.65:
  var at=prey+Vector2(15.,15.-damage_age*29.)
  var opacity=1.-smoothstep(.40,.65,damage_age)
  fx_canvas.draw_string_outline(ThemeDB.fallback_font,at,"-45",HORIZONTAL_ALIGNMENT_LEFT,-1,21,3,Color(.24,.10,.025,opacity))
  fx_canvas.draw_string(ThemeDB.fallback_font,at,"-45",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color(1.,.86,.35,opacity))

func wave(ev):
 var widened=ev.duplicate()
 var age=float(battle.elapsed)-float(ev.at)
 widened.at=float(battle.elapsed)-age*.68
 super.wave(widened)
func feather(points:PackedVector2Array,widths:PackedFloat32Array,alphas:PackedFloat32Array,color:Color):
 var wide=widths.duplicate()
 for i in wide.size():wide[i]*=1.8
 super.feather(points,wide,alphas,color)

func dash_ribbon(a:Vector2,b:Vector2,age:float,index:int):
 var axis=a.direction_to(b);var side=axis.orthogonal();var end=minf(1.,age/.10)
 if end<=0.:return
 var pts=PackedVector2Array();var widths=PackedFloat32Array();var alpha=PackedFloat32Array()
 for i in 41:
  var u=float(i)/40.*end
  var local_age=age-u*.10
  var life=1.-smoothstep(.04,.28+u*.08,local_age)
  pts.append(a.lerp(b,u)-Vector2(0.,34.)+side*sin(PI*u)*4.)
  widths.append((6.+8.*sin(PI*u))*smoothstep(0.,.08,u));alpha.append(life*(.35+.65*u))
 feather(pts,widths,alpha,Color(1.,.76,.18,.7))
 for i in widths.size():widths[i]*=.22
 feather(pts,widths,alpha,Color(1.,1.,.88,.97))
 var flash=1.-smoothstep(.0,.065,absf(age-.10))
 gleam(b-Vector2(0.,32.),Vector2(37.,24.),Color(1.,.82,.31,.18*flash))
 for i in 7:
  var u=.10+float(i)*.13
  if u>end:continue
  var life=1.-smoothstep(.06,.36,age-u*.10)
  var p=a.lerp(b,u)-Vector2(0.,31.)+side*sin(i*3.3+index)*(5.+age*23.)
  gleam(p,Vector2(3.,3.),Color(1.,.96,.61,.6*life))
