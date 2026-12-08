extends SceneTree
const HUD=preload("res://scripts/duel_skill_hud.gd")
const Charge=preload("res://scripts/hunt_skill_charge.gd")
var failures:=0
var checks:=0
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1;print("CHARGE_UI ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func frame():
 await process_frame;await RenderingServer.frame_post_draw
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.content_scale_size=Vector2i.ZERO
 for fps in [30,60,120]:
  var sp=0.
  for f in 11*fps:
   sp=Charge.advance(sp,1./fps)
   if f==4*fps-1:check(is_equal_approx(sp,1.),"unchanged first 4 second charge at "+str(fps)+" FPS")
   if f==8*fps-1:check(is_equal_approx(sp,2.),"unchanged 8 second normal threshold at "+str(fps)+" FPS")
  check(is_equal_approx(sp,3.),"unchanged 11 second ultimate threshold at "+str(fps)+" FPS")
 check(is_equal_approx(Charge.advance(0.,4.*2.),2.) and is_equal_approx(Charge.advance(0.,5.5*2.),3.),"unchanged 2X simulation charging")
 var expected=[[0.,8.,11.],[1.,4.,7.],[1.25,3.,6.],[1.5,2.,5.],[2.,0.,3.],[2.5,0.,1.5],[3.,0.,0.]]
 for row in expected:
  check(is_equal_approx(Charge.remaining_seconds(row[0],2.),row[1]) and is_equal_approx(Charge.remaining_seconds(row[0],3.),row[2]),"read-only cumulative seconds from fractional SP "+str(row[0]))
 for id in ["hangyeol","uram","saebom","gahui","bau"]:
  var h=HUD.new();root.add_child(h);h.position=Vector2(220,130);h.reset(id)
  h.sync(1.,100,100,true,true,0.)
  check(h.normal_off.texture==HUD.OFF_NORMAL[id] and h.ultimate_off.texture==HUD.OFF_ULTIMATE[id],id+" uses its exact two supplied OFF images")
  check(h.normal_countdown.text=="4" and h.ultimate_countdown.text=="7",id+" starts with one SP and shows 4 / 7")
  check(h.normal_off.visible and h.ultimate_off.visible and not h.badge_glow.visible and not h.chain_glow.visible and not h.badge_art.visible and not h.chain_foreground.visible,id+" composite OFF has no underlying coloured layers")
  check(h.normal_countdown.get_theme_color("font_color")==Color.WHITE and h.ultimate_countdown.get_theme_color("font_color")==Color.WHITE,id+" countdown is white")
  h.sync(1.,100,100,true,true,0.,null,{"charge_rate":2.})
  check(h.normal_countdown.text=="2" and h.ultimate_countdown.text=="4",id+" 2X recalculates immediately without advancing SP")
  h.sync(1.,100,100,true,true,0.,null,{"charge_rate":1.})
  check(h.normal_countdown.text=="4" and h.ultimate_countdown.text=="7",id+" returning to 1X recalculates immediately")
  h.sync(2.,100,100,true,true,0.)
  check(not h.normal_countdown.visible and h.ultimate_countdown.text=="3" and not h.normal_off.visible and h.badge_art.visible,id+" normal readiness removes number and restores original colour")
  check(h.normal_entries==1 and is_zero_approx(h.normal_pop_age),id+" ready transition starts exactly one pop")
  check(h.normal_border_arc.visible and h.badge_border_arc.visible and not h.linked_outer_glow.visible and not h.normal_rim_halo.visible,id+" portrait and normal icon use one source of gold electricity")
  h.sync(2.,100,100,true,true,.080)
  check(is_equal_approx(h.badge.scale.x,1.17) and h.portrait_button.scale==Vector2.ONE,id+" 80ms is 117 percent; portrait remains fixed")
  var centre=h.chain_button.circle_center;var radius=h.chain_button.circle_radius;var origin=h.chain_button.position
  h.sync(2.,100,100,true,true,.085)
  check(is_equal_approx(h.badge.scale.x,.98),id+" 165ms is 98 percent")
  h.sync(2.,100,100,true,true,.095)
  check(is_equal_approx(h.badge.scale.x,1.) and h.normal_entries==1 and not h.normal_pulse.visible,id+" 260ms returns to normal and stops both thin waves")
  h.sync(3.,100,100,true,true,0.)
  check(h.chain_entries==1 and not h.ultimate_countdown.visible and h.linked_outer_glow.visible and h.normal_border_arc.visible,id+" 3SP retains both readiness indicators")
  h.sync(3.,100,100,true,true,.080)
  check(is_equal_approx(h.chain_frame.scale.x,1.17) and h.chain_button.circle_center==centre and h.chain_button.circle_radius==radius and h.chain_button.position==origin,id+" ultimate pop cannot move or resize its input circle")
  var age=h.ultimate_pop_age;var electric_age=h.chain_age
  h.sync(3.,100,100,true,false,1.,false,{"paused":true})
  check(h.ultimate_pop_age==age and h.chain_age==electric_age and h.linked_outer_glow.visible,id+" pause freezes pop and electricity rather than hiding readiness")
  h.sync(3.,100,100,true,true,0.)
  check(h.normal_entries==1 and h.chain_entries==1,id+" pause/resume does not retrigger pops")
  h.sync(1.,100,100,true,true,0.)
  check(h.normal_countdown.text=="4" and h.ultimate_countdown.text=="7" and h.normal_off.visible and h.badge.scale==Vector2.ONE,id+" 3SP minus 2SP keeps one SP and resets waiting visuals")
  h.sync(0.,100,100,true,true,0.)
  check(h.normal_countdown.text=="8" and h.ultimate_countdown.text=="11",id+" ultimate use from 3SP returns to 8 / 11")
  h.sync(1.,100,100,true,false,0.,false,{"normal_unlocked":false,"ultimate_unlocked":false})
  check(not h.normal_countdown.visible and not h.ultimate_countdown.visible,id+" locked skills have no countdown")
  h.sync(1.,100,100,true,false,0.,false,{"incapacitated":true})
  check(not h.normal_countdown.visible and not h.ultimate_countdown.visible,id+" incapacitated actor has no countdown")
  h.sync(0.,0,100,false,false,0.)
  check(not h.normal_countdown.visible and not h.ultimate_countdown.visible and not h.normal_border_arc.visible,id+" dead actor has no countdown or ready feedback")
  h.reset(id);h.sync(3.,100,100,true,true,0.)
  check(not is_finite(h.normal_pop_age) and not is_finite(h.ultimate_pop_age) and h.normal_entries==0 and h.chain_entries==0,id+" reopening an already charged HUD never replays a pop")
  var centres=[Vector2(79.6,59),HUD.NORMAL_CENTER,HUD.ULTIMATE_CENTER];var radii=[59.,35.25,47.025]
  for pair in [[0,1],[0,2],[1,2]]:
   var a=pair[0];var b=pair[1]
   check(absf(centres[a].distance_to(centres[b])-radii[a]-radii[b]-10.)<.001,id+" equal ten-unit base rim gap")
  h.queue_free();await process_frame
 print("CHARGE_UI RESULT ",checks," checks ",failures," failures")
 quit(int(failures>0))
