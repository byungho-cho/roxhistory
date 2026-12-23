extends SceneTree
const C=preload("res://scripts/hunt_chapter_one_catalog.gd")
const CASES=["both","first","second","none","early","timeout1","timeout2"]
var app
var failures:=0
var checks:=0
var capture:=OS.get_environment("CHAIN_CAPTURE")
var only:=OS.get_environment("CHAIN_CASE")
var serial:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 root.size=Vector2i(1280,720)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 app=load("res://scenes/game.tscn").instantiate()
 root.add_child(app)
 await process_frame
 app.application_active=true
 app.hunt_background_suppressed=true
 app.model=GameState.new(SaveStore.new("user://chain157"))
 app.model.start_new({},true)
 var state=app.model.state
 state[C.INTRO_SEEN_KEY]=true
 var clears={}
 for j in range(1,10):clears["ch1-%02d"%j]=true
 state[C.CLEARS_KEY]=clears
 state["hunt_party_selection"]=["han","uram","saebom"]
 state["first_combat_controls_learned"]=true
 await app.enter_game()
 if app.modal:app.close_modal()
 for rate in [1,2]:
  if rate==2 and capture!="":break
  for scenario in CASES:
   if only!="" and only!=scenario:continue
   await play(scenario,rate)
  if only=="" and capture=="":await play("both",rate,9)
 for i in 45:await process_frame
 app.queue_free()
 for i in 6:await process_frame
 print("CHAIN157 RESULT ",checks," failures ",failures)
 quit(int(failures>0))

func tap(b,i):
 var btn=b.huds[i].portrait_button
 var was=b.input_seconds
 var deadline=b.chain_window.deadline
 ck(not btn.disabled,"target enabled "+str(i))
 btn.pressed.emit()
 var next=b.chain_window.deadline
 btn.pressed.emit()
 ck(b.units[i].sp==0. and next==b.chain_window.deadline,"one payment "+str(i))
 if b.chain_window.active():ck(is_equal_approx(next,was+2.),"two seconds after acceptance")
 print("TAP ",i," t=",was," before=",deadline," after=",next)

func play(scenario,rate,stage:=10):
 print("CASE ",scenario," x",rate)
 app.application_active=true
 app.hunt_stage=C.route_id(stage)
 app.show_screen("hunt")
 await process_frame
 var h=app.hunt
 h.set_process(false)
 h.advance_arrival(h.arrival_duration)
 h.settle_age=.3
 h.update_actors(0.)
 if rate==2:
  var cell=h.assigned_cells[0]
  h.assigned_cells[0]=h.assigned_cells[2]
  h.assigned_cells[2]=cell
  h.update_actors(0.)
 seed(911)
 h.start_combat()
 for i in 600:
  if is_instance_valid(h.chapter_story_battle) and h.chapter_story_battle.elapsed>0.:break
  h._process(1./30.)
  if i%15==0:await process_frame
 var b=h.chapter_story_battle
 b.set_process(false)
 # Isolate the two-second input window from the campaign boss schedule.
 b.next_charge = 4.98
 h.battle_speed=float(rate)
 h.rules.auto_enabled=false
 var casts=[]
 b.skill_started.connect(func(hero,move,cost):casts.append([hero,move,cost]))
 var confirmed_loss:=0
 var w=b.chain_window
 var mark=-1.
 var trigger_frame=-1
 var confirmed=-1.
 var first=-1.
 var charged1=scenario not in ["none","second"]
 var charged2=scenario not in ["none","first"]
 var start=b.input_seconds
 var seen=[]
 var dagger_cast=false
 var dt=1./30.
 for frame in 520:
  if b.elapsed>2.2 and mark<0.:
   b.units[1].sp=3.
   b.units[2].sp=3. if charged1 else 1.2
   b.units[0].sp=3. if charged2 else 1.2
  var now=b.input_seconds
  var src=b._pending_uram_skill()
  if mark<0. and src>=b.ally_slots:
   var left=b.units[src].contact-b.units[src].age
   if (scenario=="early" and left>.63 and left<.88) or (scenario!="early" and left<=.32 and b._squad_guard_candidate()==src):
    trigger_frame=frame
    mark=now
    tap(b,1)
    ck(not w.guard_confirmed and not b.huds[1].chain_focus.visible,"no advance before contact")
  if mark>=0. and confirmed<0. and is_finite(b.followup.last_parry):
   confirmed=now
   ck(w.active()==charged1,"readiness snapshot")
   if charged1:
    ck(is_equal_approx(w.deadline,mark+2.),"guard keeps deadline")
    var until=w.deadline
    b.huds[0].requested.emit("chain")
    ck(w.deadline==until and casts.size()==1,"out of order rejected")
    if capture=="":
     b.set_input_paused(true)
     b.tick(.5,true,.5)
     ck(now==b.input_seconds and not b.huds[2].chain_focus.visible,"pause freezes and hides")
     b.set_input_paused(false)
   if not charged2:b.units[0].sp=3.
   if not charged1:b.units[2].sp=3.
  if confirmed>=0. and first<0. and scenario in ["both","first","timeout2"] and now-confirmed>=.65:
   first=now
   tap(b,2)
   ck(w.active()==charged2,"no late extension")
  if scenario=="both" and first>=0. and now-first>=.75 and casts.size()==2:tap(b,0)
  var pending:bool = scenario=="both" and b.units[0].move=="chain" and not b.units[0].get("single_done",true)
  var before=b.damage_numbers.entries.size()
  h._process(dt)
  if scenario=="both" and confirmed_loss==0 and b.units[0].move=="chain" and b.units[0].get("single_done",false):
   # 2X batches independent attacks in one HUD tick. Measure only the locked large hit.
   var impacts=b.damage_numbers.entries.slice(before).filter(func(ev):return ev.font_size==32 and ev.victim==b.units[0].single_lock)
   ck(pending and impacts.size()==1,"one locked finisher")
   if impacts.is_empty():break
   var amount=impacts.front()
   confirmed_loss=amount.loss
   print("FINISH ",rate," damage=",confirmed_loss," rally=",b.units[0].rally-b.elapsed)
   # The 3SP dagger attack grants no rally multiplier. The boss break doubles the locked hit once.
   var stored_power = b.units[0].get("parry_finisher",0.)
   ck(is_equal_approx(float(stored_power),120.),"basic attack bonus must not scale the finisher")
   var solo:bool = stage==10
   var opened:bool = b.elapsed < b.break_until
   ck(opened==solo,"the 1-10 strike lands in the break, 1-9 has no boss armor")
   var expected := 240 if solo else 120
   ck(amount.font_size==32 and confirmed_loss==expected,"one break multiplier")
   if stage==9:
    ck(b.units[0].get("single_finisher",false),"manual special accepted")

  var focus=[]
  for i in b.huds.size():
   if b.huds[i].chain_focus.visible:focus.append(i)
  if focus.size()>1:ck(false,"multiple highlighted buttons")
  if not focus.is_empty() and not focus[0] in seen:seen.append(focus[0])
  # In the campaign, Saebom uses the dagger animation for 3SP and the team buff for 2SP.
  if first>=0. and b.units[2].move=="skill" and b.units[2].victim>=b.ally_slots:
   dagger_cast=true
  if scenario.begins_with("timeout") and mark>=0. and (scenario=="timeout1" or first>=0.) and confirmed>=0.:
   var opened=mark if scenario=="timeout1" else first
   var duration=b.input_seconds-opened
   ck(absf(b.input_seconds-mark-(frame+1-trigger_frame)*dt)<.001,"unscaled input time")
   if absf(duration-2.)>.00001:ck(w.active()==(duration<2.),"real-time timeout "+scenario)
  if capture!="" and (src>=b.ally_slots or mark>=0.):
   await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg(capture+"/%05d.jpg"%serial,.92)
   serial+=1
  if scenario=="both" and confirmed_loss==0:continue
  if mark>=0. and now-mark>=(5. if first>=0. else 2.4):break
  if b.ended:break
 if scenario=="both":ck(confirmed_loss>0,"actual finisher landed")
 var expect=3 if scenario=="both" else 2 if scenario in ["first","timeout2"] else 1
 ck(mark>=0. and (confirmed>=0.)==(scenario!="early"),"defense result")
 ck(casts==[["uram","chain",3],["saebom","chain",3],["hangyeol","chain",3]].slice(0,expect),"cast order")
 ck(not w.active() and b.huds.all(func(hud):return not hud.chain_focus.visible),"window closed")
 if scenario=="timeout1":ck(b.units[2].sp==3. and b.units[0].sp==3.,"timeout 1 keeps SP")
 if scenario=="timeout2":ck(b.units[0].sp==3.,"timeout 2 keeps SP")
 if first>=0.:ck(dagger_cast and b.units.slice(0,3).all(func(u):return u.get("protected_until",0.)<=b.elapsed and u.get("basic_until",0.)<=b.elapsed) and not b.has_node("SaebomProtection"),"dagger targets enemy without applying the 2SP buff or arrival shield")
 if scenario!="early":ck(seen==[1,2,0].slice(0,3 if scenario in ["both","timeout2"] else 2 if charged1 else 1),"highlight order "+str(seen))
 print("END ",scenario," x",rate," casts=",casts," focus=",seen," dagger=",dagger_cast," SP=",b.units.slice(0,3).map(func(u):return u.sp)," time=",b.input_seconds-start," frames=",serial)
 app.show_screen("hunt_select")
 await process_frame
