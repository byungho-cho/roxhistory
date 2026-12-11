extends "res://scripts/combat_retouch_00125/basic_fx.gd"
const Arc=preload("res://scripts/saebom_approved/arc_review.gd")
var option=1
var started=-1.
var home=Vector2.ZERO
var prey=Vector2.ZERO
var current_ground=Vector2.ZERO
var saved=[]
var last_age=0.
func restore():
 for e in saved:
  if is_instance_valid(e.rig):
   e.rig.set_bone_pose_rotation(e.index,e.rotation)
   e.rig.set_bone_pose_position(e.index,e.position)
 saved.clear()
func cut(center:Vector2,angle:float,age:float,scale:float):
 var cut_axis=Vector2.from_angle(angle)
 var ev={"a":center-cut_axis*64.*scale,"b":center+cut_axis*64.*scale,"at":float(battle.elapsed)-age,"second":false}
 wave(ev)
 var life=1.-smoothstep(.06,.48,age)
 if life<.005:return
 var axis=Vector2.from_angle(angle);var side=axis.orthogonal()
 var opening=smoothstep(0.,.065,age)
 var pts=PackedVector2Array();var widths=PackedFloat32Array();var alpha=PackedFloat32Array()
 for k in 33:
  var u=float(k)/32.;var v=2.*u-1.
  pts.append(center+axis*v*65.*scale*opening+side*v*v*10.*scale)
  widths.append(13.*scale*pow(maxf(0.,sin(PI*u)),.6));alpha.append(life*pow(maxf(0.,sin(PI*u)),.4))
 feather(pts,widths,alpha,Color(1.,.66,.12,.65))
 for i in widths.size():widths[i]*=.26
 feather(pts,widths,alpha,Color(1.,1.,.87,.98))
 gleam(center,Vector2(47.,33.)*scale,Color(1.,.74,.18,.18*life))
 for i in 12:
  var r=Vector2.from_angle(i*2.3999+angle)
  var pos=center+r*(8.+age*(45.+i%4*14.))*scale
  gleam(pos,Vector2(2.2,2.2),Color(1.,.92,.51,.68*life))

func ground(ev,age,end):
 var center=prey-Vector2(0.,2.)
 var life=1.-smoothstep(.04,.38,age)
 for i in 5:
  var ray=Vector2.from_angle(i*2.399+float(option))
  var point=center+Vector2(ray.x,ray.y*.35)*(12.+age*55.)
  gleam(point,Vector2(17.,7.),Color(.61,.37,.13,.06*life))

func feather(points:PackedVector2Array,widths:PackedFloat32Array,alphas:PackedFloat32Array,color:Color):
 preload("res://scripts/combat_retouch_00125/ribbon.gd").draw(fx_canvas,points,widths,alphas,color,6)
