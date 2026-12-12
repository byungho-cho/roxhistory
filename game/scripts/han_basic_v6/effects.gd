extends Node2D
const Trail=preload("res://scripts/han_hunt_motion/basic_trail.gd")
const Han=preload("res://battlefield_reset/han_motion/han_motion_viewer.gd")
## Approved v6 option 2. Driven after the squad base pose, before V3 retargeting.
## Each caster owns its samples, flags and simulation-clock ground remnants.
var hero_slot:int
var owner_ref:WeakRef
var battle:
 get:return owner_ref.get_ref() if owner_ref!=null else null
const mode=2
var prior_phase=10.
var cycle=0
var cut_radius=0.
var history=[]
var contacts=[]
var hit1=false
var hit2=false
var soft:Texture2D
var volume:Node2D
var stroke_canvas:Node2D
const delay_fx=0.23
var ground_stamps=[]
var blank:Texture2D
var stats={"first":0,"second":0,"reverse_pose_samples":0}
func _ready():
 z_index=595
 var im=Image.create(64,64,false,Image.FORMAT_RGBA8)
 for y in 64:
  for x in 64:
   var r=Vector2((x-31.5)/31.5,(y-31.5)/31.5).length()
   im.set_pixel(x,y,Color(1,1,1,pow(maxf(0,1.-r*r),3.)))
 soft=ImageTexture.create_from_image(im)
 var pixel=Image.create(1,1,false,Image.FORMAT_RGBA8);pixel.fill(Color.WHITE);blank=ImageTexture.create_from_image(pixel)
 volume=Node2D.new();add_child(volume)
 var mat=ShaderMaterial.new();mat.shader=load("res://scripts/han_basic_v6/crescent.gdshader");volume.material=mat
 volume.draw.connect(draw_volume)
 stroke_canvas=Node2D.new();stroke_canvas.z_index=1;add_child(stroke_canvas);stroke_canvas.draw.connect(draw_stroke)
func sample():
 if battle==null:return
 var b=battle;var u=b.units[hero_slot];var now=float(b.elapsed)
 for i in range(ground_stamps.size()-1,-1,-1):
  var g=ground_stamps[i];var age=now-float(g.at)
  if age>1.72+delay_fx:
   g.sprite.queue_free();ground_stamps.remove_at(i)
  else:
   g.sprite.visible=b.effect_level==0
   g.sprite.material.set_shader_parameter("age",age-delay_fx)
 b.story_han_trail.hide()
 var phase=Trail.phase(float(u.age),float(u.actor.duration)) if u.move=="attack" and u.hp>0 else -1.
 if b.ended or u.hp<=0:
  clear();return
 if phase>=0. and (prior_phase<0. or phase<prior_phase):
  cycle+=1;hit1=false;hit2=false
  cut_radius=0.
 var mapped=phase
 if phase>.53 and phase<1.52:
  var m=b.story_han_view;var rig=m.rig;var original=[]
  for i in rig.get_bone_count():original.append(rig.get_bone_pose(i))
  var original_grip=m.bone_world(m.hand_index).affine_inverse()*m.approved_weapon.global_transform
  mapped=lerpf(.52,.175,smoothstep(.60,.8714285714,phase))
  b.story_han_grip.show_single_cut(mapped,now)
  var hold=m.bone_world(m.hand_index).affine_inverse()*m.approved_weapon.global_transform
  var recover=smoothstep(1.04,1.48,phase)
  for i in rig.get_bone_count():rig.set_bone_pose(i,rig.get_bone_pose(i).interpolate_with(original[i],recover))
  var coil=smoothstep(.53,.60,phase)*(1.-smoothstep(.60,.69,phase))
  var drive=smoothstep(.6142857143,.7857142857,phase)*(1.-smoothstep(.98,1.27,phase))
  var twist=deg_to_rad(13.*coil-22.*drive)*(1.-recover)
  for entry in [["Hips",.12],["Spine",.42],["Spine01",.30],["Spine02",.16]]:
   var joint=rig.find_bone(entry[0])
   rig.set_bone_pose_rotation(joint,rig.get_bone_pose_rotation(joint)*Quaternion(Vector3.UP,twist*entry[1]))
  var spine=rig.find_bone("Spine")
  rig.set_bone_pose_rotation(spine,rig.get_bone_pose_rotation(spine)*Quaternion(Vector3.RIGHT,deg_to_rad(7.)*drive*(1.-recover)))
  rig.force_update_all_bone_transforms()
  m.approved_weapon.global_transform=m.bone_world(m.hand_index)*hold.interpolate_with(original_grip,recover)
  stats.reverse_pose_samples+=1
 var cutting=(phase>=.245 and phase<=.50) or (mode==2 and phase>=.60 and phase<=.8857142857)
 if cutting:
  var m=b.story_han_view
  var tip:Vector2=b.story_han_blade.projection.call(m.approved_weapon.to_global(Han.APPROVED_BLADE_TIP))
  var root:Vector2=b.story_han_blade.projection.call(m.bone_world(m.rig.find_bone("Spine")).origin)
  var pass_id=1 if phase>.53 else 0
  var key=cycle*2+pass_id
  if history.is_empty() or history[-1].key!=key:
   var initial=(tip-root)*1.58
   if pass_id==0 or cut_radius<=0.:cut_radius=Vector2(initial.x,initial.y/.65).length()
   # Freeze one ellipse per cut. Re-estimating its radius from a delayed
   # subset made the mist detach from the line that had already been drawn.
   var seconds=(.255 if pass_id==0 else .2857142857)*float(u.actor.duration)/1.56/b._action_rate(u)
   history.append({"key":key,"points":PackedVector2Array(),"times":[],"born":now,"pass":pass_id,"origin":root,"radius":cut_radius,"sweep_seconds":seconds})
  var e=history[-1];var extended=root+(tip-root)*1.58
  if e.points.is_empty() or e.points[-1].distance_to(extended)>1.:
   e.points.append(extended);e.times.append(now)
 if phase>=.51 and not hit1:
  hit1=true;contact(now,0);stats.first+=1
 if phase>=.7857142857 and not hit2:
  hit2=true;contact(now,1);stats.second+=1
  b.story_contact_audio.emit("res070_han_basic",3)
 prior_phase=phase
 while not history.is_empty() and now-float(history[0].born)>1.25:history.pop_front()
 while not contacts.is_empty() and now-float(contacts[0].at)>.55:contacts.pop_front()
 volume.material.set_shader_parameter("flow_clock",now)
 volume.queue_redraw();stroke_canvas.queue_redraw();queue_redraw()
func contact(now,pass_id):
 if battle.effect_level==2:return
 var b=battle;var target=int(b.units[hero_slot].victim)
 if target<b.ally_slots:return
 var p:Vector2=b._combat_shoulder(b.units[target],.76)
 contacts.append({"at":now,"p":p,"feet":b.units[target].feet,"pass":pass_id})
 if b.effect_level>0:return
 var stamp=Sprite2D.new();stamp.texture=blank
 var hero:Vector2=b.units[hero_slot].feet;var prey:Vector2=b.units[target].feet
 stamp.position=hero.lerp(prey,.58)+hero.direction_to(prey)*22.+Vector2(0,2)
 stamp.scale=Vector2((hero.distance_to(prey)*.85+105.)*1.35,76.)
 stamp.rotation=hero.direction_to(prey).angle()*.25
 stamp.z_index=int(minf(hero.y,prey.y))-12
 var mat=ShaderMaterial.new();mat.shader=load("res://scripts/han_basic_v6/ground.gdshader");mat.set_shader_parameter("phase",float(cycle*2+pass_id));stamp.material=mat
 b.add_child(stamp);ground_stamps.append({"at":now,"sprite":stamp})
func smooth_path(e):
 # One complete, immutable curve per cut. Its vertex count and normalized
 # width profile must not change as weapon samples arrive: even with a fixed
 # ellipse, a growing array re-normalized the middle and bent the bright line.
 var pts=PackedVector2Array();var times=[]
 var root:Vector2=e.origin
 var radius=float(e.radius)
 var scale_factor=1.10 if e.pass==0 else 1.27
 var sweep_duration=maxf(.001,float(e.sweep_seconds))
 var start_angle=2.40 if e.pass==0 else -2.25
 for i in 49:
  var progress=float(i)/48.
  var theta=start_angle+(-1. if e.pass==0 else 1.)*4.65*progress
  pts.append(root+Vector2(cos(theta),sin(theta)*.65)*radius*scale_factor)
  times.append(float(e.times[0])+sweep_duration*progress)
 return {"points":pts,"times":times}
func draw_volume():
 if battle==null or battle.effect_level>0:return
 if battle.effect_level>0:return
 var now=float(battle.elapsed)-delay_fx
 for e in history:
  if e.points.size()<3:continue
  var visible=e.duplicate();visible.points=PackedVector2Array();visible.times=[]
  for k in e.points.size():
   if float(e.times[k])<=now:
    visible.points.append(e.points[k]);visible.times.append(e.times[k])
  if visible.points.size()<3:continue
  var smooth=smooth_path(visible);var path:PackedVector2Array=smooth.points
  var verts=PackedVector2Array();var uv=PackedVector2Array();var colors=PackedColorArray();var indices=PackedInt32Array()
  var root:Vector2=e.origin
  const STEPS=12
  for i in path.size():
   var u=float(i)/float(path.size()-1);var age=now-float(smooth.times[i])
   var life=(1.-smoothstep(.09,.55+u*.16,age))*smoothstep(0.,.06,u)*(.35+.65*u) if age>=0. else 0.
   var radial=path[i]-root
   var broad=.57*pow(maxf(0.,sin(PI*u)),.45)+.15
   for j in STEPS+1:
    var v=float(j)/STEPS
    var flutter=sin(u*21.+now*6.+v*3.)*.018+sin(u*43.-now*8.)*.009
    var r=1.19-broad*(1.-v)+flutter+age*.025
    verts.append(root+radial*r-Vector2(0.,age*4.))
    uv.append(Vector2(u,v));colors.append(Color(1.,1.,1.,life*.86))
    if i>0 and j>0:
     var a=(i-1)*(STEPS+1)+j-1;var b=i*(STEPS+1)+j-1
     indices.append_array(PackedInt32Array([a,a+1,b+1,a,b+1,b]))
  RenderingServer.canvas_item_add_triangle_array(volume.get_canvas_item(),indices,verts,colors,uv)
func _draw():
 if battle==null or battle.effect_level==2:return
 if battle.effect_level>0:return
 var now=float(battle.elapsed)-delay_fx
 for e in history:
  if e.points.size()<3:continue
  var visible=e.duplicate();visible.points=PackedVector2Array();visible.times=[]
  for k in e.points.size():
   if float(e.times[k])<=now:
    visible.points.append(e.points[k]);visible.times.append(e.times[k])
  if visible.points.size()<3:continue
  var smooth=smooth_path(visible);var pts:PackedVector2Array=smooth.points
  # Soft blue atmosphere around the broad sheet; no bright outline enclosing the whole arc.
  for i in range(0,pts.size(),5):
   var u=float(i)/float(pts.size()-1);var age=now-float(smooth.times[i]);var life=1.-smoothstep(.06,.60+u*.1,age)
   if age<0.:continue
   var q=e.origin+(pts[i]-e.origin)*.91
   var span=Vector2(28.,23.)*(.6+.4*sin(PI*u))
   draw_texture_rect(soft,Rect2(q-span,span*2.),false,Color(.14,.54,1.,life*.055))
  for i in 12:
   var u=.12+float(i)/14.;var ix=mini(pts.size()-1,roundi(u*(pts.size()-1)))
   var age=now-float(smooth.times[ix]);var life=1.-smoothstep(.10,.46+float(i%4)*.04,age)
   if age<.02 or life<.01:continue
   var ray=(pts[ix]-Vector2(e.origin)).normalized();var tangent=ray.orthogonal()
   var q=pts[ix]+ray*(4.+age*(25.+i%3*12.))-Vector2(0,age*(12.+i%3*7.))
   var size=(1.3+i%3*.4)*life
   if i%3==0:
    draw_polyline(PackedVector2Array([q-tangent*size*2.,q+ray*size*2.,q+tangent*size*2.,q-ray*size,q-tangent*size*2.]),Color(.72,.95,1.,life*.75),.75,true)
   else:draw_line(q-tangent*size*2.,q+tangent*size,Color(.68,.94,1.,life*.8),maxf(.5,size*.6),true)
 now=float(battle.elapsed)
 for e in contacts:
  var t=now-float(e.at);var life=1.-smoothstep(.025,.28,t);var p:Vector2=e.p
  # Below 1% opacity the contact diamond becomes subpixel/degenerate.
  # Skip invisible tail geometry rather than feeding collapsed points to triangulation.
  if life>.01:
   draw_texture_rect(soft,Rect2(p-Vector2(31,29),Vector2(62,58)),false,Color(.18,.73,1.,.35*life))
   var direction=Vector2.from_angle(-.7 if e.pass==0 else .65)
   var n=direction.orthogonal();var extent=(18.+t*42.)*life
   draw_colored_polygon(PackedVector2Array([p-direction*extent,p+n*3.*life,p+direction*extent,p-n*3.*life]),Color(.9,1.,1.,life*.95))
  for i in 14:
   var angle=float(i)*2.39996+e.pass*.7;var d=Vector2(cos(angle),sin(angle)*.7)
   var q=p+d*(5.+t*(65.+float(i%4)*14.));var fade=1.-smoothstep(.07,.35+float(i%3)*.05,t)
   if fade>.01:draw_line(q-d*3.*fade,q+d*2.*fade,Color(.46,.91,1.,.75*fade),1.2,true)

func draw_stroke():
 if battle==null or battle.effect_level==2:return
 var now=float(battle.elapsed)
 for e in history:
  if e.points.is_empty():continue
  var opacity=stroke_opacity(e,now)
  if opacity<=0.:continue
  var smooth=smooth_path(e);var pts:PackedVector2Array=smooth.points
  var path=PackedVector2Array();var widths=PackedFloat32Array();var alphas=PackedFloat32Array()
  for i in pts.size():
   var u=float(i)/maxf(1.,pts.size()-1)
   var taper=pow(maxf(0.,sin(PI*u)),.4)
   var broad=.57*pow(maxf(0.,sin(PI*u)),.45)+.15
   path.append(Vector2(e.origin)+(pts[i]-Vector2(e.origin))*(1.19-broad*.72))
   widths.append(5.3*(.25+.75*taper));alphas.append(opacity*taper)
  # A single clear light edge with soft blue sides, rather than another cloud sheet.
  stroke_band(path,widths,alphas,Color(.20,.72,1.,.26),2.05)
  stroke_band(path,widths,alphas,Color(.66,.94,1.,.96),1.0)
  for i in path.size()-1:
   var alpha=minf(alphas[i],alphas[i+1])*.94
   if alpha>.01:stroke_canvas.draw_line(path[i],path[i+1],Color(.95,1.,1.,alpha),maxf(.5,minf(widths[i],widths[i+1])*.38),true)
func stroke_opacity(e,now:float)->float:
 var age=now-float(e.times[0]);var span=maxf(.001,float(e.sweep_seconds))
 if age<0.:return 0.
 # Same outline: pale lead-in -> strong cut -> short fade, never a slow curl.
 return lerpf(.12,1.,smoothstep(0.,maxf(.025,span*.65),age))*(1.-smoothstep(span,span+.10,age))
func stroke_band(points,widths,alphas,tint,factor):
 # Preserve polygon triangulation and blend order, submit one batch per band.
 var vertices=PackedVector2Array()
 var colors=PackedColorArray()
 var indices=PackedInt32Array()
 for i in points.size()-1:
  var axis=points[i].direction_to(points[i+1]);var n=axis.orthogonal()
  if axis.length_squared()<.5:continue
  for k in 6:
   var a=-1.+float(k)/3.;var z=a+1./3.
   var q=PackedVector2Array([points[i]+n*widths[i]*a*factor,points[i+1]+n*widths[i+1]*a*factor,points[i+1]+n*widths[i+1]*z*factor,points[i]+n*widths[i]*z*factor])
   var triangles=Geometry2D.triangulate_polygon(q)
   if triangles.is_empty():continue
   var first=vertices.size()
   vertices.append_array(q)
   for index in triangles:indices.append(first+index)
   for v in [Vector2(a,alphas[i]),Vector2(a,alphas[i+1]),Vector2(z,alphas[i+1]),Vector2(z,alphas[i])]:
    var c=tint;c.a*=pow(maxf(0.,1.-absf(v.x)),1.6)*v.y;colors.append(c)
 if not indices.is_empty():RenderingServer.canvas_item_add_triangle_array(stroke_canvas.get_canvas_item(),indices,vertices,colors)

func setup(owner,index:int):
 owner_ref=weakref(owner);hero_slot=index
func begin():
 prior_phase=-1.;hit1=false;hit2=false;cut_radius=0.
func clear():
 history.clear();contacts.clear();prior_phase=-1.;hit1=false;hit2=false;cut_radius=0.
 for g in ground_stamps:
  if is_instance_valid(g.sprite):g.sprite.queue_free()
 ground_stamps.clear()
 if is_instance_valid(volume):volume.queue_redraw()
 if is_instance_valid(stroke_canvas):stroke_canvas.queue_redraw()
 queue_redraw()
