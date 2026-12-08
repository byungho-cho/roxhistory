extends Node
const MODEL=preload("res://scripts/saebom_v3/Saebom-V3-Volume-Color-12000.glb")
var donor_meshes:Array=[]
var visible_meshes:Array=[]
var last_revision:=-1
var donor
var packed:PackedScene
var model:Node3D
var rig:Skeleton3D
var blade:Node3D
var map=[]
var rests=[]
var mats=[]
var model_scale=1.0
var missing=[]
var samples=0
var max_grip_shift=0.0
var bad_transforms=0
var previous={}
var enabled=true
func _ready():process_priority=30000
func create():
 if packed==null:packed=MODEL
 model=packed.instantiate()
 load("res://scripts/saebom_v3/style_atlas.gd").apply(model)
 donor.mount.add_child(model)
 rig=model.find_children("*","Skeleton3D",true,false)[0]
 for mesh in model.find_children("*","MeshInstance3D",true,false):mats.append(mesh.material_override)
 var largest:MeshInstance3D
 var count=0
 for mesh in donor.model.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh==null or mesh.skin==null:continue
  var c=mesh.mesh.get_surface_count()
  var vc=0
  for i in c:vc+=mesh.mesh.surface_get_array_len(i)
  if vc>count:count=vc;largest=mesh
 assert(largest!=null)
 var head=donor.rig.to_global(donor.rig.get_bone_global_rest(donor.rig.find_bone("Head")).origin)
 var foot=donor.rig.to_global(donor.rig.get_bone_global_rest(donor.rig.find_bone("LeftFoot")).origin)
 var original_height=absf(head.y-foot.y)*1.23/donor.mount.global_basis.y.length()
 model_scale=original_height/1.9031790495
 print("SAEBOM_V3_SCALE ",model_scale," old_height ",original_height)
 model.scale=Vector3.ONE*model_scale
 for i in rig.get_bone_count():
  map.append(donor.rig.find_bone(rig.get_bone_name(i)));rests.append(rig.get_bone_global_rest(i))
  if map[-1]<0:missing.append(rig.get_bone_name(i))
 blade=donor.grip.duplicate();donor.mount.add_child(blade)
 donor_meshes=donor.model.find_children("*","MeshInstance3D",true,false)
 visible_meshes=model.find_children("*","MeshInstance3D",true,false)
 for mesh in donor_meshes:mesh.hide()
 donor.view.pivot.set_meta("saebom_visible_rig",rig)
 donor.view.viewport.msaa_3d=Viewport.MSAA_4X
func _process(delta):
 if donor==null or not is_instance_valid(donor.mount):return
 sync_visibility()
 if last_revision!=donor.pose_revision:update_pose(delta)
func sync_visibility():
 if model==null:return
 model.visible=enabled;blade.visible=enabled and donor.grip.is_visible_in_tree()
 for mesh in donor_meshes:mesh.visible=not enabled
func update_pose(delta:=0.0):
 if donor==null or not is_instance_valid(donor.rig):return
 if model==null:create()
 last_revision=donor.pose_revision
 sync_visibility()
 if not enabled:return
 model.position=donor.model.position
 var nr=rig;var old:Skeleton3D=donor.rig
 var ng=nr.global_basis.orthonormalized();var og=old.global_basis.orthonormalized();var target=[]
 for i in nr.get_bone_count():
  var oi:int=map[i]
  if oi<0:continue
  var nb:Basis=(rests[i] as Transform3D).basis.orthonormalized()
  var rb=old.get_bone_global_rest(oi).basis.orthonormalized();var ab=old.get_bone_global_pose(oi).basis.orthonormalized()
  target.append((ng.inverse()*(og*ab)*(og*rb).inverse()*(ng*nb)).orthonormalized())
 if target.size()!=nr.get_bone_count():return
 for i in nr.get_bone_count():
  var parent=nr.get_bone_parent(i);var basis:Basis=target[parent].inverse()*target[i] if parent>=0 else target[i]
  var rest=nr.get_bone_rest(i);var q=basis.get_rotation_quaternion().normalized()
  if nr.get_bone_name(i) in ["LeftForeArm","RightForeArm"] and previous.has(i):
   var prev:Quaternion=previous[i];var eased=prev.slerp(q,1.-exp(-clampf(delta,1./240.,1./15.)/.024));var lag=q.angle_to(eased)
   if lag>deg_to_rad(2.):eased=q.slerp(eased,deg_to_rad(2.)/lag)
   q=eased
  previous[i]=q
  nr.set_bone_pose_position(i,rest.origin);nr.set_bone_pose_rotation(i,q);nr.set_bone_pose_scale(i,Vector3.ONE)
  if nr.get_bone_name(i)=="Hips":
   var oi:int=map[i];var shift=old.global_basis*(old.get_bone_global_pose(oi).origin-old.get_bone_global_rest(oi).origin)
   nr.set_bone_pose_position(i,rest.origin+nr.global_basis.inverse()*shift)
 nr.force_update_all_bone_transforms()
 # Preserve posed anatomical directions despite the new A-pose and shorter limbs.
 for side in ["Left","Right"]:
  for pair in [[side+"Arm",side+"ForeArm"],[side+"ForeArm",side+"Hand"],[side+"UpLeg",side+"Leg"],[side+"Leg",side+"Foot"]]:
   align_direction(pair[0],pair[1])
  var hand=nr.find_bone(side+"Hand");var fore=nr.find_bone(side+"ForeArm")
  var w=nr.global_basis*nr.get_bone_global_pose(hand).basis
  var from=w.y.normalized();var to=(old.to_global(old.get_bone_global_pose(old.find_bone(side+"Hand")).origin)-old.to_global(old.get_bone_global_pose(old.find_bone(side+"ForeArm")).origin)).normalized()
  rotate_world(hand,Quaternion(from,to))
 align_direction("Head","head_end")
 var nh=nr.global_transform*nr.get_bone_global_pose(nr.find_bone("RightHand"))
 var oh=old.global_transform*old.get_bone_global_pose(old.find_bone("RightHand"))
 var t=donor.grip.global_transform;t.origin+=nh.origin-oh.origin;blade.global_transform=t
 max_grip_shift=maxf(max_grip_shift,(nh.origin-oh.origin).length())
 for mesh in visible_meshes:
  if mesh.mesh.get_blend_shape_count()>0:mesh.set_blend_shape_value(0,0.0 if String(donor.player.assigned_animation)=="12_Support3SP" else .85)
 for i in nr.get_bone_count():
  if not nr.get_bone_global_pose(i).is_finite():bad_transforms+=1
 if donor.view.enabled and donor.view.is_visible_in_tree() and donor.view.display.visible:donor.view.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 samples+=1

func rotate_world(index:int,q:Quaternion):
 var target=rig.global_basis.inverse()*Basis(q)*rig.global_basis*rig.get_bone_global_pose(index).basis
 var parent=rig.get_bone_parent(index)
 var local=rig.get_bone_global_pose(parent).basis.inverse()*target if parent>=0 else target
 rig.set_bone_pose_rotation(index,local.orthonormalized().get_rotation_quaternion());rig.force_update_all_bone_transforms()
func align_direction(joint:String,tip:String):
 var old:Skeleton3D=donor.rig
 var j=rig.find_bone(joint);var t=rig.find_bone(tip);var oj=old.find_bone(joint);var ot=old.find_bone(tip)
 var from=(rig.to_global(rig.get_bone_global_pose(t).origin)-rig.to_global(rig.get_bone_global_pose(j).origin)).normalized()
 var to=(old.to_global(old.get_bone_global_pose(ot).origin)-old.to_global(old.get_bone_global_pose(oj).origin)).normalized()
 if from.length_squared()>.5 and to.length_squared()>.5:rotate_world(j,Quaternion(from,to))

func _exit_tree():
 if donor!=null and is_instance_valid(donor.view) and is_instance_valid(donor.view.pivot):
  var pivot=donor.view.pivot
  if pivot.get_meta("saebom_visible_rig",null)==rig:pivot.remove_meta("saebom_visible_rig")
 donor=null
