extends Node2D
const Trail=preload("res://scripts/han_hunt_motion/basic_trail.gd")
const Tempo18=preload("res://scripts/han137/tempo.gd")
const Han=preload("res://battlefield_reset/han_motion/han_motion_viewer.gd")
## Approved v6 option 2. Driven after the squad base pose, before V3 retargeting.
## Each caster owns its samples, flags and simulation-clock ground remnants.
var hero_slot:int
var owner_ref:WeakRef
var battle:
 get:return owner_ref.get_ref() if owner_ref!=null else null
const mode=2
const VISUAL_SCALE=2.0/3.0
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
const delay_fx=0.10
var ground_stamps=[]
var spare_marks:Array[Sprite2D]=[]
const GROUND=preload("res://scripts/han_basic_v6/ground.gdshader")
func _take_mark()->Sprite2D:
 if not spare_marks.is_empty():return spare_marks.pop_back()
 return _new_mark()
func _new_mark()->Sprite2D:
 var stamp:=Sprite2D.new()
 stamp.texture=blank
 var mat:=ShaderMaterial.new()
 mat.shader=GROUND
 stamp.material=mat
 battle.add_child(stamp)
 return stamp
func _release_mark(stamp:Sprite2D):
 stamp.hide()
 if spare_marks.size()<6:spare_marks.append(stamp)
 else:stamp.queue_free()

var blank:Texture2D
var stats={"first":0,"second":0,"reverse_pose_samples":0}
func _ready():
 z_index=595
 flare=Node2D.new();add_child(flare);flare.z_index=2;flare.hide()
 band=ColorRect.new();band.mouse_filter=Control.MOUSE_FILTER_IGNORE;band.position=Vector2(0,-100);band.size=Vector2(660,200);flare.add_child(band)
 var frostmat=ShaderMaterial.new();frostmat.shader=load("res://scripts/han137/frost.gdshader");frostmat.set_shader_parameter("frost",true);band.material=frostmat
 crystals=preload("res://scripts/han137/ice.gd").new();flare.add_child(crystals)
 var add=CanvasItemMaterial.new();add.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD;flare.material=add
 var im=Image.create(64,64,false,Image.FORMAT_RGBA8)
 for y in 64:
  for x in 64:
   var r=Vector2((x-31.5)/31.5,(y-31.5)/31.5).length()
   im.set_pixel(x,y,Color(1,1,1,pow(maxf(0,1.-r*r),3.)))
 soft=ImageTexture.create_from_image(im)
 var pixel=Image.create(1,1,false,Image.FORMAT_RGBA8);pixel.fill(Color.WHITE);blank=ImageTexture.create_from_image(pixel)
 volume=Node2D.new();add_child(volume)
 var mat=ShaderMaterial.new();mat.shader=load("res://scripts/han137/crescent.gdshader");volume.material=mat
 volume.draw.connect(draw_volume)
 stroke_canvas=Node2D.new();stroke_canvas.z_index=1;add_child(stroke_canvas);stroke_canvas.draw.connect(draw_stroke)
func sample():
 if battle==null:return
 if battle.units[hero_slot].move!="skill":flare.hide()
 var b=battle;var u=b.units[hero_slot];var now=float(b.elapsed)
 for i in range(ground_stamps.size()-1,-1,-1):
  var g=ground_stamps[i];var age=now-float(g.at)
  if age>=1.65+delay_fx:
   _release_mark(g.sprite);ground_stamps.remove_at(i)
  else:
   g.sprite.visible=b.effect_level==0 and age>delay_fx
   g.sprite.material.set_shader_parameter("age",age-delay_fx)
 if not solo:b.story_han_trail.hide()
 var phase=Tempo18.sample(u.age) if u.move=="attack" and u.hp>0 else -1.
 if b.ended or u.hp<=0:
  clear();return
 if phase>=0. and (prior_phase<0. or phase<prior_phase):
  cycle+=1;hit1=false;hit2=false
  cut_radius=0.
 if phase>=.333 and not hit1:
  hit1=true;contact(now,0);stats.first+=1
  b.story_contact_audio.emit("res070_han_first",3)
 if phase>=.889 and not hit2:
  hit2=true;contact(now,1);stats.second+=1
  b.story_contact_audio.emit("res070_han_second",3)
 prior_phase=phase
 while not history.is_empty() and now-float(history[0].born)>1.25:history.pop_front()
 while not contacts.is_empty() and now-float(contacts[0].at)>.55:contacts.pop_front()
 var active:bool=phase>=0. or not history.is_empty() or not contacts.is_empty()
 var redraw:=active or had_art
 had_art=active
 if not redraw:return
 volume.material.set_shader_parameter("flow_clock",now)
 volume.queue_redraw();stroke_canvas.queue_redraw();queue_redraw()
var had_art:=false
func contact(now,pass_id):
 if battle.effect_level==2:return
 var b=battle;var target=int(b.units[hero_slot].victim)
 if target<b.ally_slots:return
 var p:Vector2=b._combat_shoulder(b.units[target],.76)
 contacts.append({"at":now,"p":p,"feet":b.units[target].feet,"pass":pass_id})
 if b.effect_level>0:return
 var stamp:=_take_mark()
 var hero:Vector2=b.units[hero_slot].feet;var prey:Vector2=b.units[target].feet
 stamp.position=hero.lerp(prey,.58)+hero.direction_to(prey)*22.+Vector2(0,2)
 stamp.scale=Vector2((hero.distance_to(prey)*.85+105.)*1.35,76.)*VISUAL_SCALE
 stamp.rotation=hero.direction_to(prey).angle()*.25
 stamp.z_index=0 if solo else int(minf(hero.y,prey.y))-12
 stamp.material.set_shader_parameter("phase",float(cycle*2+pass_id))
 stamp.material.set_shader_parameter("age",0.)
 stamp.show()
 ground_stamps.append({"at":now,"sprite":stamp})
func track_swing(adapter,project:Callable,last:float,age:float,rate:float):
 # Resample the animated blade on fast swings even when render frames are sparse.
 var steps:=clampi(ceili((age-last)*90.),1,10)
 for k in range(1,steps+1):
  var at:=lerpf(last,age,float(k)/steps)
  var phase:float=Tempo18.sample(at)
  if k<steps:
   if phase<.18 or phase>.98 or (phase>.41 and phase<.73):continue
  adapter.player.seek(phase,true)
  adapter.rig.force_update_all_bone_transforms()
  var blade=adapter.blade_transform()
  track(phase,project.call((blade*Han.APPROVED_BLADE_TIP)),project.call((blade*Han.APPROVED_BLADE_EDGE)),battle.elapsed-(age-at)/rate)
func track(t,tip,edge,now):
 var alt=battle.units[0].get("pattern",0)==1
 var p=0 if t<.56 else 1
 var start=[.183,.740][p];var stop=[.403,.972][p]
 if t<start or t>stop:return
 var key=cycle*2+p
 if not history.is_empty() and history[-1].key==key and history[-1].times[-1]==now:return
 if history.is_empty() or history[-1].key!=key:
  history.append({"alt":alt,"key":key,"points":PackedVector2Array(),"edges":PackedVector2Array(),"times":[],"born":now,"pass":p,"origin":battle._combat_shoulder(battle.units[0],.66),"speed":battle._action_rate(battle.units[hero_slot]),"sweep_seconds":stop-start})
 var e=history[-1]
 e.points.append(tip);e.edges.append(edge);e.times.append(now)
# The trail grows only at its tip. Once the second cut has bloomed its path is static.
func smooth_path(e, count:int=-1):
 if count<0:count=e.points.size()
 var time_key=0.
 if e.pass==1 and not e.alt:time_key=minf(battle.elapsed,e.times[count-1]+.068)
 # The delayed mist uses a shorter prefix while the bright edge grows.
 # Keep both results, bounded to two entries per cut.
 var slot:="edge_path" if count==e.points.size() else "mist_path"
 var cached:Dictionary=e.get(slot,{})
 if cached.get("count",-1)==count and cached.time==time_key:return cached
 var pts=PackedVector2Array();var times=[];var bases=PackedVector2Array()
 for i in count-1:
  var a=maxi(0,i-1);var z=mini(count-1,i+2)
  for j in 2:
   var f=j*.5
   pts.append(e.points[i].cubic_interpolate(e.points[i+1],e.points[a],e.points[z],f))
   bases.append(e.edges[i].cubic_interpolate(e.edges[i+1],e.edges[a],e.edges[z],f))
   times.append(lerpf(e.times[i],e.times[i+1],f))
 pts.append(e.points[count-1]);bases.append(e.edges[count-1]);times.append(e.times[count-1])
 if e.pass==1 and not e.alt:
  for i in pts.size():
   var u=clampf((times[i]-e.times[0])*e.speed/e.sweep_seconds,0.,1.)
   var angle=lerpf(1.41,-1.91,u)
   var normal=Vector2(cos(angle)*.52,sin(angle)).normalized()
   var arc=e.origin+Vector2(82.*cos(angle),34.*sin(angle)-7.*u)
   var bloom=smoothstep(0.,.068,battle.elapsed-times[i])
   pts[i]=pts[i].lerp(arc,bloom*.7)
   bases[i]=pts[i]-normal*13.5
 e[slot]={"points":pts,"times":times,"bases":bases,"count":count,"time":time_key}
 return e[slot]

func draw_volume():
 if battle==null or battle.effect_level>0:return
 var now=float(battle.elapsed)-delay_fx
 for e in history:
  if e.points.size()<3 or now-float(e.times[-1])>=.71:continue
  if e.times[2]>now:continue
  var smooth=smooth_path(e,e.times.bsearch(now,false));var path:PackedVector2Array=smooth.points
  var verts:=PackedVector2Array();var colors:=PackedColorArray()
  const STEPS=5
  var grid:=ribbon_grid(path.size(),STEPS+1)
  verts.resize(path.size()*(STEPS+1));colors.resize(verts.size())
  for i in path.size():
   var u=float(i)/float(path.size()-1);var age=now-float(smooth.times[i])
   var life=(1.-smoothstep(.09,.55+u*.16,age))*smoothstep(0.,.06,u)*(.35+.65*u) if age>=0. else 0.
   var radial=path[i]-smooth.bases[i]

   var broad=.57*pow(maxf(0.,sin(PI*u)),.45)+.15
   var drift=sin(u*43.-now*8.)*.009
   for j in STEPS+1:
    var v=float(j)/STEPS
    var flutter=sin(u*21.+now*6.+v*3.)*.018+drift
    var r=1.19-broad*(1.-v)+flutter+age*.025
    var slot:=i*(STEPS+1)+j
    verts[slot]=path[i]+radial*((r-.93)*3.5)-Vector2(0.,age*4.)
    colors[slot]=Color(1.,1.,1.,life*.98)
  RenderingServer.canvas_item_add_triangle_array(volume.get_canvas_item(),grid.indices,verts,colors,grid.uv)
func _draw():
 if battle==null or battle.effect_level==2:return
 var now=float(battle.elapsed)-delay_fx
 for e in history:
  if e.points.size()<3 or now-float(e.times[-1])>=.71:continue
  if e.times[2]>now:continue
  var smooth=smooth_path(e);var pts:PackedVector2Array=smooth.points
  # Soft blue atmosphere around the broad sheet; no bright outline enclosing the whole arc.
  for i in range(0,pts.size(),3):
   var u=float(i)/float(pts.size()-1);var age=now-float(smooth.times[i]);var life=1.-smoothstep(.06,.60+u*.1,age)
   if age<0.:continue
   var q=e.origin+(pts[i]-e.origin)*.91
   var span=Vector2(28.,23.)*VISUAL_SCALE*(.6+.4*sin(PI*u))
   draw_texture_rect(soft,Rect2(q-span,span*2.),false,Color(.14,.54,1.,life*.055))
  var batch := preload("res://scripts/combat_stroke_batch.gd").new()
  for i in 12:
   var u=.12+float(i)/14.;var ix=mini(pts.size()-1,roundi(u*(pts.size()-1)))
   var age=now-float(smooth.times[ix]);var life=1.-smoothstep(.10,.46+float(i%4)*.04,age)
   if age<.02 or life<.01:continue
   var ray=(pts[ix]-Vector2(e.origin)).normalized();var tangent=ray.orthogonal()
   var q=pts[ix]+ray*(4.+age*(25.+i%3*12.))-Vector2(0,age*(12.+i%3*7.))
   var size=(1.3+i%3*.4)*life*VISUAL_SCALE
   if i%3==0:
    batch.stroke(PackedVector2Array([q-tangent*size*2.,q+ray*size*2.,q+tangent*size*2.,q-ray*size,q-tangent*size*2.]),.75,Color(.72,.95,1.,life*.75))
   else:batch.stroke(PackedVector2Array([q-tangent*size*2.,q+tangent*size]),maxf(.5,size*.6),Color(.68,.94,1.,life*.8))
  batch.submit(self)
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
  var batch := preload("res://scripts/combat_stroke_batch.gd").new()
  for i in 14:
   var angle=float(i)*2.39996+e.pass*.7;var d=Vector2(cos(angle),sin(angle)*.7)
   var q=p+d*(5.+t*(65.+float(i%4)*14.));var fade=1.-smoothstep(.07,.35+float(i%3)*.05,t)
   if fade>.01:batch.stroke(PackedVector2Array([q-d*3.*fade,q+d*2.*fade]),1.2,Color(.46,.91,1.,.75*fade))
  batch.submit(self)

func draw_stroke():
 if battle==null or battle.effect_level==2:return
 var now=float(battle.elapsed)
 for e in history:
  if e.points.size()<2:continue
  var center_alpha=stroke_opacity(e,now)
  if center_alpha<=0.:continue
  var smooth=smooth_path(e);var pts:PackedVector2Array=smooth.points
  if not smooth.has("path"):
   var centers:=PackedVector2Array()
   var radii:=PackedFloat32Array()
   var gains:=PackedFloat32Array()
   for i in pts.size():
    var taper=pow(maxf(0.,sin(PI*clampf((smooth.times[i]-e.times[0])/e.sweep_seconds,0.,1.))),.45)
    centers.append(pts[i].lerp(smooth.bases[i],.10))
    radii.append(5.3*VISUAL_SCALE*(.25+.75*taper))
    gains.append(taper)
   smooth.path=centers
   smooth.widths=radii
   smooth.alphas=gains
  var path:PackedVector2Array=smooth.path
  var widths:PackedFloat32Array=smooth.widths
  var alphas:PackedFloat32Array=smooth.alphas
  # A single clear light edge with soft blue sides, rather than another cloud sheet.
  stroke_band(path,widths,alphas,Color(.20,.72,1.,.26),2.05,e,now)
  stroke_band(path,widths,alphas,Color(.66,.94,1.,.96),1.0,e,now)
  # Submit all tapered segments together, retaining per-segment fade and width.
  var batch := preload("res://scripts/combat_stroke_batch.gd").new()
  for i in path.size()-1:
   var alpha=minf(alphas[i],alphas[i+1])*.94*center_alpha
   if alpha>.01:batch.stroke(PackedVector2Array([path[i],path[i+1]]),maxf(.5,minf(widths[i],widths[i+1])*.38),Color(.95,1.,1.,alpha))
  batch.submit(stroke_canvas)
func stroke_opacity(e,now:float,edge:float=0.)->float:
 var age=now-float(e.times[0]);var span=maxf(.001,float(e.sweep_seconds))
 if age<0.:return 0.
 # Dissolve across the width: pale outside first, bright center last.
 # Geometry stays fixed; only each band's opacity changes.
 var distance=clampf(edge,0.,1.)
 var fade_start=span+lerpf(.08,0.,distance)
 var fade_end=span+lerpf(.18,.055,distance)
 return lerpf(.12,1.,smoothstep(0.,maxf(.025,span*.65),age))*(1.-smoothstep(fade_start,fade_end,age))
# Topology is immutable across frames. Keep separate winding for fog and blade.
static var ribbon_grids:Dictionary={}
static func ribbon_grid(rows:int,cols:int)->Dictionary:
 var key:=Vector2i(rows,cols)
 if ribbon_grids.has(key):return ribbon_grids[key]
 var indices:=PackedInt32Array()
 var uv:=PackedVector2Array()
 for i in rows:
  for j in cols:
   if cols==6:uv.append(Vector2(float(i)/maxi(1,rows-1),float(j)/5.))
   if not i or not j:continue
   var v:=i*cols+j
   if cols==6:indices.append_array(PackedInt32Array([v-7,v-6,v,v-7,v,v-1]))
   else:indices.append_array(PackedInt32Array([v-8,v-1,v,v-8,v,v-7]))
 var grid:={"indices":indices,"uv":uv}
 if rows<=128:ribbon_grids[key]=grid
 return grid

func stroke_band(points,widths,alphas,tint,factor,e,now):
 var vertices=PackedVector2Array()
 var colors=PackedColorArray()
 var indices:PackedInt32Array=ribbon_grid(points.size(),7).indices
 vertices.resize(points.size()*7);colors.resize(vertices.size())
 # These seven dissolve weights are shared by every row of the ribbon.
 var weights:=PackedFloat32Array()
 for k in 7:
  var edge=absf(-1.+float(k)/3.)
  weights.append(pow(1.-edge,1.6)*stroke_opacity(e,now,edge*factor))
 for i in points.size():
  var axis=points[maxi(0,i-1)].direction_to(points[mini(i+1,points.size()-1)])
  var n=axis.orthogonal()
  for k in 7:
   var a=-1.+float(k)/3.
   var c=tint
   c.a*=weights[k]*alphas[i]
   colors[i*7+k]=c
   vertices[i*7+k]=points[i]+n*widths[i]*a*factor
 if not indices.is_empty():RenderingServer.canvas_item_add_triangle_array(stroke_canvas.get_canvas_item(),indices,vertices,colors)

var solo:=false
func setup(owner,index:int,is_solo:=false):
 solo=is_solo
 owner_ref=weakref(owner);hero_slot=index
func begin():
 prior_phase=-1.;hit1=false;hit2=false;cut_radius=0.
func clear():
 if is_instance_valid(flare):flare.hide()
 history.clear();contacts.clear();prior_phase=-1.;hit1=false;hit2=false;cut_radius=0.
 for g in ground_stamps:
  if is_instance_valid(g.sprite):_release_mark(g.sprite)
 ground_stamps.clear()
 if is_instance_valid(volume):volume.queue_redraw()
 if is_instance_valid(stroke_canvas):stroke_canvas.queue_redraw()
 queue_redraw()


var flare
var band
var crystals
func flash(t,home,target,tip):
 var frame=t*60.
 flare.visible=frame>=66. and frame<=106.
 if not flare.visible:return
 var start=home-Vector2(0,37)
 var end=start.lerp(target-Vector2(0,36),2.03)
 flare.position=start
 flare.rotation=start.direction_to(end).angle()
 var k=start.distance_to(end)/660.
 flare.scale=Vector2(k,k*1.10)
 band.material.set_shader_parameter("frame",frame)
 crystals.frame=frame;crystals.queue_redraw()

func prepare_contacts()->void:
 if blank==null or battle==null:return
 while spare_marks.size()<2:_release_mark(_new_mark())
