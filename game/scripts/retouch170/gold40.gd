extends "res://scripts/saebom83/warp.gd"
var frame35=0
var poses35=preload("res://scripts/retouch170/poses40.json").data
# Resolve the rig once. The clip uses the same bone names in every frame.
var joint_ids:=PackedInt32Array()
var joint_keys:=PackedStringArray()
var rest_rotations:Array[Quaternion]=[]
var hips:=-1
var hip_rest:=Transform3D.IDENTITY
var skeleton_id:=0
func bind_pose(rig:Skeleton3D)->void:
 if rig.get_instance_id()==skeleton_id:return
 skeleton_id=rig.get_instance_id()
 joint_ids.clear();joint_keys.clear();rest_rotations.clear();hips=-1
 for k in poses35[0]:
  if k=="pos":continue
  var j:=rig.find_bone(k)
  if j<0:continue
  var base:=rig.get_bone_rest(j)
  joint_ids.append(j);joint_keys.append(k)
  rest_rotations.append(base.basis.get_rotation_quaternion())
  if k=="Hips":hips=j;hip_rest=base
func pose35():
 var adapter=battle.campaign_saebom.v3_adapter
 var rig:Skeleton3D=adapter.rig
 bind_pose(rig)
 var row=poses35[mini(126,frame35*2)]
 for i in joint_ids.size():
  var q:Array=row[joint_keys[i]]
  rig.set_bone_pose_rotation(joint_ids[i],rest_rotations[i]*Quaternion(q[0],-q[2],q[1],q[3]).normalized())
 if hips>=0:rig.set_bone_pose_position(hips,hip_rest*Vector3(row.pos[0],-row.pos[2],row.pos[1]))
 rig.force_update_all_bone_transforms()
 adapter.blade.get_parent().on_skeleton_update()
 adapter.donor.view.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
func update():
 var f=float(frame35)
 var axis=home.direction_to(prey)
 var far=prey+axis*82.
 var near=home+axis*39.
 current_ground=home+axis*(21.*smoothstep(5.,14.,f)+18.*smoothstep(15.,25.,f)-8.*smoothstep(26.,39.,f))
 if f>=39.:current_ground=(near-axis*8.).lerp(far,smoothstep(0.,1.,pow(clampf((f-39.)/6.,0.,1.),1.47)))
 if f>=45.:current_ground=far+axis*9.*(1.-pow(1.-clampf((f-45.)/4.,0.,1.),2.))
 if f>=50.:
  var phase=[0.,.015,.088,.265,.605,.909,1.][clampi(int(f)-50,0,6)]
  current_ground=(far+axis*9.).lerp(home,phase)
 if f>=56.:current_ground=home-axis*10.*sin(PI*clampf((f-56.)/6.,0.,1.))*(1.-smoothstep(56.,62.,f))

 var view=battle.units[2].actor.preview
 view.position=current_ground
 view.z_index=int(current_ground.y)
 view.display.visible=true
 last_age=battle.units[2].age
# Four layers follow the same 40 segments. Preserve the original per-segment
# normals and taper cutoff while submitting the layers in painter order.
const LAYERS=[[2.85,Color(1,.47,.024,.24)],[1.32,Color(1,.58,.02,.62)],[.72,Color(1,.86,.28,.9)],[.23,Color(1,1,.93,1)]]
const Ribbon=preload("res://scripts/combat_retouch_00125/ribbon.gd")
static var slash_uv:=PackedVector2Array()
static var strip_cells:Array[PackedInt32Array]=[]

static func _static_init():
 for segment in 160:
  var j:=segment*6
  for k in 3:
   var coord:=Vector2(.5+(k-1.)*3./7.,.5)
   slash_uv.append(coord)
   slash_uv.append(coord)
  strip_cells.append(PackedInt32Array([j,j+1,j+3,j,j+3,j+2,j+2,j+3,j+5,j+2,j+5,j+4]))

func draw_layers(points:PackedVector2Array,widths:PackedFloat32Array,alphas:PackedFloat32Array):
 var verts:=PackedVector2Array()
 verts.resize(960)
 var offset:=0
 var colors:=PackedColorArray()
 colors.resize(960)
 var cells:=PackedInt32Array()
 var normals:=PackedVector2Array()
 var lengths:=PackedFloat32Array()
 for i in 40:
  var d:=points[i+1]-points[i]
  var dist:=d.length()
  lengths.append(dist)
  normals.append(d.orthogonal()/dist if dist>=.01 else Vector2.ZERO)
 var sizes:=PackedFloat32Array()
 sizes.resize(41)
 for layer in LAYERS:
  var ink:Color=layer[1]
  for i in 41:sizes[i]=widths[i]*layer[0]
  for i in 40:
   if lengths[i]<.01 or (alphas[i]<=0. and alphas[i+1]<=0.):continue
   var left:=lengths[i]*absf(sizes[i])/3.>=.0001
   var right:=lengths[i]*absf(sizes[i+1])/3.>=.0001
   if not left and not right:continue
   var a:=points[i]
   var b:=points[i+1]
   var wa:=normals[i]*sizes[i]
   var wb:=normals[i]*sizes[i+1]
   var ca:=Color(ink,ink.a*alphas[i])
   var cb:=Color(ink,ink.a*alphas[i+1])
   var j:=offset
   if left and right:cells.append_array(strip_cells[j/6])
   elif left:cells.append_array(PackedInt32Array([j,j+3,j+2,j+2,j+5,j+4]))
   else:cells.append_array(PackedInt32Array([j,j+1,j+3,j+2,j+3,j+5]))
   verts[j]=a-wa;verts[j+1]=b-wb;verts[j+2]=a;verts[j+3]=b;verts[j+4]=a+wa;verts[j+5]=b+wb
   colors[j]=ca;colors[j+1]=cb;colors[j+2]=ca;colors[j+3]=cb;colors[j+4]=ca;colors[j+5]=cb
   offset+=6
 verts.resize(offset);colors.resize(offset)
 if not cells.is_empty():
  RenderingServer.canvas_item_add_triangle_array(fx_canvas.get_canvas_item(),cells,verts,colors,slash_uv.slice(0,verts.size()),PackedInt32Array(),PackedFloat32Array(),Ribbon.prepare(6).get_rid())

func slash(a,b,bow,w,age,span,ttl):
 if age<0 or age>ttl:return
 var p=PackedVector2Array();var widths=PackedFloat32Array();var al=PackedFloat32Array()
 var reach=clampf((age+.42)/span,0.,1.)
 for j in 41:
  var u=j*.025*reach
  var l=sin(u*PI)
  var v=clampf((age-u*span)/(ttl-span),0.,1.)
  p.append(a.lerp(b,u)+bow*l)
  widths.append(w*1.52*pow(maxf(l,0.),.64)*(1.-v*.66))
  al.append((1.-smoothstep(.06,.99,v))*smoothstep(0.,.09,l))
 draw_layers(p,widths,al)
 var tip=p[-1]
 gleam(tip,Vector2(w*2,w*1.5),Color(1,.81,.22,.53*(1.-smoothstep(span,span+3.,age))))
var particles=preload("res://scripts/combat_particle_batch.gd").new()
func burst(c,age,g):
 if age<0 or age>14:return
 var t=age/14.
 var k=1.-pow(1.-t,4.)
 gleam(c,Vector2(58,53)*g,Color(1,.52,.04,.78*pow(1.-t,5.)))
 gleam(c,Vector2(22,21)*g,Color(1,1,.87,.95*pow(1.-t,7.)))
 for i in 28:
  var dir=Vector2.from_angle(i*2.399+.4)*Vector2(1,.81)
  var end=c+dir*g*(19.+(i*19)%49)*k+Vector2(0,t*t*15)
  var length=g*(6.+i%10)*(1.-t)
  particles.ray(end-dir*length,end,Color(1,.75+.05*(i%5),.37,1.-t),(.85+i%3*.44)*(1.-t))
  particles.halo(end,Vector2(3,3),Color(1,.72,.09,.48*(1.-t)))
 particles.flush(fx_canvas,soft_tex)
func motion():
 fx_canvas=battle.paint;fx_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
 var f=float(frame35)
 var axis=home.direction_to(prey);var n=axis.orthogonal()
 var a=home-Vector2(0,39);var c=prey-Vector2(0,32);var far=c+axis*83.
 for i in 2:
  var sign35=1.-i*2.
  var age=f-[9.,19.][i]
  var h=a+axis*(17.+i*17.)
  var d=Vector2(1.,sign35*.78).normalized()
  slash(h-Vector2(18,49)*sign35,h+Vector2(18,49)*sign35,axis*64.,14.,age,3.,8.)
  slash(h+axis*32.,c,-n*sign35*21.,8.,age-1.,3.,8.)
  slash(c-d*63.*sign35,c+d*63.*sign35,Vector2(0,-7),12.,age-3.,2.,17.)
  burst(c,age-4.,.75)
 if f>=27. and f<41.:
  var u=(f-27.)/14.
  var center=a+axis*46.
  gleam(center,Vector2(40,35),Color(1,.71,.04,.52*u))
  for i in 18:
   var ray=Vector2.from_angle(i*2.4)
   var v=fposmod(u+i*.19,1.)
   var dotpos=center+ray*(1.-v*v)*49.
   particles.halo(dotpos,Vector2(4,4),Color(1,.86,.23,sin(PI*v)*u))
   particles.ray(dotpos,dotpos+ray*v*6.,Color(1,.92,.42,sin(PI*v)*u),1.)
  particles.flush(fx_canvas,soft_tex)
 slash(a+axis*25.,far,-n*5.,15.,f-40.,5.,11.)
 burst(c,f-44.,.86)
 slash(far+axis*12.,a,n*6.,19.,f-51.,5.,11.)
 slash(c-axis*98.,c+axis*105.,Vector2.ZERO,12.,f-53.,2.,10.)
 burst(c,f-55.,1.47)
func ground_effect(layer:Node2D):
 var f=float(frame35)
 var old=fx_canvas;fx_canvas=layer
 var axis=home.direction_to(prey)
 for j in 2:
  var age=f-[40.,51.][j]
  if age<0:continue
  var a=home+axis*25.;var b=prey+axis*83.
  for k in 35:
   var u=k/34.
   if age<u*5.:continue
   var p=a.lerp(b,u if j==0 else 1.-u)+axis.orthogonal()*sin(k*4.)*2.
   var energy=sin(u*PI)*(1.-smoothstep(3.,19.,age-u*5.))*(1.-smoothstep(58.,62.,f))
   gleam(p,Vector2(13,6),Color(.24,.075,.01,.32*energy))
   gleam(p,Vector2(7,4),Color(1,.54,.02,.42*energy))
 fx_canvas=old
