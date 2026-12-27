extends "res://scripts/portrait_fx/glow.gd"
var c
var k
var h
var p
var a
var wave
const BOW_FOOT={"H121":Vector2(585,404),"H209":Vector2(656,488),"H405":Vector2(731,503),"H414":Vector2(732,503),
 "H002":Vector2(773,459),"H101":Vector2(759,438),"H308":Vector2(720,440)}
func line(x,y,w,alpha):
 draw_line(x,y,Color(c,alpha*.24),w*4.,true)
 draw_line(x,y,Color(hot,alpha),w,true)
func ring(center,r,flat,opacity,tilt=0.,start=0.,span=TAU):
 if r<1. or opacity<.003:return
 var pts=PackedVector2Array()
 for j in 91:
  var phase=start+span*j/90.
  pts.append(center+Vector2(cos(phase)*r,sin(phase)*r*flat).rotated(tilt))
 draw_polyline(pts,Color(c,opacity*.27),5.,true)
 draw_polyline(pts,Color(c,opacity),1.5,true)
func stroke(x,y,alpha):
 var d=y-x
 var points=PackedVector2Array()
 for i in 49:
  var l=i/48.
  var z=x+d*l+Vector2.UP*sin(l*PI)*13.
  points.append(z)
  if i>0:line(points[i-1],z,1.+sin(PI*l)*2.,alpha*sin(PI*l))
func burst(at,count,stretch):
 for i in count:
  var q=(t-1.19-fmod(.149*i,.42))/1.74
  if q<=0. or q>=1.:continue
  var v=Vector2.from_angle(i*2.39996)*stretch*(.37+fmod(i*.617,1.))
  var z=at+v*(1.-pow(1.-q,2.))+Vector2.DOWN*66.*q*q
  var b=a*(1.-q)*(1.-smoothstep(534.,578.,z.y))*smoothstep(65.,96.,z.distance_to(Vector2(640,110)))
  line(z,z+v*.042*(1.-q),1.5,b)
  haze(z,11.,c,b*.42)
func steel():
 var hit=smoothstep(1.14,1.24,t)*exp(-maxf(0.,t-1.24)*4.)
 if front:
  var at=h.lerp(p,smoothstep(.1,1.23,t))
  line(h,at,2.,a*.86)
  flare(at,10.+hit*(12. if k==43 else 21.),hot,a)
  haze(p,Vector2(158,5),c,hit*.77)
  haze(p,73. if k==43 else 112.,c,hit)
  burst(p,64,Vector2(211,145))
 else:
  var base=Vector2(p.x if rig.kind=="blade" else 640.,556.)
  for i in 3:
   var z=clampf((t-1.17-i*.17)/1.5,0.,1.)
   ring(base,(1.-pow(1.-z,3.))*396.,.09,a*(1.-z))
  if rig.kind=="spear":
   for i in range(-3,4):
    var q=smoothstep(.77+.09*abs(i),1.5+.09*abs(i),t)
    var v=Vector2(640+89*i,550)
    var end=v+Vector2(i*30,-375+abs(i)*38)*q
    line(v,end,2.,a*q)
    draw_colored_polygon(PackedVector2Array([end+Vector2(0,-26),end+Vector2(-7,1),end+Vector2(7,1)]),Color(c,.52*a*q))
  else:
   for i in 3:
    var z=clampf((t-.94-i*.15)/1.39,0.,1.)
    ring(Vector2(640.,376.),354.-23*i,.3,a*sin(z*PI),(-.4 if k==27 or k==34 else .36),PI+2.*z,2.9*z)
func shield():
 var hit=smoothstep(1.12,1.27,t)*exp(-maxf(0,t-1.27)*3.2)
 if front:
  haze(p,130.,c,.7*a)
  flare(p,14.+hit*25.,hot,a,t*.52)
  if k in [41,46,49,52]:
   for i in 2:
    ring(p,22.+i*9.,.74,a*.73,.28,(-1 if i else 1)*t,4.7)
  else:
   for sign_ in [-1.,1.]:
    var path=Vector2(0.,sign_*minf(70.,(568.-p.y)))*smoothstep(.28,1.14,t)
    line(p,p+path,1.24,a*.66)
    flare(p+path,7.,c,a*.77,t)
  burst(p,38,Vector2(222.,128.))
  return
 var center=Vector2(640,303)
 var size=(193.+(k%5)*6.)*smoothstep(.3,1.27,t)
 var sides=6 if k in [30,32,44,55] else 16
 for r in [1.,.932]:
  for i in sides:
   var phi=TAU*i/sides-PI/2.
   var b=center+Vector2.from_angle(phi)*size*r
   var d=center+Vector2.from_angle(phi+TAU/sides)*size*r
   line(b,d,1.75,a*(.44+hit*.52))
   if r==1.:
    flare(b,9.,hot,a*wave)
    if size>1.:draw_colored_polygon(PackedVector2Array([center,b,d]),Color(c,a*(.06+.08*hit)))
 for i in 3:
  var y=clampf((t-1.18-.23*i)/1.59,0.,1.)
  ring(center,size+47.*y,1.,sin(PI*y)*a*.54,0.,.5*t+i*TAU/3.,TAU if k in [49,52] else 2.05)
func wind():
 if front:
  flare(p,14.,hot,a)
  if rig.kind!="bow":stroke(h,p,a*.72)
  if rig.kind=="bow":
   var n=smoothstep(.41,1.07,t)*(1.-smoothstep(1.17,1.26,t))
   var foot=BOW_FOOT[rig.key]
   var tail=p.lerp(foot,.5)+Vector2(-44*n,0.)
   line(p,tail,1.,a*.43)
   line(tail,foot,1.,a*.43)
   var q=clampf((t-1.17)/.53,0.,1.)
   var head=tail+Vector2(124.+276.*q,-17.-42.*q)
   var opacity=a*smoothstep(.49,.96,t)*(1.-smoothstep(.03,.97,q))
   line(tail.lerp(head,q),head,1.8,opacity)
   flare(head,12.,c,opacity)
  return
 var direction=-1 if k in [28,35] else 1
 for i in 6:
  var phase=(t-.18*i-(1.19 if rig.kind=="bow" else .05))/1.51
  if phase<=0 or phase>=1:continue
  var base=Vector2(640,170.+i*61)
  var pos=base+Vector2(direction*(phase-.5)*1040.,-phase*86.)
  var opacity=a*sin(phase*PI)
  if rig.kind=="bow":
   var v=Vector2(direction,-.083)
   line(pos-v*164.,pos,2.,opacity)
   for sign_ in [-1,1]:line(pos,pos-22.*v+Vector2(0,sign_*7.),2.,opacity)
   flare(pos,14.,hot,opacity)
  else:
   var last=pos
   for j in 42:
    var x=j/41.
    var next=pos+Vector2(-direction*360*x,55*sin(x*4.+i+t*2.))
    line(last if j else next,next,1.+sin(x*PI)*2.,opacity*sin(x*PI))
    last=next
   flare(pos,11.,c,opacity)
func rites():
 var center=Vector2(640,297)
 var radius=222.*smoothstep(.02,1.42,t)
 var count=8 if k!=39 else 12
 if front:
  var at=h if k==29 else p
  flare(at,12.+5.*sin(t*5.),hot,a,t*.42)
  haze(at,100.,c,a*.58)
  if k==29:
   for i in 10:
    var q=fmod(t+.083*i,1.25)/1.25
    var xy=p.lerp(h,q)+Vector2(0.,44.*sin(q*PI))
    haze(xy,12.,c,a*.55)
    draw_circle(xy,2.7,Color(hot,a),true,-1,true)
  elif k in [37,40]:
   for j in 4:
    var l=smoothstep(.28+.13*j,1.15+.13*j,t)
    var start=p+Vector2(25.+12.*j,27.+5.*j)
    var end=start+Vector2(-7.,58.-9.*(j%2))*l
    line(start,end,1.3,l*a*.65)
    flare(end,5.,c,l*a)
  else:ring(at,29.+sin(t*4.)*4.,1.,a*.73)
  return
 if radius<2:return
 for i in 2:ring(center,radius+i*9.,1.,a*.51,0.,i*PI+t*.27,PI*wave)
 for i in count:
  var d=Vector2.from_angle(TAU*i/count+t*.25)
  var v=center+d*radius
  flare(v,11.,hot,a*wave,t)
  var near=center+d*radius*.4
  if k in [33,39]:
   for sign_ in [-1,1]:
    var last=near
    for j in 31:
     var u=j/30.
     var next=near.lerp(v,u)+d.orthogonal()*sign_*sin(PI*u)*33.
     line(last,next,1.,a*.52)
     last=next
  else:
   var x=v-d*35.
   for j in 4:
    var xy=x-d*j*7.
    line(xy-d.orthogonal()*9.,xy+d.orthogonal()*9.,1.,a*.82)
func cannon():
 if front:
  var z=exp(-maxf(t-1.175,0.)*4.)*smoothstep(1.05,1.18,t)
  haze(p,151.,c,z)
  flare(p,55.,hot,z,t)
  ring(p,38.,.5,a*.83,.7)
  burst(p,80,Vector2(198,121))
  for i in 18:
   var q=clampf((t-1.18-i*.035)/1.26,0.,1.)
   var v=Vector2(1.,.31).rotated(.135*sin(i*5.))
   haze(p+v*q*337.+Vector2.UP*q*q*118.,29.+q*53.,c,.22*a*sin(q*PI))
 else:
  for i in 3:
   var q=clampf((t-1.12-i*.15)/1.72,0.,1.)
   ring(p,236.*q,.5,sin(q*PI)*a,.45)
func _draw():
 a=smoothstep(0.,.51,t)*(1.-smoothstep(2.12,3.64,t))
 c=rig.hue
 k=rig.k
 p=rig.point
 h=rig.hand
 wave=smoothstep(.28,1.29,t)
 if not front:
  draw_rect(Rect2(-2200,-1100,5680,2920),Color(Color("081124").lerp(c,.082),a*(.30 if rig.tool else .47)))
  haze(Vector2(640,310),Vector2(335,370),c,a*.35)
  for i in (22 if rig.tool else 43):
   var q=fmod(i*.317+t*.26,1.)
   var xy=Vector2(640.+(1 if i%2 else -1)*(115.+fmod(i*24.31,312.))+sin(t+4*i)*32.,572.-q*496.)
   flare(xy,2.8+i%5,c,sin(q*PI)*a*.82,t*.6)
 if a<.001:return
 match rig.kind:
  "blade","spear":steel()
  "guard":shield()
  "banner","bow":wind()
  "cannon":cannon()
  "common":token()
  _:rites()

# Common heroes have a shorter, quieter accent on the prop.
# The impact at t=1.06 is aligned with the 0.636 s accent in the audio.
func token():
 var tool=rig.tool
 var rise=smoothstep(.08,1.06,t)
 var age=maxf(t-1.06,0.)
 var flash=smoothstep(.78,1.06,t)*exp(-age*4.8)
 var fall=smoothstep(0.,1.58,age)
 if not front:
  for i in 2:
   var q=smoothstep(.87+i*.21,2.65+i*.24,t)
   ring(Vector2(640,573),260.*sqrt(q),.115,(1.-q)*a*.65)
  for i in 2:
   ring(Vector2(640,328),174.+53.*rise+9.*i,.99,a*.28,0.,PI*i+.47*t,.74*PI)
  return
 var source=h.lerp(p,rise)
 var radius=12.+16.*flash
 match tool:
  "blade","staff":
   line(h,source,1.65,a*.84)
   haze(source,Vector2(98,3),hot,flash)
   if tool=="staff":ring(p,20.+46.*fall,1.,a*(1.-fall))
  "bow":
   var tail=h-Vector2(67.*rise,0)
   var head=h+Vector2(362.,-55.)*smoothstep(1.06,1.62,t)
   var fade=a*(1.-smoothstep(1.2,1.62,t))
   if BOW_FOOT.has(rig.key):
    line(p,tail,1.35,fade)
    line(tail,BOW_FOOT[rig.key],1.35,fade)
   else: # Crossbow rail
    line(h,p,1.8,fade)
   line(tail.lerp(head,fall),head,2.,fade)
   flare(head,11.,hot,fade)
   source=h
  "guard":
   for i in 3:
    ring(p,(19.+i*16.)*rise+fall*48.,.91,a*(1.-fall),0.,t+i*2.,TAU*.81)
  "book","banner":
   for i in 3:
    var u=smoothstep(.1+i*.18,1.62+i*.22,t)
    var pen=source+Vector2(-45.+90.*u,17.*i-9.-10.*sin(PI*u))
    line(pen-Vector2(32.*sin(PI*u),1),pen,1.7,a*sin(PI*u))
    flare(pen,6.,hot,a*sin(PI*u))
  _:
   for i in 7:
    var dir=Vector2.from_angle(TAU*i/7.+t*.43)
    var at=p+dir*(12.+29.*rise+46.*fall)
    flare(at,6.,hot,a*(1.-fall),t)
 haze(source,85.,c,a*.63)
 flare(source,radius,hot,a,t*.58)
 for i in 12:
  var u=clampf((age-.024*i)/1.28,0.,1.)
  var v=Vector2.from_angle(i*2.4+rig.seed)*(.7+.05*(i%6))
  var pt=source+v*(145.*(1.-pow(1.-u,2.)))-Vector2(0,55*u)
  if pt.y<576 and (pt.y>207 or absf(pt.x-640)>92):
   flare(pt,4.+i%3,hot,a*sin(u*PI),t)
