extends RefCounted
# One match-up per attack. Reach, damage type and control are independent.
# Role controls advice and AUTO. Reach controls who can hit a protected enemy.
# Skills that heal, protect or affect the whole field never inherit a hostile mark.
const CLASSES={
 "ally-melee":{"role":"attack","school":"close","reach":false},
 "ally-tank":{"role":"defense","school":"close","reach":false,"anchor":true},
 "ally-ranged":{"role":"attack","school":"physical","reach":true,"untargeted":["chain"]},
 "ally-shaman":{"role":"attack","school":"spell","reach":true,"untargeted":["chain"],"point_cast":["skill"]},
 "ally-healer":{"role":"healer","school":"support","reach":true,"untargeted":["chain"],"point_cast":["skill"]}}
const GUARD={"close":.90,"physical":.80,"spell":1.20,"support":1.0}
static func profile(u):
 return CLASSES.get(u.get("focus_role",""),{}).merged(u.get("attack_profile",{}),true)
static func is_backline_attacker(p):
 return p.get("role","")=="attack" and p.get("reach",false) and not p.get("anchor",false)

static func can_focus(p,move_key,protected_rear):
 if p.get("anchor",false) or move_key in p.get("untargeted",[]):return false
 return not protected_rear or p.get("reach",false)

static func advice(party):
 var ranged=false
 var healer=false
 for p in party:
  if is_backline_attacker(p):
   if p.get("school","")=="spell":return "주술로 방패병부터 공략하세요"
   ranged=true
  if p.get("role","")=="healer":healer=true
 if ranged:return "방패병 우선 · 궁병은 직접 지정"
 if healer:return "방패병 우선 · 치유는 직접 사용"
 return "방패병부터 쓰러뜨리세요"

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
