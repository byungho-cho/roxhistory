extends SceneTree
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const Policy=preload("res://scripts/hunt_formation_policy.gd")
var failures:=0
var checks:=0
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1;print("LIVE472_CHARGE ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 Policy.test_recruits.clear();Policy.recruit_for_test("gahui");Policy.recruit_for_test("bau")
 var ids=["han","uram","saebom","gahui","bau"]
 for slot in 5:
  var app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
  app.application_active=true;app.model.start_new({},true);app.model.state[Catalog.INTRO_SEEN_KEY]=true
  app.model.state[Catalog.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true};app.model.state["hunt_party_selection"]=[ids[slot]]
  await app.enter_game()
  for warm in 4:await physics_frame;await process_frame
  app.hunt_stage=Catalog.route_id(1);app.show_screen("hunt");await process_frame
  var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3;h.start_combat()
  for f in 400:
   h._process(1./60.)
   if is_instance_valid(h.chapter_story_battle):break
  var b=h.chapter_story_battle;var hud=b.huds[slot];var unit=b.units[slot]
  var general_time=-1.;var ultimate_time=-1.;var checked_speed=false;var checked_pause=false
  for f in 600:
   h._process(1./60.)
   if b.elapsed>=1.5 and not checked_speed:
    var before=unit.sp
    h.toggle_speed()
    check(h.battle_speed==2. and unit.sp==before and not hud.normal_countdown.visible and not hud.ultimate_countdown.visible,ids[slot]+" real X2 button preserves the actual SP-driven aperture")
    h.toggle_speed()
    check(h.battle_speed==1. and unit.sp==before and not hud.normal_countdown.visible and not hud.ultimate_countdown.visible,ids[slot]+" real 1X return preserves SP and keeps the aperture and hidden numbers")
    checked_speed=true
   if checked_speed and not checked_pause:
    var before=b.elapsed;var normal=hud.normal_countdown.text;var ultimate=hud.ultimate_countdown.text
    h.request_exit()
    check(is_instance_valid(h.exit_popup),ids[slot]+" real pause popup opens")
    for freeze in 60:h._process(1./60.)
    check(b.elapsed==before and hud.normal_countdown.text==normal and hud.ultimate_countdown.text==ultimate,ids[slot]+" real pause freezes actual SP clock and countdown")
    h.resume_battle();checked_pause=true
   if general_time<0. and unit.sp+.000001>=2.:
    general_time=b.elapsed;check(not hud.normal_countdown.visible and not hud.normal_border_arc.visible and hud.badge_border_arc.visible,ids[slot]+" real 2SP readiness lights only the lower normal target")
   if ultimate_time<0. and unit.sp+.000001>=3.:
    ultimate_time=b.elapsed;check(not hud.ultimate_countdown.visible and hud.linked_outer_glow.visible,ids[slot]+" real 3SP readiness lights ultimate boundary")
   if f%3==0:await process_frame
   if ultimate_time>=0. and b.elapsed>ultimate_time+.3:break
  check(absf(general_time-4.)<.04 and absf(ultimate_time-7.)<.04,ids[slot]+" unchanged 4/4/3 charging reaches 2SP at 4s and 3SP at 7s from one SP")
  check(hud.normal_entries==1 and hud.chain_entries==1,ids[slot]+" real battle raises each readiness pop only once")
  # Existing normal action from full charge retains its remainder; the UI never spends SP.
  var before=unit.sp
  hud.badge_button.pressed.emit()
  check(is_equal_approx(unit.sp,before-2.),ids[slot]+" actual lower-circle action retains the third SP")
  b._sync_skill_huds(0.)
  check(is_zero_approx(hud.badge_art.material.get_shader_parameter("reveal")) and is_zero_approx(hud.chain_art.material.get_shader_parameter("reveal")),ids[slot]+" real post-skill SP drives the remaining radial reveal")
  if slot==0:
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("D:/workspace/roxhistory/build/qa-integrated472/live-han-after-normal.png")
  app.queue_free();await process_frame;await process_frame
 Policy.test_recruits.clear()
 print("LIVE472_CHARGE RESULT ",checks," checks ",failures," failures");quit(int(failures>0))
