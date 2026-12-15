extends Node2D
const Pose=preload("res://scripts/hunt_deer_approved_pose.gd")
const STAG = preload("stag01.gd").POSES
const FLOWER = preload("plant.gd").POSES
var t=-1.
var stag=false
const TUSK_BEND := 9.0
var tusk=false
var adult=false
var heavy=false
var start:Vector2
var aim:Vector2
var body:Vector2
var axis:Vector2
var last=""
static var glow:GradientTexture2D
static var fleck:GradientTexture2D
var sweep=ColorRect.new()
var core=Color("addbc8")
var edge=Color("51ac8d")
func shine(a,white=false):
 var col=core if white else edge
 return Color(col,a*.64)
func _ready():
 var shader=preload("softjade.gdshader")
 sweep.material=ShaderMaterial.new()
 sweep.material.shader=shader
 sweep.material.set_shader_parameter("edge_rgb",Vector3(edge.r,edge.g,edge.b))
 sweep.material.set_shader_parameter("core_rgb",Vector3(core.r,core.g,core.b))
 sweep.mouse_filter=Control.MOUSE_FILTER_IGNORE
 sweep.hide()
 add_child(sweep)
 z_index=1500
 # All animals use the same immutable halo and small particle stamp.
 if glow!=null:return
 glow=GradientTexture2D.new()
 glow.fill=GradientTexture2D.FILL_RADIAL
 glow.fill_from=Vector2(.5,.5)
 glow.fill_to=Vector2(1.,.5)
 glow.gradient=Gradient.new()
 glow.gradient.offsets=PackedFloat32Array([0.,.25,.6,1.])
 glow.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.7),Color(1,1,1,.16),Color(1,1,1,0)])
 fleck=GradientTexture2D.new()
 fleck.width=32
 fleck.height=32
 fleck.fill=GradientTexture2D.FILL_RADIAL
 fleck.fill_from=Vector2(.5,.5)
 fleck.fill_to=Vector2(1.,.5)
 fleck.gradient=Gradient.new()
 fleck.gradient.offsets=PackedFloat32Array([0.,.74,1.])
 fleck.gradient.colors=PackedColorArray([Color.WHITE,Color.WHITE,Color(1,1,1,0)])
func pulse(x,a,b,c):
 return smoothstep(a,b,x)*(1.-smoothstep(b,c,x))
func reset():
 if last=="" and not sweep.visible:return
 last=""
 t=-1.
 sweep.hide()
 queue_redraw()
func sample_tusk(e,u):
 tusk=true
 adult=e.id=="adult"
 if last!="attack":
  last="attack"
  start=e.feet
  axis=start.direction_to(u.feet)
  aim=u.feet-axis*12.-Vector2(0,52)
 body=e.feet
 t=float(e.age)-e.tusk_contact
 # Align the lift with contact, then settle by the end of the attack.
 var phase=.458+t*(.458/maxf(.001,e.tusk_contact) if t<0. else .392/maxf(.001,e.actor.duration-e.tusk_contact))
 pose_tusk(e.actor.preview,phase)
 update_sweep()
 queue_redraw()

func pose_tusk(view,age):
 var sk:Skeleton3D=view.skeleton
 var track=preload("adult_lift.gd").FRAMES if adult else preload("tusk_lift.gd").FRAMES
 var f=track[clampi(roundi(age*120.),0,track.size()-1)]
 sk.reset_bone_poses()
 view.pivot.position=Vector3.ZERO
 Pose._pitch(sk,"trunk",f[0],Vector3(0,f[3],f[4]))
 Pose._pitch(sk,"neck",f[1])
 Pose._pitch(sk,"head",f[2])
 Pose._pitch(sk,"tail",-.45*f[0])
 for key in Pose.FEET:
  var idx=sk.find_bone(key)
  var rest=sk.get_bone_global_rest(idx)
  var goal=rest.origin
  if key.begins_with("front"):
   var phase=age+(.009 if key.ends_with("L") else -.009)
   var lift=pulse(phase,.323,.479,.68)
   goal+=(Vector3(0,.20,.154) if adult else Vector3(0,.253,.132))*lift
   Pose._set_hoof(sk,idx,rest,goal)
   Pose._pitch(sk,key,.62*lift)
  else:
   Pose._set_hoof(sk,idx,rest,goal)
 sk.force_update_all_bone_transforms()
 view.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func sweep_origin()->Vector2:
 if last=="attack" and tusk:return body+axis*(60. if adult else 45.)-Vector2(0,20 if adult else 14)
 return body+axis*(50. if stag else 44.)-Vector2(0,33)

func update_sweep():
 sweep.visible=not heavy and t>=-.248 and t<.32
 if sweep.visible:
  var source=sweep_origin()
  var span=aim-source
  sweep.size=Vector2(span.length()/.62,156)
  sweep.rotation=span.angle()
  if tusk:sweep.material.set_shader_parameter("bend",TUSK_BEND*span.normalized().x)
  sweep.position=source-Vector2(.19*sweep.size.x,78).rotated(sweep.rotation)
  sweep.material.set_shader_parameter("age",t*1.30 if tusk and t<0. else t)

func sample(e,u):
 stag=e.id=="stag"
 var motion=STAG if stag else FLOWER
 queue_redraw()
 if not e.move in ["attack","skill"]:
  last=""
  t=-1.
  return
 heavy=e.move=="skill"
 if last!=e.move:
  start=e.feet
  axis=start.direction_to(u.feet)
  aim=u.feet-axis*15.-Vector2(0,34)
  last=e.move
 var v=e.actor.preview
 var sk=v.skeleton
 var a=float(e.age)
 t=a-e.deer_contact
 var track=motion[e.move]
 var f=track[mini(roundi(a*120.),track.size()-1)]
 var advance=f[4]
 body=start+axis*(start.distance_to(u.feet)-(72. if stag else 64.))*advance if heavy else e.feet
 update_sweep()
 v.position=body
 e.ring.position=body
 sk.reset_bone_poses()
 v.pivot.position=Vector3.ZERO
 Pose._pitch(sk,"trunk",f[0],Vector3(0,f[3],.036*f[1] if heavy else .117*pulse(a,.376,.58,.824)-.041*pulse(a,.07,.273,.43)))
 Pose._pitch(sk,"neck",f[1])
 Pose._pitch(sk,"head",f[2])
 Pose._pitch(sk,"tail",-.36*f[1])
 for k in Pose.FEET:
  var front=k.begins_with("front")
  var side=1. if k.ends_with("L") else -1.
  var idx=sk.find_bone(k)
  var rest=sk.get_bone_global_rest(idx)
  var goal=rest.origin
  if not heavy:
   var lift=pulse(a+side*.024,.145,.336,.53) if front else 0.
   goal=rest.origin+Vector3(side*.025*lift,((.357+side*.061) if stag else (.285+side*.045))*lift,.12*lift)
   Pose._set_hoof(sk,idx,rest,goal)
   if front:Pose._pitch(sk,k,.65*lift)
   continue
  var dt=t+side*.025
  var leap=pulse(dt,-.23,-.087,.012)
  var land=pulse(dt,.07,.176,.33)
  var paw=0.
  if heavy and front and side>0:
   paw=pulse(a,.25,.47,.645)
   goal.z+=.19*paw-.115*(pulse(a,.57,.72,.85))
  goal.y+=.19*paw+(.19 if front else .12)*leap+(.11 if front else .17)*land
  goal.z+=(.18 if front else (-.255 if stag else -.23))*leap+(.13 if front else -.13)*land
  goal.z+=.09*pulse(t,-.10,.02,.15)
  var fold=0.
  if heavy and front:
   var x=a+side*.027
   fold=smoothstep(1.17,1.56,x)*(1.-smoothstep(1.81,2.096,x))
   var reach=pulse(x,1.28,1.405,1.63)+pulse(x,1.74,1.951,2.134)
   goal.y+=fold*((1.045+.154*side) if stag else (.96+.138*side))+.093*reach
   goal.z+=fold*(.136-.078*side)+.177*reach
   goal.x+=fold*side*.074
  Pose._set_hoof(sk,idx,rest,goal)
  if fold>0.: Pose._pitch(sk,k,(.89+.28*side)*fold)
 sk.force_update_all_bone_transforms()
 v.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
func soft(p,r,col):
 draw_texture_rect(glow,Rect2(p-r,2.*r),false,col)
static var dust_speeds:=PackedVector2Array()
static var sweep_motes:=PackedVector3Array()
static var shard_dirs:=PackedVector2Array()
static func _static_init():
 for i in 17:dust_speeds.append(Vector2(cos(i*2.4)*29.,sin(i*2.4)*10.-8.))
 for i in 25:sweep_motes.append(Vector3(fposmod(i*.618034+.06,1.),fposmod(i*.137,.034),(1. if i%2 else -1.)*(9.+fposmod(i*13.3,25.))))
 for i in 13:shard_dirs.append(Vector2.from_angle(i*2.4))

func dust(p,dt,s):
 if dt<0 or dt>.48:return
 var q=dt/.48
 var grains:=PackedVector2Array()
 var drift:=Vector2(13.*axis.x,0.)
 for i in 17:
  var vel=dust_speeds[i]-drift
  var c=p+vel*s*sqrt(q)-Vector2(0,q*8.)
  soft(c,Vector2(13,8)*s*(.4+q),Color(.94,.69,.41,.46*(1.-q)))
  if i%2==0:
   grains.append(c-Vector2(0,sin(PI*q)*(5+i%9)))
 var radius=Vector2.ONE*s*(1.-q)*2.06
 for point in grains:
  draw_texture_rect(fleck,Rect2(point-radius,radius*2.),false,Color(.44,.24,.115,1.-q))
func _draw():
 if t< -2.55 or last=="":return
 var n=axis.orthogonal()
 if heavy:
  dust(start-axis*5.,t+2.54-2.086,1.15)
  for dt in [.64]:
   dust(start+axis*6.,t+2.54-dt,.62)
  dust(start-axis*27.,t+.14,1.35)
  var charge=smoothstep(-.95,-.15,t)*(1.-smoothstep(-.1,.025,t))
  if charge>0:
   var tip=body+axis*37.-Vector2(0,35)
   soft(tip,Vector2(30,27),shine(.64*charge))
   for i in 13:
    var q=fposmod(t*2.5+i*.382,1.)
    var d=Vector2.from_angle(i*2.4)
    draw_line(tip+d*(1.-q)*45.,tip+d*(1.-q)*36.,shine(sin(PI*q)*charge,true),1.5,true)
 if not heavy:
  dust(body+axis*19.,t+.061,.49)
  if t>=-.236 and t<.34:
   var source=sweep_origin()
   var course=aim-source
   var side=course.normalized().rotated(PI*.5)
   var motes:=PackedVector3Array()
   var bend:float=TUSK_BEND*course.normalized().x*4. if tusk else 0.
   for seed_point in sweep_motes:
    var x=seed_point.x
    var age=((t*1.30 if tusk and t<0. else t)+.205-.195*x-seed_point.y)/.258
    if age<=0. or age>=1.:continue
    var vel=side*seed_point.z+course*.14
    var p=source+course*x+vel*age+Vector2(0,11.*age*age)
    if tusk:p+=side*bend*x*(1.-x)
    var life=(1.-age)*smoothstep(.0,.16,age)
    soft(p,Vector2(6,6),shine(.54*life))
    motes.append(Vector3(p.x,p.y,life))
   # Draw the pinpoints as one texture run after their soft halos.
   for mote in motes:
    var radius=Vector2.ONE*(mote.z*1.86+.68)
    draw_texture_rect(fleck,Rect2(Vector2(mote.x,mote.y)-radius,radius*2.),false,shine(mote.z,true))
  if t>=0. and t<.31:
   var q=t/.31
   var chips:=PackedVector2Array()
   var shades:=PackedColorArray()
   var dark=shine(1.-q)
   var light=shine(1.-q,true)
   var facet_colors:=PackedColorArray([dark,dark,dark,light,light,light])
   for i in 13:
    var dir=shard_dirs[i]
    var p=aim+dir*(14.+fposmod(i*19.,33.))*sqrt(q)+Vector2(0,21.*q*q)
    if tusk:p.y-=16.*sqrt(q)
    var shard=dir.rotated(q*(5. if i%2 else -4.))*(1.-q)*(3.+i%4)
    if shard.length()<.45:continue
    var cross=shard.orthogonal()*.54
    chips.append_array(PackedVector2Array([p+shard,p+cross,p-shard*.75,p+shard,p-cross*.65,p-shard*.75]))
    shades.append_array(facet_colors)
   if not chips.is_empty():
    RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),PackedInt32Array(),chips,shades)
 if heavy and t>=-.14 and t<.12:
  var strength=sin(PI*(t+.14)/.26)
  for j in [-1,1]:
   var p=body+axis*38.-Vector2(0,32)+n*j*7
   for i in 12:
    var r=i/12.
    var end=p-axis*(77. if heavy else 40.)*r+n*j*8.*r*r
    soft(end,Vector2(12,5),shine(.32*strength*(1.-r)))
    draw_line(end,end-axis*(6.5 if heavy else 3.4),shine(strength*(1.-r),true),(3. if heavy else 2.)*(1.-r),true)
 if t<0:return
 var s=1.52 if heavy else .75
 dust(aim+Vector2(0,32),t,s)
 if t>.34:return
 var q=t/.34
 if heavy:
  for k in 2:
   var r=16.+sqrt(q)*58.-k*7.
   var pts=PackedVector2Array()
   for i in 45:
    var a=i*TAU/44.
    pts.append(aim+Vector2(0,31)+Vector2(cos(a)*r,sin(a)*r*.43))
   draw_polyline(pts,shine(.68*pow(1.-q,2)),(3.-k)*(1.-q),true)
 soft(aim,Vector2(63,55)*s,shine(.84*pow(1.-q,4)))
 soft(aim,Vector2(25,22)*s,shine(pow(1.-q,4),true))
 var points:=PackedVector2Array()
 var indices:=PackedInt32Array()
 var colors:=PackedColorArray()
 for i in (21 if heavy else 12):
  var angle=i*2.4
  var d=Vector2.from_angle(angle)
  var r=(21.+fmod(i*17.,36.))*s
  var p=aim+d*r*sqrt(q)+Vector2(0,18*q*q)
  var w=(1.-q)*s*(2.+i%3)
  if w<.24:continue
  var col=shine(1.-q,i%3!=0)
  var v:=points.size()
  points.append_array(PackedVector2Array([p+d*w,p+d.orthogonal()*w*.4,p-d*w*4.,p-d.orthogonal()*w*.4]))
  colors.append_array(PackedColorArray([col,col,col,col]))
  indices.append_array(PackedInt32Array([v,v+1,v+2,v,v+2,v+3]))
 if not indices.is_empty():
  RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,points,colors)
 if heavy:
  for j in [-1,1]:
   draw_arc(aim,9.+sqrt(q)*42.,j*PI*.52-.94,j*PI*.52+.94,28,shine(pow(1.-q,2),true),3.*(1.-q),true)
