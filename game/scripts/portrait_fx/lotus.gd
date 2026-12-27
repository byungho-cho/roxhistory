extends "res://scripts/portrait_fx/glow.gd"
func warrior(a):
 var tip=rig.tip
 var charge=smoothstep(.25,.99,t)
 var burst=maxf(0,t-1.01)
 var flash=exp(-burst*5.)*smoothstep(.976,1.01,t)
 if front:
  var pt=rig.guard.lerp(tip,charge)
  draw_line(rig.guard,pt,Color(amber,a*.77),4.,true)
  haze((rig.guard+tip)*.5,Vector2(34,175),fire,a*.9*(1.-smoothstep(15.,70.,absf(tip.x-rig.guard.x))))
  flare(pt,20.,hot,a)
  haze(tip,Vector2(282.,12.),amber,flash)
  haze(tip,Vector2(95.,169.),fire,flash)
  haze(Vector2(633,513),Vector2(213,153),fire,flash*.58)
 if t<1.01:return
 for i in 3:
  var u=clampf((burst-.17*i)/1.36,0.,1.)
  if u<=0 or u>=1:continue
  var r=388.*(1.-pow(1.-u,3.))
  var fade=(1.-u)*a
  var pts=PackedVector2Array()
  for j in 91:
   var theta=j*PI/90.+(0 if front else PI)
   pts.append(Vector2(639,558)+Vector2(cos(theta)*r,sin(theta)*r*.083))
  draw_polyline(pts,Color(fire,fade*.68),8.,true)
  draw_polyline(pts,Color(hot,fade),2.5,true)
 for k in 3:
  var u=clampf((burst-.13*k)/1.7,0.,1.)
  if u<=.001 or u>=1.:continue
  var f=a*sin(PI*u)
  var prev=Vector2.ZERO
  for j in 115:
   var x=float(j)/114
   var v=u-.42*(1.-x)
   var phi=v*TAU*1.38+k*.31+PI
   var p=Vector2(635,548)+Vector2(cos(phi)*(89.+v*267.),sin(phi)*36.-v*(363.+k*26.))
   if j>0 and v>=0 and front==(sin(phi)>0):
    var w=sin(x*PI)*f*smoothstep(0.,.06,v)
    draw_line(prev,p,Color(Color("e82c14"),.68*w),1.+w*26.,true)
    if j%4==0:haze(p,32.,fire,.36*w)
    draw_line(prev,p,Color(amber,.98*w),1.+w*3.2,true)
   prev=p
 for i in 108:
  if (i%4==0)!=front:continue
  var u=burst-fmod(i*.2147,1.17)
  if u<0. or u>1.75:continue
  var v=Vector2((1. if i%2 else -1.)*(54.+fmod(i*93.13,298.)),-(114.+fmod(i*59.24,408.)))
  var p=Vector2(605.+115.*cos(i*17.21),560.)+v*u+Vector2(16*sin(8*u+i),96*u*u)
  if p.y>582:continue
  var q=a*(1.-u/1.75)
  haze(p,11.,fire,q)
  draw_line(p,p+(v+Vector2(0,192*u))*.024,Color(hot,q),2.2,true)
func _draw():
 var a=smoothstep(0.,.52,t)*(1.-smoothstep(2.15,3.64,t))
 if not front:
  draw_rect(Rect2(-2200,-1100,5680,2920),Color(Color("051e2d") if sky else Color("24071b"),a*.47))
  haze(Vector2(641,562),Vector2(248,36),Color("201027"),.74)
  haze(Vector2(593,573),Vector2(79,14),Color.BLACK,.98)
  haze(Vector2(697,570),Vector2(77,15),Color.BLACK,.98)
  haze(Vector2(632,312),Vector2(321,349),Color("53edd4") if sky else fire,.35*a)
 if a<.001:return
 if sky:lotus(a)
 else:warrior(a)

func lotus(a):
 var jade=Color("68f5da")
 var gold=Color("ffcd71")
 var seed=Vector2(640.,559.)
 var bloom=smoothstep(1.,2.22,t)
 var rays=smoothstep(.18,1.38,t)
 if not front:
  var halo=Vector2(640.,138.)
  for i in 3:
   var r=92.+i*8.
   draw_arc(halo,r,-PI/2,-PI/2+TAU*rays,150,Color(gold,a*(.59 if i==1 else .28)),1.4,true)
  for i in 48:
   var d=Vector2.from_angle(i*TAU/48.-PI*.5+t*.085)
   draw_line(halo+d*103.,halo+d*(113. if i%4 else 123.),Color(gold,a*rays*.52),1.5,true)
  haze(halo,195.,gold,a*.3)
  for layer in 2:
   for i in range(-5,6):
    var k=absf(i)/5.
    var u=smoothstep(.83+.32*k+layer*.19,1.93+.30*k+layer*.19,t)
    if u<.01:continue
    var d=Vector2.UP.rotated(i*(.213+.059*layer)*(.55+.45*u))
    var h=(420.-layer*92.-k*32.)*u
    var path=PackedVector2Array()
    for j in 65:
     var s=j/64.
     var width=sin(PI*s)*(.13+.12*s)*h
     path.append(seed+d*h*s+d.orthogonal()*width)
    for j in range(63,0,-1):
     var s=j/64.
     path.append(seed+d*h*s-d.orthogonal()*sin(PI*s)*(.13+.12*s)*h)
    draw_colored_polygon(path,Color(jade,.067*a*u))
    draw_polyline(path,Color(gold if layer==1 else jade,a*u*.68),1.6,true)
    haze(seed+d*h,42.,jade,a*u*.45)
    flare(seed+d*h,7.,hot,a*u)
 else:
  var beads=[Vector2(118,208),Vector2(137,208),Vector2(93,235),Vector2(168,235),Vector2(82,254),Vector2(177,254),Vector2(79,275),Vector2(181,275),Vector2(87,295),Vector2(174,295),Vector2(103,311),Vector2(156,311),Vector2(130,318)]
  for i in beads.size():
   var pos=rig.origin+(beads[i]-Vector2(0.,rig.lift*5.6))*rig.ratio
   var f=smoothstep(.09+.143*floor(i*.5),.32+.143*floor(i*.5),t)*a
   var bright=f*(.62+.34*cos(t*5.-floor(i*.5)))
   haze(pos,29.,gold,bright)
   draw_arc(pos,17. if i==12 else 11.,0,TAU,42,Color(gold,f*.62),1.3,true)
   flare(pos-Vector2(3,4),5. if i!=12 else 12.,hot,bright)
  haze(Vector2(648,365),Vector2(121,3),gold,bloom*a*.6)
 for i in 3:
  var u=clampf((t-.96-i*.33)/1.73,0.,1.)
  if u<=0. or u>=1.:continue
  var path=PackedVector2Array()
  for j in 101:
   var phi=PI*j/100.+(0 if front else PI)
   path.append(seed+Vector2(cos(phi),.081*sin(phi))*398.*(1.-pow(1.-u,3.)))
  draw_polyline(path,Color(jade,a*(1.-u)*.8),2.,true)
 for i in 64:
  if front!=(i%4==1):continue
  var u=(t-fmod(i*.23571,1.56))/2.11
  if u<=0 or u>=1:continue
  var p=seed+Vector2((1. if i%2 else -1.)*(90.+fmod(i*145.,286.)+29.*sin(5.*u+i)),-u*(245+fmod(i*31.,240.)))
  flare(p,4.+i%5,gold if i%3 else jade,a*sin(PI*u),u)
