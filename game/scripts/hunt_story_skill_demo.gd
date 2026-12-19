extends RefCounted
## First-entry presentation only. Combat math, SP cost and parry timing stay in the battle engine.
var battle:Node2D
var number:=0
var active:=false
var phase:=""
var age:=0.
var target:=-1
var attacker:=-1
var arrival_slot:=-1
var arrival_from:=Vector2.ZERO
var arrival_to:=Vector2.ZERO
var arrival_seconds:=0.
var events:Array[Dictionary]=[]
var cursor:TapMark
var caption:Label
var allow_next_chain:=false

class TapMark extends Control:
 var press:=false
 var pulse:=0.
 var ring:=false
 var radius:=30.
 func _draw():
  if not ring:return
  var col:=Color("ffdf95")
  draw_arc(Vector2.ZERO,radius+2,2.26,7.165,72,Color("0e1e39bd"),4.,true)
  draw_arc(Vector2.ZERO,radius+2,2.26,7.165,72,col,1.8,true)
  if press:
   draw_circle(Vector2.ZERO,radius*.76,Color("ffe5a651"),true,-1,true)
   draw_arc(Vector2.ZERO,radius-4,2.26,7.165,56,Color("fffbeb"),2.,true)

func _init(owner:Node2D):battle=owner
func _event(kind:String,slot:int=-1):events.append({'kind':kind,'slot':slot,'at':battle.elapsed})
func begin(stage:int,slot:int):
 number=stage;active=true;arrival_slot=slot;target=-1;phase='arrive';age=0.
 battle._clear_story_entry_casts()
 for unit in battle.units:
  if unit.hp>0:
   battle._play(unit,'idle');unit.victim=-1
 var unit:Dictionary=battle.units[slot]
 arrival_from=unit.feet
 if stage==3:
  var foe:int=battle._target(slot)
  arrival_to=arrival_from.move_toward(battle.units[foe].feet,maxf(0.,arrival_from.distance_to(battle.units[foe].feet)-battle._campaign_standoff())) if foe>=battle.ally_slots else arrival_from
 else:
  var han:Vector2=battle.units[0].feet
  # Meet the upper deer at normal attack range, behind Han. Avoid chasing
  # across the party when control returns to the player.
  var upper:Vector2=Vector2.INF
  for i in range(battle.ally_slots,battle.units.size()):
   var foe:Dictionary=battle.units[i]
   if foe.hp>0 and foe.feet.y<upper.y:upper=foe.feet
  var lane:Vector2=han+Vector2(-104.,-48.)
  if upper.is_finite():
   var gap:float=battle._campaign_standoff()+.75
   var dy:float=clampf(han.y-102.-upper.y,8.,gap*.45)
   lane=upper+Vector2(-sqrt(gap*gap-dy*dy),dy)
  arrival_to=battle._story_assigned_join_spot(battle._campaign_entry_clear(lane,true))
 arrival_seconds=arrival_from.distance_to(arrival_to)/maxf(1.,battle.campaign_walk_speed)
 battle._play(unit,'walk' if arrival_seconds>.01 else 'idle')
 _event('arrival_start',slot)
 cursor=TapMark.new();cursor.name='StoryUltimateTap';cursor.mouse_filter=Control.MOUSE_FILTER_IGNORE;cursor.z_index=20
 battle.hud_parent.add_child(cursor);cursor.hide()
 var ink:=preload("res://scripts/hunt_guide_ink.gd").new()
 ink.name="DemonstrationCaption"
 ink.size=Vector2(230,36)
 ink.unit=.76
 cursor.add_child(ink)
 caption=Label.new()
 caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
 caption.size=ink.size
 caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 caption.add_theme_font_override('font',ink.typeface(700))
 caption.add_theme_font_size_override('font_size',16)
 caption.add_theme_color_override('font_color',ink.GOLD)
 ink.add_child(caption)

func is_ready_slot(slot:int)->bool:return active and slot==target and phase in ['ready','windup','await_input','press']
func accepts_request(slot:int)->bool:return active and phase=='press' and target==slot
func advances(slot:int)->bool:
 if phase in ['windup','press'] and number==4 and target==1:return slot==attacker
 if phase=='cast':return slot==target or (target==1 and number==4 and slot==attacker)
 # Let the successful shield motion finish while the following input is shown.
 return allow_next_chain and slot==1 and battle.units[1].move=='chain'

func _ready_skill(slot:int):
 target=slot;phase='ready';age=0.;battle.units[slot].sp=3.
 if slot==2:battle.units[slot].erase('story_arrival_rally')
 battle._sync_skill_huds(0.)
 var demo_name:String=["한결의 일격","우람의 패링" if number==4 else "우람의 강타","새봄의 보호막"][slot]
 caption.text="시범  ·  "+demo_name
 _event('ultimate_ready',slot)

func _cursor():
 if not is_instance_valid(cursor):return
 # The prompt leads the demonstration, while the real press still has its original timing.
 cursor.visible=phase in ['ready','windup','await_input','press'] or (phase=='cast' and age<.25)
 var hud:Control=battle.hud_parent
 var button:Button=battle.huds[maxi(0,target)].portrait_button
 var rect:Rect2=hud.get_global_transform().affine_inverse()*button.get_global_rect()
 cursor.position=rect.get_center()
 cursor.ring=phase!='cast'
 cursor.radius=rect.size.x*.5
 cursor.press=phase=='press'
 var ink:=caption.get_parent() as Control
 ink.position=Vector2(-ink.size.x*.5,-rect.size.y*.5-ink.size.y-14.).round()
 cursor.modulate.a=1.-smoothstep(.04,.25,age) if phase=='cast' else (smoothstep(0.,.12,age) if phase=='ready' else 1.)
 cursor.queue_redraw()

func waiting_for_uram()->bool:
 return active and phase=='await_input' and target==1

func confirm_uram():
 if waiting_for_uram():_press()

func _await_uram():
 phase='await_input';age=0.
 caption.text="우람의 궁극기를 눌러 보세요" if number==3 else "우람을 눌러 패링하세요"
 _event('await_input',1)

func _press():
 phase='press';age=0.
 battle.huds[target].portrait_button.toggle_mode=true
 battle.huds[target].portrait_button.set_pressed_no_signal(true)
 battle.huds[target].ultimate_badge.modulate=Color(.78,.78,.78,1.)
 _event('tap',target)

func _finish():
 active=false;phase='done';target=-1
 if is_instance_valid(cursor):cursor.queue_free()
 for unit in battle.units:unit.next=maxf(float(unit.next),battle.elapsed+.2)
 battle._check_battle_end()
 if number==4:battle.schedule_stag_practice()
 _event('finished')

const SETTLE_SECONDS := 2.5
const EXPLANATION_SECONDS := 1.5

func reading()->bool:
 return waiting_for_uram() or phase=='settle' or (phase=='ready' and age<EXPLANATION_SECONDS)

func tick(delta:float):
 if not active:return
 if waiting_for_uram():
  _cursor()
  return
 if phase=='windup':
  var stag:Dictionary=battle.units[attacker]
  if stag.contact-stag.age<=.8:delta*=.15
 var holding:=reading()
 var dt:=maxf(0.,delta);age+=dt
 if holding:
  if phase=='settle':
   battle._advance_join_pose(dt)
   battle._draw_pose(dt)
   if age>=SETTLE_SECONDS:_ready_skill(1)
  else:
   battle._sync_skill_huds(dt)
   _cursor()
  return
 if phase=='arrive':
  battle._advance_join_pose(dt)
  var unit:Dictionary=battle.units[arrival_slot]
  unit.age+=dt;unit.feet=arrival_from.lerp(arrival_to,clampf(age/maxf(.001,arrival_seconds),0.,1.))
  battle._draw_pose(dt)
  if age>=arrival_seconds:
   unit.feet=arrival_to;battle._play(unit,'idle');_event('arrived',arrival_slot);phase='settle';age=0.
  return
 # Reuse the fixed combat steps, restricting only which actors can progress during the demonstration.
 battle.acc+=minf(dt,.10)
 while battle.acc>=battle.STEP:
  battle.acc-=battle.STEP;battle._step(battle.STEP)
 battle._draw_pose(dt);battle._present_han_cinema()
 if phase=='ready' and age>=EXPLANATION_SECONDS+.92:
  if number==4 and target==1:
   attacker=battle.ally_slots
   if battle.units[attacker].hp<=0:attacker=battle._target(1)
   if attacker<battle.ally_slots:_finish();return
   battle._begin(attacker,'skill',1);phase='windup';age=0.;_event('parry_windup',attacker)
  elif target==1:_await_uram()
  else:_press()
 elif phase=='windup':
  var enemy:Dictionary=battle.units[attacker]
  if enemy.contact>=0. and enemy.contact-enemy.age<=.45:_await_uram()
 elif phase=='press' and age>=.10:
  # The same request consumes3SP, emits skill_started, and starts the approved effects.
  battle._request('chain',target,true)
  battle.huds[target].portrait_button.set_pressed_no_signal(false)
  battle.huds[target].portrait_button.toggle_mode=false
  battle.huds[target].ultimate_badge.modulate=Color.WHITE
  phase='cast';age=0.;_event('cast',target)
 elif phase=='cast':
  var unit:Dictionary=battle.units[target]
  if number==4 and target==1:
   if not battle.uram_res072.parry.is_empty() and battle.uram_res072.parry.get('counter_applied',false):
    allow_next_chain=true;_event('parry_success',1);_event('chain_open',2);_ready_skill(2)
  elif unit.move not in ['chain','skill','counter'] and (target!=0 or not battle.han_res070_ultimate_active()):
   if target==1:_ready_skill(0)
   elif target==2:_event('chain_open',0);_ready_skill(0)
   else:_finish()
 _cursor()

