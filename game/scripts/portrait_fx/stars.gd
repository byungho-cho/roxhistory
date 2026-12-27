extends "res://scripts/portrait_fx/glow.gd"
func trail(points,col,width,op):
 if points.size()<2:return
 for i in range(1,points.size()):
  var k=float(i)/points.size()
  var keep=smoothstep(46.,64.,points[i].distance_to(Vector2(613,125))) if front else 1.
  draw_line(points[i-1],points[i],Color(col,op*k*keep),maxf(.7,width*k),true)
func orbit(u,q):
 var v=Vector3(cos(u),sin(u),0.).rotated(Vector3.RIGHT,.98+q*.08).rotated(Vector3.FORWARD,t*.55+q*PI/3)
 return rig.center+Vector2(v.x,v.y)*(92+q*13)*(1.-exp(-4.*maxf(t,0.))) * (1.-smoothstep(2.30,3.64,t))
func astronomy(a):
 var center=rig.center
 if front:
  haze(center,104.,amber,a*.46)
  for i in 3:
   var pts=PackedVector2Array()
   for j in 80:pts.append(orbit(t*(2.4+i*.57)+i*2.09-(79-j)*.048,i))
   trail(pts,ice if i==1 else amber,2.5,a)
   flare(pts[-1],11.,hot,a*smoothstep(48.,80.,pts[-1].distance_to(Vector2(613,125))),t)
  flare(center,12.+4.*sin(t*6.),hot,a)
  haze(center,Vector2(196,3),hot,a*.65)
  return
 var stars=[Vector2(858,182),Vector2(907,136),Vector2(968,145),Vector2(1019,125),Vector2(1077,152),Vector2(1051,208),Vector2(1001,199)]
 for i in 115:
  var p=Vector2(fmod(i*391.744,1280.),fmod(i*43.72,367.))
  var q=a*(.56+.44*cos(i*124.+t*3.5))*(1.-smoothstep(230.,368.,p.y))
  draw_circle(p,1.+fmod(i*13.232,1.15),Color(ice,q),true,-1,true)
  if i%6==0:flare(p,5.,ice,q)
 for i in 8:
  var m=smoothstep(.25+i*.181,.44+i*.181,t)
  if m==0:continue
  var p=stars[i] if i<7 else stars[3]
  var prev=center if i==0 else stars[i-1]
  draw_line(prev,prev.lerp(p,m),Color(ice,a*.68),1.5,true)
  var pulse=exp(-pow((t-1.85-.024*i)/.125,2.))
  flare(prev.lerp(p,m),7.+sin(t*5+i)*1.6+pulse*7.,ice.lerp(hot,pulse),a)
  if i==7 and m>.99:
   haze(p,Vector2(84.,2.3),hot,pulse*a*.9)
   flare(p,20.,hot,a*pulse,.15)
 for i in 3:
  var r=150.+i*39
  draw_arc(center,r,-2.3+t*.17,1.62+t*.17,110,Color(amber,a*.55),1.2,true)
  for j in 60:
   var v=Vector2.from_angle(-2.3+t*.17+.065*j)
   draw_line(center+v*r,center+v*(r+(8 if j%5==0 else 3)),Color(amber,a*.64),1.,true)
 for i in 4:
  var pts=[]
  var start=.34+i*.255
  for j in 42:
   var u=clampf((t-start-j*.006)/1.25,0,1)
   pts.push_front(rig.center+Vector2(-664*u,220*u*u-205*u+i*20*u))
  var q=a*smoothstep(start,start+.2,t)*(1.-smoothstep(start+.92,start+1.24,t))
  if q>.01:
   trail(pts,hot,2.6,q)
   flare(pts[-1],8.,ice,q)
func _draw():
 var a=smoothstep(0.,.52,t)*(1.-smoothstep(1.89,3.64,t))
 if not front:
  draw_rect(Rect2(-2200,-1100,5680,2920),Color(Color("041333") if sky else Color("24071b"),a*.47))
  haze(Vector2(641,562),Vector2(248,36),Color("201027"),.74)
  haze(Vector2(593,573),Vector2(79,14),Color.BLACK,.98)
  haze(Vector2(697,570),Vector2(77,15),Color.BLACK,.98)
  haze(Vector2(632,312),Vector2(321,349),ice if sky else fire,.35*a)
 if a<.001:return
 astronomy(a)
