extends "res://gahui_trial/gahui_vfx.gd"
## Approved lab barrage. The original duel still uses its original effects.

var _pool: MeshInstance3D
var _surface: ShaderMaterial
var _drops: Array[MeshInstance3D] = []

func _ready() -> void:
 _make_water_pool()
 super()

func _hide_effects() -> void:
 _pool.hide()
 for bead in _drops: bead.hide()
 super()

func draw(action: int, elapsed: float, rig: Rig, camera: Camera3D, deer_chest: Vector3) -> void:
 if action != 4:
  super(action, elapsed, rig, camera, deer_chest)
  return
 _hide_effects()
 var releases := [1.80, 2.23, 3.51]
 _draw_barrage_preparation(elapsed, elapsed - Rig.BARRAGE_LEAD_IN, rig, camera)
 for i in range(releases.size()):
  var age := elapsed - float(releases[i])
  if age < 0.0 or not rig.launches.has(i): continue
  var origin: Vector3 = rig.launches[i]
  var direction := camera.unproject_position(deer_chest) - camera.unproject_position(origin)
  var angle := Vector2(direction.x,-direction.y).angle()
  var last := i == releases.size()-1
  if age < Rig.FLIGHT_SECONDS:
   var progress := age / Rig.FLIGHT_SECONDS
   var point := origin.lerp(deer_chest, progress)
   _draw_frame(_arrows[i], BARRAGE_ARROW, mini(11, floori(progress * 12.0)), 6, Vector2i(192,192),
     Vector2(135,96), .014 if last else .009, camera, point, angle)
   if i == 0 and progress < .20:
    _draw_frame(_cast_handoff, BARRAGE_HANDOFF, mini(4, floori(progress * 25.0)), 5, Vector2i(192,192),
      Vector2(96,96), .011, camera, point, 0.0)
  else:
   var impact_age := age - Rig.FLIGHT_SECONDS
   var frame := floori(impact_age * 30.0)
   if last:
    # Fit the complete stronger finish into the unchanged final pose/recovery.
    var tail := .55
    if impact_age < tail:
     var finish_frame := mini(17, floori(impact_age * 18.0 / tail))
     _draw_frame(_impacts[i], BARRAGE_FINISHER, finish_frame, 6, Vector2i(192,192), Vector2(96,96),
       .022, camera, deer_chest, 0.0)
   elif frame < 8:
    _draw_frame(_impacts[i], BARRAGE_IMPACT, frame, 4, Vector2i(192,192), Vector2(96,96),
      .009, camera, deer_chest, 0.0)


func _draw_barrage_preparation(elapsed: float, shot_time: float, rig: Rig, camera: Camera3D) -> void:
 var sk := rig.skeletons[0]
 var hand_id := sk.find_bone(&"RightHand")
 var staff := rig.staff_tip()
 var hand := sk.to_global(sk.get_bone_global_pose(hand_id).origin) if hand_id >= 0 else staff
 var endpoint := hand.lerp(staff, smoothstep(1.66, 1.80, elapsed))
 _pool_frame(elapsed,rig,camera,endpoint)
 if elapsed < 1.56: return
 var used := 0
 for release in [.63,1.06,2.34]:
  if shot_time >= float(release): used += 1
 if used >= 3: return
 var volume := smoothstep(1.56, 1.68, elapsed) * (1.0 - float(used)/3.0)
 var charge_frame := clampi(roundi(volume * 15.0), 0, 15)
 _cast_reservoir.modulate.a = 1.0 - smoothstep(2.32,2.88,elapsed)*.18
 _draw_frame(_cast_reservoir, BARRAGE_RESERVOIR, charge_frame, 4, Vector2i(192,192), Vector2(96,96), .014,
   camera, endpoint, 0.0)


func _make_water_pool() -> void:
 _pool=MeshInstance3D.new()
 var surface:=PlaneMesh.new()
 surface.size=Vector2.ONE*1.80
 _pool.mesh=surface
 _pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _surface=ShaderMaterial.new()
 _surface.shader=preload("res://gahui_trial/combat_retouch/barrage_pool.gdshader")
 _pool.material_override=_surface
 add_child(_pool)
 _pool.hide()
 for i in 3:
  var droplet:=MeshInstance3D.new()
  var bead:=SphereMesh.new()
  bead.radius=.035;bead.height=.094
  bead.radial_segments=12;bead.rings=6
  droplet.mesh=bead
  droplet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var glass:=StandardMaterial3D.new()
  glass.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  glass.albedo_color=Color("#a4f3fd")
  droplet.material_override=glass
  add_child(droplet);droplet.hide();_drops.append(droplet)


func _pool_frame(t:float,rig:Rig,camera:Camera3D,tip:Vector3) -> void:
 if t>=1.81:return
 var growth:=smoothstep(0.,.56,t)
 var lift:=smoothstep(1.20,1.79,t)
 _pool.position=rig.global_position+Vector3.UP*.014
 _surface.set_shader_parameter("clock",t)
 _surface.set_shader_parameter("amount",growth*(1.-smoothstep(1.39,1.80,t)))
 _surface.set_shader_parameter("radius",lerpf(.54,1.,growth)*(1.-.33*lift))
 _pool.show()
 for i in _drops.size():
  var u:=(t-1.10-float(i)*.10)/.49
  if u<=0. or u>=1.:continue
  var start:=_pool.position+camera.global_basis.x*(.52-.12*i)
  var bend:=camera.global_basis.x*(.14+.04*i)*sin(PI*u)+Vector3.UP*.09*sin(PI*u)
  var bead:MeshInstance3D=_drops[i]
  bead.global_position=start.lerp(tip,smoothstep(0.,1.,u))+bend
  bead.scale=Vector3.ONE*(.1+sin(PI*u)*(.85+.1*i))
  bead.show()
