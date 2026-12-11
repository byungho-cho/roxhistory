extends Node
const APPROVED_MODEL = preload("res://design_han_v3/Han-V3-LOD-10000.glb")
var donor
var last_revision := -1
var last_frame := -1
var field
var slots={}
var total_samples=0
var mismatch=[]
var model_path="res://design_han_v3/Han-V3-LOD-10000.glb"
var packed:PackedScene
var polish_metrics={"wrist_limited_samples":0,"maximum_wrist_degrees":0.0,"elbow_filtered_samples":0,"maximum_palm_grip_error":0.0,"grip_locked_samples":0}
func _ready():process_priority=20000
func create(donor):
 if packed==null:
  packed=APPROVED_MODEL
  assert(packed!=null)
 var model=packed.instantiate()
 # Finish approved materials before inherited scene watchers see the meshes.
 load("res://design_han_v3/style.gd").apply(model)
 if donor.get_parent() is HybridCharacter:preload("res://scripts/combat_retouch_00125/quality.gd").configure(donor.get_parent())
 donor.duel_model.get_parent().add_child(model)
 model.scale=Vector3(.830792/1.232,.830792,.830792/1.232)
 var rig:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
 var blade=Node3D.new();model.add_child(blade);blade.add_child((load(donor.APPROVED_BLADE) as PackedScene).instantiate())
 for a in blade.find_children("*","AnimationPlayer",true,false):
  if a.has_animation("TipFlow"):a.play("TipFlow")
 var map=[];var rests=[]
 for i in rig.get_bone_count():
  map.append(donor.rig.find_bone(rig.get_bone_name(i)));rests.append(rig.get_bone_global_rest(i))
  if map[-1]<0:mismatch.append(rig.get_bone_name(i))
 var slot={"model":model,"rig":rig,"blade":blade,"map":map,"rests":rests,"donor":donor,"rotations":{},"grip":0.0,"held":0.0,"grip_point":Vector3.ZERO,"grip_calibrated":false}
 slot.meshes=slot.model.find_children("*","MeshInstance3D",true,false)
 slot.hidden_meshes=donor.duel_model.find_children("*","MeshInstance3D",true,false)
 slots[donor.get_instance_id()]=slot
 return slot
func tick(donor,delta:float):
 if not is_instance_valid(donor) or not is_instance_valid(donor.rig):return
 var slot=slots.get(donor.get_instance_id())
 if slot==null:slot=create(donor)
 var nr:Skeleton3D=slot.rig;var old:Skeleton3D=donor.rig
 slot.model.visible=donor.duel_model.visible
 for mesh in slot.hidden_meshes:mesh.hide()
 donor.approved_weapon.hide()
 var target=[];var ng=nr.global_transform.basis.orthonormalized();var og=old.global_transform.basis.orthonormalized()
 for i in nr.get_bone_count():
  var oi:int=slot.map[i]
  var nb:Basis=(slot.rests[i] as Transform3D).basis.orthonormalized()
  var rb=old.get_bone_global_rest(oi).basis.orthonormalized()
  var ab=old.get_bone_global_pose(oi).basis.orthonormalized()
  var tb:Basis=ng.inverse()*(og*ab)*(og*rb).inverse()*(ng*nb)
  target.append(tb.orthonormalized())
 for i in nr.get_bone_count():
  var parent=nr.get_bone_parent(i)
  var basis:Basis=target[parent].inverse()*target[i] if parent>=0 else target[i]
  var rest=nr.get_bone_rest(i)
  var desired=basis.get_rotation_quaternion().normalized()
  var name=String(nr.get_bone_name(i))
  if name=="RightHand":
   var neutral=rest.basis.orthonormalized().get_rotation_quaternion()
   var angle=neutral.angle_to(desired)
   var limit=deg_to_rad(24.)
   if angle>limit:
    desired=neutral.slerp(desired,limit/angle);polish_metrics.wrist_limited_samples+=1
   polish_metrics.maximum_wrist_degrees=maxf(polish_metrics.maximum_wrist_degrees,rad_to_deg(neutral.angle_to(desired)))
  if name in ["RightForeArm","LeftForeArm"] and slot.rotations.has(i):
   var previous:Quaternion=slot.rotations[i]
   var eased=previous.slerp(desired,1.-exp(-delta/.024))
   var lag=desired.angle_to(eased)
   if lag>deg_to_rad(2.0):eased=desired.slerp(eased,deg_to_rad(2.0)/lag)
   desired=eased;polish_metrics.elbow_filtered_samples+=1
  slot.rotations[i]=desired
  basis=Basis(desired)
  nr.set_bone_pose_position(i,rest.origin);nr.set_bone_pose_rotation(i,basis.get_rotation_quaternion());nr.set_bone_pose_scale(i,Vector3.ONE)
  if nr.get_bone_name(i)=="Hips":
   var oi:int=slot.map[i]
   var root_delta=old.global_transform.basis*(old.get_bone_global_pose(oi).origin-old.get_bone_global_rest(oi).origin)
   nr.set_bone_pose_position(i,rest.origin+nr.global_transform.basis.inverse()*root_delta)
 nr.force_update_all_bone_transforms()
 var new_hand=nr.global_transform*nr.get_bone_global_pose(nr.find_bone("RightHand"))
 var old_hand=old.global_transform*old.get_bone_global_pose(old.find_bone("RightHand"))
 var new_hip=nr.global_transform*nr.get_bone_global_pose(nr.find_bone("Hips"))
 var old_hip=old.global_transform*old.get_bone_global_pose(old.find_bone("Hips"))
 var at=donor.approved_weapon.global_transform
 var handle=at*Vector3(.81198784,-.00269781,.00090869)
 var carrying=String(donor.duel_active_key) in ["idle_02_11","meshy116_direct"]
 var held_target=0.0 if carrying else 1.0
 if not carrying and not slot.grip_calibrated:
  var local_wrist=at.affine_inverse()*old_hand.origin
  slot.grip_point=Vector3(clampf(local_wrist.x,-.38,.75),-.00269781,.00090869)
  slot.grip_calibrated=String(donor.duel_active_key)=="retouch_guard"
  if slot.grip_calibrated:print("V3_GRIP_CALIBRATED ",slot.grip_point)
 slot.held=lerpf(slot.held,held_target,1.-exp(-delta/.045))
 var held:float=slot.held
 var palm=new_hand*Vector3(0.,.027,0.)
 var carried=at.origin+new_hip.origin-old_hip.origin
 var gripped=palm-at.basis*slot.grip_point
 at.origin=carried.lerp(gripped,held)
 if held>.995:
  polish_metrics.grip_locked_samples+=1
  polish_metrics.maximum_palm_grip_error=maxf(polish_metrics.maximum_palm_grip_error,(at*slot.grip_point).distance_to(palm))
 slot.blade.global_transform=at
 slot.grip=lerpf(slot.grip,maxf(donor.grip_mesh.get_blend_shape_value(0),.9*held_target),1.-exp(-delta/.055))
 for mesh in slot.meshes:
  if mesh.mesh.get_blend_shape_count()>0:mesh.set_blend_shape_value(0,slot.grip)
 total_samples+=1
func _process(delta):
 if not is_instance_valid(donor):return
 if last_revision==donor.v14_revision:return
 var frame=Engine.get_process_frames()
 if frame==last_frame:return
 tick(donor,clampf(delta,1./240.,1./15.))
 last_revision=donor.v14_revision;last_frame=frame
func install(owner_donor):
 donor=owner_donor
 var slot=create(donor)
 tick(donor,1./60.)
 return slot
func visible_rig()->Skeleton3D:
 if not is_instance_valid(donor):return null
 var slot=slots.get(donor.get_instance_id())
 return slot.rig if slot!=null else null
func dispose():
 for slot in slots.values():
  if is_instance_valid(slot.model):
   slot.model.hide()
   slot.model.queue_free()
 slots.clear()
func _exit_tree():dispose()
