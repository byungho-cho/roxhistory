extends SceneTree
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const OUT="D:/workspace/roxhistory/build/qa-combat481"
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
 checks+=1;print('DEVICE481 ','PASS ' if ok else 'FAIL ',label)
 if not ok:failures+=1
func tap(at:Vector2):
 var e:=InputEventScreenTouch.new();e.index=8;e.position=at;e.pressed=true;root.push_input(e,true);await process_frame
 e=InputEventScreenTouch.new();e.index=8;e.position=at;root.push_input(e,true);await process_frame
func uv(h,p:Vector2)->Vector2:return (h.canvas.get_transform()*h.battlefield.get_transform()*p-h.ground.position)/h.ground.size
func shot(name:String):
 await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OUT+'/'+name+'.png')
func run():
 if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
 create_timer(180.).timeout.connect(func():quit(99))
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 for dims in [Vector2i(1280,720),Vector2i(1280,966)]:
  root.size=dims
  var app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await process_frame
  app.application_active=true;app.hunt_background_suppressed=true;app.model.start_new({},true)
  app.model.state['hunt_formation_cells']={'han':0,'uram':1,'saebom':2}
  app.model.state[Catalog.CLEARS_KEY]={'ch1-01':true}
  await app.enter_game();await physics_frame;await physics_frame
  app.show_screen('hunt_select');await process_frame
  app.show_modal('reset fixture','',[])
  app._reset_hunt_progress(func():pass)
  ck(not app.model.state.has('hunt_formation_cells'),'reset deletes stale cell save '+str(dims))
  ck(not app.hunt_preparation_paths(Catalog.route_id(1)).has('res://scripts/hunt_duel_local_squad.gd'),'first solo story does not preload unused squad backend')
  app.model.state['hunt_formation_cells']={'han':0}
  app.hunt_stage=Catalog.route_id(1);app.show_screen('hunt');await process_frame
  var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
  ck(h.assigned_cells[0]==4 and h.prep_ally_indices==[0],'first story fixed Han front-middle despite stale save')
  h.move_hunter(0);ck(h.assigned_cells[0]==4,'first-story cell cannot be overwritten by manual move')
  var labels=h.preparation.find_children('*','Label',true,false)
  ck(labels.any(func(label):return label.text=='전투 시작') or h.preparation.find_children('*','Button',true,false).any(func(button):return button.text=='전투 시작'),'preparation shows battle-start caption')
  await shot('first-preparation-'+str(dims.y))
  var feet=h.hunters[0].position
  h.zoom=1.25;h.pan=Vector2(25,-12);h.update_camera(0.)
  var before=h.battlefield.get_transform();h.start_combat();h.update_camera(0.)
  ck(h.battlefield.get_transform().is_equal_approx(before),'camera return starts from current frame without snap')
  h._process(.275)
  var midway=h.battlefield.get_transform()
  ck(not midway.is_equal_approx(before) and not h.battlefield.scale.is_equal_approx(h.prepared_neutral_scale),'center and zoom interpolate during VS')
  h._process(.285)
  ck(h.zoom==1. and h.battlefield.scale.is_equal_approx(h.prepared_neutral_scale),'default combat zoom reached together before commit')
  ck(h.hunters[0].position.is_equal_approx(feet),'fixed deployment remains same world position before combat')
  for i in 110:h._process(1./60.)
  var p=h.hunters[0].position;var anchor=uv(h,p)
  var hud_rect=h.exit_button.get_global_rect()
  var down:=InputEventScreenTouch.new();down.index=3;down.position=Vector2(600,500);down.pressed=true
  h._input(down);h._gui_input(down)
  var drag:=InputEventScreenDrag.new();drag.index=3;drag.position=Vector2(625,508);drag.relative=Vector2(25,8);h._input(drag);h.update_camera(0.)
  ck(uv(h,p).distance_to(anchor)<.00001,'one-finger drag keeps ground/actor/ring coordinates aligned')
  var up:=InputEventScreenTouch.new();up.index=3;up.position=drag.position;h._input(up)
  down=InputEventScreenTouch.new();down.index=3;down.position=Vector2(550,500);down.pressed=true;h._input(down)
  var second:=InputEventScreenTouch.new();second.index=4;second.position=Vector2(700,500);second.pressed=true;h._input(second)
  drag=InputEventScreenDrag.new();drag.index=4;drag.position=Vector2(730,500);drag.relative=Vector2(30,0);h._input(drag);h.update_camera(0.)
  ck(h.zoom>1. and uv(h,p).distance_to(anchor)<.00001,'two-finger pinch keeps ground/actor/ring coordinates aligned')
  ck(h.exit_button.get_global_rect()==hud_rect,'fixed HUD is unaffected by world drag and zoom')
  h.touch_points.clear();h.pan_pointer=-2
  h.pause_battle()
  var slider=h.pause_end
  ck(slider.label.get_theme_font('font').variation_opentype.get(0x77676874)==700.,'exit slider text is bold')
  slider._press(9,Vector2(20,20));slider._drag(Vector2(150,20))
  ck(absf(slider.thumb.position.x-(2+(286-47)*slider.progress))<.01,'thumb follows shared progress during drag')
  slider._release(9,false);await create_timer(.05).timeout
  ck(slider.progress>0. and slider.progress<.55,'incomplete slide animates back rather than teleporting')
  await create_timer(.2).timeout;ck(slider.progress==0. and h.pause_exit_countdown==null,'incomplete slide ends at paused initial state')
  for age in [0.,1.05,2.05]:
   h._request_battle_end();var countdown=h.pause_exit_countdown;countdown.advance(age)
   ck(countdown.cancel_button.get_theme_stylebox('normal').get_border_width(SIDE_LEFT)==2,'cancel has visible button border '+str(age))
   if age==0.:await shot('pause-cancel-'+str(dims.y))
   await tap(countdown.cancel_button.get_global_rect().position+Vector2(12,12))
   ck(h.pause_exit_countdown==null and is_instance_valid(h.exit_popup) and h.pause_end.visible and h.pause_end.progress==0.,'whole cancel button returns to paused slider at '+str(age))
  h._request_battle_end();h.pause_exit_countdown.advance(3.01)
  ck(app.screen=='hunt_select' and app.hunt==null,'no input ends battle after three seconds')
  app.model.state[Catalog.CLEARS_KEY]={'ch1-01':true}
  app.model.state['hunt_formation_cells']={'han':0}
  ck(app.hunt_preparation_paths(Catalog.route_id(1)).has('res://scripts/hunt_duel_local_squad.gd'),'replay warms the required backend before VS')
  app.show_screen('hunt');await process_frame
  var replay=app.hunt;replay.set_process(false);replay.advance_arrival(replay.arrival_duration)
  ck(replay.assigned_cells[0]==0,'cleared replay restores freely chosen saved cell')
  replay.selected_hunter=0;replay.move_hunter(2)
  ck(replay.assigned_cells[0]==2,'cleared replay remains freely movable')
  app.queue_free();for i in 6:await process_frame
 print('DEVICE481 RESULT ',checks,' checks ',failures,' failures');quit(int(failures>0))

