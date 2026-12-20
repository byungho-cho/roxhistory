extends RefCounted
# One match-up per attack. Reach, damage type and control are independent.
const CLASSES={
 "ally-melee":{"school":"close","reach":false},
 "ally-tank":{"school":"close","reach":false,"anchor":true},
 "ally-ranged":{"school":"physical","reach":true},
 "ally-shaman":{"school":"spell","reach":true},
 "ally-healer":{"school":"support","reach":true}}
const GUARD={"close":.90,"physical":.80,"spell":1.20,"support":1.0}
static func profile(u):
 return CLASSES.get(u.get("focus_role",""),{}).merged(u.get("attack_profile",{}),true)
static func factor(source,target,key,clock):
 var atk=profile(source)
 var school=atk.get("school","none")
 var area=key in ["counter","counter_splash","han_chain_splash"] or key in atk.get("area",[])
 if target.get("rear_protected",false) and not atk.get("reach",false) and not area:return 0.
 if target.get("line_kind","")=="shield":
  var k=GUARD.get(school,1.)
  if target.get("uram_splash_stun_until",0.)>clock:return maxf(k,1.)
  return k
 if target.get("exposed",false) and not atk.get("reach",false) and school=="close" and not area:return 1.2
 if source.get("exposed",false):return .80
 return 1.
