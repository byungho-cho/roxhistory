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
var han_from:=Vector2.ZERO
var han_to:=Vector2.ZERO
var han_seconds:=0.
var events:Array[Dictionary]=[]
var cursor:TapMark
var caption:Label
var allow_next_chain:=false

class TapMark extends Control:
 var pulse:=0.
 var ring:=false
 var radius:=30.
 var box:Panel
 func _draw():
  if not ring:return
  var glow:=.5+.5*sin(pulse*TAU)
  var r:=radius+2.
  for band in [[8.,Color(1.,.67,.14,.10+.10*glow)],[4.8,Color("4d2d1d")],[2.7,Color("ffcf67")],[1.,Color("fff4bf")]]:
   draw_arc(Vector2.ZERO,r,deg_to_rad(121.),deg_to_rad(419.),100,band[1],band[0],true)
  for a in [121.,419.]:
   draw_circle(Vector2.RIGHT.rotated(deg_to_rad(a))*r,1.6,Color("fff4bf"))
  var arrow:=Vector2(0,-r-10.+2.*glow)
  for offset in [-6.,0.]:
   var path:=PackedVector2Array([arrow+Vector2(-8.,-5.+offset),arrow+Vector2(0,offset),arrow+Vector2(8.,-5.+offset)])
   draw_polyline(path,Color("663211b0"),5.0,true)
   draw_polyline(path,Color("ffe099") if offset<0 else Color("fff5c4"),2.9,true)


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
 var ink:=Panel.new()
 cursor.box=ink
 ink.name="DemonstrationCaption"
 ink.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ink.size=Vector2(106,33)
 var style:=StyleBoxFlat.new()
 style.bg_color=Color("102039fa")
 style.border_color=Color("f8c76e")
 style.set_border_width_all(1)
 style.set_corner_radius_all(16)
 style.shadow_size=3
 style.shadow_color=Color("08122365")
 style.shadow_offset=Vector2(0,2)
 style.anti_aliasing=true
 ink.add_theme_stylebox_override("panel",style)
 cursor.add_child(ink)
 caption=Label.new()
 caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
 caption.size=ink.size
 caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 caption.add_theme_font_override('font',preload("res://scripts/hunt_guide_ink.gd").typeface(750))
 caption.add_theme_font_size_override('font_size',16)
 caption.add_theme_color_override('font_color',Color("fff2d8"))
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
 _event('ultimate_ready',slot)

func _cursor():
 if not is_instance_valid(cursor):return
 cursor.ring=waiting_for_input()
 cursor.visible=cursor.ring
 if not cursor.ring:return
 var hud:Control=battle.hud_parent
 var button:Button=battle.huds[target].portrait_button
 var rect:Rect2=hud.get_global_transform().affine_inverse()*button.get_global_rect()
 cursor.position=rect.get_center()
 cursor.radius=rect.size.x*.5
 var ink:=cursor.box
 ink.position=Vector2(-ink.size.x*.5,-rect.size.y*.5-ink.size.y-29.).round()
 battle.huds[target].ultimate_badge.show()
 cursor.queue_redraw()

func waiting_for_input()->bool:
 return active and phase=='await_input'

func waiting_for_uram()->bool:
 return waiting_for_input() and target==1

func confirm_uram():
 confirm_target(1)

func confirm_target(slot:int):
 if waiting_for_input() and target==slot:_press()

func _await_target():
 var badge=battle.huds[target].ultimate_badge
 badge.was_ready=true
 badge.ready_age=.62
 phase='await_input';age=0.;cursor.pulse=0.
 caption.text="지금 터치!"
 battle._sync_skill_huds(0.)
 _cursor()
 _event('await_input',target)

func _advance_han_or_settle():
 var han:Dictionary=battle.units[0]
 var foe:int=battle._target(0)
 phase='settle';age=0.
 if han.hp<=0 or foe<battle.ally_slots:return
 han_from=han.feet
 var enemy:Vector2=battle.units[foe].feet
 var stand:float=battle._campaign_standoff()
 var gap:=han_from.distance_to(enemy)
 if number==4 and gap<=stand+10.:return
 var before:Vector2=battle.story_deer_shove_han if number==3 and battle.story_deer_shove_done else han_from
 var desired:=before.move_toward(enemy,maxf(0.,before.distance_to(enemy)-stand))
 desired=battle._campaign_entry_clear(desired,true)
 var uram:Vector2=battle.units[1].feet
 if desired.distance_to(uram)<42.:
  var axis:=han_from.direction_to(enemy)
  var wing:=Vector2(-axis.y,axis.x)
  if (han_from-uram).dot(wing)<0.:wing=-wing
  desired=battle._campaign_entry_clear(desired+wing*44.,true)
 if desired.distance_to(enemy)>=gap-5.:return
 han_to=desired
 han_seconds=clampf(han_from.distance_to(han_to)/maxf(1.,battle.campaign_walk_speed*1.32),.24,.85)
 phase='han_advance'
 battle._play(han,'walk')
 _event('han_advance_start',0)

func _press():
 phase='press';age=0.
 caption.text=""
 battle._sync_skill_huds(0.)
 _cursor()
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

const SETTLE_SECONDS := .65
const READY_SECONDS := .62

func reading()->bool:
 return waiting_for_input() or phase in ['settle','han_advance']

func tick(delta:float):
 if not active:return
 if waiting_for_input():
  cursor.pulse=fmod(cursor.pulse+maxf(0.,delta)*1.32,1.)
  _cursor()
  return
 if phase=='windup':
  var stag:Dictionary=battle.units[attacker]
  if stag.contact-stag.age<=.8:delta*=.15
 var holding:=reading()
 var dt:=maxf(0.,delta);age+=dt
 if holding:
  if phase=='han_advance':
   battle._advance_join_pose(dt)
   var han:Dictionary=battle.units[0]
   han.age+=dt
   han.feet=han_from.lerp(han_to,smoothstep(0.,han_seconds,age))
   battle._draw_pose(dt)
   if age>=han_seconds:
    han.feet=han_to;battle._play(han,'idle');_event('han_advance_done',0);phase='settle';age=0.
  elif phase=='settle':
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
   unit.feet=arrival_to;battle._play(unit,'idle');_event('arrived',arrival_slot);_advance_han_or_settle()
  return
 # Reuse the fixed combat steps, restricting only which actors can progress during the demonstration.
 battle.acc+=minf(dt,.10)
 while battle.acc>=battle.STEP:
  battle.acc-=battle.STEP;battle._step(battle.STEP)
 battle._draw_pose(dt);battle._present_han_cinema()
 if phase=='ready' and age>=READY_SECONDS:
  if number==4 and target==1:
   attacker=battle.ally_slots
   if battle.units[attacker].hp<=0:attacker=battle._target(1)
   if attacker<battle.ally_slots:_finish();return
   battle._begin(attacker,'skill',1);phase='windup';age=0.;_event('parry_windup',attacker)
  else:_await_target()
 elif phase=='windup':
  var enemy:Dictionary=battle.units[attacker]
  if enemy.contact>=0. and enemy.contact-enemy.age<=.45:_await_target()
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

