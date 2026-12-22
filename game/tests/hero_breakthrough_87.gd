extends "res://tests/atlas212.gd"
func run():
 var books=["무예","수호","무예","지혜","술법"]
 var m=GameState.new(SaveStore.new("user://hero_breakthrough_test_87"))
 setup_save(m,"amsa")
 var s=m.state.duplicate(true)
 s.facilities=[{"kind":"shrine","level":1,"uid":"test","site":1,"cost":{"wood":2,"stone":2}}]
 s.hunt_entered_chapter=5
 s.bangudae_gate_seen=true
 s.dungeon_books={"무예":6,"수호":3,"지혜":3,"술법":3,"공용":5}
 s.meat=15000
 for id in HeroGrowth.HEROES:s.hero_growth[id]={"level":20,"xp":0}
 ck(m.commit(s),"20")
 var locked=s.duplicate(true)
 locked[Catalog.CLEARS_KEY].erase("ch4-10")
 ck(not HeroGrowth.can_breakthrough(locked,"han"),"missing 4-10")
 locked=s.duplicate(true)
 var policy=preload("res://scripts/hunt_formation_policy.gd")
 for id in ["gahui","bau"]:
  locked[Catalog.CLEARS_KEY].erase("ch2-10" if id=="gahui" else "ch3-10")
  policy.recruit_for_test(id)
  ck(not HeroGrowth.can_breakthrough(locked,id),"temporary roster cannot consume books")
  policy.test_recruits.erase(id)
 locked=s.duplicate(true)
 locked.facilities=[]
 ck(not HeroGrowth.can_breakthrough(locked,"han"),"missing shrine")
 ck(HeroGrowth.cap(s,"han")==20 and not HeroGrowth.can_feed(s,"han"),"old save")
 m.busy=true
 ck(not HeroGrowth.try_breakthrough(m,"han"),"busy")
 m.busy=false
 for i in [2,1,3,4,0]:
  var id=HeroGrowth.HEROES[i]
  var key=books[i]
  var original=m.state.duplicate(true)
  var book_count=original.dungeon_books[key]
  ck(HeroGrowth.Manuals.key(id)==key,"mapping")
  s=original.duplicate(true)
  s.dungeon_books[key]=2
  ck(m.commit(s),"save two")
  ck(not HeroGrowth.try_breakthrough(m,id) and m.state.dungeon_books[key]==2,"short, no substitution")
  s=original.duplicate(true)
  s.hero_growth[id].level=19
  ck(m.commit(s),"19")
  ck(not HeroGrowth.try_breakthrough(m,id),"not eligible yet")
  ck(m.commit(original),"reset")
  m.store.blocked=true
  ck(not HeroGrowth.try_breakthrough(m,id) and m.state.dungeon_books[key]==book_count and HeroGrowth.cap(m.state,id)==20,"failed write")
  m.store.blocked=false
  var pre=HeroGrowth.equipped(m.state,id,20)
  var preview=HeroGrowth.preview_breakthrough(m.state,id)
  ck(HeroGrowth.try_breakthrough(m,id),"purchase")
  var paid=m.state.duplicate(true)
  ck(not HeroGrowth.try_breakthrough(m,id) and m.state==paid and paid.dungeon_books[key]==book_count-3,"once")
  var g=GameState.new(m.store)
  ck(HeroGrowth.cap(g.state,id)==30 and same_inventory(g.state.dungeon_books,paid.dungeon_books),"reload")
  var post=HeroGrowth.equipped(g.state,id,20)
  ck(preview==post,"preview matches")
  for stat in HeroGrowth.STATS:ck(abs(post[stat]-1.08*pre[stat])<1.05,"8 percent "+stat)
  if id=="uram":ck(pre.damage_taken_bp==post.damage_taken_bp,"no passive bonus")
  if id=="gahui":print("HEAL83 ",HeroGrowth.gahui_heal(pre.hp,20)," -> ",HeroGrowth.gahui_heal(post.hp,20))
  if id=="saebom":ck(HeroGrowth.cap(m.state,"han")==20 and HeroGrowth.can_breakthrough(m.state,"han"),"separate flags")
  s=g.state.duplicate(true)
  for j in 10:
   var n=HeroGrowth.feed_cost(s,id,15000)
   s.hero_growth[id]=HeroGrowth.after_feed(s,id,n)
   s.meat-=n
   ck(s.hero_growth[id].level==21+j,"feed")
  ck(s.meat==4000 and not HeroGrowth.can_feed(s,id),"max")
  s.gear_ranks={id:8}
  var stats=HeroGrowth.equipped(s,id,30)
  ck(stats.attack==HeroGrowth.stats_at(id,30,true).attack+8,"flat gear after growth")
  ck(g.commit(s),"save 30")
  var last=GameState.new(g.store)
  ck(HeroGrowth.read(last.state,id).level==30 and HeroGrowth.equipped(last.state,id,30)==stats,"restore 30")
  ck(m.commit(paid),"restore fixture")
 ck(m.state.dungeon_books=={"무예":0,"수호":0,"지혜":0,"술법":0,"공용":5},"total")
 ck(not HeroGrowth.try_breakthrough(m,"other"),"unknown")
 print("CHECKS87 ",count," failures ",failures)
 quit(failures)

func same_inventory(lhs: Dictionary,rhs:Dictionary)->bool:
 if lhs.size()!=rhs.size():return false
 for k in rhs:
  if not lhs.has(k) or typeof(lhs[k]) not in [TYPE_FLOAT,TYPE_INT] or float(lhs[k])!=float(rhs[k]):return false
 return true
