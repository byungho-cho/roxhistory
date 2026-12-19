extends SceneTree
const Registry=preload("res://scripts/yeol203/link_book.gd")
const Intake=preload("res://scripts/hunt_production_chain_window.gd")
const Grace=preload("res://scripts/yeol203/blessing.gd")
const Squad=preload("res://scripts/hunt_duel_local_squad.gd")
const QA={"duration":10.,"reduction":.3,"saves":1}
var checks:=0
var errors:=0

class StrikeRecorder extends Squad:
 var recorded_strikes=[]
 func _damage(_i:int,j:int,amount:int,key:String,_stone_impact:=Vector2.INF)->void:
  recorded_strikes.append([j,amount,key])

func check(ok:bool,label:String):
 checks+=1
 if not ok:
  push_error(label)
  errors+=1

func _initialize():
 var registry=Registry.new()
 for last in ["hangyeol","dangun"]:
  var ids=["uram","saebom",last]
  for i in 3:
   for j in 3:
    if i==j:continue
    var result=registry.choose([ids[i],ids[j],ids[3-i-j]])
    check(result.members==ids and result.contact==210 and result.rate==60,"ordered identity")
  for party in [[last],["uram",last,last],["saebom","bau",last],ids+["bau"]]:
   check(registry.choose(party).is_empty(),"invalid party")
  for ready in [[false,true],[true,false],[true,true]]:
   var w=Intake.new(ids)
   var allow=func(_id):return true
   var token=w.accept("uram",0.,allow).generation
   check(w.accept("saebom",.1,allow).is_empty(),"no early action")
   w.confirm_guard(.9,token,ready)
   if ready[0]:check(w.deadline==2.,"no extension")
   check(not w.accept("saebom",1.9,allow).is_empty()==ready[0],"no skip")
   check(w.accept("saebom",1.91,allow).is_empty(),"duplicate")
   check(w.accept(last,3.89,allow).get("full",false)==(ready[0] and ready[1]),"finisher")
 var squad=StrikeRecorder.new()
 squad.ally_slots=3
 squad.story_encounter={"dangun_protection":QA}
 squad.units.assign([{"id":"uram","hp":9,"protected_until":20.},{"id":"saebom","hp":0},{"id":"dangun","hp":10,"oath_cast":true},{"id":"enemy","hp":0}])
 squad.elapsed=3.
 squad._resolve(2)
 var a=squad.units[0]
 var c=squad.units[2]
 check(a.grace_until==13. and c.grace_until==13. and a.protected_until==20.,"no target required")
 check(not squad.units[1].has("grace_until") and not squad.units[3].has("grace_until"),"living allies only")
 check(Grace.damage(a,4.,7,5)==5,"no stacking")
 check(Grace.damage(a,4.,100,70)==8 and c.grace_saves==1,"independent saves")
 squad.elapsed=5.
 squad._resolve(2)
 check(a.grace_until==13. and Grace.damage(a,5.,100,70)==70,"one grant")
 check(Grace.damage(c,13.,100,100)==100 and Grace.damage(a,13.,7,5)==5,"expiry")
 c.grace_done=false
 squad.ended=true
 squad._resolve(2)
 check(a.grace_saves==0,"ended")
 Grace.grant(squad.units,3,15.,QA)
 check(Grace.damage(a,16.,100,70)==8,"recast")
 squad.ended=false
 squad.units[3].hp=200
 squad.units.append({"hp":200})
 squad.units.append({"hp":200})
 squad.units[0].single_finisher=true
 squad._resolve_parry_finisher(4,144.)
 check(squad.recorded_strikes==[[4,144,"chain"]],"single locked contact")
 squad.recorded_strikes.clear()
 squad.units[4].hp=0
 squad._resolve_parry_finisher(4,144.)
 check(squad.recorded_strikes.is_empty(),"no transfer when target falls")
 squad.units[0].erase("single_finisher")
 squad.units[4].hp=200
 squad._resolve_parry_finisher(4,144.)
 check(squad.recorded_strikes==[[4,144,"chain"],[3,72,"han_chain_splash"],[5,72,"han_chain_splash"]],"ordinary wave unchanged")
 squad.rally_veil.free()
 squad.damage_numbers.free()
 squad.free()
 print("LINKS211 ",checks," failures ",errors)
 quit(int(errors>0))
