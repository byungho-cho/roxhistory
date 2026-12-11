extends SceneTree
const C=preload('res://scripts/hunt_chapter_one_catalog.gd')
const Policy=preload('res://scripts/hunt_formation_policy.gd')
const OUT='D:/workspace/roxhistory/build/qa-levelup491'
const IDS=['han','uram','saebom','gahui','bau']
const ACTION_SECONDS=[3.,79./24.,79./24.,51./24.,79./24.]
const IDLE_SECONDS=[10.,5.,5.,6.,8.]
var app
var checks=0
var failures=0
var force_active=true
var recording=false
var movie_origin=0
var last_movie=-100
var movie_times=[]
var extrema
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
 checks+=1;print('LEVEL491 ','PASS ' if ok else 'FAIL ',label)
 if not ok:failures+=1
func frames(n:int):
 for i in n:
  if is_instance_valid(app) and force_active:app.application_active=true
  await process_frame;await RenderingServer.frame_post_draw
  var now=Time.get_ticks_msec()
  if recording and now-last_movie>=100:
   root.get_texture().get_image().save_jpg(OUT+'/movie/%05d.jpg'%movie_times.size(),.83)
   movie_times.append(now-movie_origin);last_movie=now
func seconds(s:float):
 var until=Time.get_ticks_msec()+int(s*1000.)
 while Time.get_ticks_msec()<until:await frames(1)
func shot(label:String):await frames(2);root.get_texture().get_image().save_png(OUT+'/'+label+'.png')
func tap(point:Vector2):
 var e=InputEventScreenTouch.new();e.index=7;e.position=point;e.pressed=true;root.push_input(e,true);await frames(1)
 e=InputEventScreenTouch.new();e.index=7;e.position=point;root.push_input(e,true);await frames(1)
func geometry(v,i:int,context:String):
 var factor=v.DISPLAY_BODY_HEIGHT/v.CLIP_BODY_HEIGHT*(1.1 if i==2 else 1.0)
 ck(v.hero_video.size.is_equal_approx(Vector2(960,960)*factor),context+' fixed common canvas')
 var foot=v.hero_video.position+Vector2(480,880)*factor
 ck(foot.is_equal_approx(v.hero_footline(v.valley_viewport)),context+' common foot anchor')
 ck(is_equal_approx(factor*600.,563.2 if i==2 else 512.),context+' approved hero display height retained')
 for key in ['idle','action']:
  var bounds=extrema[['Han','Uram','Saebom','Gahui','Bau'][i]][key]
  var a=v.hero_video.get_global_transform()*Vector2(bounds.x0,bounds.y0)*factor
  var z=v.hero_video.get_global_transform()*Vector2(bounds.x1,bounds.y1)*factor
  # Transform the local canvas point after converting source pixels to display units.
  a=v.hero_video.get_global_transform()*(Vector2(bounds.x0,bounds.y0)*factor)
  z=v.hero_video.get_global_transform()*(Vector2(bounds.x1,bounds.y1)*factor)
  ck(a.x>=-.5 and a.y>=-.5 and z.x<=root.size.x+.5 and z.y<=root.size.y+.5,context+' '+key+' all-frame weapon envelope inside viewport')
  ck(a.x>=v.growth_panel.get_global_rect().end.x-1. and z.x<=v.roster_frame.get_global_rect().position.x+1.,context+' '+key+' weapon envelope avoids side panels')
func run():
 if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
 create_timer(300.).timeout.connect(func():quit(99))
 DirAccess.make_dir_recursive_absolute(OUT+'/movie')
 extrema=JSON.parse_string(FileAccess.get_file_as_string(OUT+'/source-extrema.json'))
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,720)
 app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await frames(1)
 app.hunt_background_suppressed=true;app.model.start_new({},true);app.model.state.meat=10000
 app.model.state[C.CLEARS_KEY]={'ch1-01':true,'ch1-02':true,'ch1-03':true,'ch1-04':true}
 await app.enter_game();await physics_frame;await physics_frame
 app.show_screen('hero_level_up');await frames(1)
 if '--movie' in OS.get_cmdline_user_args():recording=true;movie_origin=Time.get_ticks_msec()
 for dims in [Vector2i(1280,720),Vector2i(1280,966)]:
  root.size=dims;await frames(2)
  for i in 5:
   var v=app.hero_level_up
   if v.selected!=i:v.choose(i)
   await seconds(.75)
   var label=IDS[i]+'-'+str(dims.y)
   ck(v.selected==i and v.hero_video.stream==v.LEVEL_UP_CLIPS[i][1] and not v.hero_video.loop,label+' entry/selection starts approved action once')
   ck(v.LEVEL_UP_CLIPS[i].size()==2 and v.hero_video.stream.resource_path.ends_with('casual-00122/'+IDS[i]+'-action.ogv'),label+' no legacy/post-touch slot')
   var tex=v.hero_video.get_video_texture()
   ck(tex!=null and tex.get_width()==960 and tex.get_height()==1920 and v.hero_video.visible,label+' actual packed decoder960x1920')
   geometry(v,i,label);await shot(label+'-action')
   if dims.y==720:
    await seconds(ACTION_SECONDS[i]-.75+.5)
    ck(v.hero_video.loop and v.hero_video.stream==v.LEVEL_UP_CLIPS[i][0],label+' actual completion returns to new idle')
    var generation=v.motion_generation
    await seconds(IDLE_SECONDS[i]+.1)
    ck(v.hero_video.loop and v.motion_generation==generation and v.hero_video.stream==v.LEVEL_UP_CLIPS[i][0],label+' idle loops without restarting action')
    await shot(label+'-idle')
    var meat=int(app.model.state.meat);var point=v.board.get_global_transform()*Vector2(865,430)
    await tap(point)
    ck(v.hero_video.stream==v.LEVEL_UP_CLIPS[i][1] and not v.hero_video.loop and v.motion_generation==generation+1,label+' native tap acts immediately during idle')
    await seconds(.15);var action_generation=v.motion_generation;await tap(point)
    ck(v.motion_generation==action_generation+1 and not v.hero_video.loop,label+' rapid tap retains restart behavior')
    force_active=false;app.application_active=false;v._notification(Node.NOTIFICATION_APPLICATION_PAUSED);await frames(2)
    var position=v.hero_video.stream_position;await seconds(.2)
    ck(absf(v.hero_video.stream_position-position)<.05,label+' pause freezes decoder')
    app.application_active=true;force_active=true;v._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
    await seconds(ACTION_SECONDS[i]+.25)
    ck(v.hero_video.loop and v.hero_video.stream==v.LEVEL_UP_CLIPS[i][0] and int(app.model.state.meat)==meat,label+' resume/finish retains current idle and no growth charge')
    var count=0
    for p in v.find_children('*','VideoStreamPlayer',true,false):
     if p.is_playing() and p.stream!=null:count+=1
    ck(count==1,label+' only one active hero decoder')
   else:
    v.play_hero_motion(false);await seconds(.2);ck(v.hero_video.stream==v.LEVEL_UP_CLIPS[i][0] and v.hero_video.loop,label+' folded-ratio idle uses new movie')
  recording=false
  FileAccess.open(OUT+'/movie-times.json',FileAccess.WRITE).store_string(JSON.stringify(movie_times))
 # Existing body-centered input excludes the new transparent canvas margins.
 var v=app.hero_level_up;v.choose(0);await seconds(.75)
 var pad=v.hero_video.get_global_transform()*(v.hero_video.size*Vector2(.05,.05));var before=v.motion_generation
 ck(not v.is_hero_action_point(pad),'transparent padding is not a hero tap target');await tap(pad);await seconds(.3);ck(v.motion_generation==before,'padding tap does not fire action')
 var old_rect=Rect2(Vector2(360,680)+(Vector2(385,64)-Vector2(670,973))*(600./888.),Vector2(500,925)*(600./888.))
 ck((v.HAN_TAP_AREA.position-v.CLIP_FOOT).is_equal_approx(old_rect.position-Vector2(360,680)) and v.HAN_TAP_AREA.size==old_rect.size,'Han tap footprint preserved through canvas padding')
 var xp=int(HeroGrowth.read(app.model.state,'han').xp);var meat=int(app.model.state.meat);await tap(v.upgrade.get_global_rect().get_center())
 ck(int(app.model.state.meat)==meat-1 and int(HeroGrowth.read(app.model.state,'han').xp)==xp+1,'native growth button still charges one meat for one XP')
 v.feed(9);await seconds(.2);ck(HeroGrowth.read(app.model.state,'han').level==2 and v.celebration_caption.visible,'existing growth reward/celebration retained');await shot('growth-event')
 app.show_screen('title');await frames(2);app.show_screen('hero_level_up');await seconds(.6)
 ck(app.hero_level_up.hero_video.stream==app.hero_level_up.LEVEL_UP_CLIPS[0][1],'screen reentry starts current action without stale stream')
 # Picker consumes the same table, so validate all five there as well.
 Policy.recruit_for_test('gahui');Policy.recruit_for_test('bau');app.model.state[Policy.SAVE_KEY]=['han','uram','saebom']
 app.hunt_stage=C.route_id(1);app.show_screen('hunt');await frames(1)
 var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3;h._open_party_picker();await frames(2)
 var picker=h.party_picker
 for i in 5:
  picker.show_preview(i,false);await seconds(.2)
  ck(picker.video.stream==picker.LEVEL_UP.LEVEL_UP_CLIPS[i][0] and picker.video.loop,'picker new looping idle '+IDS[i])
  picker.preview_roster_row(i);await seconds(.4)
  ck(picker.video.stream==picker.LEVEL_UP.LEVEL_UP_CLIPS[i][1] and not picker.video.loop,'picker tap starts current action '+IDS[i])
  var bounds=extrema[['Han','Uram','Saebom','Gahui','Bau'][i]].action;var f=picker.PREVIEW_HEIGHT/600.
  var origin=picker.video.position+Vector2(bounds.x0,bounds.y0)*f;var end=picker.video.position+Vector2(bounds.x1,bounds.y1)*f
  ck(origin.y>=95. and end.y<=716. and origin.x>=0. and end.x<=866.,'picker complete weapon envelope avoids header/footer/roster '+IDS[i])
  await shot('picker-'+IDS[i]);await seconds(ACTION_SECONDS[i]-.4+.3)
  ck(picker.video.stream==picker.LEVEL_UP.LEVEL_UP_CLIPS[i][0] and picker.video.loop,'picker actual completion returns to new idle '+IDS[i])
 h._close_party_picker();app.close_hunt();await frames(30);Policy.test_recruits.clear()
 print('LEVEL491 RESULT ',checks,' checks ',failures,' failures')
 if failures==0:
  if not app.save_and_quit_windows():quit(8)
 else:app.queue_free();await process_frame;quit(1)
