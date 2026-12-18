extends RefCounted
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const Pose=preload("res://scripts/hunt_deer_approved_pose.gd")
const MID=preload("mid_stamp.gd").FRAMES
const FINAL=preload("final_stamp.gd").FRAMES

static func tier(b,e)->int:
 if b.story_encounter.is_empty() or e.victim!=1 or b.units[1].hp<=0:return 0
 match Catalog.prey_grade(int(b.story_encounter.number),e.id):
  "boss":return 2
  "strong":return 1
 return 0

static func pose(view,t:float,grade:int):
 # Finish before the actual charge so the native hit and recovery poses take over.
 var q=clampf(1.-t/(1.55 if grade==2 else 1.27),0.,1.)
 if q<=0. or q>=1.:return
 var sk:Skeleton3D=view.skeleton
 var track=FINAL if grade==2 else MID
 var f=track[roundi(q*120.)]
 var blend=smoothstep(0.,.12,q)*(1.-smoothstep(.88,.97,q))
 var names=["trunk","neck","head","tail"]
 var prev=[]
 for i in range(1,sk.get_bone_count()):prev.append(sk.get_bone_pose(i))
 sk.reset_bone_poses()
 Pose._pitch(sk,names[0],f[0],Vector3(0,f[3],f[4]))
 Pose._pitch(sk,names[1],f[1])
 Pose._pitch(sk,names[2],f[2])
 Pose._pitch(sk,names[3],-.34*f[0])
 for key in Pose.FEET:
  var idx=sk.find_bone(key)
  var rest=sk.get_bone_global_rest(idx)
  var goal=rest.origin
  if key.begins_with("front"):
   var lift=maxf(0.,-f[0])
   var shoulder=sk.get_bone_global_pose(sk.get_bone_parent(sk.get_bone_parent(idx))).origin
   var size=1.43 if grade==2 else 1.
   goal+=Vector3(0.,size*.54*lift,size*.14*lift)
   if lift>.01:goal.y=maxf(goal.y,shoulder.y-size*.30)
   Pose._set_hoof(sk,idx,rest,goal)
   Pose._pitch(sk,key,.97*lift)
  else:Pose._set_hoof(sk,idx,rest,goal)
 for i in range(1,sk.get_bone_count()):
  sk.set_bone_pose(i,prev[i-1].interpolate_with(sk.get_bone_pose(i),blend))
 sk.force_update_all_bone_transforms()
 view.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

var wave:ColorRect
var grade=0
var center:Vector2
var stamp:Vector2
var phase=-2.
var target:Vector2
var elapsed=0.
var detail=0

func reset():
 grade=0
 if is_instance_valid(wave):wave.hide()

func sync(cue,b,e):
 if cue.live:
  grade=tier(b,e)
  detail=b.effect_level
  if grade>0:
   if ring_indices.is_empty():prepare_rings()
   elapsed=cue.age
   center=cue.p
   target=cue.a.lerp(cue.p,.22)
   var prev=phase
   phase=(.265 if grade==2 else .217)-cue.t
   if phase<0. or prev<0.:stamp=center+center.direction_to(cue.a)*22.
 else:
  phase=(.265 if grade==2 else .217)-cue.t
 if grade!=2 or detail!=0 or cue.t>1.13 or cue.t<-.60:
  if is_instance_valid(wave):wave.hide()
  return
 if not is_instance_valid(wave):
  wave=ColorRect.new()
  wave.mouse_filter=Control.MOUSE_FILTER_IGNORE
  wave.material=ShaderMaterial.new()
  wave.material.shader=preload("boss_wave.gdshader")
  wave.z_as_relative=false
  wave.z_index=18
  b.add_child(wave)
 var inv=b.get_global_transform_with_canvas().affine_inverse()
 var bounds=inv*b.get_viewport_rect()
 wave.position=bounds.position
 wave.size=bounds.size
 wave.material.set_shader_parameter("failed",b._parry_feedback_enabled() and not cue.live and not cue.ok)
 wave.material.set_shader_parameter("time_left",cue.t)
 wave.material.set_shader_parameter("origin",(target-bounds.position)/bounds.size)
 wave.material.set_shader_parameter("extent",bounds.size)
 wave.show()

var particles=preload("res://scripts/combat_particle_batch.gd").new()
func draw_floor(cue):
 if grade==0:return
 var layer=cue.ground
 var scale=1.52 if grade==2 else 1.
 var t=cue.t
 var energy=smoothstep(.02,.4,elapsed)*(1.-smoothstep(.0,.30,-t))
 if t>0. and t<1.15:
  var k=(1.-smoothstep(.12,1.15,t))*energy
  var radius=Vector2(91.,37.)*scale
  layer.draw_texture_rect(cue.glow,Rect2(center-radius,radius*2.),false,Color(.19,1.,.73,.57*k))
  for j in (20 if detail==0 else 12):
   var a=j*2.4
   var v=Vector2(cos(a),sin(a)*.44)
   var f=fposmod(elapsed*1.48+j*.618,1.)
   var spot=center+v*scale*(41.+(1.-f)*89.)
   particles.ray(spot,spot-v*(6.+f*15.),Color(.72,1.,.88,k*sin(PI*f)*.86),1.7)
  particles.flush(layer,cue.glow)
 burst(layer,cue.glow,stamp,phase,scale*.70)
 burst(layer,cue.glow,target,-t,scale)

func burst(layer,texture,at,age,size):
 if age<0. or age>.61:return
 var f=age/.61
 var r=16.+size*146.*(1.-pow(1.-f,3.))
 var fade=pow(1.-f,1.6)
 layer.draw_set_transform(at,0.,Vector2(1.,.44))
 draw_rings(layer,r,size,fade)
 layer.draw_set_transform(Vector2.ZERO)
 for j in (26 if detail==0 else 17):
  var a=j*2.4
  var v=Vector2(cos(a),sin(a)*.45)
  var k=fposmod(j*.382,1.)
  var p=at+v*(r*(.48+.58*k))
  var radius=Vector2(20,13)*size*(.62+f+k*.5)
  particles.halo(p,radius,Color(.96,.78,.51,.86*fade))
  # Keep both pressure rings and the dust, thin only overlapping chips.
  if j%2==1 or fade<.15:continue
  var lift=sin(PI*f)*(16.+k*42.)*size
  var stone=p-Vector2(0,lift)
  var side=Vector2.from_angle(a+f*5.)*(2.+k*3.)*size*fade
  if side.length()<.4:continue
  var normal=side.orthogonal()
  particles.quad(stone-side,stone+normal,stone+side,stone-normal*.65,Color(.34,.19,.10,fade))
  particles.ray(stone-side,stone-normal*.65,Color(1.,.82,.43,fade),1.25)
 particles.flush(layer,texture)

# Both broken rings share topology across the stomp and contact bursts.
# Bake angles during the warning, preserving the original arc painter order.
var ring_axes:=PackedVector2Array()
var ring_offsets:=PackedVector2Array()
var ring_edges:=PackedVector2Array()
var ring_ink:=PackedColorArray()
var ring_indices:=PackedInt32Array()

func prepare_rings()->void:
 for j in 13:
  var angle:=j*TAU/13.
  var variation:=1.+sin(j*5.)*.045
  for core in [false,true]:
   var start:=angle+(.024 if core else .013)
   var end:=angle+(.46 if core else .47)
   var width:=1.8 if core else 8.
   var ink:=Color(.82,1.,.87,.98) if core else Color(.06,.48,.38,.48)
   for i in 10:
    var axis:=Vector2.from_angle(lerpf(start,end,i/9.))
    var base:=ring_axes.size()
    for k in 4:
     ring_axes.append(axis*variation)
     ring_offsets.append(axis*(-width if k<2 else width))
     ring_edges.append(axis*(-.55 if k==0 or k==2 else .55))
     ring_ink.append(ink if k==1 or k==2 else Color(ink,0.))
    if i==0:continue
    for k in 3:
     var v:=base+k
     ring_indices.append_array(PackedInt32Array([v-4,v-3,v,v,v-3,v+1]))

func draw_rings(layer:CanvasItem,r:float,size:float,fade:float)->void:
 var points:=PackedVector2Array()
 points.resize(ring_axes.size())
 var colors:=ring_ink.duplicate()
 for i in points.size():
  points[i]=ring_axes[i]*r+ring_offsets[i]*size+ring_edges[i]
  colors[i].a*=fade
 RenderingServer.canvas_item_add_triangle_array(layer.get_canvas_item(),ring_indices,points,colors)
