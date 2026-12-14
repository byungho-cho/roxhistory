extends SceneTree
var failed:=0
var checks:=0
const squad_script := preload("res://scripts/hunt_duel_local_squad.gd")
const catalog := preload("res://scripts/hunt_chapter_one_catalog.gd")
func _initialize() -> void: call_deferred("run")
func ck(ok:bool,what:String)->void:
 checks+=1
 if not ok:failed+=1
 print(("PASS " if ok else "FAIL ")+what)
func make(number:int,story:=true,placement:=PackedVector2Array()):
 var battle=squad_script.new()
 root.add_child(battle)
 if story:
  var row=catalog.encounter(number)
  if number==1:row.free_replay=true
  ck(battle.configure_story_encounter(row),"configure canonical stage "+str(number))
 battle.story_allied_placement=placement
 battle.setup(Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),1.15,Callable(),Callable(),Callable(),Callable(),Callable(),true)
 return battle
func check_stage(number:int)->void:
 var b=make(number)
 var data:Dictionary=catalog.encounter(number)
 ck(b.units.size()==b.ally_slots+data.prey.size(),"actual actor roster 1-"+str(number))
 var live_actor_ids:Array=[]
 for i in b.units.size():
  if b.units[i].hp>0:live_actor_ids.append(b.units[i].id)
 ck(live_actor_ids==(["hangyeol"] if number<=3 else ["hangyeol","uram"] if number==4 else ["hangyeol","uram","saebom"])+data.prey,"actual live parties/species 1-"+str(number))
 for j in range(b.ally_slots,b.units.size()):
  ck(b.units[j].actor.key==data.prey[j-b.ally_slots] and is_instance_valid(b.units[j].actor.preview.skeleton),"actual native wildlife rig "+data.prey[j-b.ally_slots])
 for i in b.ally_slots:
  if b.units[i].hp<=0:
   ck(not b.story_allows(i,"skill") and not b.story_allows(i,"chain"),"inactive slot cannot cast "+str(i))
 if number==3:
  var second=b.units[b.ally_slots+1]
  var hp=second.hp
  var first=b.units[b.ally_slots]
  var initial=first.hp
  b._subtract_hp_and_show(b.ally_slots,12)
  ck(first.hp==initial-12 and second.hp==hp,"independent enemy HP")
 if number in [5,10]:
  var foe=b.units[b.ally_slots]
  ck(foe.id==("juvenile" if number==5 else "adult") and b._story_enemy_can_use_skill(foe),"boss charge eligible")
  ck(b.story_allows(1,"chain"),"ordinary ultimate available outside guard window")
  b.elapsed=data.seconds-.1;b._step(1./120.)
  ck(not b.ended,"no premature boss timeout")
  b.elapsed=data.seconds;b._step(1./120.)
  ck(b.story_outcome=="loss" and b.ended,"actual timer defeat")
 b.queue_free()
 await process_frame
func run()->void:
 for number in range(1,11):
  await check_stage(number)
 var preset:=PackedVector2Array([Vector2(515,250),Vector2(590,314),Vector2(396,356)])
 var ordered=make(4,true,preset)
 ck(ordered.units[0].feet==preset[0] and ordered.units[1].feet==preset[1] and ordered.units[2].home==preset[2],"native opening placement matches custom hero seats exactly")
 ordered.story_entry_clock=2.5
 ck(ordered.dismiss_story_entry() and ordered.units[2].feet==preset[2],"late Saebom uses assigned vacant rear seat")
 ordered.queue_free()
 await process_frame
 ordered=make(4,true,preset)
 ordered.units[1].feet=preset[2]
 ordered.story_entry_clock=2.5
 ck(ordered.dismiss_story_entry() and ordered.units[2].feet.distance_to(preset[2])>=36.0 and ordered.units[2].feet.distance_to(preset[2])<54.0,"reserved seat occupied: late ally takes nearby clear spot")
 ordered.queue_free()
 await process_frame
 print("NATIVE CHAPTER ",checks," checks ",failed," failures")
 quit(int(failed>0))
