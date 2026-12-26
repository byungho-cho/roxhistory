extends SceneTree

func _initialize():
 var b=preload("res://scripts/hunt_duel_local_squad.gd").new()
 b.ally_slots=5
 b.story_party_stats.resize(5)
 for i in 6:b.units.append({"feet":Vector2.ZERO,"hp":10,"max_hp":9999})
 var failed=false
 for sample in [[1,77,15],[2,100,21],[20,3357,990],[21,3357,1007],[45,3357,1007]]:
  b.story_party_stats[3]={"level":sample[0],"skill":9000}
  b.units[3]={"feet":Vector2.ZERO,"id":"gahui","move":"chain","max_hp":sample[1],"hp":1,"guest_hit":0}
  b.units[0].hp=100
  b.units[1].hp=9998
  b.units[2].hp=0
  b.units[4].hp=20
  b.hits.clear()
  b._resolve_guest(3)
  b._resolve_guest(3)
  var actual=b.units.map(func(u):return u.hp)
  print("HEAL ",sample," ",actual)
  var n:int=sample[2]
  if actual!=[100+n,9999,0,1+n,20+n,10] or b.hits.size()!=1:failed=true
 for prop in b.get_property_list():
  if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
   var value=b.get(prop.name)
   if value is Node and not value.get_parent():value.free()
 b.free()
 quit(int(failed))
