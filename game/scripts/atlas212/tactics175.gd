extends RefCounted
const CARDS={"peace":["무혈입성","교섭","55% 확률로 즉시 통합","결렬 시 적 지원군 출현","곡식 20 소모","9fedcd","마을에 사절을 보냈다"],"raid":["새벽 기습","기동","60% 확률로 기습 성공","성공하면 두 합 만에 제압","실패 시 적 지원군","ffc671","어둠을 틈타 진군한다"],"duel":["일기토","결투","패링 성공 시 적 사기 −30","아군 공격력 14% 증가","실패 시 적 지원군","ff9575","적장의 일격을 받아쳐라"],"volley":["화살비","선제","첫 합에 화살 일제 사격","적 1.25명분 추가 피해","전투 시작 즉시","ffcc79","궁수대가 먼저 길을 연다"],"shield":["방패진","방어","받는 피해 50% 감소","첫 다섯 합 동안 유지","초반 피해 억제","85d6ff","다섯 합 동안 전열을 지킨다"],"medic":["전장 구호","회복","체력 60% 이하 또는 7합","병력 1.5명분 체력 회복","전투 중 1회","a0f1c7","위기에 처한 부상병을 구한다"],"fire":["화공","지속","다섯 합 동안 불길 확산","매 합 적에게 추가 피해","적 사기 −10","ff9462","적의 진형에 불길이 번진다"],"horn":["진군 나팔","지휘","시작 기력 +50","첫 6합 공격력 +25%","선봉 돌격 조기 사용","ffda85","나팔 소리에 부대가 전진한다"],"scout":["정찰대","정찰","매복 피해 전부 해제","네 번째 합 피해 무효","매복 대응","81e6d7","정찰대가 적의 움직임을 읽었다"],"siege":["보급 차단","교란","적 사기 −15","적 특수 공격 피해 80% 감소","장기전 대비","f0bb88","수비대의 보급로를 끊는다"],"trap":["유인책","계략","3~5합 받는 피해 −70%","함정 발동 시 적 사기 −8","세 번째 합에 발동","cbb2ff","좁은 길목으로 적을 끌어들인다"],"last":["결사 항전","반격","아군 5명 이하일 때","공격력 70% 증가","위기에서 역전","ffa586","남은 병력이 끝까지 맞선다"]}
static func deal(random,eligible=true):
 var pool=CARDS.keys()
 if not eligible:pool.erase("peace")
 var hand=[]
 for i in 3:
  hand.append(pool.pop_at(random.randi_range(0,pool.size()-1)))
 return hand
var q
var s={}
const Route=preload("res://scripts/atlas212/campaign176.gd")
static func zone(s,rid,i):
 s.rid=rid
 s.land=Route.LAND[rid][i]
 s.cliff=(s.land==1 and i==5) or (rid==1 and i in [3,7])
 s.tide=rid==2 and i in [3,7]
 s.village=s.land==0 and i in [5,10]
 s.shoreline=s.land==2 and i==10
static func defended(s):
 return s.effect in ["treaty","breach","siege","scout"] or (s.get("rid",0)==1 and s.effect=="volley")
var rng=RandomNumberGenerator.new()
func _init(order):
 q=order
 s=q.record().get("tactics175",{}).duplicate(true)
 if not s.is_empty() and int(s.get("serial",-1))!=int(q.record().get("serial",0)):s={}
 normalize()
func normalize():
 for key in s:
  if s[key] is float:s[key]=int(s[key])
 if not s.is_empty():
  if not s.has("site"):s.site=int(q.record().get("target",1))
  if not s.has("level"):s.level=int(HeroGrowth.read(q.model.state,"han").level)
  if not s.has("rid") and q.has_method("region_id"):zone(s,q.region_id(),s.site)
  if s.mode=="hand":check_budget()

# A previously saved hand can outlive the stock it was dealt against.
func check_budget():
 if q.model.state.grain>=20 or not "peace" in s.hand:return
 for key in CARDS:
  if key!="peace" and not key in s.hand:
   s.hand[s.hand.find("peace")]=key
   return
func current():
 var trip=q.record()
 return q.phase()=="ready" and trip.serial==s.serial and int(trip.get("tactics175",{}).get("revision",0))==int(s.get("revision",0))
func save(next={}):
 if not current():return false
 s.revision=int(s.get("revision",0))+1
 if next.is_empty():next=q.model.state.duplicate(true)
 var trip=q.record().duplicate(true)
 trip.tactics175=s.duplicate(true)
 if q.write(trip,next):return true
 s.clear()
 s.merge(q.record().get("tactics175",{}).duplicate(true))
 normalize()
 return false
func init(seed_value=null):
 if q.phase()!="ready" or not s.is_empty():return false
 if seed_value==null:rng.randomize()
 else:rng.seed=seed_value
 var t=q.record().duplicate(true)
 t.start=0.
 q.set_combat_stats(t)
 var u=int(t.unit_hp)
 s={"mode":"hand","serial":int(t.serial),"chance":rng.randi_range(1,100),"turn":0,"hand":deal(rng,q.model.state.grain>=20),
 "aid":false,"skill":false,"power":0,"boss":int(t.command.skill),"atk":int(t.command.attack),"u":u,"unit":int(t.unit_atk),
 "enemy_atk":int(t.foe.attack),"enemy_skill":int(t.foe.skill),"allies":int(t.size),"foes":int(t.enemy),"life":t.size*u,"enemy":t.enemy*u,
 "morale":100,"spirit":100,"order":"","effect":"","outcome":"","parry":false,"block":false,"last_hit":0,"last_loss":0}
 s.site=int(t.target)
 s.level=int(t.get("level",HeroGrowth.read(q.model.state,"han").level))
 if q.has_method("region_id"):zone(s,q.region_id(),s.site)
 s.cap=s.allies
 var surprise=rng.randi_range(1,100)
 s.loss=rng.randi_range(10,20) if surprise<=15 else 0
 s.before=rating(s.allies,s.unit,s.atk,s.boss)
 s.after=floori(s.before*(100.-s.loss)/100.)
 s.opponent=rating(s.foes,s.unit,s.enemy_atk,s.enemy_skill)
 return save()
static func rating(n,unit,atk,power):
 return int(n*unit*4+atk*4+power)
# Retained for scripted encounters. The player UI only accepts sealed slots.
func tactic(key):
 if s.get("mode")!="hand" or (not key in s.hand and key!="plain"):return false
 var next=q.model.state.duplicate(true)
 if key=="peace":
  if next.grain<20:return false
  next.grain-=20
 resolve(s,key)
 return save(next)
func pick_slot(slot:int):
 if s.get("mode")!="hand" or slot<0 or slot>=s.hand.size():return false
 if not current():return false
 check_budget()
 var key=s.hand[slot]
 var next=q.model.state.duplicate(true)
 if key=="peace":
  if next.grain<20:return false
  next.grain-=20
 s.slot=slot
 s.mode="reveal"
 return save(next)
func apply_pick():
 if s.get("mode")!="reveal":return false
 resolve(s,s.hand[s.slot])
 return save()
static func resolve(s,key):
 s.order=key
 s.mode="line"
 if key=="peace" and s.chance<=55:
  if s.get("site",0) in [5,10]:
   s.effect="treaty"
   s.spirit=72
  else:
   s.mode="finish"
   s.outcome="peace"
 elif key=="raid" and s.chance<=60:
  s.effect="breach" if s.get("site",0) in [5,10] else "ambush"
  s.spirit=80 if s.effect=="breach" else 45
 elif key=="duel":s.mode="duel"
 elif key=="plain":s.effect="standard"
 elif key in ["raid","peace"]:s.effect="alert"
 else:
  s.effect=key
  match key:
   "scout":s.prior_loss=s.loss;s.loss=0;s.after=s.before
   "fire":s.spirit-=10
   "siege":s.spirit-=15
   "horn":s.power=50
func parry(t):
 if s.mode!="duel":return false
 duel(s,t)
 return save()
static func duel(s,t):
 s.parry=t>=.55 and t<=.79
 s.spirit=70 if s.parry else 100
 s.morale=100 if s.parry else 75
 s.mode="line"
 s.effect="duel_win" if s.parry else "alert"
func counter(key):
 if s.mode!="aid" or key not in ["cut","push"]:return false
 response(s,key)
 return save()
static func response(s,key):
 s.aid=true
 s.block=key=="cut"
 s.mode="line"
 var n=1 if s.block else (2 if s.get("shore",false) or s.get("locals",false) else 4)
 if s.get("locals",false):
  if s.block:s.spirit=maxi(1,s.spirit-12)
  else:
   s.rush=true
   s.spirit=maxi(1,s.spirit-16)
 s.reinforced=n
 if s.get("shore",false) and not s.block:s.rush=true
 s.enemy+=s.u*n
 s.foes+=n
 s.spirit=mini(100,s.spirit+n*5)
 if not s.block and not s.skill:s.power=100
func skill():
 if s.mode!="line" or s.skill or s.power<100:return false
 s.skill=true
 s.power=0
 return save()
func exchange():
 if s.mode!="line":return false
 calculate(s)
 return save()
static func calculate(s):
 s.turn+=1
 var damage=int(s.allies*s.unit+s.atk)
 var taken=int(s.foes*s.unit+s.enemy_atk)
 if s.turn%4==0:
  damage+=int(s.boss)
  taken+=int(s.enemy_skill)
 if s.effect=="ambush":
  damage+=s.u
  taken=0
  s.spirit-=18
 if s.effect=="breach" and s.turn<=2:
  damage+=roundi(.50*s.u)
  taken=roundi(.25*taken)
 if (s.get("site",0)==5 or s.get("village",false)) and s.turn<=2 and not (s.effect=="fire" or defended(s)):
  damage=roundi(.55*damage)
 var rid=s.get("rid",-1)
 if s.get("cliff",false) and s.turn==3 and not defended(s) and s.effect not in ["shield","trap"]:
  taken+=roundi(s.u*.29)
  s.rocks=true
 if s.get("tide",false) and s.turn==3 and not defended(s):
  damage=roundi(.60*damage)
  s.surge=true
 if rid==1 and s.effect=="trap" and s.turn==3:damage+=roundi(.34*s.u)
 if rid==2 and s.effect=="siege" and s.turn==1:s.spirit-=4
 if rid==2 and s.effect=="breach" and s.turn==1:damage+=roundi(.30*s.u)
 if s.effect=="duel_win":damage=roundi(damage*1.14)
 match s.effect:
  "volley":
   if s.turn==1:damage+=roundi(1.25*s.u)
  "shield":
   if s.turn<=5:taken=roundi(taken*.50)
  "fire":
   if s.turn<=5:damage+=roundi(.225*s.u)
  "scout":
   if s.turn==4:taken=0
  "siege":
   if s.turn%4==0:taken=maxi(0,taken-roundi(.8*s.enemy_skill))
  "horn":
   if s.turn<=6:damage=roundi(damage*1.25)
  "trap":
   if s.turn>=3 and s.turn<=5:taken=roundi(.30*taken)
   if s.turn==3:s.spirit-=8
  "last":
   if s.allies<=5:damage=roundi(damage*1.70)
 if s.get("shore",false) and s.block and s.turn in [6,7,8]:
  taken=roundi(taken*.60)
 if s.has("rush"):
  var start=5 if s.get("locals",false) and s.site==5 else 6
  if s.turn>=start and s.turn<start+3:damage=roundi((1.62 if s.get("locals",false) else 1.45)*damage)
 if s.skill and not s.has("cast"):
  damage+=roundi(.78*s.u)
  s.cast=s.turn
  if s.turn%4==0:
   s.timed=true
   taken=roundi(taken*.5)
   if s.loss>0:
    s.rallied=s.loss
    s.loss=floori(.5*s.loss)
    s.after=floori(s.before*(100.-s.loss)/100.)
  s.spirit-=4
  taken=roundi(taken*.60)
 if not s.skill:s.power=mini(100,s.power+17)
 damage=floori(damage*(100.-s.loss)/100.)
 s.life=maxi(0,s.life-taken)
 s.enemy=maxi(0,s.enemy-damage)
 if s.effect=="medic" and s.life>0 and (s.turn>=7 or s.life<=s.u*s.cap*.60) and not s.has("healed"):
  s.life=mini(s.life+roundi(1.5*s.u),s.cap*s.u)
  s.morale=mini(100,s.morale+10)
  s.healed=s.turn
 var ally=ceili(float(s.life)/s.u)
 var foe=ceili(float(s.enemy)/s.u)
 s.last_loss=s.allies-ally
 s.last_hit=s.foes-foe
 s.morale=clampi(s.morale-maxi(0,s.last_loss)*10,0,100)
 s.spirit=maxi(0,s.spirit-s.last_hit*10)
 s.allies=ally
 s.foes=foe
 if ally==0 or s.morale<=0:s.outcome="loss"
 elif foe==0 or s.spirit<=0:s.outcome="victory"
 if s.outcome!="":s.mode="finish"
 elif s.turn==3 and s.effect=="alert" and not s.aid:s.mode="aid"
 elif s.get("village",false) and s.turn==(4 if s.site==5 else 5) and not s.aid and not defended(s):
  s.mode="aid"
  s.locals=true
 elif s.get("shoreline",s.get("site",0)==10) and s.turn==5 and not s.aid and not defended(s):
  s.mode="aid"
  s.shore=true

static func card(s,k):
 var a=CARDS[k].duplicate()
 var rid=s.get("rid",-1)
 if rid==1 and k=="volley":a=["고지 선점","선제","첫 합 화살비 · 1.25명분","목책·낙석·증원 차단","고갯길 확보","ffd687","궁수가 높은 곳을 먼저 차지했다"]
 if rid==1 and k=="trap":a=["우회 기습","계략","3~5합 받는 피해 −70%","3합 추가 타격 · 사기 −8","낙석 회피","dab8ff","협곡 옆길에서 적의 배후를 친다"]
 if rid==2 and k=="siege":a=["수송로 차단","교란","적 사기 −19","적 특수 공격 피해 −80%","풍랑·증원 차단","99e1ff","적의 보급선이 뱃길에서 막혔다"]
 if rid==2 and k=="raid":
  a[0]="야간 상륙"
  a[6]="어둠을 타고 물길을 건넌다"
 if s.site in [5,10]:
  if k=="peace":
   a[0]="화친 교섭"
   a[2]="55% 확률로 적 사기 −28"
   a[3]="결렬 시 적 지원군 출현"
   a[4]="곡식 20  ·  "+("목책 무력화" if s.site==5 else "상륙 차단")
  if k=="raid":
   a[2]="60% 확률로 선제 돌파"
   a[3]="첫 두 합 강화 · 실패 시 증원"
   a[4]="목책 돌파" if s.site==5 else "상륙 차단"
  if s.site==5 and k in ["fire","siege"]:a[4]="목책 무력화"
  if s.site==10 and k in ["siege","scout"]:a[4]="해안 증원 차단"
  var target="주민 지원 차단" if s.get("village",false) else ("낙석 차단" if s.site==5 else "상륙 차단")
  if k in ["scout","siege","raid","peace"]:a[4]=("곡식 20  ·  " if k=="peace" else "")+target
  if rid==2 and k=="raid":a[3]="첫 합 추가 타격 · 실패 시 증원"
 return a

# Alliance supplies remain tied to ally()/integrate_river(), after return.
func settle(at):
 if s.get("mode")!="finish" or not current():return false
 if q.has_method("finish176"):return q.finish176(s,int(at))
 var trip=q.record().duplicate(true)
 trip.victory=s.outcome!="loss"
 trip.left=s.allies
 trip.enemy=maxi(trip.enemy,s.foes)
 trip.right=s.foes
 trip.phase="back"
 trip.depart=at
 trip.arrive=at+trip.back
 trip.erase("tactics175")
 if not q.write(trip,q.model.state.duplicate(true)):return false
 s.mode="result"
 return true
