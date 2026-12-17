extends Node
const MODEL="res://scripts/saebom83/Saebom-Combat-76.glb"
const DAGGER="res://scripts/saebom83/Saebom-Approved-Gold-Dagger-Separate.glb"
const BASIC=["10_arc42","10_Solo44","10_Rise44"]
const CLIPS={"rest":"01_Idle","idle":"09_CombatReady","walk":"Walk","run":"Run","stop":"08_Stop","skill":"11_Warp","chain":"12_Hunt3","hit":"13_Hit","heavy":"14_HeavyHit","down":"15_Knockdown","stand":"16_Stand","death":"17_Death"}
var donor
var model:Node3D
var rig:Skeleton3D
var blade:Node3D
var mesh:MeshInstance3D
var player:AnimationPlayer
var enabled=true
var style=0
var heading=0.
var rng=RandomNumberGenerator.new()

func create():
 model=(load(MODEL) as PackedScene).instantiate()
 donor.mount.add_child(model)
 rig=model.find_children("*","Skeleton3D",true,false)[0]
 mesh=model.find_children("*","MeshInstance3D",true,false)[0]
 var mat=mesh.mesh.surface_get_material(0).duplicate()
 mat.metallic=0.
 mat.roughness=1.
 mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
 mesh.set_surface_override_material(0,mat)
 player=model.find_children("*","AnimationPlayer",true,false)[0]
 var retouch=load("res://scripts/saebom83/sae26.res")
 var lib=player.get_animation_library("").duplicate(false)
 player.remove_animation_library("")
 for k in retouch.get_animation_list():
  lib.remove_animation(k)
  lib.add_animation(k,retouch.get_animation(k))
 player.add_animation_library("",lib)
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var knife=(load(DAGGER) as PackedScene).instantiate()
 blade=knife.find_child("Base_StoneDagger",true,false)
 var socket=BoneAttachment3D.new()
 rig.add_child(socket)
 socket.bone_name="RightHand"
 blade.owner=null
 blade.reparent(socket,false)
 var rest=rig.get_bone_global_rest(rig.find_bone("RightHand")).basis.orthonormalized()
 blade.transform=Transform3D(rest.inverse()*Basis(Vector3.UP,1.57).scaled(Vector3.ONE*.218),rest.inverse()*Vector3(-.041,-.080,.116))
 knife.free()
 donor.view.pivot.set_meta("saebom_visible_rig",rig)
 donor.view.viewport.msaa_3d=Viewport.MSAA_4X

func sample(move,age):
 var key=BASIC[style] if move=="attack" else CLIPS.get(move,"09_CombatReady")
 if player.assigned_animation!=key:
  if move=="skill":heading=donor.view.pivot.rotation.y
  player.play(key,0.)
  player.advance(0.)
 model.rotation.y=heading-donor.view.pivot.rotation.y if move=="skill" else 0.
 var duration=player.current_animation_length
 var t=fposmod(age,duration) if move in ["rest","idle","walk","run"] else clampf(age,0.,duration)
 player.seek(t,true)
 var hold=0. if move=="chain" else 1.
 if move=="down":hold=1.-smoothstep(.34,.48,t)
 if move=="stand":hold=smoothstep(1.59,1.76,t)
 blade.visible=hold>.001
 blade.scale=Vector3.ONE*.218*maxf(.001,hold)
 mesh.set_blend_shape_value(0,.94*hold)
 rig.force_update_all_bone_transforms()
 blade.get_parent().on_skeleton_update()
 donor.view.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func _exit_tree():
 if donor!=null and is_instance_valid(donor.view) and is_instance_valid(donor.view.pivot):
  var pivot=donor.view.pivot
  if pivot.get_meta("saebom_visible_rig",null)==rig:pivot.remove_meta("saebom_visible_rig")
 donor=null