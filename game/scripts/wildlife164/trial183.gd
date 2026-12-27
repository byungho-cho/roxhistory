extends Node2D
var crown:=Vector2.ZERO
var hand:=Vector2.ZERO
var launch:=Vector2.ZERO
var last_arc:=-1.
var feet=Vector2.ZERO
var dst=Vector2.ZERO
var t=0.
var charge=-1.
var arc=-1.
var type=0
var cue=false
var hit=-1.
var clash=false
var count=0
var stop=Vector2.ZERO
var last=0
var flash=-5.
var num=0
func sync(b,at,target,move,clock,age,contact,ok,swing):
 if not ok or b==null or b.ended:
  hide()
  return
 show()
 feet=at
 t=clock
 num=b.charge_count
 charge=-1.
 arc=-1.
 if move=="skill" and contact>0:
  dst=target
  charge=clampf(age/contact,0.,1.)
  cue=contact-age<=b.URAM_GUARD_EARLIEST
  if age>=contact and last!=num:
   last=num
   stop=target
   flash=t
   clash=false
 if move=="attack" and contact>0:
  arc=age-contact
  type=maxi(0,swing)%3
  if arc<=-.26 or last_arc<-.26 or last_arc>arc:launch=hand if type==0 else crown
  last_arc=arc
  dst=target
 if b.boss_impact and b.input_seconds-b.parry_impact_time<.18 and count!=num:
  count=num
  stop=dst+dst.direction_to(feet)*24.
  flash=t
  clash=true
 hit=t-flash
 queue_redraw()
func ring(c,r,col,w):
 draw_set_transform(c,0,Vector2(1,.42))
 draw_arc(Vector2.ZERO,r,0,TAU,64,col,w,true)
 draw_set_transform(Vector2.ZERO)
func flare(c,r,hue,strength):
 for j in [4,3,2,1]:
  draw_circle(c,r*j*.53,Color(hue,.105*strength),true,-1.,true)
 for a in [0.,PI*.5]:
  var v=Vector2.from_angle(a)*r
  draw_line(c-v,c+v,Color(hue,strength),1.5,true)
 draw_circle(c,r*.21,Color("fffde2",strength),true,-1.,true)
func _draw():
 var amber=Color("ffb638")
 var gold=Color("ffe381")
 var ice=Color("96fbff")
 var pivot=feet+Vector2(0,-66)
 if charge>=0. and charge<1.:
  var a=smoothstep(0.,.18,charge)
  var sun=pivot+Vector2(0,-69.-27.*charge)
  var r=18.+14.*charge
  ring(feet,47.+charge*11.,Color(gold,a*.74),1.8)
  ring(dst,30.+26.*(1.-charge),Color("ff7223",a*.85),2.3)
  ring(dst,28.,Color(ice if cue else gold,a),1.1)
  for j in 12:
   var ang=t*.95+j*TAU/12.
   var ray=Vector2.from_angle(ang)
   draw_arc(sun,r+5.,ang-.19,ang+.19,10,Color(gold,a*.9),1.6,true)
   draw_line(sun+ray*(r+7.),sun+ray*(r+10.+(4 if j%3==0 else 0)),Color(gold,a),2.,true)
   var f=fposmod(t*1.4+j*.38,1.)
   draw_circle(sun+ray*(r+32.*(1.-f)),1.65,Color(gold,a*sin(PI*f)))
  if charge>.12:
   var power=a*smoothstep(.12,.64,charge)
   flare(crown,9.+6.*power,gold,power)
   for i in 8:
    var u=fposmod(t*1.6+i/8.,1.)
    var point=crown.lerp(sun,u)+Vector2(sin(u*PI)*sin(t*5.+i*2.1)*10.,0.)
    draw_circle(point,1.1+u,Color(gold,power*sin(PI*u)),true,-1.,true)
  flare(sun,r,amber,a)
  flare(sun,11.+charge*9.,Color("fffcc5"),a)
  if cue:
   var f=smoothstep(.76,1.,charge)
   var end=dst-Vector2(0,38)
   var line=PackedVector2Array()
   for j in 13:
    var p=sun.lerp(end,f*j/12.)
    if j>0 and j<12:p+=Vector2(5.,7.)*sin(j*51.+floor(t*24.)*2.1)
    line.append(p)
   if f>.01:
    for w in [9.,4.,1.5]:draw_polyline(line,Color(gold,.18 if w>4 else .96),w,true)
    flare(line[-1],12.,gold,1.)
 if arc>=-.46 and arc<-.26:
  var seed_power=smoothstep(-.46,-.26,arc)
  flare(hand if type==0 else crown,10.*seed_power,gold,seed_power)
 if arc>=-.26 and arc<.19:
  pivot=launch
  var f=smoothstep(-.26,0.,arc)
  var end=dst-Vector2(0,38)
  var a=1.-smoothstep(0.,.19,arc)
  var dir=pivot.direction_to(end).orthogonal()
  for k in 9:
   var p=maxf(0.,f-.04*k)
   var c=pivot.lerp(end,p)+dir*(type-1)*sin(p*PI)*26.
   draw_circle(c,(10.-k)*.68,Color(amber,a*(.82-.085*k)),true,-1.,true)
  flare(pivot.lerp(end,f)+dir*(type-1)*sin(f*PI)*26.,10.,gold,a)
 if hit>=0. and hit<.53:
  var f=hit/.53
  var col=ice if clash else amber
  var center=stop-Vector2(0,41)
  var a=1.-f
  var r=14.+94.*(1.-pow(a,3.))
  ring(stop,r,Color(col,a),3.*a+.4)
  ring(stop,r*.82,Color(gold,a*.75),1.6)
  for j in 23:
   var axis=Vector2.from_angle(2.4*j)
   var c=center+axis*r*(.38+.17*(j%5))
   draw_line(c-axis*14.*a,c,Color(col,a),a*2.5+.25,true)
  flare(center,36.*a,col,a)
