extends RefCounted
## Visual retargeting leaves the combatant's root and strike clocks unchanged.
const DATA := preload("res://assets/animals/deer-motion/poses.json")
const FEET := ["front_foot.L","front_foot.R","hind_foot.L","hind_foot.R"]
const UPPER := ["trunk","neck","head"]
const HEAVY_BONES := ["trunk","neck","head","tail","front_upper.R","front_shin.R","front_foot.R","hind_upper.R","hind_shin.R","hind_foot.R","front_upper.L","front_shin.L","front_foot.L","hind_upper.L","hind_shin.L","hind_foot.L"]
const WALK_STANCE := [[30.,14.],[8.,34.],[20.,9.],[0.,24.]]
const RUN_STANCE := [[0.,7.],[30.,39.],[16.,23.],[21.,27.]]
const FOREST_WALK_LIFTOFF := [.28, .78, .02, .52]
const FOREST_BACKSTEP_LIFTOFF := [.05, .55, .26, .76]
const FOREST_STANCE := .67
const FOREST_WALK_STRIDE := .42
const FOREST_BACKSTEP_STRIDE := .30
const FOREST_HEADBUTT_IMPACT := .41
static var poses: Dictionary = DATA.data

static func forest_stride(backward: bool) -> float:
 return -FOREST_BACKSTEP_STRIDE if backward else FOREST_WALK_STRIDE

static func forest_walk(rig: Skeleton3D, phase: float, backward: bool, weight: float) -> void:
 rig.reset_bone_poses()
 var pitch := sin(TAU * phase * 2.0)
 # Leave a little bend even at the ends of a stride, where a straight leg
 # would otherwise switch abruptly between a locked and a bent joint.
 _pitch(rig, "trunk", pitch * .010 * weight, Vector3.UP * (-.033 + pitch * .004) * weight)
 _pitch(rig, "neck", -pitch * .034 * weight)
 _forest_hooves(rig, phase, backward, weight, false)

static func forest_retreat_steps(rig: Skeleton3D, phase: float, weight: float) -> void:
 _forest_hooves(rig, phase, true, weight, true)

static func _forest_hooves(rig: Skeleton3D, phase: float, backward: bool, weight: float, from_clip: bool) -> void:
 var liftoffs := FOREST_BACKSTEP_LIFTOFF if backward else FOREST_WALK_LIFTOFF
 var stride := forest_stride(backward)
 var swing := 1.0 - FOREST_STANCE
 for i in FEET.size():
  var hoof := rig.find_bone(FEET[i])
  var t := fposmod(phase - float(liftoffs[i]), 1.0)
  var lift := 0.0
  # During stance the hoof cancels the body's advance. Only the
  # airborne hoof travels to its next contact, with zero lift at both ends.
  var reach := stride * (FOREST_STANCE * .5 + swing - t)
  if t < swing:
   var step := t / swing
   lift = pow(sin(PI * step), 2) * (.047 if backward else .065)
   reach -= stride * (1.0 - smoothstep(0.0, 1.0, step))
  var rest := rig.get_bone_global_rest(hoof)
  var target := rest.origin + Vector3(0.0, lift, reach)
  var origin := rig.get_bone_global_pose(hoof).origin if from_clip else rest.origin
  var goal := origin.lerp(target, weight)
  _set_hoof(rig, hoof, rest, goal)

static func forest_headbutt(rig: Skeleton3D, phase: float) -> void:
 rig.reset_bone_poses()
 var gather := smoothstep(.02, .19, phase) * (1.0 - smoothstep(.21, .41, phase))
 var strike := smoothstep(.20, FOREST_HEADBUTT_IMPACT, phase) * (1.0 - smoothstep(.47, .88, phase))
 _pitch(rig, "trunk", .20 * strike - .045 * gather, Vector3(0.0, -.043 * strike - .026 * gather, .085 * strike))
 _pitch(rig, "neck", 1.04 * strike - .16 * gather)
 _pitch(rig, "head", .15 * strike + .10 * gather)
 for key: String in FEET:
  var hoof := rig.find_bone(key)
  var rest := rig.get_bone_global_rest(hoof)
  _set_hoof(rig, hoof, rest, rest.origin)

static func _pitch(rig: Skeleton3D, key: String, angle: float, shift := Vector3.ZERO) -> void:
 var index := rig.find_bone(key)
 var bone := rig.get_bone_global_pose(index)
 rig.set_bone_global_pose(index, Transform3D(Basis(Vector3.RIGHT, angle) * bone.basis, bone.origin + shift))

static func _set_hoof(rig: Skeleton3D, index: int, rest: Transform3D, goal: Vector3) -> void:
 var shin := rig.get_bone_parent(index)
 var upper := rig.get_bone_parent(shin)
 var hip := rig.get_bone_global_rest(upper).origin
 var neutral_axis := hip.direction_to(rest.origin)
 # Keep each leg on its rest-pose bend plane throughout the step.
 var knee_offset := rig.get_bone_global_rest(shin).origin - hip
 _solve_hoof(rig, index, goal, knee_offset.slide(neutral_axis).normalized())
 rig.set_bone_global_pose(index, Transform3D(rest.basis, rig.get_bone_global_pose(index).origin))

static func supports(species: String) -> bool:
 return species in ["forest","stag"]

static func apply(rig: Skeleton3D, move: String, age: float, weight:=1.0, keep_collider:=false) -> void:
 if not is_instance_valid(rig) or weight<=0.0 or move not in ["idle","hunt_idle","walk","run","hunt_run","hit","heavy_hit"]:return
 if poses.is_empty():return
 match move:
  "idle","hunt_idle":
   # Keep the chest, roots and four planted feet; lab cadence stays separate.
   var phase:=fposmod(age*(.5 if move=="hunt_idle" else 2.),float(poses.idle_seconds))/float(poses.idle_seconds)
   _head_pose(rig,poses.idle,phase,weight,false)
  "hit":
   # The lab uses the strongest authored alert neck motion, up and back.
   var frames:Array=poses.light
   var phase:=sin(PI*clampf(age/.38,0.,1.))
   var peak_i:=0
   for j in frames.size():
    if float(frames[j])>float(frames[peak_i]):peak_i=j
   var at:=phase*float(peak_i)
   var n:=floori(at)
   var light:=lerpf(float(frames[n]),float(frames[mini(n+1,peak_i)]),at-float(n))
   _light_hit(rig,clampf(light/maxf(.001,float(frames[peak_i])),0.,1.)*weight)
  "heavy_hit":
   _head_pose(rig,poses.heavy,clampf(age/.74,0.,1.),weight,true,keep_collider)
  "walk","run","hunt_run":
   _gait(rig,move,age,weight)

static func _light_hit(rig:Skeleton3D, amount:float)->void:
 for key:String in ["neck","head"]:
  var index:=rig.find_bone(key)
  if index<0:continue
  var bone:=rig.get_bone_global_pose(index)
  var upward:=Basis(Vector3.RIGHT,-(.15 if key=="neck" else .09)*amount)
  rig.set_bone_global_pose(index,Transform3D(upward*bone.basis,bone.origin))
 rig.force_update_all_bone_transforms()

static func _head_pose(rig: Skeleton3D, frames: Array, phase: float, weight: float, heavy: bool, keep_collider:=false) -> void:
 var at:=phase*float(frames.size()-1)
 var n:=floori(at)
 var keys:=HEAVY_BONES if heavy else UPPER
 for i in range(0 if heavy and not keep_collider else 1,mini(keys.size(),frames[n].size())):
  var id:=rig.find_bone(keys[i])
  if id<0:continue
  var a:Array=frames[n][i]
  var b:Array=frames[mini(n+1,frames.size()-1)][i]
  var q:=Quaternion(a[0],a[1],a[2],a[3]).normalized().slerp(Quaternion(b[0],b[1],b[2],b[3]).normalized(),at-float(n))
  var rest:=rig.get_bone_rest(id).basis.get_rotation_quaternion()
  if not heavy:q=Quaternion.IDENTITY.slerp(q,.74)
  var prior:=rig.get_bone_pose_rotation(id)
  rig.set_bone_pose_rotation(id,prior.slerp(rest*q,clampf(weight,0.,1.)))
 rig.force_update_all_bone_transforms()

static func _gait(rig: Skeleton3D, move: String, age: float, weight: float) -> void:
 var gait:Array=poses["run" if move=="hunt_run" else move]
 var running:=move in ["run","hunt_run"]
 var phase:=fposmod((.40 if running else .05)+age/(.50 if running else .91),1.)
 var at:=phase*float(gait.size())
 var n:=floori(at)
 var rest_feet:Array[Vector3]=[]
 var feet:=PackedInt32Array()
 for key:String in FEET:
  var id:=rig.find_bone(key)
  if id<0:return
  feet.append(id)
  rest_feet.append(rig.get_bone_global_rest(id).origin)
 var forward:Vector3=(rest_feet[0]+rest_feet[1]-rest_feet[2]-rest_feet[3])*.5
 forward.y=0.
 var stride:=forward.length()
 if stride<=.01:return
 forward/=stride
 var right:=Vector3.UP.cross(forward)
 var lo:=INF
 for id in feet:lo=minf(lo,rig.get_bone_global_pose(id).origin.y)
 for i in 4:
  var a:Array=gait[n][i]
  var b:Array=gait[(n+1)%gait.size()][i]
  var v:=Vector3(a[0],a[1],a[2]).lerp(Vector3(b[0],b[1],b[2]),at-float(n))
  var stance:Array=(RUN_STANCE if running else WALK_STANCE)[i]
  var stance_at:=fposmod(phase*40.-float(stance[0]),40.)
  var stance_span:=fposmod(float(stance[1])-float(stance[0]),40.)
  var planted:=smoothstep(0.,2.6,stance_at)*(1.-smoothstep(stance_span-2.6,stance_span,stance_at))
  var target:=rest_feet[i]+stride*(right*clampf(v.x,-.12,.12)*.32+forward*clampf(v.z,-.70,.70)*.63)
  target.y=lo+stride*(1.-planted)*clampf(v.y,0.,.23)
  var current:=rig.get_bone_global_pose(feet[i]).origin
  var blend:=weight*.82
  if move=="hunt_run":
   # Keep the original phase/cadence, but compress outlier lifts and lateral
   # kicks. Blend the wrap into the next source cycle rather than snapping.
   var wrap:=smoothstep(.86,1.,phase)
   var first:Array=gait[0][i]
   v=v.lerp(Vector3(first[0],first[1],first[2]),wrap)
   var track:=v.z
   # Keep the established contact portion of the gait; tame extension only
   # as the hoof leaves the ground, particularly the long rearward hock.
   var swing:=1.-planted
   var limited:=tanh(track*1.45)*(.32 if i>=2 and track<0.0 else .42)
   var fore_aft:=lerpf(clampf(track,-.70,.70)*.63,limited,swing)
   var lateral:=clampf(v.x,-.12,.12)*lerpf(.32,.19,swing)
   var lift:=clampf(v.y,0.,.23)
   if i>=2:lift=lerpf(lift,tanh(lift*4.4)*.19,swing)
   target=rest_feet[i]+stride*(right*lateral+forward*fore_aft)
   target.y=lo+stride*swing*lift
  _solve_hoof(rig,feet[i],current.lerp(target,blend))

# Finish the approved ram's hoof landing on the native surface. Only the
# two leg chains are adjusted; head, trunk and gameplay sweep stay untouched.
static func ram_landing(rig: Skeleton3D, ram_age: float) -> void:
 if not is_instance_valid(rig) or ram_age<.30 or ram_age>.49:return
 for i in FEET.size():
  var id:=rig.find_bone(FEET[i])
  if id<0:continue
  var goal:=rig.get_bone_global_pose(id).origin
  var floor_y:=rig.get_bone_global_rest(id).origin.y
  var land_at:float=(.438 if i<2 else .328)+(.014 if i%2==1 else 0.)
  var land_weight:=smoothstep(land_at-.043,land_at+.008,ram_age)*(1.-smoothstep(.465,.49,ram_age))
  if land_weight<=.001:continue
  goal.y=lerpf(goal.y,floor_y,land_weight)
  _solve_hoof(rig,id,goal)

static func _solve_hoof(sk: Skeleton3D, hoof: int, goal: Vector3, bend_hint := Vector3.ZERO) -> void:
 var shin:=sk.get_bone_parent(hoof)
 var upper:=sk.get_bone_parent(shin)
 if upper<0:return
 var a:=sk.get_bone_global_pose(upper)
 var b:=sk.get_bone_global_pose(shin)
 var c:=sk.get_bone_global_pose(hoof)
 var ab:=b.origin-a.origin
 var bc:=c.origin-b.origin
 var first:=ab.length()
 var second:=bc.length()
 if minf(first,second)<.0001:return
 var dir:=(goal-a.origin).normalized()
 if dir.is_zero_approx():return
 var reach:=clampf(goal.distance_to(a.origin),absf(first-second)+.0001,first+second-.0001)
 var axial:=(first*first-second*second+reach*reach)/(2.*reach)
 var bend:=ab if bend_hint.is_zero_approx() else bend_hint
 var pole:=bend.slide(dir).normalized()
 if pole.is_zero_approx():pole=Vector3.FORWARD.slide(dir).normalized()
 var knee:=a.origin+dir*axial+pole*sqrt(maxf(first*first-axial*axial,0.))
 sk.set_bone_global_pose(upper,Transform3D(Basis(Quaternion(ab.normalized(),(knee-a.origin).normalized()))*a.basis,a.origin))
 var next:=sk.get_bone_global_pose(shin)
 var foot:=sk.get_bone_global_pose(hoof)
 sk.set_bone_global_pose(shin,Transform3D(Basis(Quaternion((foot.origin-next.origin).normalized(),(a.origin+dir*reach-knee).normalized()))*next.basis,next.origin))
 sk.set_bone_global_pose(hoof,Transform3D(c.basis,sk.get_bone_global_pose(hoof).origin))
 sk.force_update_all_bone_transforms()
