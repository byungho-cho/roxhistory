extends Node2D
## Approved Bau presentation only: callers retain their own SP, damage and turn scheduling.
signal visual_contact(action: String, index: int, world_point: Vector3)
signal shot_released(index: int)
const SoundTimeline=preload("res://scripts/action_sound_timeline.gd")
const Ultimate=preload("res://scripts/retouch170/group59.gd")
const ULTIMATE="12_Totem"
const Orb=preload("res://scripts/retouch170/ember59.gd")
const CastSource = preload("res://design_bau_v38/basic/bau_cast_source_fx.gd")
const NativeFX = preload("res://design_bau_v38/runway_native_vfx.gd")
const BASIC="10_Ember"
const SKILL="11_Caldera"
const IDLE="Ready"
const RELEASES = [.33333,.71]
var lab
var fire=preload("res://scripts/retouch170/amber59.gd").new()
var bag:Array[int]=[]
var pattern:=-1
var rng:=RandomNumberGenerator.new()
var fx
var contacts54=[AudioStreamPlayer.new(),AudioStreamPlayer.new()]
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

var disposed := false

func configure(owner_lab) -> void:
 assert(lab == null)
 lab = owner_lab
 z_index = 600
 render_scale = lab.render_viewport.size.x / 960.0

 fx = NativeFX.new();add_child(fx)
 fx.configure(lab.actor.get_parent(), lab.camera, lab.effects.under, render_scale)
 fx.impact_due.connect(func(i):visual_contact.emit("skill",i,center))
 for i in 2:
  var ball=Orb.new();ball.side=-1. if i==0 else 1.;add_child(ball);ball.hide();balls.append(ball)
 cast_source=CastSource.new();add_child(cast_source);cast_source.hide()
 for player in [basic_audio,second_basic_audio]:
  player.bus=&"SFX";add_child(player);player.pitch_scale=1.0
 basic_audio.stream=preload("res://scripts/retouch170/cast055.wav")
 basic_audio.volume_db=-5.0
 second_basic_audio.stream=preload("res://scripts/retouch170/cast155.wav")
 second_basic_audio.volume_db=-5.0
 for i in 2:
  var h=contacts54[i]
  add_child(h)
  h.bus=&"SFX"
  h.stream=[preload("res://scripts/retouch170/hit055.wav"),preload("res://scripts/retouch170/hit155.wav")][i]
 add_child(skill_sound);skill_sound.configure(preload("res://scripts/retouch170/skill55.wav"),[0.,.62,.90,1.18,1.86])
 add_child(ultimate_sound);ultimate_sound.configure(preload("res://scripts/retouch170/slam55.wav"),[0.,.48,.86,1.19,1.52,1.80,2.18,2.30])
 _make_props()
 add_child(fire)
 fire.actor=self
 fire.setup()
 fire.attach(lab.get_parent())
 fx.size_multiplier=.61
 fx.under.modulate=Color(1.,.86,.68,.48)
 for i in fx.seams.size():
  var line=fx.seams[i]
  for j in line.size():line[j]*=.75
  fx.seams[i]=line
 fire.sample()
 # Allocate the approved ultimate once, before interactive playback.
 lab._set_pose(IDLE,0.)
 ultimate_fx=Ultimate.new();add_child(ultimate_fx);ultimate_fx.setup(lab)
 _sync_sound()

func next_pattern()->int:
 if bag.is_empty():
  bag.assign([0,1,2])
  for i in [2,1]:
   var j=rng.randi_range(0,i)
   var tmp=bag[i]
   bag[i]=bag[j]
   bag[j]=tmp
  if bag.back()==pattern:
   bag[2]=bag[0]
   bag[0]=pattern
 pattern=bag.pop_back()
 return pattern

func begin(clip:String,at:Vector3,keep_audio:=false)->void:
 cancel(keep_audio)
 action=clip;world_origin=at;previous=-1.;origins=[Vector2.INF,Vector2.INF]
 if action==BASIC:
  next_pattern()
  for ball in balls:
   ball.pattern=pattern
   ball.launch=Vector2.ZERO
 if action==SKILL:skill_sound.begin()
 if action==ULTIMATE:ultimate_sound.begin()

func _sync_sound()->void:
 var enabled:bool=lab.app==null or bool(lab.app.settings.get_value("app","sound",true))
 for player in [basic_audio,second_basic_audio]:
  player.volume_db=-5.0 if enabled else -80.0
  player.stream_paused=lab.app!=null and not lab.app.application_active
 for h in contacts54:
  h.volume_db=basic_audio.volume_db
  h.stream_paused=basic_audio.stream_paused
 for track in [skill_sound,ultimate_sound]:
  track.pause(lab.app!=null and not lab.app.application_active)
  for voice in track.players:voice.volume_db=0.0 if enabled else -80.0

func target_pixel()->Vector2:

 if not lab.effects.targets.is_empty():
  return px(lab.effects.targets[0].global_position)
 return px(lab.actor.global_position+lab.actor.basis.z.normalized()*2.0)

func _ground_target()->Vector3:
 return preload("res://scripts/combat_projection.gd").floor_point(lab.camera,target_pixel()*render_scale)

func unit_positions()->Array:
 var result:Array=[lab.actor.global_position]
 for enemy in lab.effects.targets:
  if enemy.visible:result.append(enemy.global_position)
 return result

func px(point:Vector3)->Vector2:return lab.camera.unproject_position(point)/render_scale
func gain(t:float,a:float,b:float)->float:return smoothstep(a,b,t)
func impulse(t:float,a:float,b:float,c:float)->float:return gain(t,a,b)*(1.-gain(t,b,c))

func sample(age:float)->void:
 _sync_sound()
 # The guest viewport grows by padding, preserving pixels per world unit.
 render_scale=lab.render_viewport.size.y*7./(720.*lab.camera.size)
 ultimate_fx.render_scale=render_scale
 fx.render_scale=render_scale
 lab.actor.position=world_origin
 lab._set_pose(action,age)
 if previous<0. and action in [SKILL,ULTIMATE]:
  center=_ground_target()
  origin=world_origin
 if action==BASIC:
  var target:=target_pixel()+Vector2(-9,-38)
  for i in 2:
   var release:float=RELEASES[i]
   if age<release or not origins[i].is_finite():origins[i]=px(lab.palm(i))
   balls[i].show();balls[i].present(origins[i],target,age-release+Orb.CHARGE)
   if previous<release and age>=release:
    (basic_audio if i==0 else second_basic_audio).play();shot_released.emit(i)
   if previous<release+Orb.FLIGHT and age>=release+Orb.FLIGHT:
    contacts54[i].play()
    visual_contact.emit("basic",i,_ground_target())
  var top:Vector3=lab.gear.to_global(Vector3(-.036,.54,-.328))
  cast_source.present(age*1.42,1,px(top),px(lab.palm(0)),px(lab.palm(1)))
 elif action==SKILL:
  sample_general(age,center,world_origin,unit_positions())
  skill_sound.sample(age)
 elif action==ULTIMATE:
  ultimate_fx.sample(age,center,world_origin)
  ultimate_sound.sample(age)
  if previous<2.30 and age>=2.30:visual_contact.emit("ultimate",0,center)
 previous=age
 if action==SKILL:fire.sample()

func sample_general(age:float,target:Vector3,at:Vector3,units:Array)->void:
 center=target;origin=at

 _restore_back_totem()
 for prop in props:prop.hide()
 for plume in plumes:plume.hide()
 if age>=0. and age<3.:

  lab.gear.visible=not(age>=.12 and age<2.92)
  _sample_props(age)
 fx.set_units(units)
 fx.sample(age,center,origin)

func _make_props()->void:
 var source:MeshInstance3D
 for mesh in lab.model.find_children("*","MeshInstance3D",true,false):
  if String(mesh.name).begins_with("Totem ") and not String(mesh.name).contains("tie"):source=mesh
 assert(source!=null)
 rest_totem=lab.rest_totem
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
  var sink:=gain(age,impact+.26,impact+.57)
  var prop:=props[i]
  if age>impact-.095 and age<impact+.57:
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
 lab.gear.show()

var residual={}
func keep_ball(index):
 var ball=balls[index]
 residual[index]=[origins[index],ball.impact,ball.age]
func finish_ball(index,valid):
 if not residual.has(index):return
 if not valid:
  balls[index].hide()
  residual.erase(index)
  return
 contacts54[index].play()
 visual_contact.emit("basic",index,_ground_target())
func advance_residual(dt):
 for i in residual.keys():
  var item=residual[i]
  item[2]+=dt
  if item[2]>.58:
   residual.erase(i)
   balls[i].hide()
  else:
   balls[i].show()
   balls[i].present(item[0],item[1],item[2]+Orb.CHARGE)

func cancel(keep_audio:=false)->void:
 if lab.motion=="17_Death" or disposed:residual.clear()
 action="";previous=-1.
 if is_instance_valid(fire) and fire.is_inside_tree():fire.sample()
 if not keep_audio:
  for h in contacts54:h.stop()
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
 if is_instance_valid(fire):
  for pillar in fire.pillars:
   if is_instance_valid(pillar):pillar.queue_free()
  if is_instance_valid(fire.floorfx):fire.floorfx.queue_free()
 for prop in props:
  if is_instance_valid(prop):prop.queue_free()
 props.clear()

func _exit_tree()->void:dispose()
