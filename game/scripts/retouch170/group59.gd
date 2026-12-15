extends "res://design_bau_v38/ultimate.gd"
var orbit=true
var points=[]
var mid=Vector2.ZERO
var extent=Vector2.ZERO
var initial_rng_state
var base_counts=[]
func setup(battle_owner):
 super(battle_owner)
 initial_rng_state=quake.rng.state
 for pool in [quake.branches,quake.blocks,quake.pebbles,quake.plumes]:
  base_counts.append(pool.size())

func prepare(pv,b):
 # Remove only the last cast's target-specific fissures and particle nodes.
 for j in range(base_counts[3],quake.plumes.size()):quake.plumes[j][0].queue_free()
 var pools=[quake.branches,quake.blocks,quake.pebbles,quake.plumes]
 for j in pools.size():pools[j].resize(base_counts[j])
 quake.rng.state=initial_rng_state
 points.clear()
 mid=Vector2.ZERO
 for unit in b.units.slice(b.ally_slots):
  if unit.hp<=0 or unit.get("story_dormant",false):continue
  var pt=((unit.feet-pv.position)/pv.scale/pv.visual_correction()-pv.display.position)/pv.display.scale
  points.append(pt)
  mid+=pt
 if points.is_empty():return
 mid/=points.size()
 extent=Vector2(68,43)
 for pt in points:
  extent=extent.max((pt-mid).abs()+Vector2(21,14))
  quake.add_target(pt-mid)
 extent=extent.min(Vector2(208,153))

func point(a):
 return mid+Vector2(cos(a),sin(a))*extent
func sample(t:float,target:Vector3,origin:Vector3):
 if t>=0 and not points.is_empty():
  target=Stage.floor_point(lab.camera,mid)
 super(t,target,origin)
func swirl_point(t:float)->Vector3:
 if t>=1.8:
  var height=lerpf(.24,2.21,smoothstep(1.80,2.06667,t))
  if t>2.166667:height=lerpf(2.21,.91,pow(clampf((t-2.166667)/.133333,0.,1.),2.6))
  return center+Vector3.UP*height
 if points.size()<2:return super(t)
 var loc=mid
 if orbit:
  var u=clampf((t-.66)/1.14,0.,1.)
  loc=point(PI+u*TAU*1.17).lerp(mid,smoothstep(.76,1.,u))
 var fixed=Stage.floor_point(lab.camera,loc)+Vector3.UP*.39
 if t<.66:return curve(anchor,fixed,pow(clampf((t-.48)/.18,0.,1.),.72),.25)
 return fixed.lerp(center+Vector3.UP*.24,smoothstep(1.65,1.8,t))
func _draw():
 super()
 if age<.53 or age>3.:return
 var a=smoothstep(.54,.77,age)*(1.-smoothstep(1.73,2.16,age))
 if a>.01:
  for arm in 2:
   var prev=mid
   for i in 55:
    var f=i/54.
    var tt=maxf(.66,age-(1.-f)*.43)
    var theta=(tt-.66)*TAU*1.7+arm*PI
    var p=px(swirl_point(tt)) if orbit else point(theta)
    p.y-=sin(f*PI)*11.
    if i>0:
     var k=a*f
     draw_line(prev,p,Color(1.,.13,.015,.39*k),13.*k+.4,true)
     draw_line(prev,p,Color(1.,.68,.16,.83*k),4.*k+.3,true)
    prev=p
   if orbit:break
 for p in points:
  var dt=age-2.30
  if dt>=0.:impact_fire(p,dt,1.)
func impact_fire(p,t,power):
 var k=1.-smoothstep(.02,.59,t)
 if k<.02:return
 var r=(1.-exp(-t*9.))*power
 draw_set_transform(p,0.,Vector2(1.,.39))
 for layer in 3:
  draw_arc(Vector2.ZERO,4.+54.*r,-PI,PI,56,Color([Color("f52a09"),Color("ff9e13"),Color("fff6aa")][layer],k*[.32,.7,.83][layer]),[15.,7.,2.][layer]*k+.2,true)
 draw_set_transform(Vector2.ZERO)
 for j in 25:
  var v=Vector2.from_angle(j*2.399+p.x)*Vector2(1.,.39)
  var q=p+v*r*(21.+34.*sin(j*75.))+Vector2.UP*(13.+fmod(31.*j,56.))*sin(t*4.4)*power
  var size0=k*power*(2.+fmod(j*.72,2.3))
  var end=q+Vector2.UP*size0*2.8
  draw_line(q,end,Color(1.,.16,.015,.88*k),size0*2.1,true)
  draw_line(q,end,Color(1.,.87,.34,k),size0,true)
