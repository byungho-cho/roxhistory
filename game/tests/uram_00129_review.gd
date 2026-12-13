extends SceneTree
const C=preload("res://scripts/hunt_chapter_one_catalog.gd")
const P=preload("res://scripts/hunt_party_picker.gd")
const T=preload("res://scripts/uram_00129/taunt_timing.gd")
var OUT="D:/workspace/roxhistory/build/qa-uram-00129/"+("movie" if "--movie" in OS.get_cmdline_user_args() else "2x" if "--2x" in OS.get_cmdline_user_args() else "1x")
var app
var checks=0
var failures=0
var movie="--movie" in OS.get_cmdline_user_args()
var step=1./30. if "--movie" in OS.get_cmdline_user_args() else 1./60.
var trace=[]
func _initialize():run.call_deferred()
func ck(ok,label):
 checks+=1;print("URAM129 ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func frames(n:=1):
 for i in n:
  if is_instance_valid(app):app.application_active=true
  await process_frame
  if not movie:await physics_frame
  await RenderingServer.frame_post_draw
func shot(name):await frames();root.get_texture().get_image().save_png(OUT+"/"+name+".png")
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 DirAccess.make_dir_recursive_absolute(OUT);create_timer(240.).timeout.connect(func():quit(99))
 app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await frames()
 app.hunt_background_suppressed=true
 app.model=GameState.new(SaveStore.new("user://uram129_%d"%Time.get_ticks_usec()));app.model.start_new({},true)
 app.model.state[C.INTRO_SEEN_KEY]=true;app.model.state[C.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true};app.model.state[P.SAVE_KEY]=["uram"]
 await app.enter_game();app.hunt_stage=C.route_id(1);app.show_screen("hunt");await frames()
 var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
 for i in (60 if movie else 10):h._process(1./30.);await frames()
 await shot("preparation")
 h.start_combat()
 for i in 600:
  h._process(step)
  if is_instance_valid(h.chapter_story_battle) and not h.chapter_story_battle.story_controls_locked():break
  if movie or i%8==0:await frames()
 var b=h.chapter_story_battle;var u=b.units[1];var foe=b.units[b.ally_slots];var fx=b.uram_basic_v6
 h.battle_speed=2. if "--2x" in OS.get_cmdline_user_args() else 1.;b.auto_skills=false
 for unit in b.units:
  if unit.hp>0:unit.hp=10000;unit.max_hp=10000
 ck(fx!=null and fx.pool.size()==8,"caster-local cached8 sprite/material pairs")
 ck(b.units.filter(func(x):return x.hp>0).size()==2,"Uram versus one flower deer")
 ck(T.source_age(1.28)==1.92 and is_equal_approx(1.28/1.6,.8),"windup exactly0.8 at1x")
 ck(is_equal_approx(T.source_age(1.42),2.06) and is_equal_approx(T.source_age(2.31),2.95),"single mapping preserves release and ending original poses")
 var skill_at=-1.;var chain_at=-1.;var skill_basics=0;var contact_seen=false;var guard_seen=false;var pictures={};var ended_skill=-1.
 b.uram_combo.rng.seed=931
 var punches=[]
 var patterns=[]
 var cues=[]
 b.story_contact_audio.connect(func(cue,_priority):
  if cue in ["campaign_uram_right","campaign_uram_left","campaign_uram_rise_right","campaign_uram_rise_left","campaign_uram_heavy"]:punches.append(cue)
  if cue=="campaign_uram_skill":cues.append(b.elapsed)
 )
 for frame in 2400:
  var basics=b.hits.filter(func(e):return e.get("from",-1)==1 and e.get("type","")=="attack" and e.get("result","")=="hit").size()
  if skill_at<0. and basics>=6 and u.sp>=2. and b._free_to_cast(1):
   var sp=u.sp;b.huds[1].requested.emit("skill")
   if u.move=="skill":
    skill_at=b.elapsed;skill_basics=basics
    ck(is_equal_approx(sp-u.sp,2.),"existing2SP cost")
    ck(is_equal_approx(u.actor.duration,2.31) and is_equal_approx(u.contact,1.42),"new authored end/contact")
  if skill_at>=0. and ended_skill<0. and u.move!="skill":ended_skill=b.elapsed
  if skill_at>=0. and chain_at<0. and basics>=skill_basics+6 and u.sp>=3. and b._free_to_cast(1) and b.elapsed>skill_at+3. and b._squad_guard_candidate(1.05)<0 and b._pending_uram_skill()<0:
   var sp=u.sp;b.huds[1].requested.emit("chain")
   if u.move=="chain":chain_at=b.elapsed;ck(is_equal_approx(sp-u.sp,3.),"existing3SP cost");ck(bool(u.get("uram_ultimate_active",false)),"existing ordinary slam retained")
  if u.move=="attack" and u.uram_combo_hit==0 and not u.has("qa_recorded"):
   patterns.append(u.uram_pattern)
   u.qa_recorded=true
  if u.move!="attack":u.erase("qa_recorded")
  var old_hp=foe.hp
  h._process(step)
  if old_hp!=foe.hp:trace.append({"t":b.elapsed,"move":u.move,"age":u.age,"loss":old_hp-foe.hp})
  if skill_at>=0. and not contact_seen and u.move=="skill" and u.contact<0.:
   contact_seen=true
   ck(absf(b.elapsed-skill_at-.8875)<.04,"release/contact at0.8875 game seconds")
   ck(int(b.uram_res072.taunt.target)<0,"solo enemy already targets Uram: existing no-target taunt rule")
  if u.move=="attack" and fx.events.any(func(e):return b.elapsed-e.at>.12 and b.elapsed-e.at<.35) and not pictures.has("basic"):
   pictures.basic=true;await shot("basic-layers")
  if u.move=="skill" and u.age>1.3 and not pictures.has("roar"):pictures.roar=true;await shot("taunt-release")
  if chain_at>=0. and b.elapsed>chain_at+1.5 and not pictures.has("ultimate"):pictures.ultimate=true;await shot("ordinary-ultimate")
  if movie or frame%3==0:await frames()
  if chain_at>=0. and b.elapsed>chain_at+6. and patterns.size()>=10 and u.move!="attack":break
 ck(contact_seen and chain_at>=0.,"complete natural-charge full set")
 ck(ended_skill>skill_at and absf(ended_skill-skill_at-2.31/1.6)<.05,"recovery uses compressed end")
 ck(cues.is_empty(),"no extra taunt sound for unchanged no-target branch")
 ck(fx.stats.right>=3 and fx.stats.left>=3,"two-hand three-layer effects repeated")
 ck(fx.pool.size()==8,"repeated basic reuses cached materials")
 ck(b.uram_combat_effects.sweeps.is_empty() and b.uram_combat_effects.hand_paths.is_empty(),"old basic ribbons suppressed")
 ck(trace.filter(func(e):return e.move=="skill").is_empty(),"solo no-target taunt damage remains absent")
 var basic_hits=trace.filter(func(e):return e.move=="attack")
 ck(patterns.size()>=10,"ten full basic sets")
 var cursor=0
 var expected=[]
 for mode in patterns.slice(0,10):
  var amount=0
  var times=[[.32,.62],[.56],[.24,.65]][mode]
  for stamp in times:
   if cursor>=basic_hits.size():break
   var hit=basic_hits[cursor]
   ck(absf(hit.age-stamp/1.15)<step*1.5*h.battle_speed+.002,"pattern contact "+str(cursor))
   amount+=hit.loss
   cursor+=1
  expected.append_array([["campaign_uram_right","campaign_uram_left"],["campaign_uram_heavy"],["campaign_uram_rise_left","campaign_uram_rise_right"]][mode])
  ck(amount==int(b._campaign_ally_stats(1).attack),"total per set "+str(mode))
 var first=patterns.slice(0,10)
 ck(first.count(0)==4 and first.count(1)==3 and first.count(2)==3 and cursor==17,"4/3/3 and 17 hits")
 ck(punches.slice(0,17)==expected and punches.size()==basic_hits.size(),"one approved sound per hit")
 print("V10 ",first," hits ",cursor," cues ",punches)
 await shot("returned")
 if not movie:
  b._begin(1,"attack",b.ally_slots)
  for p in [.25,.55]:u.age=p/1.15;b._draw_pose(0.)
  var count=fx.events.size();var now=b.elapsed;var stats=fx.stats.duplicate();var poolsize=fx.pool.size()
  h.pause_battle()
  for i in 10:h._process(step);await frames()
  ck(is_equal_approx(now,b.elapsed) and count==fx.events.size() and stats==fx.stats,"pause freezes layers and events")
  h.resume_battle();b.effect_level=1;b._draw_pose(0.)
  ck(fx.events.all(func(e):return not e.ground.visible),"reduced quality suppresses floor layer")
  b.effect_level=2;b._draw_pose(0.);ck(fx.events.is_empty() and fx.pool.all(func(e):return not e.air.visible and not e.ground.visible),"OFF clears pooled layers")
  b.effect_level=0;b._begin(1,"attack",b.ally_slots);u.age=.55/1.15;b._draw_pose(0.);b._play(u,"hit")
  ck(fx.events.is_empty(),"interruption clears layers")
  b._begin(1,"attack",b.ally_slots);u.age=.55/1.15;b._draw_pose(0.);b._play(u,"death")
  ck(fx.events.is_empty(),"death clears layers")
 FileAccess.open(OUT+"/trace.json",FileAccess.WRITE).store_string(JSON.stringify({"hits":trace,"cues":cues,"stats":fx.stats,"skill_at":skill_at,"chain_at":chain_at}))
 if not movie:await taunt_target_review()
 print("URAM129 RESULT ",checks," checks ",failures," failures")
 app.show_screen("play");await frames();app.queue_free();await frames();quit(int(failures>0))

func taunt_target_review():
 app.show_screen("play");await frames(2)
 app.model.state[P.SAVE_KEY]=["han","uram"];app.show_screen("hunt");await frames(2)
 var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
 for i in 10:h._process(1./30.);await frames()
 h.start_combat()
 for i in 600:
  h._process(step)
  if is_instance_valid(h.chapter_story_battle) and not h.chapter_story_battle.story_controls_locked():break
  if i%8==0:await frames()
 var b=h.chapter_story_battle;var u=b.units[1];var enemy=b.ally_slots;var foe=b.units[enemy]
 h.battle_speed=2. if "--2x" in OS.get_cmdline_user_args() else 1.;b.auto_skills=false
 # QA-only deterministic valid taunt target; do not change production selection rules.
 for unit in b.units:
  if unit.hp>0:unit.hp=10000;unit.max_hp=10000;b._play(unit,"idle");unit.next=INF
 foe.feet=u.feet+Vector2(b._campaign_standoff(),0);foe.front_guard=0;foe.victim=0
 b._begin(enemy,"attack",0);foe.next=INF
 u.sp=2.;var initial_hp=foe.hp;var at=b.elapsed;var cues=[]
 b.story_contact_audio.connect(func(cue,_p):
  if cue=="campaign_uram_skill":cues.append(b.elapsed)
 )
 b.huds[1].requested.emit("skill")
 ck(b.uram_res072.taunt.target==enemy,"two-hero taunt selects enemy on Han")
 for i in 150:
  h._process(step)
  if i%3==0:await frames()
  if b.uram_res072.taunt.has("hit_at"):break
 ck(b.uram_res072.taunt.has("hit_at"),"valid taunt resolves")
 if b.uram_res072.taunt.has("hit_at"):
  ck(absf(b.uram_res072.taunt.hit_at-at-.8875)<.04,"valid taunt advances contact to0.8875")
  ck(is_equal_approx(foe.uram_spirit_taunt_start-foe.uram_spirit_taunt_hit,.5),"TAUNT_SETTLE unchanged0.5s")
  ck(is_equal_approx(foe.uram_taunted_until-foe.uram_spirit_taunt_start,20.),"taunt20s unchanged")
  ck(is_equal_approx(u.uram_taunt_guard_until-u.uram_taunt_guard_start,5.),"guard5s unchanged")
  ck(initial_hp-foe.hp==int(b._campaign_ally_stats(1).attack),"existing taunt damage amount retained")
  ck(cues.size()==1 and absf(cues[0]-at-.8875)<.04,"single approved sound synchronized to actual contact")
 await shot("two-hero-taunt")
