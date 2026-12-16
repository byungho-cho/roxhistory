extends SceneTree
const OUT='D:/workspace/roxhistory/build/han62qa'
var app
var checks=0
var failures=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
 checks+=1;print('HAN62 ','PASS ' if ok else 'FAIL ',label)
 if not ok:failures+=1
func frames(n:int):
 for i in n:
  if is_instance_valid(app):app.application_active=true
  await process_frame;await RenderingServer.frame_post_draw
func seconds(s:float):await create_timer(s).timeout;await frames(2)
func touch(point:Vector2,down:bool):
 var e=InputEventScreenTouch.new();e.index=8;e.position=point;e.pressed=down;root.push_input(e,true)
func tap(point:Vector2):touch(point,true);await frames(1);touch(point,false);await frames(2)
func idle_phase(label:String):
 var v=app.hero_level_up
 await seconds(.85)
 ck(v.selected==0 and v.hero_video.stream==v.HAN_LEVELUP_CLIPS[0] and v.hero_video.loop,label+' starts idle')
 ck(v.hero_video.visible and not v.hero_video.paused and v.hero_video.stream_position>.2,label+' decoder progresses')
 ck(not v.auto_voice_pending and not v.touch_voice.playing and not v.gear.armed and not v.gear.playing,label+' silent')
 root.get_texture().get_image().save_png(OUT+'/'+label+'.png')
func check_touch():
 var v=app.hero_level_up
 var meat=app.model.state.meat
 var pos=v.hero_video.get_global_transform()*(v.hero_video.size*Vector2(.5,.53))
 await tap(pos)
 ck(v.hero_video.stream==v.HAN_LEVELUP_CLIPS[1] and not v.hero_video.loop,'tap starts 62')
 var generation=v.motion_generation
 await seconds(.2)
 await tap(pos)
 ck(v.motion_generation==generation+1 and not v.hero_video.loop,'rapid tap restarts')
 ck(v.hero_video.bus==&'SFX' and v.hero_video.volume_db==-5. and not v.touch_voice.playing and not v.gear.playing and not v.gear.armed,'embedded audio only')
 app.application_active=false
 v._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 await process_frame
 var t=v.hero_video.stream_position
 await create_timer(.25).timeout
 ck(absf(t-v.hero_video.stream_position)<.05,'pause freezes decoder')
 app.application_active=true
 v._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 await seconds(5.2)
 ck(v.hero_video.stream==v.HAN_LEVELUP_CLIPS[1] and v.hero_video.stream_position>5.,'action not cut short')
 await seconds(.65)
 ck(v.hero_video.stream==v.HAN_LEVELUP_CLIPS[0] and v.hero_video.loop,'completion to idle')
 ck(app.model.state.meat==meat,'no growth charge')
 generation=v.motion_generation
 await seconds(8.15)
 ck(v.motion_generation==generation and v.hero_video.loop,'idle wraps without another cast')
func run():
 if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
 create_timer(150.).timeout.connect(func():quit(99))
 DirAccess.make_dir_recursive_absolute(OUT)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,720)
 app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await frames(1)
 app.hunt_background_suppressed=true;app.model.start_new({},true);app.model.state.meat=10000
 await app.enter_game();await physics_frame;await physics_frame
 app.show_screen('hero_level_up');await idle_phase('screen-entry')
 var v=app.hero_level_up
 await tap(v.roster[1].get_global_rect().get_center());await seconds(1.2)
 ck(v.selected==1,'roster switches to Uram')
 await tap(v.roster[0].get_global_rect().get_center());await idle_phase('roster-return')
 await tap(v.forward.get_global_rect().get_center());await seconds(1.2)
 ck(v.selected==1,'next arrow switches to Uram')
 await tap(v.previous.get_global_rect().get_center());await idle_phase('arrow-return')
 await tap(v.forward.get_global_rect().get_center());await seconds(1.2)
 var point=v.board.get_global_transform()*Vector2(800,440)
 touch(point,true);await frames(1)
 var e=InputEventScreenDrag.new();e.index=8;e.position=point+Vector2(230,0);root.push_input(e,true);await frames(1)
 ck(v.active_foreground.position.x>0 and v.valley_camera<1,'drag preserves independent foreground and panorama')
 touch(e.position,false);await idle_phase('swipe-return')
 await check_touch()
 root.size=Vector2i(1280,966);app.show_screen('title');await frames(2);app.show_screen('hero_level_up');await idle_phase('fold-ratio-reentry')
 await check_touch()
 if checks!=34:failures+=1
 print('HAN62 RESULT ',checks,' checks ',failures,' failures')
 FileAccess.open(OUT+'/last-result.json',FileAccess.WRITE).store_string(JSON.stringify({'checks':checks,'failures':failures}))
 if failures==0 and OS.has_feature('windows'):
  if not app.save_and_quit_windows():quit(8)
 else:
  app.queue_free();await process_frame;quit(int(failures>0))
