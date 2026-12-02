extends "res://scripts/hunt_duel_lab.gd"
const Gahui = preload("res://gahui_trial/gahui_rig.gd")
const GahuiVfx = preload("res://gahui_trial/gahui_vfx.gd")
const GAHUI_LAB_SCALE := 1.5
const FLOWER_DEER_LAB_SCALE := .78
const DEER_ORIGIN := Vector3(3.05,0,-1.0)
const DUEL_ACTIONS := {"idle":0,"walk":1,"run":2,"attack":3,"skill":4,"chain":5,"hit":6}
const DUEL_WATER_ARROW_DAMAGE := 9
const DUEL_HEAL := 38
var gahui: Gahui
var vfx: GahuiVfx
var mode_label: Label
var help_label: Label
var selected_index := 0
var segment_t := 0.0
var autoplay := false
var recording := false
var end_hold := 0.0
var drill_buttons: Array[Button] = []
var start_position := Vector3.ZERO
var shot_total := 0
var motion_coverage := {}
var deer
var impact_elapsed := 0.0
var close_button: Button
var duel_healed := false
var run_walk_button: Button
var run_walk_elapsed:=-1.0
var run_walk_phase:=""

func _ready() -> void:
 show_final_test35 = true
 super()
 if test_ally == "gahui":
  name = "GahuiDuelLab"
  _install_duel_gahui()
  if is_instance_valid(app):
   _lab_button("우람 3대3", Rect2(250,16,120,40), app.start_squad_parry_lab).name = "UramSquadLabEntry"
   _lab_button("가희 리터치", Rect2(380,16,142,40), app.start_gahui_retouch_lab).name = "GahuiCombatRetouchEntry"
  return
 name = "GahuiMotionPreview"
 arena.hide()
 set_process_input(false)
 set_process(false)
 call_deferred("_install_gahui")

func _scale_gahui_model(multiplier: float) -> void:
 var visual := gahui.models[0]
 visual.scale *= multiplier
 visual.position.y *= multiplier

func _install_duel_gahui() -> void:
 for mesh: MeshInstance3D in a.preview.pivot.find_children("*", "MeshInstance3D", true, false):
  mesh.hide()
 gahui = Gahui.new()
 shared_world.scene.add_child(gahui)
 gahui.position=shared_world.bodies[0].position
 gahui.initialize(shared_world.bodies[1])
 _scale_gahui_model(character_preview_scale() * (60.0 / 74.0))
 gahui.shot_arrived.connect(_duel_shot_arrived)
 vfx = GahuiVfx.new()
 shared_world.scene.add_child(vfx)
 _render_actors()

func _ally_duel_head() -> Vector2:
 if not is_instance_valid(gahui) or not gahui.rig_ready:
  return super()
 var rig := gahui.skeletons[0]
 var head := rig.find_bone("Head")
 return shared_world.project(rig.to_global(rig.get_bone_global_pose(head).origin)) if head >= 0 else super()

func _act(side: int, key: String) -> void:
 if test_ally != "gahui" or side != 0:
  super(side, key)
  return
 motion[0]=key
 age[0]=0.0
 frame_contact[0]=-1.0
 a.duration=Gahui.TIMES[DUEL_ACTIONS[key]]
 duel_healed=false
 next_attack[0]=rules.elapsed+BASIC_CADENCE[0]
 gahui.switch_to(DUEL_ACTIONS[key])

func _render_actors(delta:=0.0) -> void:
 super(delta)
 if test_ally != "gahui" or not is_instance_valid(gahui):
  return
 gahui.visible=rules.hp[0]>0
 if not gahui.visible or not rules.living():
  vfx.clear()
  return
 var action: int=DUEL_ACTIONS.get(motion[0],0)
 gahui.position=shared_world.bodies[0].position
 var facing: Vector3=shared_world.bodies[1].position-gahui.position
 facing.y=0.0
 if facing.length_squared()>.001:
  gahui.look_at(gahui.position+facing,Vector3.UP,true)
 if action!=gahui.active:
  gahui.switch_to(action)
 var clock: float=age[0]
 gahui.step_at(clock)
 # Keep the motion on the shared physical body's footline.
 gahui.position=shared_world.bodies[0].position
 var target: Vector3=shared_world.bodies[1].position+Vector3.UP*(.95*character_preview_scale())
 vfx.draw(action,clock,gahui,shared_world.camera,target)
 if action==5 and not duel_healed and clock>=Gahui.HEAL_RELEASE:
  duel_healed=true
  rules.hp[0]=mini(rules.full_hp(0),rules.hp[0]+DUEL_HEAL)

func _duel_shot_arrived(_index: int) -> void:
 if not rules.living() or motion[0] not in ["attack","skill"]:
  return
 var damage: int=DUEL_WATER_ARROW_DAMAGE if motion[0]=="skill" else RallyCloud.SOLO_BASE
 if rules.damage(1,damage):
  _die(1)
 elif motion[1] in ["idle","walk"]:
  _react(1,"hit")

func _install_gahui():
 if not is_instance_valid(shared_world):
  push_error("Gahui test requires the standard hunt shared world")
  _fail_trial(2)
  return
 touch_buttons.clear()
 for c in arena.get_children():
  if c!=field and c is CanvasItem: c.hide()
 for c in field.get_children():
  if c!=shared_world and c is CanvasItem: c.hide()
 a.preview.set_enabled(false)
 a.preview.pivot.hide()
 a.preview.pivot.queue_free()
 b.play("idle")
 shared_world.bodies[1].position = DEER_ORIGIN
 b.preview.pivot.rotation.y = -1.4
 b.preview.pivot.scale *= FLOWER_DEER_LAB_SCALE * character_preview_scale() * (70.0 / 78.0)

 gahui = Gahui.new()
 shared_world.scene.add_child(gahui)
 start_position = Vector3(-3.65,0,1.85)
 gahui.position = start_position
 gahui.look_at(Vector3(shared_world.bodies[1].position.x,0,shared_world.bodies[1].position.z),Vector3.UP,true)
 gahui.initialize(shared_world.bodies[1])
 if not gahui.rig_ready:
  _fail_trial(3)
  return
 # Resize the model about the original footline, without resizing the world effects.
 _scale_gahui_model(GAHUI_LAB_SCALE * character_preview_scale() * (60.0 / 142.0))
 vfx = GahuiVfx.new()
 shared_world.scene.add_child(vfx)
 gahui.shot_started.connect(func(_point:Vector3):shot_total+=1)
 gahui.shot_arrived.connect(_hit_deer)
 var driver := load("res://gahui_trial/deer_lab_motion.gd") as Script
 if driver==null:
  push_error("Flower deer target driver missing")
  _fail_trial(5)
  return
 deer=driver.new()
 deer.setup(b,shared_world.bodies[1],gahui)
 _plaque(Rect2(12,10,650,52))

 mode_label = _label("",Rect2(283,18,220,45),18)
 mode_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 mode_label.position.x+=13
 help_label=_label("모션 확인용 · 실제 피해와 치유 수치는 적용하지 않습니다",Rect2(90,454,780,27),15)
 _plaque(Rect2(100,486,763,42))
 var button_widths := [54,54,68,52,89,103,91,101]
 var left := 106
 for i in Gahui.LABELS.size():
  var width: int=button_widths[i]
  var motion_button:=_lab_button("3SP 치유" if i == 5 else Gahui.LABELS[i],Rect2(left,491,width,32),_on_action.bind(i))
  motion_button.add_theme_font_size_override("font_size",14)
  motion_button.clip_text=true
  motion_button.size=Vector2(width,32)
  drill_buttons.append(motion_button)
  left+=width+4
 drill_buttons.append(_lab_button("전체 재생",Rect2(left,491,104,32),_start_all))
 run_walk_button=_lab_button("달리기 → 걷기",Rect2(508,20,154,34),_on_run_to_walk)
 run_walk_button.name="GahuiRunToWalk"
 close_button=_lab_button("닫기",Rect2(874,20,60,34),_exit)
 deer.reset()
 deer.play("idle")
 deer.sample(0.0)
 _play(0)
 arena.show()
 recording = "--record" in OS.get_cmdline_user_args()
 if "--verify" in OS.get_cmdline_user_args():
  _verify_gahui()
  return
 set_process_input(true)
 set_process(true)
 if recording:_start_all()

func _lab_button(value:String, rect:Rect2, pressed:Callable) -> Button:
 var button:=_button(value,rect,pressed)
 button.add_theme_font_size_override("font_size",14)
 button.clip_text=true
 button.size=rect.size
 touch_buttons.append(button)
 return button

func _input(event:InputEvent):
 if event is InputEventMouse or event is InputEventScreenTouch:
  super(event)
  return
 if event.is_action_pressed("ui_cancel"):
  _exit()
  get_viewport().set_input_as_handled()



func _on_action(i:int):
 autoplay=false
 gahui.position=start_position
 _play(i)

func _on_run_to_walk() -> void:
 autoplay=false
 impact_elapsed=0.0
 end_hold=0.0
 deer.play("idle")
 gahui.position=start_position
 _play(0)
 gahui.begin_run_to_walk()
 run_walk_elapsed=0.0
 run_walk_phase=gahui.step_run_to_walk(0.0)
 mode_label.text="가희 · 달리기 → 걷기"

func _start_all() -> void:
 autoplay=true
 gahui.position=start_position
 _play(0)

func _play(i:int):
 run_walk_elapsed=-1.0
 selected_index=i
 segment_t=0.0
 gahui.switch_to(i)
 gahui.step_at(0.0)
 vfx.clear()
 mode_label.text="가희 · "+Gahui.LABELS[i]
 motion_coverage[i] = true

func _process(delta:float):
 if test_ally == "gahui":
  super(delta)
  return
 segment_t += delta

 if run_walk_elapsed>=0.0:
  run_walk_elapsed=minf(Gahui.RUN_WALK_SECONDS,run_walk_elapsed+delta)
  run_walk_phase=gahui.step_run_to_walk(run_walk_elapsed)
  deer.sample(run_walk_elapsed)
  if run_walk_elapsed>=Gahui.RUN_WALK_SECONDS:_play(0)
  return
 if segment_t>=float(Gahui.TIMES[selected_index]):
  # Always sample the ending pose and events, even after a long frame.
  gahui.step_at(float(Gahui.TIMES[selected_index]))
  if autoplay:
   if selected_index==Gahui.LABELS.size()-1:
    if recording:
     print("RECORD ",Gahui.LABELS.size()," states; projectiles=",shot_total)
     get_tree().quit()
     return
    autoplay=false
    _play(0)
   else:
    gahui.position=start_position
    _play(selected_index+1)
  else:
   _play(0)
 gahui.step_at(segment_t)
 _draw_vfx(segment_t)
 impact_elapsed+=delta
 if end_hold>0.0:
  end_hold=maxf(0.0,end_hold-delta)
  if end_hold==0.0:
   impact_elapsed=0.0
   deer.play("idle")
 deer.sample(impact_elapsed)



func _draw_vfx(t:float) -> void:
 var deer_chest := shared_world.bodies[1].global_position + Vector3.UP * (.95 * FLOWER_DEER_LAB_SCALE * character_preview_scale())
 vfx.draw(selected_index,t,gahui,shared_world.camera,deer_chest)

func _fail_trial(code:int) -> void:
 if app==null:
  get_tree().quit(code)
 else:
  _exit()

func _hit_deer(_index:int):
 deer.play("hit")
 impact_elapsed=0.0
 end_hold=maxf(.14,float(deer.duration))
func _verify_gahui():
 for id in Gahui.LABELS.size():
  drill_buttons[id].pressed.emit()
  for frame in range(int(float(Gahui.TIMES[id])*60.0)):
   gahui.step_at(float(frame)/60.0)
 var h:=shared_world.camera.unproject_position(gahui.global_position).distance_to(shared_world.camera.unproject_position(gahui.global_position+Vector3.UP*(Gahui.DISPLAY_HEIGHT*GAHUI_LAB_SCALE)))*shared_world.display.scale.y
 var tip_error:float=gahui.staff_tip().distance_to(gahui.global_position)
 print("GAHUI_QA motion_states=",motion_coverage.size()," projectiles=",shot_total," projected_height=",h," tip_distance=",tip_error)
 var full_bounds:=true
 for k in range(drill_buttons.size()-1):
  full_bounds=full_bounds and drill_buttons[k].get_rect().end.x<=drill_buttons[k+1].position.x
 var sk:=gahui.skeletons[0]
 var head:=sk.find_bone(&"Head")
 drill_buttons[Gahui.STRONG_HIT].pressed.emit()
 var origin_pos:=gahui.position
 gahui.step_at(.10)
 var instant:=gahui.position.is_equal_approx(origin_pos) and sk.get_bone_pose_rotation(head).angle_to(gahui.hit_anchor[head].basis.get_rotation_quaternion())>.10
 gahui.step_at(.49)
 var recoil:=gahui.position-origin_pos
 var back_only:=recoil.dot(gahui.transform.basis.z)<-.48 and absf(recoil.dot(gahui.transform.basis.x))<.001
 gahui.step_at(Gahui.STRONG_HIT_RECOVERY)
 var recovered:=gahui.position.is_equal_approx(origin_pos) and sk.get_bone_pose_rotation(head).angle_to(gahui.hit_anchor[head].basis.get_rotation_quaternion())<.01
 drill_buttons[5].pressed.emit()
 gahui.step_at(0.0)
 var tip_start:=gahui.staff_tip()
 gahui.step_at(Gahui.HEAL_RELEASE)
 var heal_lift:=gahui.staff_tip().y-tip_start.y
 gahui.step_at(Gahui.HEAL_DURATION)
 var heal_end:=gahui.staff_tip().distance_to(tip_start)
 print("GAHUI_QA strong snap-first=",instant," back-only=",back_only," exact return=",recovered," heal tip rise=",heal_lift," heal return=",heal_end," nonoverlapping buttons=",full_bounds)
 if motion_coverage.size()!=8 or shot_total!=4 or h<88.5 or h>93.0 or tip_error<1.125 or tip_error>3.60 or not full_bounds or not instant or not back_only or not recovered or heal_lift<.23 or heal_end>.16:
  get_tree().quit(4)
  return
 print("GAHUI_QA PASS")
 get_tree().quit()

func _exit_tree():
 if is_instance_valid(battle_camera) and is_instance_valid(battle_camera.damage_numbers) and battle_camera.damage_numbers.get_parent()==null:
  battle_camera.damage_numbers.free()
 super()

