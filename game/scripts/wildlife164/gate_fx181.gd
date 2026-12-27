extends Node2D
# The vector is taken from the current combat target. No hit registration here.
var feet:=Vector2.ZERO
var target:=Vector2.ZERO
var blade:=Vector2.ZERO
var charge:=-1.
var mark:=false
var warm:=0.
var guard:=-1.
var stop:=Vector2.ZERO
var seen:=-1
var hit:=-1.
var clock:=0.
func sync(b,actor,brush,method,age,contact,dst,fx):
 if not fx or b==null or brush==null or b.ended:
  hide()
  return
 clock=b.input_seconds
 charge=-1.
 if method=="skill" and contact>0. and age<=contact:
  feet=actor.position
  target=dst
  var pivot=brush.rig.global_transform*brush.rig.get_bone_global_pose(brush.weapon)
  blade=b._project_actor_point(actor,pivot*Vector3(0.,brush.kit[1],0.))
  charge=clampf(age/contact,0.,1.)
  warm=smoothstep(.02,.32,age)
  mark=contact-age<=b.URAM_GUARD_EARLIEST
 if b.boss_impact and b.input_seconds-b.parry_impact_time<.20 and seen!=b.charge_count:
  seen=b.charge_count
  stop=target+target.direction_to(feet)*26.-Vector2(0,39)
  hit=b.parry_impact_time
 guard=clock-hit if hit>=0 else -1.
 visible=charge>=0 or (guard>=0 and guard<.46)
 if visible:queue_redraw()
func _draw():
 if charge>=0:
  var toward=feet.direction_to(target)
  var side=toward.orthogonal()*Vector2(1.,.62)
  var lead=feet+toward*30.
  var end=target-toward*26.
  var gold=Color("ffe09e") if not mark else Color("fffbdc")
  var fade=warm*(1.-smoothstep(.91,1.,charge))
  if feet.distance_to(target)>65.:
   var a=side*7.
   var z=side*17.
   draw_colored_polygon(PackedVector2Array([lead-a,lead+a,end+z,end-z]),Color("ac2514",.30*fade))
   for s in [-1.,1.]:
    draw_line(lead+a*s,end+z*s,Color("ff973f",.83*fade),2.,true)
   for i in 3:
    var t=fposmod(charge*1.45+i/3.,1.)
    var p=lead.lerp(end,t)
    var cross=side*(6.+6.*t)
    draw_polyline(PackedVector2Array([p-cross,p+toward*6.,p+cross]),Color(gold,sin(t*PI)*fade),2.,true)
  var size=6.+charge*8.
  for i in [3,2,1]:
   draw_circle(blade,size*i*.76,Color("ff7919",warm*.135),true,-1.,true)
  for i in 9:
   var frac=fposmod(clock*1.2+i*.314,1.)
   var axis=Vector2.from_angle(i*2.399+frac*.57)
   var p=blade+axis*(1.-frac)*size*2.9
   draw_line(p,p+axis*(3.+3.*frac),Color(gold,sin(frac*PI)*warm),1.45,true)
  for angle in [.27,1.841]:
   var dir=Vector2.from_angle(angle)*size*(1.45 if mark else .74)
   draw_line(blade-dir,blade+dir,Color(gold,.95*warm),1.65,true)
 if guard>=0 and guard<.46:
  var f=guard/.46
  var wave=1.-pow(1.-f,3.)
  var ink=Color("baffff",pow(1.-f,1.8))
  for j in 14:
   var ray=Vector2.from_angle(j*2.40)
   var point=stop+ray*(10.+wave*(40.+float(j%4)*10.))
   draw_line(point-ray*(1.-f)*16.,point,ink,2.*(1.-f)+.25,true)
  for j in 4:
   draw_arc(stop,16.+wave*52.,j*PI*.5+f,j*PI*.5+f+1.18,14,ink,2.*(1.-f)+.3,true)
