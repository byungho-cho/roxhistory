extends "res://scripts/hunt_guide_ink.gd"
# Read the active HUD. Never drive a cast or change the simulation's guard bounds.
const BOOK:="hunt_field_lessons_v1"
const FACES=preload("res://scripts/hero_portrait_art.gd").NORMAL
const TITLES=["","","한결   ·   궁극기","우람   ·   도발","새봄   ·   금학의 축복","우람   ·   패링"]
const WHO=["","","hangyeol","uram","saebom","uram"]
var field
var battle
var number:int
var slot:int
var cost:int
var quiet:=false
var phase:=""
var age:=0.
var clock:=0.
var waiting:=0.
var watch:=false
var attempt:=false
var learned:=false
var announced:=false
var previous_stamp:=-1.
var hit_at:=-1.
var ring:=Rect2()
var caption:=""
var accent:=""
var title:=""
var face:Texture2D
var meter:=-1.
var origin:=Vector2.ZERO
var scale_ui:=1.
var cue_count:=0
var target

static func eligible(h)->bool:
 var n:int=h.chapter_story_number
 if n==4:return false
 if n==6:
  if not 2 in h.prep_ally_indices or h.chapter_story_encounter.get("free_replay",false):return false
  n=4
 elif n<2 or n>5 or not h.chapter_story_encounter.get("first_visit",false):return false
 var state:Dictionary=h.app.model.state
 return not state.get("tutorial_skipped",false) and not state.get(BOOK,{}).get(str(n),false)

func _init(h):
 super()
 name="BattleLesson"
 field=h
 number=4 if h.chapter_story_number==6 else h.chapter_story_number
 cost=2 if number in [3,4] else 3
 slot=[0,0,0,1,2,1][number]
 face=FACES[WHO[number]]
 quiet=field.app.settings.get_value("app","reduce_motion",false) or OS.get_cmdline_user_args().has("--reduce-motion")
 z_index=1006
 hide()

func _ready():
 set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func permitted()->bool:
 if not field.running or field.result_shown or field.app.modal or not field.app.application_active or field.app.screen!="hunt" or is_instance_valid(field.exit_popup):return false
 if field.rules.auto_enabled and field.battle_toggles_unlocked:return false
 if is_instance_valid(field.app.hunt_power_ui) and field.app.hunt_power_ui.configuring:return false
 if field.start_pending or field.transition_elapsed>=0. or is_instance_valid(field.stone_opening):return false
 if is_instance_valid(field.formation_vs) and field.formation_vs.is_visible_in_tree() and field.formation_vs.modulate.a>.12:return false
 if is_instance_valid(field.story_cutin) and field.story_cutin.visible:return false
 if not is_instance_valid(battle) or battle!=field.chapter_story_battle:return false
 return not battle.ended and not battle.input_paused and battle.story_outcome.is_empty() and not battle.story_controls_locked() and not battle.han_cinema_active()

func rate()->float:
 if not visible or learned or not permitted() or not is_instance_valid(target) or target.disabled:return 1.
 if phase=="guard" and battle._squad_guard_candidate()>=battle.ally_slots and not attempt:
  return .25/maxf(1.,field.battle_speed)
 if phase=="ready" and age<.84 and not quiet:
  return lerpf(.67,1.,smoothstep(.46,.84,age))
 return 1.

func accepted(i:int,key:String):
 if learned or i!=slot or key!=("skill" if cost==2 else "chain") or not is_instance_valid(battle) or battle.story_controls_locked():return
 var u:Dictionary=battle.units[slot]
 if u.id!=WHO[number]:return
 attempt=true
 hit_at=battle.elapsed
 if number==3:previous_stamp=float(u.get("uram_taunt_guard_until",0.))
 if number==4:previous_stamp=float(u.get("basic_until",0.))
 if number==5:
  previous_stamp=battle.followup.last_parry if battle.followup!=null else -INF
  watch=true
 if number==2:complete()

func complete():
 if learned:return
 learned=true
 attempt=false
 watch=false
 var state:Dictionary=field.app.model.state.duplicate(true)
 if not state.has(BOOK):state[BOOK]={}
 state[BOOK][str(number)]=true
 if not field.app.model.commit(state):push_warning("Lesson save deferred")
 phase=""
 waiting=1.75

func _process(dt:float):
 visible=false
 if not is_instance_valid(field.chapter_story_battle):return
 if battle!=field.chapter_story_battle:
  battle=field.chapter_story_battle
  battle.lesson_cast.connect(accepted)
 if not permitted():return
 if number==4 and (battle.chain_window.active() or battle._pending_uram_skill()>=battle.ally_slots or battle.next_charge-battle.battle_elapsed()<3. or battle.auto_skills):return
 if slot>=battle.huds.size() or slot>=battle.units.size():return
 var u:Dictionary=battle.units[slot]
 if u.id!=WHO[number] or u.hp<=0 or u.get("story_dormant",false):return
 var hud=battle.huds[slot]
 target=hud.badge_button if cost==2 else hud.portrait_button
 if not is_instance_valid(target) or not target.is_visible_in_tree():return
 if attempt:
  if number==3 and float(u.get("uram_taunt_guard_until",0.))>previous_stamp:complete()
  elif number==4 and float(u.get("basic_until",0.))>previous_stamp:complete()
  elif number==5 and battle.followup!=null and battle.followup.last_parry>previous_stamp:complete()
  elif battle.elapsed-hit_at>5.:attempt=false
 clock+=dt
 age+=dt
 if learned:
  if waiting<=0.:return
  waiting-=dt
  var tips=[[],[],["궁극기 발동","한결의 일격이 시작돼요","일격"],["도발 성공","한 마리가 우람을 노려요","우람"],["금학의 축복","10초간 아군 평타가 강해져요","10초간"],["패링 성공","돌진을 막아냈어요","막아냈어요"]]
  show_card("done",tips[number],false)
  return
 if number==5:
  guard(dt,u)
  return
 if attempt:return

 if target.disabled or u.sp+.000001<cost:
  if clock>4.4 and number!=2:return
  if u.sp+.000001>=cost:return
  var tips=[[],[],["일섬을 아끼고 세 칸 모아요","세 칸"],["두 칸으로 적을 유인해요","두 칸"],["두 칸으로 평타를 강화해요","두 칸"]]
  show_card("charge",[TITLES[number],tips[number][0],tips[number][1]],false,float(u.sp))
 else:
  if cost==3 and hud.ultimate_badge.ready_age<.475:return
  var tips=[[],[],["빛나는 궁극기를 눌러요","궁극기"],["이제 도발을 눌러요","도발"],["축복으로 평타를 강화해요","축복"]]
  show_card("ready",[TITLES[number],tips[number][0],tips[number][1]],true)

func guard(dt:float,u:Dictionary):
 var incoming:int=battle._pending_uram_skill()
 if incoming>=battle.ally_slots:
  watch=true
  var attacker:Dictionary=battle.units[incoming]
  var remain:float=attacker.contact-attacker.age
  if attempt:return
  if battle._squad_guard_candidate()==incoming and not target.disabled and u.sp>=2.999999:
   show_card("guard",["패링 기회","지금 우람을 눌러요","지금"],true)
  elif remain>.62 and u.sp<2.999999:
   show_card("low",["패링 준비","우람의 힘이 부족해요","부족해요"],false,float(u.sp))
  elif remain>.62 and not target.disabled and u.sp>=2.999999:
   show_card("brace",["돌진 예고","패링 신호를 기다려요","패링"],false)
  return
 if watch:
  watch=false
  attempt=false
  waiting=2.1
 if waiting>0.:
  waiting-=dt
  show_card("retry",["다음 돌진에 다시 도전","우람의 힘을 세 칸 모아 둬요","세 칸"],false)
 elif clock<3.6:
  show_card("intro",["어린 멧돼지   ·   패링","우람으로 돌진을 막아 봐요","돌진"],false)
 elif not announced and u.sp>=2.999999:
  announced=true
  show_card("reserve",[TITLES[number],"돌진까지 세 칸을 아껴요","세 칸"],false)
 elif phase=="reserve" and age<2.1 and u.sp>=2.999999:
  show_card("reserve",[TITLES[number],"돌진까지 세 칸을 아껴요","세 칸"],false)

func show_card(id:String,msg:Array,on:bool,value:float=-1.):
 var changed:=id!=phase
 if changed:
  phase=id
  age=0.
  if id in ["guard","done"] or (id=="ready" and cue_count==0):
   field.app.audio.story_cue("home" if id=="done" else "lift")
   cue_count+=1
 title=msg[0];caption=msg[1];accent=msg[2]
 if changed:accessibility_name=title+"  "+caption
 ring=get_global_transform().affine_inverse()*target.get_global_rect() if on else Rect2()
 meter=value
 var left:float=size.x
 var top:float=size.y
 var inv:=get_global_transform().affine_inverse()
 for card in battle.huds:
  if card.badge_button.is_visible_in_tree():
   var rect:Rect2=inv*card.badge_button.get_global_rect()
   left=minf(left,rect.position.x)
   top=minf(top,rect.position.y)
 scale_ui=clampf((left-48.)/282.,.88,1.11)
 origin=Vector2(maxf(14.,left-282.*scale_ui-32.),size.y-101.*scale_ui)
 if left<282.*scale_ui+18.:origin=Vector2(14.,top-148.*scale_ui)
 modulate.a=(1. if quiet or id=="guard" else smoothstep(0.,.14,age))*(smoothstep(0.,.3,waiting) if id in ["done","retry"] else 1.)
 visible=true
 queue_redraw()

func _draw():
 var fresh:=ring.has_area()
 var shine:=ICE if fresh or phase=="done" else GOLD
 if phase=="guard":shine=Color("ffdc7a")
 if fresh and phase!="guard":
  var radius:=ring.size.x*.5+4.
  var c:=ring.get_center()
  var beat:=.55 if quiet else .5-.5*cos(age*TAU*1.28)
  for k in 4:draw_arc(c,radius+float(k)*1.4,0,TAU,80,Color(shine,(.12+.10*beat)*(1.-k*.18)),3.,true)
  draw_arc(c,radius,0,TAU,80,Color(shine,.93),1.65,true)
  var y:=c.y-radius-12.-3.*beat
  for j in 2:
   var p:=Vector2(c.x,y-j*6.)
   draw_polyline(PackedVector2Array([p+Vector2(-7,-5),p,p+Vector2(7,-5)]),Color(shine,1.-.45*j),2.6,true)
 var lift:=0. if quiet else 4.*(1.-smoothstep(0.,.21,age))
 draw_set_transform(origin+Vector2(0,lift),0.,Vector2.ONE*scale_ui)
 surface(Rect2(0,0,282,80),1.,fresh)
 var pin:=Vector2(40,40)
 draw_circle(pin,30.,Color("183452"),true,-1.,true)
 var poly:=PackedVector2Array()
 var uv:=PackedVector2Array()
 for i in 64:
  var v:=Vector2.from_angle(i*TAU/64.)
  poly.append(pin+v*29.)
  uv.append(.5*Vector2.ONE+v*.5)
 draw_polygon(poly,PackedColorArray([Color.WHITE]),uv,face)
 draw_arc(pin,30.,0,TAU,72,Color(shine,.87),1.2,true)
 star(Vector2(61,60),5.,shine)
 words(Vector2(81,28),title,15,shine,720)
 var px:=18
 var font:=typeface(750)
 while px>14 and font.get_string_size(caption,0,-1,px).x>187:px-=1
 var parts:=caption.split(accent,true,1)
 var x:=81.
 for txt in [parts[0],accent,parts[1]]:
  if txt=="":continue
  words(Vector2(x,54),txt,px,shine if txt==accent else PAPER,750)
  x+=font.get_string_size(txt,0,-1,px).x
 if meter>=0.:
  for j in cost:
   var span:=180./cost
   var a:=Vector2(82.+j*span,66.)
   line(a,a+Vector2(span-4,0),Color("344760"),3.)
   if meter>j:line(a,a+Vector2((span-4)*clampf(meter-j,0.,1.),0),ICE,2.5)
 draw_set_transform(Vector2.ZERO)