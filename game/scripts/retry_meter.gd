extends RefCounted
const Charge=preload("res://scripts/hunt_skill_charge.gd")
var b
var left=3
var rapid=false
var planned=-1.
var charging=false
var previous=0
var last_sp=0.
var last_time=0.
var was_attempt=false
var wrong=false
var changed=-10.
var effect=""
var next_slot=false
var last_resolved=0
func install(battle):
 b=battle
 b.story_encounter=b.story_encounter.duplicate()
 last_time=b.elapsed
func reset_state():
 left=3
 rapid=false
 charging=false
 planned=-1.
 next_slot=false
func before():
 last_sp=b.units[1].sp
 last_time=b.elapsed
 if b.charge_count==0:return
 var u=b.units[1]
 var src=b.units[b.ally_slots]
 if src.move=="skill" and u.has("parry_try") and u.parry_try==src.get("parry_id",-2) and not b.auto_skills:
  was_attempt=true
  wrong=not str(u.get("parry_error","")).is_empty()
func after():
 var u=b.units[1]
 var enemy=b.units[b.ally_slots]
 var now=b.battle_elapsed()
 if b.ended or u.hp<=0 or enemy.hp<=0:
  reset_state()
  return
 if b.auto_skills:
  reset_state()
 if charging:
  if u.sp<last_sp-.00001:charging=false
  elif u.sp>last_sp and b.elapsed>last_time:
   u.sp=Charge.advance(u.sp,(b.elapsed-last_time)*.65)
  if u.sp>=2.999999:
   charging=false
 if b.charge_count>previous:
  previous=b.charge_count
  was_attempt=false
  wrong=false
  rapid=false
  charging=false
  next_slot=false
 if b.resolved_charge>last_resolved:
  last_resolved=b.resolved_charge
  var success=b.break_until>b.elapsed
  var miss=not b.auto_skills and not success and was_attempt and wrong and b.guard_note!=""
  changed=now
  if miss and left==1 and previous==3:
   reset_state()
   effect="end"
   b.story_encounter.charges=4
  elif miss and left>1 and (previous<3 or previous in [4,5]):
   left-=1
   rapid=true
   charging=true
   planned=now+8.
   next_slot=true
   if previous>=int(b.story_encounter.get("charges",3)):
    b.story_encounter.charges=previous+1
   effect="timing"
  else:
   effect="success" if success else "end"
   reset_state()
  was_attempt=false
  wrong=false
 if next_slot and enemy.move!="skill":
  next_slot=false
  b.charge_interval=maxf(.25,planned-now)
  b.next_charge=planned
func paint():
 if b.auto_skills or b.ended or b.units[1].hp<=0 or b.units[b.ally_slots].hp<=0:return
 var now=b.battle_elapsed()
 var dt=now-changed
 var pending=b._pending_uram_skill()>=b.ally_slots
 var finish=effect in ["success","end"] and dt<.48
 if not pending and not finish and not rapid:
  if previous>=int(b.story_encounter.get("charges",3)) or b.units[b.ally_slots].move=="skill" or b.next_charge-now>10.1:return
 var surf=b.bars_paint
 var anchor=b._squad_hp_anchor(b.units[b.ally_slots])
 var pos=anchor+Vector2(6.,-14.)
 var alpha=1.-smoothstep(.19,.48,dt) if finish else 1.
 var tone=Color("ffce66")
 if finish:tone=Color("80ebc6") if effect=="success" else Color("f49479")
 var m=3 if finish and effect=="success" else (0 if finish else left)
 surf.draw_line(pos+Vector2(-12.,0.),pos+Vector2(12.,0.),Color(Color("201722"),.9*alpha),3.,true)
 for i in 3:
  var pt=pos+Vector2(12.*(i-1),0.)
  var active=i<m
  var edge=Color("ffe2a0") if active else Color("ac9980")
  surf.draw_circle(pt,5.25,Color(Color("1b1519"),alpha),true,-1.,true)
  surf.draw_circle(pt,4.15,Color(edge,alpha*.93),false,.9,true)
  if active:
   surf.draw_circle(pt,3.15,Color(tone,alpha),true,-1.,true)
   surf.draw_circle(pt+Vector2(-.7,-.9),1.32,Color(Color("fff5cf"),alpha*.87),true,-1.,true)
  if dt<.32 and ((effect=="timing" and i==left) or (finish and effect=="success") or (effect=="end" and i==0)):
   var q=dt/.32
   surf.draw_circle(pt,4.3+3.4*q,Color(tone,(1.-q)*alpha),false,1.4,true)

const Ink=preload("res://scripts/hunt_guide_ink.gd")
func shape(s,c:Vector2,x:float,y:float,cut:float,col:Color):
 var pts=PackedVector2Array()
 for pt in [Vector2(-x+cut,-y),Vector2(x-cut,-y),Vector2(x,-y+cut),Vector2(x,y-cut),Vector2(x-cut,y),Vector2(-x+cut,y),Vector2(-x,y-cut),Vector2(-x,-y+cut)]:pts.append(c+pt)
 s.draw_colored_polygon(pts,col)
func clock_face(s,at):
 var remain=maxf(0.,b.next_charge-b.battle_elapsed())
 var sec=ceili(remain-.000001)
 var ratio=clampf(remain/maxf(.01,b.charge_interval),0.,1.)
 var hot=sec<=3
 var c=at.round()+Vector2(0,12)
 var gold=Color("ff9358") if hot else Color("eabe77")
 var ink=Color("fff1cf") if hot else Color("ffdf92")
 b.damage_numbers.charge_rect=Rect2(c-Vector2(46,13),Vector2(92,27))
 shape(s,c+Vector2(0,1),46,14,6,Color("150f15bd"))
 shape(s,c,45,13,5,gold)
 shape(s,c,44,12,4.6,Color("551f1f") if hot else Color("122336"))
 shape(s,c+Vector2(0,-4),43,7,4.,Color("ffffff0b"))
 for x in [-38,-34]:
  var a=c+Vector2(x,-2)
  s.draw_polyline(PackedVector2Array([a+Vector2(0,-4),a+Vector2(3.2,0),a+Vector2(0,4)]),gold,1.65,true)
 var font=Ink.typeface(820)
 s.draw_string(font,c+Vector2(-28,3),"돌진",HORIZONTAL_ALIGNMENT_CENTER,32,14,Color("ffefd5"))
 s.draw_string(font,c+Vector2(4,3),("%d초"%sec) if sec>0 else "임박",HORIZONTAL_ALIGNMENT_CENTER,36,14,ink)
 var a=c+Vector2(-36,7.5)
 var end=a+Vector2(72.,0)
 var point=a.lerp(end,ratio)
 s.draw_line(a,end,Color("695049") if hot else Color("454c56"),3.,true)
 if ratio>.005:
  s.draw_line(a,point,gold,2.6,true)
  s.draw_line(a-Vector2(0,.65),point-Vector2(0,.65),ink,1.,true)
  s.draw_circle(point,1.85,Color("ffefb7"),true,-1.,true)

