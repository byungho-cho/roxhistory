extends Node2D
const Matchup=preload("res://scripts/matchup24.gd")
var active=false
var phase=0
var t=0.
var origin=Vector2.ZERO
var goal=Vector2.ZERO
var rear=-1
var asadal=false
var bow183=false
var second=-1
var companion
func is_bow(slot):
 return slot>=0 and (slot==rear or slot==second)
func shot(slot):
 return companion if slot==second and companion!=null else self
func advancing(slot):
 return is_bow(slot) and shot(slot).phase==1
func setup(b):
 var kinds=b.story_encounter.get("forest_species",[])
 asadal=b._asadal() and kinds.has("Archer")
 bow183=asadal
 active=asadal or (kinds.count("Archer")==1 and kinds.has("Shield"))
 if not active:return
 if not is_inside_tree():b.add_child(self)
 phase=0
 t=0.
 airborne=false
 z_index=560 if asadal else 108
 rear=b.ally_slots+kinds.find("Archer")
 if asadal and kinds.count("Archer")==2:
  second=b.ally_slots+kinds.rfind("Archer")
  companion=get_script().new()
  companion.asadal=true
  companion.bow183=true
  companion.active=true
  companion.rear=second
  companion.z_index=1
  add_child(companion)
 for i in range(b.ally_slots,b.units.size()):
  var u=b.units[i]
  u.line_kind={"Shield":"shield","Archer":"bow"}.get(kinds[i-b.ally_slots],"plain")
  if is_bow(i):
   u.rear_protected=kinds.size()>kinds.count("Archer")
   u.focus_role="enemy-ranged"
 if second>=0:
  # Keep two independent firing lanes, symmetrically behind a live spear.
  var mixed=kinds.has("Spearman")
  var center=Vector2(607.,251.)
  if mixed and b.opening_goals.has(b.ally_slots):
   var post=b.opening_goals[b.ally_slots].feet
   center=Vector2(minf(777.,post.x+155.),clampf(post.y,228.,292.))
  for j in [rear,second]:
   if not b.opening_goals.has(j):continue
   var spot=center+(Vector2(-18.,-55.) if j==rear else Vector2(18.,55.))
   b.opening_goals[j].feet=spot
   b.opening_goals[j].distance=b.units[j].feet.distance_to(spot)
   b.opening_duration=maxf(b.opening_duration,b.opening_goals[j].distance/b.campaign_walk_speed)
  if not mixed:
   phase=2
   companion.phase=2
  return
 if asadal and kinds.size()==1:
  phase=2
  return
 var line=Vector2.ZERO
 var n=0
 for i in range(b.ally_slots,b.units.size()):
  if i!=rear and b.opening_goals.has(i):
   line+=b.opening_goals[i].feet
   n+=1
 if n>0 and b.opening_goals.has(rear):
  line/=n
  var depth=clampf(b._campaign_standoff()*1.18,138.,185.)
  b.opening_goals[rear].feet=line+Vector2(depth,-depth*.22)
  b.opening_goals[rear].distance=b.units[rear].feet.distance_to(b.opening_goals[rear].feet)
  b.opening_duration=maxf(b.opening_duration,b.opening_goals[rear].distance/b.campaign_walk_speed)
  var back=[]
  var guard_x=INF
  for j in b.ally_slots:
   if not b.opening_goals.has(j):continue
   if long_range(b,j):back.append(j)
   else:guard_x=minf(guard_x,b.opening_goals[j].feet.x)
  if is_finite(guard_x):
   back.sort_custom(func(l,r):return b.opening_goals[l].feet.y<b.opening_goals[r].feet.y)
   for k in back.size():
    var j=back[k]
    var spot=Vector2(maxf(guard_x-95.,line.x-285.),line.y+52.+(k-(back.size()-1)*.5)*101.)
    b.opening_goals[j].feet=spot
    b.opening_goals[j].distance=b.units[j].feet.distance_to(spot)
    b.opening_duration=maxf(b.opening_duration,b.opening_goals[j].distance/(b.campaign_walk_speed*1.5))
func long_range(b,i):
 return is_bow(i) or Matchup.profile(b.units[i]).get("reach",false)
func assist(b):
 if rear<0 or (b.units[rear].hp<=0 and (second<0 or b.units[second].hp<=0)):return false
 for i in b.ally_slots:
  if b.units[i].hp>0 and not b.units[i].get("story_dormant",false) and Matchup.is_backline_attacker(Matchup.profile(b.units[i])):return false
 return true
func resolve(b,i,j,amount,key):
 return roundi(amount*Matchup.factor(b.units[i],b.units[j],key,b.elapsed))
func front(b,i):
 var best=-1
 var nearest=INF
 for j in range(b.ally_slots,b.units.size()):
  if b.units[j].hp<=0 or b.units[j].get("rear_protected",false):continue
  var distance=b.units[i].feet.distance_squared_to(b.units[j].feet)
  if distance<nearest:
   nearest=distance
   best=j
 return best
func step(b,dt):
 if not active or rear<0:return
 if companion!=null:
  companion.step(b,dt)
 var u=b.units[rear]
 if u.hp<=0 or b.ended:
  if airborne or aim>=0.:airborne=false;aim=-1.;queue_redraw()
  return
 var pair=asadal and b.story_encounter.number==58
 if phase==0 and ((pair and b.units[b.ally_slots].hp<=0) or (asadal and not u.get("rear_protected",false)) or front(b,0)<0):
  # Cover ends with the last guard, even when recoil delays movement.
  if asadal:u.rear_protected=false
  if u.get("uram_splash_stun_until",0.)>b.elapsed:return
  if (asadal and u.move=="skill") or (u.move=="attack" and u.age<u.contact):return
  phase=1
  goal=Vector2.ZERO
  var n=0
  for k in range(b.ally_slots,b.units.size()):
   if k!=rear:
    goal+=b.units[k].feet
    n+=1
  goal=goal/maxi(n,1)
  if pair:
   goal=b.units[b.ally_slots].feet+Vector2(22.,-48. if rear==b.ally_slots+1 else 49.)
   goal.y=clampf(goal.y,152.,380.)
  origin=u.feet
  t=0.
 if phase==1:
  if u.get("uram_splash_stun_until",0.)>b.elapsed:
   if u.move=="hit" and u.age>.32:b._play(u,"idle")
   return
  t+=dt
  if t<.23:return
  if u.move!="walk":b._play(u,"walk")
  var p=clampf((t-.23)/.84,0.,1.)
  u.feet=origin.lerp(goal,lerpf(p,smoothstep(0.,1.,p),.48))
  if p>=1.:
   phase=2
   u.home=u.feet
   u.rear_protected=false
   u.exposed=true
   b._play(u,"idle")


const guide=[[265.0, 0.0, 0.0], [265.190673828125, 0.0, 0.0], [265.7337646484375, 0.0, 0.0], [266.58612060546875, 0.0, 0.0], [267.7044677734375, 0.0, 0.0], [269.04547119140625, 0.0, 0.0], [270.5659484863281, 0.0, 0.0], [272.22265625, 0.0, 0.0], [273.9722900390625, 0.0, 0.0], [275.7716369628906, 0.0, 0.0], [277.57745361328125, 0.0, 0.0], [279.346435546875, 0.0, 0.0], [281.0353698730469, 0.0, 0.0], [282.6009826660156, 0.0, 0.0], [284.0, 0.0, 0.0], [285.2048034667969, 0.0, 0.0], [286.2502746582031, 0.0, 0.0], [287.1867980957031, 0.0, 0.0], [288.0647277832031, 0.0, 0.0], [288.9346008300781, 0.0, 0.0], [289.8468017578125, 0.0, 0.0], [290.8518371582031, 0.0, 0.0], [292.0, 0.0, 0.0], [293.3235168457031, 0.0, 0.0], [294.7811584472656, 0.0, 0.0], [296.3135070800781, 0.0, 0.0], [297.8610534667969, 0.0, 0.0], [299.36431884765625, 0.0, 0.0], [300.7637634277344, 0.0, 0.0], [302.0, 0.0, 0.0], [303.02783203125, 0.0, 0.0], [303.859375, 0.03333333507180214, 0.12888889014720917], [304.5211181640625, 0.06666667014360428, 0.24888889491558075], [305.03961181640625, 0.10000000149011612, 0.36000001430511475], [305.4412536621094, 0.13333334028720856, 0.46222221851348877], [305.7525939941406, 0.1666666716337204, 0.5555555820465088], [306.0, 0.20000000298023224, 0.6399999856948853], [306.206298828125, 0.23333333432674408, 0.7155555486679077], [306.37933349609375, 0.2666666805744171, 0.7822222113609314], [306.5231018066406, 0.30000001192092896, 0.8399999737739563], [306.6416931152344, 0.3333333432674408, 0.8888888955116272], [306.7391357421875, 0.36666667461395264, 0.9288889169692993], [306.8196105957031, 0.4000000059604645, 0.9599999785423279], [306.8871154785156, 0.4333333373069763, 0.9822221994400024], [306.9457702636719, 0.46666666865348816, 0.995555579662323], [306.9996032714844, 0.5, 1.0], [307.0527038574219, 0.5333333611488342, 0.995555579662323], [307.1091613769531, 0.5666666626930237, 0.9822221994400024], [307.1730041503906, 0.6000000238418579, 0.9599999785423279], [307.2483215332031, 0.6333333253860474, 0.9288889169692993], [307.3392333984375, 0.6666666865348816, 0.8888888955116272], [307.44976806640625, 0.699999988079071, 0.8399999737739563], [307.583984375, 0.7333333492279053, 0.7822222113609314], [307.7460021972656, 0.7666666507720947, 0.7155555486679077], [307.93988037109375, 0.800000011920929, 0.6399999856948853], [308.169677734375, 0.8333333134651184, 0.5555555820465088], [308.439453125, 0.8666666746139526, 0.46222221851348877], [308.7532653808594, 0.8999999761581421, 0.36000001430511475], [309.11529541015625, 0.9333333373069763, 0.24888889491558075], [309.5295104980469, 0.9666666388511658, 0.12888889014720917], [310.0, 1.0, 0.0], [310.54998779296875, 1.0, 0.0], [311.19390869140625, 1.0, 0.0], [311.9227294921875, 1.0, 0.0], [312.727294921875, 1.0, 0.0], [313.59869384765625, 1.0, 0.0], [314.52777099609375, 1.0, 0.0], [315.5055236816406, 1.0, 0.0], [316.5228271484375, 1.0, 0.0], [317.5706787109375, 1.0, 0.0], [318.6400146484375, 1.0, 0.0], [319.7218017578125, 1.0, 0.0], [320.80694580078125, 1.0, 0.0], [321.8863830566406, 1.0, 0.0], [322.9510498046875, 1.0, 0.0], [323.9919738769531, 1.0, 0.0], [325.0, 1.0, 0.0], [325.9674377441406, 1.0, 0.0], [326.89190673828125, 1.0, 0.0], [327.7723388671875, 1.0, 0.0], [328.6076354980469, 1.0, 0.0], [329.3967590332031, 1.0, 0.0], [330.1386413574219, 1.0, 0.0], [330.8322448730469, 1.0, 0.0], [331.4764404296875, 1.0, 0.0], [332.07025146484375, 1.0, 0.0], [332.61248779296875, 1.0, 0.0], [333.10223388671875, 1.0, 0.0], [333.538330078125, 1.0, 0.0], [333.91973876953125, 1.0, 0.0], [334.2453918457031, 1.0, 0.0], [334.5141906738281, 1.0, 0.0], [334.72515869140625, 1.0, 0.0], [334.87713623046875, 1.0, 0.0], [334.9691162109375, 1.0, 0.0], [335.0, 1.0, 0.0]]
var aim=-1.
var nock=Vector2.ZERO
var sight=Vector2.ZERO
var airborne=false
var tip=Vector2.ZERO
var dir=Vector2.ZERO
func draw_throw(from,to,age,contact,duration,method):
 airborne=false
 aim=-1.
 if asadal and method=="skill" and age<contact*.5:
  aim=clampf(2.*age/maxf(.01,contact),0.,1.)
  nock=from+Vector2(-31,-49) if bow183 else Vector2(-43,-68)
  sight=to-Vector2(0,53)
 queue_redraw()
 if method!="attack" and not (asadal and method=="skill"):return -1.
 var i=clampi(roundi(60.*age/maxf(.01,contact) if age<=contact else 60.+35.*(age-contact)/maxf(.01,duration-contact)),0,95)
 var key=guide[i]
 if i>=30 and i<60:
  airborne=true
  # The nock is at shoulder height, below the upper limb of the drawn bow.
  var start=from+(Vector2(-31,-49) if bow183 else Vector2(-43,-68) if asadal else Vector2(-43,-41))
  var end=to-Vector2(0,53 if asadal else 38)
  var height=start.distance_to(end)*.16
  tip=start.lerp(end,key[1])-Vector2(0,height*key[2])
  dir=(end-start-Vector2(0,4.*height*(1.-2.*key[1]))).normalized()
 return float(key[0])
func _draw():
 if aim>=0.:
  var glow=smoothstep(0.,.34,aim)
  var v=nock.direction_to(sight)
  var radius=lerpf(24.,12.,aim)
  var ink=Color("ffcb61",.95*glow)
  draw_dashed_line(nock,sight-v*radius,Color("ffde88",.53*glow),1.5,8.)
  for k in 4:
   var turn=k*PI*.5
   draw_arc(sight,radius,turn-.43,turn+.43,9,Color("6d2109",.85*glow),4.,true)
   draw_arc(sight,radius,turn-.43,turn+.43,9,ink,1.8,true)
  draw_circle(nock,6.+5.*aim,Color("ff8320",.26*glow))
  draw_circle(nock,2.+2.*aim,ink)
 if airborne:
  var p=dir.orthogonal()
  for k in range(6):
   draw_line(tip-dir*8,tip-dir*(48.+k*8.),Color(1.,.64,.21,.09),3.+k*1.1,true)
  draw_line(tip-dir*6.,tip-dir*50.,Color("532e1b"),3.,true)
  draw_line(tip-dir*6.,tip-dir*48.,Color("ffcc70"),1.4,true)
  draw_colored_polygon(PackedVector2Array([tip+dir*2,tip-dir*14+p*4,tip-dir*11,tip-dir*14-p*4]),Color("fff3c1"))
  draw_colored_polygon(PackedVector2Array([tip-dir*38,tip-dir*54+p*4,tip-dir*51,tip-dir*54-p*4]),Color("e4782b"))
