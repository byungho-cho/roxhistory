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
 for spec in [["training",12,56,62],["stone_store",16,57,78],["wood_store",20,58,94],["farm",24,59,110],["outpost",28,60,126],["home",32,61,142],["hearth",4,54,158],["chief",0,36,37]]:
  var building:String=spec[0]
  for lv in range(1,5):
   check(BuildingVisuals.art_index(building,lv)==spec[1]+lv-1,"prehistoric "+building)
   check(BuildingVisuals.art_index(building,lv,true)==spec[2],"dawn "+building)
  var expected:=[spec[2]]+range(spec[3],spec[3]+16)
  if building=="chief":expected=[36,37]+range(39,54)
  for lv in range(5,15):
   var eras:=[""]
   if lv in [7,8]:eras=["gaya","goguryeo","baekje","silla"]
   if lv==9:eras=["unified_silla","balhae"]
   for era in eras:
    var prop:=Sprite2D.new()
    BuildingVisuals.apply(prop,building,lv,340 if building=="chief" else 230,true,era)
    check(prop.texture.atlas.resource_path.ends_with("unit%d.png"%expected.pop_front()),"%s %d %s"%[building,lv,era])
    check(prop.transform*prop.get_rect()==BuildingVisuals.display_rect(building,lv,340 if building=="chief" else 230,true,era),building+" bounds")
    prop.free()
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
