extends SceneTree
const Lanes=preload("res://scripts/hunt_opening_lanes.gd")
var checks:=0
var failures:=0
func _initialize():
	for counts in [Vector2i(1,1),Vector2i(2,2),Vector2i(3,3),Vector2i(3,1),Vector2i(2,1),Vector2i(3,2)]:
		var a:=PackedVector2Array();var e:=PackedVector2Array()
		for i in counts.x:a.append(Vector2(100,100+i*50))
		for i in counts.y:e.append(Vector2(700,100+i*50))
		var goals=Lanes.plan(Vector2(480,270),Vector2.RIGHT,a,e,60,50)
		check(goals.allies.size()==counts.x and goals.enemies.size()==counts.y,str(counts)+' stable identity counts')
		var clear:=true
		for ally in goals.allies:
			for foe in goals.enemies:
				if ally.distance_to(foe)<59.99:clear=false
		check(clear,str(counts)+' independent spacing')
		check(is_equal_approx(goals.allies[0].y+goals.allies[-1].y,540.),str(counts)+' asymmetric encounter centered')
	print('LANES121 RESULT ',checks,' checks ',failures,' failures')
	quit(int(failures>0))
func check(ok:bool,label:String):
	checks+=1;print('LANES121 ','PASS ' if ok else 'FAIL ',label)
	if not ok:failures+=1
