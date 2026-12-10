extends SceneTree
const OUT='D:/workspace/roxhistory/build/qa-levelup-entry487'
var app
var checks=0
var failures=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
 checks+=1;print('ENTRY487 ','PASS ' if ok else 'FAIL ',label)
 if not ok:failures+=1
func frames(n:int):
 for i in n:
  if is_instance_valid(app):app.application_active=true
  await process_frame;await RenderingServer.frame_post_draw
func seconds(s:float):await create_timer(s).timeout;await frames(2)
func touch(point:Vector2,down:bool):
 var e=InputEventScreenTouch.new();e.index=8;e.position=point;e.pressed=down;root.push_input(e,true)
func tap(point:Vector2):touch(point,true);await frames(1);touch(point,false);await frames(2)
func action_phase(label:String):
 var v=app.hero_level_up
 await seconds(.85)
 ck(v.selected==0 and v.hero_video.stream==v.LEVEL_UP_CLIPS[0][1] and not v.hero_video.loop,label+' starts approved action automatically')
 var p=v.hero_video.stream_position
 ck(v.hero_video.visible and not v.hero_video.paused and p>.2,label+' decoded action progresses visibly')
 root.get_texture().get_image().save_png(OUT+'/'+label+'.png')
 await seconds(.65)
 ck(v.hero_video.stream_position>p and v.hero_video.stream==v.LEVEL_UP_CLIPS[0][1],label+' action continues without idle reset')
 await seconds(2.25)
 ck(v.hero_video.stream==v.LEVEL_UP_CLIPS[0][0] and v.hero_video.loop,label+' finishes once and returns to idle')
 var generation=v.motion_generation
 await seconds(.4)
 ck(v.motion_generation==generation,label+' idle does not restart the action repeatedly')
func run():
 if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
 create_timer(150.).timeout.connect(func():quit(99))
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,720)
 app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await frames(1)
 app.hunt_background_suppressed=true;app.model.start_new({},true)
 await app.enter_game();await physics_frame;await physics_frame
 app.show_screen('hero_level_up');await action_phase('screen-entry')
 var v=app.hero_level_up
 await tap(v.roster[1].get_global_rect().get_center());await seconds(1.2)
 ck(v.selected==1,'roster switches to Uram')
 await tap(v.roster[0].get_global_rect().get_center());await action_phase('roster-return')
 await tap(v.forward.get_global_rect().get_center());await seconds(1.2)
 ck(v.selected==1,'next arrow switches to Uram')
 await tap(v.previous.get_global_rect().get_center());await action_phase('arrow-return')
 await tap(v.forward.get_global_rect().get_center());await seconds(1.2)
 var point=v.board.get_global_transform()*Vector2(800,440)
 touch(point,true);await frames(1)
 var e=InputEventScreenDrag.new();e.index=8;e.position=point+Vector2(230,0);root.push_input(e,true);await frames(1)
 ck(v.active_foreground.position.x>0 and v.valley_camera<1,'drag preserves independent foreground and panorama')
 touch(e.position,false);await action_phase('swipe-return')
 var hero_point=v.hero_video.get_global_transform()*(Vector2(360,380)*v.hero_video.size/Vector2(720,720))
 await tap(hero_point);await action_phase('direct-touch')
 root.size=Vector2i(1280,966);app.show_screen('title');await frames(2);app.show_screen('hero_level_up');await action_phase('fold-ratio-reentry')
 print('ENTRY487 RESULT ',checks,' checks ',failures,' failures')
 FileAccess.open(OUT+'/last-result.json',FileAccess.WRITE).store_string(JSON.stringify({'checks':checks,'failures':failures}))
 if failures==0 and OS.has_feature('windows'):
  if not app.save_and_quit_windows():quit(8)
 else:
  app.queue_free();await process_frame;quit(int(failures>0))
