extends SceneTree
const Lab=preload("res://scripts/d0090_parry_battle.gd")
const Production=preload("res://scripts/hunt_duel_local_squad.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1;print("D0109 ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func make(lab:=true,multiple:=false):
 var b=Lab.new() if lab else Production.new();root.add_child(b)
 var row=Catalog.encounter(5);row.first_visit=false;row.seconds=INF;row.opening_party=row.party.duplicate();row.story_join=[]
 if multiple:row.prey=["juvenile","forest","adult"]
 b.configure_story_encounter(row)
 b.setup(Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),1.15,Callable(),Callable(),Callable(),Callable(),Callable(),true)
 if lab:b.install_lab_rules()
 else:b.story_entry_done=true;b.story_first_charge_resolved=true
 for u in b.units:
  b._play(u,"idle");u.next=INF;u.rally=-INF
 # Isolate Uram so other allies cannot damage the fixed HP targets.
 b.units[0].hp=0;b.units[2].hp=0
 b.units[1].sp=3.
 b.units[3].feet=b.units[1].feet+Vector2(b._gap(3)*.8,0)
 b.units[3].hp=1379
 b.units[3].max_hp=9999
 return b
func advance(b,seconds,speed):
 var frames=ceili(seconds*60./speed)
 for f in frames:b.tick(speed/60.,false)
func arm(b,remaining):
 b._begin(3,"skill",1)
 b.units[3].age=b.units[3].contact-remaining
 b.units[3].uram_threat_at=b.elapsed-b.units[3].age
func done(b):
 b.queue_free();await process_frame;await process_frame
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 for speed in [1.,2.]:
  var prefix=str(speed)+"X "
  var b=make(true,true)
  b.units[4].hp=811;b.units[5].hp=0
  b._request("chain",1)
  check(b.units[1].sp==0. and b.units[1].get("uram_ultimate_active",false),prefix+"ordinary input spends 3SP once and uses slam")
  advance(b,1.4,speed)
  check(b.units[3].hp==1311 and b.units[4].hp==771 and b.units[5].hp==0,prefix+"ordinary hits each living current HP with 5 percent, not max HP or shared damage")
  check(b.counter_records.size()==2 and b.lab_counter_count==0,prefix+"ordinary has no fixed or success damage duplicate")
  for record in b.counter_records:check(is_equal_approx(record.stun,3.) and record.percent==5,prefix+"ordinary stun is three game seconds")
  await done(b)
  b=make(true,true);b.units[4].hp=811;b.units[5].hp=0;arm(b,.3)
  b._request("chain",1);advance(b,.66,speed)
  check(b.units[3].hp==1242 and b.units[4].hp==730 and b.units[5].hp==0 and b.counter_records.size()==2,prefix+"success applies each living enemy's own 10 percent once")
  check(b._lab_ring_scale(.621)==1. and b._lab_ring_scale(.619)<1. and b._lab_ring_scale(.071)>.25,prefix+"ring contraction shares the unchanged accepted input interval")
  # Force a distinct new charge after removing the first one's stun in this
  # fixture only, so the one-use commitment can be tested independently.
  b.units[3].uram_splash_stun_until=0.;b.squad_stuns.erase(3)
  var hp_second=b.units[1].hp;arm(b,.1);advance(b,.13,speed)
  check(b.units[1].hp<hp_second and b._lab_knocked_down() and b.lab_counter_count==1,prefix+"successful cast cannot block a second charge or duplicate counter")
  await done(b)
  for remaining in [0.621,0.619,0.071,0.069]:
   b=make();arm(b,remaining)
   var accepted=remaining<.62 and remaining>.07
   check((b._squad_guard_candidate()>=0)==accepted,prefix+"unchanged input window boundary "+str(remaining))
   b._request("chain",1)
   check(b.input_records.size()==1 and b.input_records[0].parry==accepted and b.units[1].sp==0.,prefix+"input classified once at "+str(remaining))
   var before=b.units[1].hp
   advance(b,remaining+.02,speed)
   if accepted:
    check(b.units[1].hp==before and b.units[1].get("guarded",false),prefix+"accepted boundary blocks specified charge "+str(remaining))
    check(b.counter_records.is_empty(),prefix+"no enemy damage before counter contact")
    advance(b,.34,speed)
    check(b.counter_records.size()==1 and b.counter_records[0].damage==137 and b.counter_records[0].percent==10 and b.units[3].hp==1242,prefix+"success single current-HP 10 percent after shove")
    check(is_equal_approx(b.units[3].uram_splash_stun_until-b.counter_records[0].at,5.) and b.lab_counter_count==1,prefix+"success five-second stun and one counter")
    var at=b.counter_records[0].at
    b.elapsed=at+4.99;b._expire_squad_stuns();check(b.squad_stuns.has(3),prefix+"success stun still active near five seconds")
    b.elapsed=at+5.;b._expire_squad_stuns();check(not b.squad_stuns.has(3),prefix+"success stun expires at five seconds")
   else:
    check(b.units[1].hp<before and b._lab_knocked_down() and b.counter_records.is_empty(),prefix+"outside window is actual charge hit and knockdown, no reflection")
    var sp=b.units[1].sp
    b._request("chain",1)
    check(b.units[1].sp==sp and b.input_records.size()==1,prefix+"knockdown input is ignored with no extra SP or queued cast")
   await done(b)
  b=make();arm(b,2.0);b._request("chain",1)
  advance(b,1.4,speed)
  check(b.counter_records.size()==1 and b.counter_records[0].percent==5 and b.units[3].move=="hit" and b.units[3].contact<0.,prefix+"early ordinary stun cancels charge without parry result")
  advance(b,.8,speed)
  check(not b._lab_knocked_down() and b.lab_counter_count==0,prefix+"cancelled charge never causes failure knockdown")
  await done(b)
  b=make();arm(b,.2)
  var hp=b.units[1].hp;var expected=b._uram_tank_damage(int(b.units[3].skill_damage),70)
  advance(b,.24,speed)
  check(b.units[1].hp==hp-expected and b._lab_knocked_down(),prefix+"no input applies existing mitigated charge damage exactly once")
  check(is_equal_approx(b.units[1].lab_knockdown_until-b.units[1].lab_knockdown_at,2.),prefix+"knockdown plus stand uses two game seconds")
  var sp=b.units[1].sp;b._request("chain",1)
  check(b.units[1].sp==sp and b.input_records.is_empty(),prefix+"late input during knockdown never spends or queues")
  advance(b,2.02,speed)
  check(not b._lab_knocked_down() and b.units[1].move!="chain" and b.units[1].sp>=3.,prefix+"unentered skill does not auto-recast after standing")
  b._request("chain",1)
  check(b.units[1].sp<1. and b.units[1].get("uram_ultimate_active",false),prefix+"new input after recovery is ordinary slam")
  await done(b)
  b=make();arm(b,.2);b.units[3].feet=b.units[1].feet+Vector2(900,0)
  hp=b.units[1].hp;advance(b,.24,speed)
  check(b.units[1].hp==hp and not b._lab_knocked_down() and b.counter_records.is_empty(),prefix+"missed charge has no damage, knockdown or retaliation")
  await done(b)
  b=make();b._begin(3,"attack",1);b.units[3].age=b.units[3].contact-.3
  check(b._squad_guard_candidate()<0,prefix+"ordinary attack never qualifies as designated charge")
  await done(b)
  b=make();b.elapsed=60.99;advance(b,.04,speed)
  check(b.elapsed>61. and not b.ended and b.units[1].hp>0 and b.units[3].hp>0,prefix+"living fixture continues past 61 seconds without timer loss")
  await done(b)
 var prod=make(false)
 prod._apply_uram_story_counter(3)
 check(prod.units[3].hp==1379-int(prod._campaign_ally_stats(1).skill),"production retains fixed counter damage")
 check(is_equal_approx(prod.units[3].uram_splash_stun_until-prod.elapsed,3.),"production retains original stun")
 check(Catalog.encounter(5).seconds==60,"production 1-5 retains 60-second limit")
 await done(prod)
 print("D0109 RESULT ",checks," checks ",failures," failures")
 quit(int(failures>0))
