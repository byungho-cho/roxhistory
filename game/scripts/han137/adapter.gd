extends Node
## One shared skin. The existing hidden driver still supplies locomotion and reaction poses.
const Tempo = preload("tempo.gd")
var donor
var model
var rig: Skeleton3D
var player: AnimationPlayer
var blade: MeshInstance3D
var ids = {}
var hidden = []
var retained = {}
var elapsed = 0.
var stride = 0.
var ready_weight = 0.
var battle = false
var rest = []
var offsets = []

func install(view):
 donor=view
 model=load("res://scripts/han137/combat.scn").instantiate()
 donor.duel_model.get_parent().add_child(model)
 model.scale=Vector3(.74/1.232,.74,.74/1.232)
 rig=model.find_children("*","Skeleton3D",true,false)[0]
 player=model.find_children("*","AnimationPlayer",true,false)[0]
 player.get_animation_library("").add_animation("HanSolo285",preload("res://scripts/han137/HanSolo285.res"))
 blade=model.find_child("Base_StoneBlade",true,false)
 hidden=donor.duel_model.find_children("*","MeshInstance3D",true,false)
 for i in rig.get_bone_count():
  ids[String(rig.get_bone_name(i)).trim_prefix("mixamorig_")]=i
  rest.append(rig.get_bone_global_rest(i).basis.orthonormalized())
  offsets.append(rig.get_bone_rest(i))
 if donor.get_parent() is HybridCharacter:
  preload("res://scripts/combat_retouch_00125/quality.gd").configure(donor.get_parent())
 process_priority=20000
 pose("idle",0.,0.)

func visible_rig():return rig
func dispose():
 if is_instance_valid(model):
  model.hide()
  model.queue_free()
 model=null
func _exit_tree():dispose()
func conceal():
 model.visible=donor.duel_model.visible
 for mesh in hidden:mesh.hide()
 donor.approved_weapon.hide()
 var tie=donor.rig.get_node_or_null("LeftHipTie")
 if tie!=null:tie.hide()
func _process(delta):
 if not is_instance_valid(model) or not is_instance_valid(donor.duel_model):return
 conceal()
 if not battle:pose("idle",delta,0.)
func pose(move,dt,age,pattern=0):
 conceal()
 var clip="HanBasicA"
 var t=0.
 match move:
  "set":clip="HanReady";t=clampf(age,0.,2.1)
  "walk","run":clip="HanCarry";t=fposmod(age,1.)
  "solo_cut":clip="HanSolo";t=clampf(age,0.,1.)
  "attack":
   clip="HanBasicB" if pattern==1 else "HanBasicA"
   t=Tempo.sample(age)
  "skill":clip="HanSkill";t=age
  "solo285":clip="HanSolo285";t=minf(2.85,age)
  "chain":clip="HanUltimate";t=minf(5.3,age)
  "guard":clip="HanGuard";t=clampf(age,0.,3.4)
 if player.assigned_animation!=clip:
  player.play(clip);player.pause()
  for i in rig.get_bone_count():rig.set_bone_pose(i,offsets[i])
 player.seek(t,true)
 rig.force_update_all_bone_transforms()
 elapsed+=dt
 if move in ["solo285","solo_cut","attack","skill","chain","guard"]:
  stride=0.;ready_weight=1.
  return
 var gait=move in ["walk","run"]
 stride=move_toward(stride,1. if gait else 0.,dt*(10. if gait else 6.))
 if battle and not gait:ready_weight=move_toward(ready_weight,1.,dt*1.65)
 if move in ["death","reaction"]:
  follow_driver(false,1.)
  return
 var breath=sin(elapsed*3.42)
 var yaw=(-34.+1.5*breath)*(1.-ready_weight)
 var root_pos=rig.get_bone_pose_position(ids.Hips)
 root_pos.y+=.006*breath
 rig.set_bone_pose_position(ids.Hips,root_pos)
 for k in ["Spine","Spine1","Spine2","Neck"]:
  var i=ids[k]
  var par=rig.get_bone_global_pose(rig.get_bone_parent(i)).basis.orthonormalized()
  var basis=rig.get_bone_global_pose(i).basis.orthonormalized()
  var turn=yaw*(-.92 if k=="Neck" else 1./3.)
  var pitch=breath*.23
  rig.set_bone_pose_rotation(i,(par.inverse()*Basis(Vector3.UP,deg_to_rad(turn))*Basis(Vector3.RIGHT,deg_to_rad(pitch))*basis).get_rotation_quaternion())
 if stride>0.:follow_driver(true,stride,gait)

func follow_driver(legs,weight,gait=false):
 var src=donor.rig
 for key in ids:
  if legs and not (key.ends_with("Leg") or key.ends_with("Foot")):continue
  var j=src.find_bone(key)
  if j<0:continue
  var i=ids[key]
  var basis=src.get_bone_global_pose(j).basis.orthonormalized()*src.get_bone_global_rest(j).basis.orthonormalized().inverse()*rest[i]
  if gait:retained[key]=basis
  var parent=rig.get_bone_parent(i)
  var par=rig.get_bone_global_pose(parent).basis.orthonormalized() if parent>=0 else Basis.IDENTITY
  var target=rig.get_bone_global_pose(i).basis.orthonormalized().slerp(retained.get(key,basis) if legs else basis,weight)
  rig.set_bone_pose_rotation(i,(par.inverse()*target).orthonormalized().get_rotation_quaternion())
 rig.force_update_all_bone_transforms()


# BoneAttachment3D updates after the pose pass. Use the hand transform directly
# for subframe samples of the equipped stone blade.
func blade_transform()->Transform3D:
 return rig.global_transform*rig.get_bone_global_pose(ids.RightHand)*blade.transform
