extends SceneTree

var checks:=0
var failures:=0
func check(ok:bool,message:String):
 checks+=1
 if not ok:
  failures+=1
  push_error(message)

func _initialize():
 for kind in BuildingRules.KINDS:
  for other in BuildingRules.KINDS:
   var distance:=32*(VillageLayout.lot_span(kind)+VillageLayout.lot_span(other)+4)
   for dir in [Vector2(1,0),Vector2(-1,0),Vector2(0,.5),Vector2(0,-.5),Vector2(.5,.25),Vector2(-.5,-.25)]:
    var b:Vector2=dir*distance-VillageLayout.offset_for(other)
    var a:Vector2=-VillageLayout.offset_for(kind)
    check(not VillageLayout.overlaps(a,kind,b,other),"exact gap "+kind+other)
    check(VillageLayout.overlaps(a,kind,b-dir,other),"insufficient "+kind+other)
  for lv in range(1,6):
   var sprite=Sprite2D.new()
   BuildingVisuals.apply(sprite,kind,lv,340 if kind=="chief" else 230)
   check(sprite.texture!=null and sprite.transform*sprite.get_rect()==BuildingVisuals.display_rect(kind,lv,340 if kind=="chief" else 230),"art "+kind+str(lv))
   sprite.free()
 for id in BuildingVisuals.Art.BOUNDS:
  var tex:=load("res://assets/village588/unit%02d.png"%id) as Texture2D
  check(tex!=null and tex.get_size()==Vector2(512,560),"missing art "+str(id))
 for fixed in [false,true]:
  var m=GameState.new(SaveStore.new("user://plot588_%d"%Time.get_ticks_usec()))
  m.start_new()
  var s=m.state.duplicate(true)
  s.built=true;s.reward_claimed=true;s.chief_level=4;s.tutorial_skipped=true
  s.wood=900;s.stone=850;s.chief_position=[1098,600]
  if not fixed:s.erase("fixed_plots")
  s.homes=[{"uid":"h1","style":1,"claimed":true,"level":1,"position":[1178,700],"cost":{"wood":20,"stone":10}}]
  s.resident_count=1
  check(m.commit(s,true),"close legacy pair")
  var old=m.store.load_game()
  check(DemoConfig.point(old.homes[0].position)==Vector2(1178,700) and DemoConfig.point(old.chief_position)==Vector2(1098,600),"preserve locations")
  check(not m.move_building("h1",Vector2(1098,850)),"reject move")
  check(m.move_building("h1",Vector2(1098,868)),"allow move exactly one square "+m.placement_requirement("hut",Vector2(1098,868),"h1"))
  check(not m.begin_construction("farm",Vector2(1385,755)),"reject build")
  check(m.begin_construction("farm",Vector2(1386,756)),"allow build "+m.building_requirement("farm")+m.placement_requirement("farm",Vector2(1386,756)))
  check(not m.placement_requirement("hut",Vector2(1550,800)).is_empty(),"reservation")
  check(m.store.load_game().construction_jobs.size()==1,"persist jobs")
 print("VILLAGE ",checks," checks ",failures," failed")
 quit(failures)
