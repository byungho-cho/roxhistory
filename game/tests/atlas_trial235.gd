extends "res://tests/atlas212.gd"
class NoHan extends March:
 func has_leader()->bool:return false
func run():
 if not OS.get_user_data_dir().contains("RoxAtlas55Isolated") or OS.get_environment("ATLAS_QA_ROOT").is_empty():quit(91);return
 var app=load("res://scenes/game.tscn").instantiate()
 root.add_child(app)
 await process_frame
 setup_save(app.model,"amsa")
 var st=app.model.state.duplicate(true)
 st[Catalog.CLEARS_KEY].erase("ch4-10")
 st["atlas_trial"]=true
 ck(app.model.commit(st),"seed")
 await app.enter_game()
 for i in 90:await process_frame
 var hud=app.atlas
 var o=hud.orders
 var real=app.model.store
 var a=Vector2(.31,.5)
 var b=Vector2(.56,.5)
 ck(not o.unlocked() and not o.recruit(1) and not o.testing(),"off")
 if not March.review_build():
  o.set_testing(true)
  ck(not o.testing() and not o.unlocked() and app.model.store==real,"release")
  print("PUBLIC ",count," failures ",failures)
  app.queue_free()
  for i in 20:await process_frame
  quit(failures);return
 DevelopmentSettings.open(app)
 for i in 30:await process_frame
 var btn=app.overlay.find_child("AtlasTrialToggle",true,false)
 if not btn:print("NO BUTTON");quit(12);return
 await snap("off")
 btn.pressed.emit()
 for i in 20:await process_frame
 await snap("on")
 app.close_modal()
 for i in 20:await process_frame
 await snap("badge")
 var original=real.load_game()
 ck(o.testing() and o.unlocked() and hud.enabled() and not Catalog.is_unlocked(41,app.model.state.get(Catalog.CLEARS_KEY,{})),"bypass only")
 for stop in [0,1,2]:
  if stop>0:hud.set_testing(true)
  var m=app.model
  ck(o.recruit(1) and o.standby()==10,"free")
  for cond in ["hall","leader","reserve","grain","wood","stone"]:
   var good=m.state.duplicate(true)
   var check=o
   if cond=="hall":m.state.facilities=[]
   elif cond=="leader":check=NoHan.new(m)
   elif cond=="reserve":m.state.first_march.reserve=9
   else:m.state[cond]=o.rules.cost[cond]-1
   var prior=m.state.duplicate(true)
   ck(not check.send(2,1,a,b,0) and prior==m.state,cond)
   m.state=good
  ck(o.send(2,1,a,b,0) and o.record().arrive==59 and o.record().back==86,"march")
  if stop>=1:
   ck(o.advance(102) and o.begin(103) and o.advance(140) and o.recall(141) and o.advance(241),"return")
  if stop==2:
   ck(o.ally(1,1) and o.recruit(245,10-o.standby(),true) and o.advance(444),"join")
   ck(o.send(451,3,a,b,1) and o.advance(550) and o.begin(551) and o.advance(580) and o.recall(581) and o.advance(700) and o.integrate_river(2),"river")
  ck(real.load_game()==original,"disk")
  hud.set_testing(false)
  ck(not o.unlocked() and not o.testing() and o.record().is_empty() and not o.integrated() and not o.base_index() and m.store==real and real.load_game()==original,"revert")
 for i in 125:await process_frame
 print("ISOLATION ",count," failures ",failures)
 app.queue_free()
 for i in 30:await process_frame
 quit(failures)
