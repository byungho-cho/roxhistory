extends SceneTree
const FX=preload("res://scripts/han_basic_v6/effects.gd")
var checks=0
var failures=0
func ck(ok,label):
 checks+=1
 print("HAN497 ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func _initialize():
 var fx=FX.new()
 for pass_id in [0,1]:
  var early={"points":PackedVector2Array([Vector2(12,8),Vector2(25,3),Vector2(40,9)]),"times":[0.,.06,.12],"origin":Vector2(4,5),"radius":62.,"pass":pass_id,"sweep_seconds":.24}
  var full=early.duplicate(true)
  full.points.append_array(PackedVector2Array([Vector2(280,-140),Vector2(-180,120)]))
  full.times.append_array([.18,.24])
  var a=fx.smooth_path(early);var b=fx.smooth_path(full)
  ck(a.points==b.points and a.times==b.times,"whole curve and width-profile indexing fixed across frames, pass "+str(pass_id))
  ck(a.points[0].distance_to(b.points[0])<.001,"later grip sample does not move existing arc, pass "+str(pass_id))
  var radius=62.*(1.10 if pass_id==0 else 1.27)
  var stable=true
  for point in b.points:
   var delta=point-Vector2(full.origin)
   stable=stable and absf(Vector2(delta.x,delta.y/.65).length()-radius)<.001
  ck(stable,"one ellipse for clear line and delayed subset, pass "+str(pass_id))
  var same_time=true
  for i in a.times.size():
   for j in b.times.size():
    if is_equal_approx(float(a.times[i]),float(b.times[j])):
     same_time=same_time and a.points[i].distance_to(b.points[j])<.001
  ck(same_time,"shared timestamps preserve delayed trajectory, pass "+str(pass_id))
  ck(b.points[-1].distance_to(b.points[0])>20.,"cut still sweeps rather than collapsing, pass "+str(pass_id))
  ck(fx.stroke_opacity(early,0.)>0. and fx.stroke_opacity(early,0.)<.2,"pale first frame, pass "+str(pass_id))
  ck(fx.stroke_opacity(early,.19)>.99,"same curve becomes strong at cut, pass "+str(pass_id))
  ck(fx.stroke_opacity(early,.35)==0.,"short fade leaves no long curling line, pass "+str(pass_id))
 fx.cut_radius=100.;fx.begin();ck(fx.cut_radius==0.,"new attack resets radius")
 fx.cut_radius=100.;fx.clear();ck(fx.cut_radius==0. and fx.history.is_empty(),"interruption resets radius and remnants")
 ck(is_equal_approx(fx.delay_fx,.23),"approved simulation-time 0.23 delay retained")
 fx.free()
 print("HAN497 RESULT ",checks," checks ",failures," failures")
 quit(int(failures>0))
