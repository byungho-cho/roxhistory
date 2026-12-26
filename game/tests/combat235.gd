extends SceneTree
const B=preload("res://scripts/hunt_duel_local_squad.gd")
const S=preload("res://scripts/stone218/screen.gd")
const G=preload("res://scripts/hero_growth.gd")
const F=preload("res://scripts/team_focus.gd")
const L=preload("res://scripts/formation_line.gd")
const N=preload("res://scripts/hunt_damage_numbers.gd")
var count=0
var errors=0
func ck(test,name):
 count+=1
 if not test:
  errors+=1
  print("FAIL ", name)
func _initialize():run.call_deferred()
var ally_slots=3
var units=[{"hp":50,"sp":2.0,"focus_role":"ally-melee"},{"hp":60,"sp":3.0,"focus_role":"ally-tank"},{"hp":70,"sp":3.0,"focus_role":"ally-healer"},{"hp":90,"feet":Vector2(210,70),"rear_protected":true}]
var ended=false
var assist_slot=0
var elapsed=2.
var auto_skills=true
var story_han_view=null
func _scheduled_boss():return false
func _free_to_cast(i):return true
func story_allows(i,k):return true
func run():
 for n in [5,10,15,20,25,30,35,40,45,50]:
  for gap in range(-6,7):
   var t=signi(gap)*clampi(absi(gap)-1,0,3)/3.
   var attack=t*(0.15 if n%10==0 else 0.20)
   ck(is_equal_approx(B.gap_factor(n,gap,true,false),1.+attack),"out")
   ck(is_equal_approx(B.gap_factor(n,gap,true,true),1.+maxf(attack,0.)),"break")
   ck(is_equal_approx(B.gap_factor(n,gap,false,true),1.-.10*t),"in")
 for n in [1,4,6,48,49,51,55]:
  ck(B.gap_factor(n,-5,true,false)==1.,"skip")
 var exp=load("res://scripts/hunt_expansion.gd")
 # 00272 adds 2% once to both chapter 4 bosses after 151 boss overrides.
 ck(exp.stats(35,0).hp==18462 and exp.stats(40,0).hp==27108,"hunting HP")
 ck(S.Run.legacy_boss_wave(0).hp==30200 and S.Run.ROOMS.bangudae_deep.waves[2][0][1]==37000,"isolated boss HP")
 ck(G.gahui_heal(3357,20)==990,"Lv20 heal")
 var l=L.new()
 l.rear=3
 ck(l.assist(self),"healer")
 var f=F.new()
 f.slot=3
 f.chosen=units[3]
 f.pending_order=true
 ck(f.preferred_skill(self)==-1,"skip healer")
 units[2].focus_role="ally-shaman"
 ck(not l.assist(self) and f.preferred_skill(self)==2,"shaman")
 units[2].sp=1.
 ck(f.preferred_skill(self)==-1,"not ready")
 units[3].hp=0
 f.refresh(self)
 ck(f.slot==-1 and not f.pending_order,"lost target")
 l.free()
 f.free()
 var box=N.new()
 box.show_heal(0,0,50,Vector2.ZERO)
 box.show_heal(1,100,100,Vector2.ZERO)
 box.show_heal(2,95,100,Vector2.ZERO)
 ck(box.entries.size()==1 and box.entries[0].loss==5,"real heal")
 box.free()
 for level in [1,10,21,40]:
  ck(G.gahui_heal(1000,level)=={1:200,10:245,21:300,40:300}[level],"hp")
 var r={"party":["han","uram","gahui"],"units":{"han":{"hp":10},"uram":{"hp":1},"gahui":{"hp":1}}}
 ck("공격 카드" in S.party_tip(r),"balanced")
 r.units.uram.hp=0
 ck("방어 카드" in S.party_tip(r),"no tank")
 r.units.gahui.hp=0
 ck("회복 카드" in S.party_tip(r),"no healer")
 print("CONTRACT ",count," failures ",errors)
 quit(errors)
