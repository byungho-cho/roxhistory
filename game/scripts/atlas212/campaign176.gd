extends "res://scripts/atlas212/expedition.gd"
const Front=preload("res://scripts/atlas212/front176.gd")
const SAVE="amsa_march176"
const DEFENDERS=[0,6,7,8,8,9,8,9,9,10,10]
const RECOMMEND=[0,1,1,2,2,3,3,3,4,4,5]
const ATTACK=[0,32,45,58,83,72,89,64,78,70,82]
const OFFSETS=[[0,0,0,0,0,0,0,0,0,0,0],[0,0,0,-3,0,-6,0,-3,0,0,0],[0,0,0,-2,0,0,0,-2,0,0,0]]
const BURST=[0,75,75,90,95,104,142,118,166,106,125]
const BONUSES=[0,60,80,60,60,100,60,70,80,80,150]
const SUPPLY=["","wood","stone","grain","grain","grain","wood","stone","grain","wood","grain"]
const NAMES=["","목재","석재","곡식","곡식","곡식","목재","석재","곡식","목재","곡식"]
const TIPS=["","강변 경비대","산길 초소","나루 수비대","협곡의 선봉대","목책 방어  ·  첫 두 합 피해 감소","들녘 기병대","숲길 경비대","안개 속 강습대","동쪽 선발대","해안 증원  ·  5합 후 상륙"]
const IDS=["amsa","jeongok","dongsam"]
const HOMES=["암사동","전곡리","동삼동"]
const STOPS=[
 ["암사동","강 건너 마을","산들 마을","강나루","바위골 마을","전곡리","들녘 마을","솔숲 마을","물안개 마을","해오름 마을","동삼동"],
 ["전곡리","고개마을","검은바위","깊은나루","솔재","암사동","버들여울","돌문재","붉은골","해맞이재","동삼동"],
 ["동삼동","조개포","갈매기섬","큰물나루","바람목","전곡리","절벽골","갈대포","돌개울","버들섬","암사동"]]
const MID=[1,0,1]
const FINAL=[2,2,0]
const LAND=[
 [0,0,1,0,1,1,0,1,0,2,2],
 [1,1,1,1,1,0,0,1,1,2,2],
 [2,2,2,2,1,1,1,2,0,0,0]]
const HAZARDS=["강변 초소","고갯길 매복","해안 수비대"]
func region_id():return IDS.find(model.state.region)
func tips(i):
 var rid=region_id()
 if i in [5,10]:
  return ["목책 방어   ·   주민 지원병","고지 방어   ·   낙석 주의","해안 증원   ·   5합 후 상륙"][LAND[rid][i]]
 if i in [3,7] and rid>0:return "협곡   ·   3합 낙석" if rid==1 else "나루   ·   3합 풍랑"
 return TIPS[i] if rid==0 else HAZARDS[LAND[rid][i]]
const MAP=preload("res://atlas263/data.gd").MAP
func record()->Dictionary:return model.state.get(SAVE,{})
func write(d:Dictionary,next:Dictionary)->bool:
 next[SAVE]=d
 return model.commit(next)
func front():return Front.new(model.state.get("border176",{}))
func phase()->String:return record().get("phase","idle")
func pending_victory()->bool:return false
func settled(site:int)->bool:return site>0 and site<=front().d.last
func integrated()->bool:return settled(10)
func clock(at:int,repair:=false)->bool:
 var f=front()
 if at<f.d.at:return false
 f.sync(at)
 if repair and not f.maintain(f.d.last,at):return false
 var next=model.state.duplicate(true)
 next.border176=f.d
 return write(record().duplicate(true),next)
# The original training hall owns the reserve and its one-time grant.
func village():
 return preload("res://scripts/atlas212/expedition.gd").new(model,rules)
func standby()->int:return village().standby()
func recruit(now:float,n:int=SIZE,paid:=false)->bool:
 return village().recruit(now,n,paid)
func unlocked()->bool:
 return super.unlocked() and (testing() or model.era_phase()=="done")
func can_enter()->bool:
 var prior=village()
 return region_id()>=0 and (prior.phase()=="idle" or prior.integrated()) and (unlocked() or phase()!="idle")
func launch(now:int,site:int,seq:int)->bool:
 if not can_enter() or not unlocked() or phase()!="idle" or missing()!="" or not rules.approved:return false
 if seq!=int(record().get("serial",0)):return false
 var f=front()
 if not model.state.has("border176"):f.d.seed=randi_range(1,2147483646)
 if now<f.d.at or not f.available(now) or site!=f.target():return false
 if record().has("arrive") and now<record().arrive:return false
 var next=model.state.duplicate(true)
 var pts=route(region_id())
 var travel=quote(pts[site-1]/Vector2(1280,720),pts[site]/Vector2(1280,720))
 for k in RESOURCES:
  if int(next.get(k,0))<travel.cost[k]:return false
  next[k]-=int(travel.cost[k])
 var d=record().duplicate(true)
 d.erase("tactics175")
 next.first_march=next.get("first_march",{}).duplicate(true)
 next.first_march.reserve=standby()-SIZE
 d.merge({"serial":seq+1,"phase":"out","target":site,"depart":now,"arrive":now+travel.out,"back":travel.back,"size":SIZE,"enemy":DEFENDERS[site],"left":SIZE,"right":DEFENDERS[site],"victory":false,"reward":0,"level":HeroGrowth.read(next,"han").level},true)
 next.border176=f.d
 return write(d,next)
func advance(now:float)->bool:
 var changed=village().advance(now)
 var d=record().duplicate(true)
 if phase() not in ["out","back"] or now<d.arrive:return changed
 var next=model.state.duplicate(true)
 if phase()=="back":
  next.first_march.reserve=standby()+int(d.left)
  d.phase="idle"
 else:d.phase="ready"
 return write(d,next)
func set_combat_stats(d:Dictionary,preview_level:int=0)->void:
 super.set_combat_stats(d,int(d.get("level",preview_level)))
 var i=int(d.target)
 d.foe=d.foe.duplicate(true)
 d.foe.attack=ATTACK[i]+OFFSETS[region_id()][i]
 d.foe.skill=BURST[i]
func finish176(s:Dictionary,at:int)->bool:
 var d=record().duplicate(true)
 if d.get("phase")!="ready" or int(d.serial)!=s.serial or d.get("tactics175",{}).get("mode")!="finish" or d.tactics175.get("revision")!=s.revision or at<d.arrive or at<front().d.at:return false
 var next=model.state.duplicate(true)
 var f=front()
 var i=int(d.target)
 f.sync(at)
 d.victory=s.outcome!="loss" and f.target()==i
 d.left=s.allies
 d.right=s.foes
 d.phase="back"
 d.depart=at
 d.arrive=at+d.back
 s.invalidated=f.target()!=i
 if d.victory:
  var first=f.d.best<i
  if not f.occupy(i,at):return false
  if first:
   # Keep permanent story flags independent of the reversible frontier.
   var prior=village()
   var paid=(i==prior.base_index() or (i==3 and prior.integrated()))
   if not paid:
    var key=SUPPLY[i]
    d.reward=mini(BONUSES[i],maxi(0,BuildingRules.MAX_RESOURCE-int(next.get(key,0))))
    next[key]=int(next.get(key,0))+d.reward
   if i==1 and prior.base_index()==0:next.river_neighbor=1
   if i==3 and not prior.integrated():
    # Preserve the training queue and the legacy 6-1 gate's receipt format.
    var src=route(region_id())[2]/Vector2(1280,720)
    var dst=route(region_id())[3]/Vector2(1280,720)
    next.first_march.merge({"phase":"complete","target":3,"origin":next.region,"size":SIZE,
     "serial":int(next.first_march.get("serial",0))+1,"home":[src.x,src.y],"goal":[dst.x,dst.y],
     "depart":d.depart,"arrive":d.arrive,"back":d.back,"left":d.left,"enemy":maxi(d.enemy,d.right),
     "right":d.right,"victory":true},true)
    next.river_integrated=true
 next.border176=f.d
 s.mode="result"
 s.reward=d.reward
 d.tactics175=s.duplicate(true)
 if write(d,next):return true
 s.mode="finish"
 return false
static func route(rid=0):
 var pts=[Vector2.ZERO,Vector2(625,276),Vector2(675,221),Vector2(616,182),Vector2(548,159),Vector2.ZERO,Vector2(464,374),Vector2(506,432),Vector2(580,478),Vector2(660,440),Vector2.ZERO]
 if rid==1:
  pts=[Vector2.ZERO,Vector2(553,151),Vector2(631,163),Vector2(680,218),Vector2(620,274),Vector2.ZERO,Vector2(488,360),Vector2(563,396),Vector2(640,393),Vector2(692,457),Vector2.ZERO]
 if rid==2:
  pts=[Vector2.ZERO,Vector2(739,444),Vector2(701,354),Vector2(676,246),Vector2(617,176),Vector2.ZERO,Vector2(551,150),Vector2(473,157),Vector2(417,228),Vector2(448,302),Vector2.ZERO]
 for pair in [[0,[1,0,2][rid]],[5,[0,1,0][rid]],[10,[2,2,1][rid]]]:
  pts[pair[0]]=site_pos(pair[1])
 return pts
static func site_pos(site):
 var row=MAP.sites[0][site]
 var px=remap(float(row[2]),MAP.raw[1],MAP.raw[2],MAP.screen[1],MAP.screen[2])
 return (Vector2(px,row[3])-Vector2(1054,603))*Vector2(2560./1672.,1440./941.)+Vector2(640,360)
