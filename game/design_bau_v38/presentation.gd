extends Node2D
## Approved Bau presentation only: callers retain their own SP, damage and turn scheduling.
signal visual_contact(action: String, index: int, world_point: Vector3)
signal shot_released(index: int)
const Tempo = preload("res://scripts/combat_action_tempo.gd")
const SoundTimeline=preload("res://scripts/action_sound_timeline.gd")
const Ultimate=preload("res://design_bau_v38/ultimate.gd")
const ULTIMATE="Bau_12_3SP_Totem_Quake"
const Arms = preload("res://design_bau_v38/basic/bau_fire_palms.gd")
const Orb = preload("res://design_bau_v38/basic/Bau-Orb-Impact-FX.gd")
const CastSource = preload("res://design_bau_v38/basic/bau_cast_source_fx.gd")
const NativeFX = preload("res://design_bau_v38/runway_native_vfx.gd")
const Gait = preload("res://design_bau_v38/gait_controller.gd")
const BASIC = "Bau_10_Basic_Ember"
const SKILL = "Bau_11_2SP_Crimson_Tiger"
const IDLE = "Bau_Planted_Idle_loop"
const RELEASES = [.48, 1.02]
var lab
var gait := Gait.new()
var fx
var basic_audio := AudioStreamPlayer.new()
var second_basic_audio:=AudioStreamPlayer.new()
var skill_sound:=SoundTimeline.new()
var ultimate_sound:=SoundTimeline.new()
var ultimate_fx
var balls: Array = []
var cast_source
var props: Array[Node3D] = []
var plumes: Array[Polygon2D] = []
var action := ""
var previous := -1.0
var origins: Array[Vector2] = [Vector2.INF, Vector2.INF]
var rest_totem := Transform3D.IDENTITY
var world_origin := Vector3.ZERO
var center := Vector3.ZERO
var origin := Vector3.ZERO
var render_scale := 1.0
var implicit_stop := false
var disposed := false
const variant := 1

func configure(owner_lab) -> void:
 assert(lab == null)
 lab = owner_lab
 z_index = 600
 render_scale = lab.render_viewport.size.x / 960.0
 gait.configure(lab)
 fx = NativeFX.new();add_child(fx)
 fx.configure(lab.actor.get_parent(), lab.camera, lab.effects.under, render_scale)
 fx.impact_due.connect(func(i):visual_contact.emit("skill",i,center))
 for i in 2:
  var ball=Orb.new();add_child(ball);ball.hide();balls.append(ball)
 cast_source=CastSource.new();add_child(cast_source);cast_source.hide()
 for player in [basic_audio,second_basic_audio]:
  player.bus=&"SFX";add_child(player);player.pitch_scale=1.0
 basic_audio.stream=preload("res://design_bau_v38/basic/Bau-Fireball-A-Shot.wav")
 basic_audio.volume_db=-5.0
 second_basic_audio.stream=basic_audio.stream
 second_basic_audio.volume_db=-5.0
 add_child(skill_sound);skill_sound.configure(preload("res://design_bau_v38/Bau-General-Runway-Approved.wav"),[0.,.62,.90,1.18,1.86])
 add_child(ultimate_sound);ultimate_sound.configure(preload("res://design_bau_v38/Bau-Ultimate1-Approved.wav"),[0.,.48,.86,1.19,1.52,1.80,2.18,2.30])
 _make_props()
 # Allocate the approved ultimate once, before interactive playback.
 lab._set_pose(IDLE,0.)
 ultimate_fx=Ultimate.new();add_child(ultimate_fx);ultimate_fx.setup(lab)
 _sync_sound()

func handles(clip:String)->bool:
 return clip in [BASIC,SKILL,ULTIMATE,IDLE,"Bau_Idle","Bau_Walk","Bau_08_Stop"]

func begin(clip:String,previous_clip:String,before:Dictionary,at:Vector3,keep_audio:=false)->void:
 cancel(keep_audio)
 action=clip;world_origin=at;previous=-1.;origins=[Vector2.INF,Vector2.INF]
 implicit_stop=previous_clip=="Bau_Walk" and clip in [IDLE,"Bau_Idle","Bau_08_Stop"]
 if clip=="Bau_Walk":gait.begin_walk(at,before)
 elif implicit_stop:gait.begin_stop(before)
 if clip in [SKILL,ULTIMATE]:
  center=_ground_target();origin=at
  if clip==SKILL:skill_sound.begin()
  else:
   if ultimate_fx==null:
    lab._set_pose(IDLE,0.)
    ultimate_fx=Ultimate.new();add_child(ultimate_fx);ultimate_fx.setup(lab)
   ultimate_sound.begin()
 sample(0.)

func _sync_sound()->void:
 var enabled:bool=lab.app==null or bool(lab.app.settings.get_value("app","sound",true))
 for player in [basic_audio,second_basic_audio]:
  player.volume_db=-5.0 if enabled else -80.0
  player.stream_paused=lab.app!=null and not lab.app.application_active
 for track in [skill_sound,ultimate_sound]:
  track.pause(lab.app!=null and not lab.app.application_active)
  for voice in track.players:voice.volume_db=0.0 if enabled else -80.0

func target_pixel()->Vector2:
 if lab.stage!=null and lab.stage.opponent!=null:
  return lab.stage.opponent.preview.position
 if not lab.effects.targets.is_empty():
  return px(lab.effects.targets[0].global_position)
 return px(lab.actor.global_position+lab.actor.basis.z.normalized()*2.0)

func _ground_target()->Vector3:
 return preload("res://scripts/motion_lab_stage.gd").floor_point(lab.camera,target_pixel()*render_scale)

func unit_positions()->Array:
 var result:Array=[lab.actor.global_position]
 if lab.stage!=null and lab.stage.opponent!=null:result.append(_ground_target())
 else:
  for enemy in lab.effects.targets:
   if enemy.visible:result.append(enemy.global_position)
 return result

func px(point:Vector3)->Vector2:return lab.camera.unproject_position(point)/render_scale
func hand(side:String)->Vector3:
 return lab.rig.to_global(lab.rig.get_bone_global_pose(lab.rig.find_bone("Hand."+side)).origin)
func gain(t:float,a:float,b:float)->float:return smoothstep(a,b,t)
func impulse(t:float,a:float,b:float,c:float)->float:return gain(t,a,b)*(1.-gain(t,b,c))

func sample(age:float)->void:
 _sync_sound()
 if action=="Bau_Walk":gait.sample_walk(age,lab.view.fixed_path);return
 if implicit_stop:
  gait.sample_stop(age,lab.view.fixed_path);return
 lab.actor.position=world_origin
 lab._set_pose(IDLE,age)
 if action==BASIC:
  Arms.pose(lab.rig,age,1)
  var target:=target_pixel()+Vector2(-9,-38)
  for i in 2:
   var release:float=RELEASES[i]
   if age<release or not origins[i].is_finite():origins[i]=px(hand("R" if i==0 else "L"))
   balls[i].show();balls[i].present(origins[i],target,age-release+Orb.CHARGE)
   if previous<release and age>=release:
    (basic_audio if i==0 else second_basic_audio).play();shot_released.emit(i)
   if previous<release+Orb.FLIGHT and age>=release+Orb.FLIGHT:visual_contact.emit("basic",i,_ground_target())
  var b:int=lab.rig.find_bone("Totem")
  var top:Vector3=lab.rig.to_global(lab.rig.get_bone_global_pose(b)*lab.rig.get_bone_global_rest(b).affine_inverse()*Vector3(-.036,.54,-.328))
  cast_source.present(age,1,px(top),px(hand("R")),px(hand("L")))
 elif action==SKILL:
  sample_general(age,center,world_origin,unit_positions())
  skill_sound.sample(age)
 elif action==ULTIMATE:
  ultimate_fx.sample(age,center,world_origin)
  ultimate_sound.sample(age)
  if previous<2.30 and age>=2.30:visual_contact.emit("ultimate",0,center)
 previous=age

func sample_general(age:float,target:Vector3,at:Vector3,units:Array)->void:
 center=target;origin=at
 lab._set_pose(IDLE,maxf(age,0.))
 _restore_back_totem()
 for prop in props:prop.hide()
 for plume in plumes:plume.hide()
 if age>=0. and age<3.:
  pose_general(age)
  for mesh in lab.model.find_children("*","MeshInstance3D",true,false):
   if String(mesh.name).begins_with("Totem"):mesh.visible=not(age>=.12 and age<2.92)
  _sample_props(age)
 fx.set_units(units)
 fx.sample(age,center,origin)

func _make_props()->void:
 var source:MeshInstance3D
 for mesh in lab.model.find_children("*","MeshInstance3D",true,false):
  if String(mesh.name).begins_with("Totem ") and not String(mesh.name).contains("tie"):source=mesh
 assert(source!=null)
 rest_totem=lab.rig.get_bone_global_rest(lab.rig.find_bone("Totem"))
 for i in 4:
  var prop:=Node3D.new();lab.actor.get_parent().add_child(prop)
  var mesh:=MeshInstance3D.new();mesh.mesh=source.mesh;prop.add_child(mesh);mesh.transform=rest_totem.affine_inverse()
  var bounds:=AABB();var first:=true
  for surface in mesh.mesh.get_surface_count():
   for vertex in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
    var point:Vector3=mesh.transform*vertex
    if first:bounds=AABB(point,Vector3.ZERO);first=false
    else:bounds=bounds.expand(point)
  mesh.position-=bounds.get_center()
  for surface in mesh.mesh.get_surface_count():
   var original=mesh.mesh.surface_get_material(surface)
   var mat:=ShaderMaterial.new();mat.shader=preload("res://design_bau_v38/totem_surface.gdshader")
   mat.set_shader_parameter("albedo_tex",original.albedo_texture);mat.set_shader_parameter("textured",original.albedo_texture!=null)
   mat.set_shader_parameter("tint",original.albedo_color);mat.set_shader_parameter("wood_surface",true)
   mat.set_shader_parameter("wood_to_local",rest_totem.affine_inverse());mat.set_shader_parameter("has_normal",original.normal_texture!=null)
   if original.normal_texture!=null:mat.set_shader_parameter("normal_tex",original.normal_texture)
   mat.set_shader_parameter("flame_emission",.055);mesh.set_surface_override_material(surface,mat)
  prop.hide();props.append(prop)
  var plume:=Polygon2D.new();var material:=ShaderMaterial.new();material.shader=preload("res://design_bau_v38/totem_plume.gdshader")
  plume.material=material;plume.hide();add_child(plume);plumes.append(plume)

func _sample_props(age:float)->void:
 var direction:Vector3=(center-origin).normalized()
 var side:=direction.cross(Vector3.UP)
 for i in 4:
  var impact:float=NativeFX.HITS[i]
  var site:Vector3=origin.lerp(center,.22+.24*i) if i<3 else center
  var rise:=1.-pow(1.-clampf((age-(impact-.095))/.095,0.,1.),3.)
  var sink:=gain(age,impact+.45,impact+.85)
  var prop:=props[i]
  if age>impact-.095 and age<impact+.85:
   var size:=.94 if i<3 else 2.6
   prop.show();prop.basis=Basis(side,-.24)*Basis(Vector3.UP,atan2(direction.x,direction.z));prop.scale=Vector3.ONE*size
   prop.global_position=site+Vector3.UP*lerpf(-size*.68,size*.39,rise)*(1.-sink)-Vector3.UP*size*.7*sink+direction*(.17 if i<3 else .38)*rise
  var dt:=age-impact
  var plume:=plumes[i]
  plume.visible=dt>-.07 and dt<.39
  if plume.visible:
   var a:=px(site);var b:=px(prop.global_position+prop.basis.y*.55)
   var length:=a.distance_to(b);var width:=13. if i<3 else 29.
   plume.position=a;plume.rotation=(b-a).angle()-PI*.5
   plume.polygon=PackedVector2Array([Vector2(-width*2.,0),Vector2(width*2.,0),Vector2(width*2.,length),Vector2(-width*2.,length)])
   plume.material.set_shader_parameter("sec",age+i*.37);plume.material.set_shader_parameter("span",length)
   plume.material.set_shader_parameter("thickness",width);plume.material.set_shader_parameter("opacity",gain(dt,-.07,.02)*(1.-gain(dt,.13,.39)))

func _restore_back_totem()->void:
 if lab==null or not is_instance_valid(lab.model):return
 for mesh in lab.model.find_children("*","MeshInstance3D",true,false):
  if String(mesh.name).begins_with("Totem"):mesh.show()

func cancel(keep_audio:=false)->void:
 action="";previous=-1.
 if not keep_audio:
  basic_audio.stop();second_basic_audio.stop();skill_sound.cancel();ultimate_sound.cancel()
 if ultimate_fx!=null:ultimate_fx.sample(-1.,center,origin)
 if fx!=null:fx.sample(-1.,center,origin)
 for ball in balls:ball.hide()
 if cast_source!=null:cast_source.hide()
 for prop in props:
  if is_instance_valid(prop):prop.hide()
 for plume in plumes:plume.hide()
 _restore_back_totem()

func dispose()->void:
 if disposed:return
 disposed=true;cancel()
 if fx!=null:fx.dispose()
 for prop in props:
  if is_instance_valid(prop):prop.queue_free()
 props.clear()

func _exit_tree()->void:dispose()

func pose_general(t:float):
 var rig:Skeleton3D=lab.rig
 Arms.blend=gain(t,0.,.16)*(1.-gain(t,2.45,2.92))
 var wind:=gain(t,.02,.30)*(1.-gain(t,.40,.52))
 var push:=gain(t,.40,.51)*(1.-gain(t,.72,1.1))
 var summon:=gain(t,1.28,1.55)*(1.-gain(t,1.66,1.86)) if variant==1 else 0.
 var slam:=gain(t,1.68,1.86)*(1.-gain(t,2.12,2.55)) if variant==1 else 0.
 var final_lift:=gain(t,1.80,2.08)*(1.-gain(t,2.18,2.30)) if variant==0 else 0.
 var final_slam:=gain(t,2.18,2.30)*(1.-gain(t,2.60,2.90)) if variant==0 else 0.
 var b:=rig.find_bone("Hips");var p:=rig.get_bone_global_pose(b)
 p.origin.y-=.075*wind+.12*summon+.06*final_lift+.13*final_slam
 p.basis=Basis(Vector3.UP,-.10*wind+.11*push)*p.basis
 rig.set_bone_global_pose(b,p);rig.force_update_all_bone_transforms()
 b=rig.find_bone("Spine");p=rig.get_bone_global_pose(b)
 p.basis=Basis(Vector3.RIGHT,-.13*wind+.14*summon-.16*slam+.11*push-.10*final_lift+.22*final_slam)*p.basis
 rig.set_bone_global_pose(b,p);rig.force_update_all_bone_transforms()
 b=rig.find_bone("Chest");p=rig.get_bone_global_pose(b)
 p.basis=Basis(Vector3.UP,-.28*wind+.27*push)*p.basis
 rig.set_bone_global_pose(b,p);rig.force_update_all_bone_transforms()
 var right:=Vector3(-.31,.05,.05).lerp(Vector3(-.19,.49,-.22),gain(t,.02,.25))
 right=right.lerp(Vector3(-.17,.35,.65),gain(t,.40,.51))
 right=right.lerp(Vector3(-.22,.13,.30),gain(t,.71,1.12))
 var left:=Vector3(.29,.09,.08).lerp(Vector3(.20,.27,.29),gain(t,.02,.30))
 if variant==0:
  var orbit:=clampf((t-.70)/1.13,0.,1.)*TAU
  left+=Vector3(.045*cos(orbit),.04*sin(orbit),.02*sin(orbit))*gain(t,.65,.8)*(1.-gain(t,1.82,1.98))
  right=right.lerp(Vector3(-.25,.84,.12),final_lift).lerp(Vector3(-.22,-.01,.53),final_slam)
  left=left.lerp(Vector3(.25,.84,.12),final_lift).lerp(Vector3(.22,-.01,.53),final_slam)
 else:
  var waves:=0.
  for h in [.62,.90,1.18]:waves+=impulse(t,h-.10,h+.03,h+.18)
  right+=Vector3(0,.16,-.09)*waves
  left+=Vector3(0,.14,-.06)*waves
  right=right.lerp(Vector3(-.22,-.02,.31),summon).lerp(Vector3(-.26,.86,.15),slam)
  left=left.lerp(Vector3(.22,-.02,.31),summon).lerp(Vector3(.26,.86,.15),slam)
 Arms.arm(rig,"R",right);Arms.arm(rig,"L",left)
 var tot:=rig.find_bone("Totem")
 rig.set_bone_global_pose(tot,rig.get_bone_global_pose(b)*rig.get_bone_global_rest(b).affine_inverse()*rest_totem)
 rig.force_update_all_bone_transforms()


