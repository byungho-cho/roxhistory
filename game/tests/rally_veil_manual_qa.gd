extends SceneTree
const C=preload('res://scripts/hunt_chapter_one_catalog.gd')
const Picker=preload('res://scripts/hunt_party_picker.gd')
const OUT='D:/workspace/roxhistory/build/qa-saebom-veil487'
var app
var checks=0
var failures=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
 checks+=1;print('VEIL MANUAL ','PASS ' if ok else 'FAIL ',label)
 if not ok:failures+=1
func frames(n:int):
 for i in n:
  app.application_active=true
  await process_frame;await RenderingServer.frame_post_draw
func shells(fx):
 var count=0
 for i in 5:
  if fx.get_node('RallyVeil'+str(i)).visible:count+=1
 return count
func run():
 if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
 create_timer(180.).timeout.connect(func():quit(99))
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await frames(1)
 app.hunt_background_suppressed=true;app.model.start_new({},true)
 app.model.state[C.INTRO_SEEN_KEY]=true
 app.model.state[C.CLEARS_KEY]={'ch1-01':true,'ch1-02':true,'ch1-03':true,'ch1-04':true}
 app.model.state[Picker.SAVE_KEY]=['han','uram','saebom']
 await app.enter_game();await physics_frame;await physics_frame
 var speed:=2. if '--2x' in OS.get_cmdline_user_args() else 1.
 for dims in [Vector2i(1280,720),Vector2i(1280,966)]:
  root.size=dims;app.hunt_stage=C.route_id(4);app.show_screen('hunt');await frames(1)
  var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3;h._process(0.);h.start_combat()
  for i in 500:
   h._process(1./60.)
   if is_instance_valid(h.chapter_story_battle) and not h.chapter_story_battle.story_controls_locked():break
   if i%4==0:await frames(1)
  var b=h.chapter_story_battle
  ck(is_instance_valid(b) and not b.story_controls_locked(),'actual replay has manual controls')
  b.auto_skills=false
  for u in b.units:u.hp=100000;u.max_hp=100000
  h.battle_speed=speed
  ck(shells(b.rally_veil)==0,'no shell before actual grant')
  b.units[2].sp=3.;b._play(b.units[2],'idle');b.huds[2].requested.emit('chain')
  ck(b.units[2].move=='chain' and is_zero_approx(b.units[2].sp),'real HUD starts Saebom ultimate and spends3SP')
  var applied=false
  for i in 500:
   h._process(1./60.)
   if shells(b.rally_veil)==3:applied=true;break
   if i%4==0:await frames(1)
  ck(applied,'three living actual buff recipients have shells')
  if not applied:continue
  ck(b.rally_veil.get_node('PartyRallyWave').visible,'large opening triggered on actual grant')
  var left=float(b.units[2].rally)-float(b.elapsed)
  ck(left>4.8 and left<=5.01,'unchanged five-second real buff duration')
  for i in 18:h._process(1./60.)
  await frames(2)
  root.get_texture().get_image().save_png(OUT+'/manual-'+str(dims.y)+'-'+str(int(speed))+'x.png')
  var clock=float(b.elapsed);var until=float(b.units[2].rally)
  var shader_clock=float(b.rally_veil.get_node('RallyVeil2').material.get_shader_parameter('flow_clock'))
  h.pause_battle();ck(is_instance_valid(h.exit_popup),'actual pause overlay opens')
  for i in 30:h._process(1./30.)
  ck(is_equal_approx(float(b.elapsed),clock) and b.units[2].rally==until,'pause freezes actual buff clock')
  ck(is_equal_approx(float(b.rally_veil.get_node('RallyVeil2').material.get_shader_parameter('flow_clock')),shader_clock),'pause freezes veil shimmer')
  h.resume_battle();h._process(1./60.)
  ck(b.elapsed>clock and shells(b.rally_veil)==3,'resume continues same three veils')
  var fx=b.rally_veil;var origin=fx.get_node('RallyVeil1').position;var feet=b.units[1].feet
  b.units[1].feet=feet+Vector2(30,8);b._sync_rally_veil()
  ck(fx.get_node('RallyVeil1').position.distance_to(origin)>10.,'personal veil follows moving hero')
  b.units[1].feet=feet;b.units[0].hp=0;b._sync_rally_veil()
  ck(not fx.get_node('RallyVeil0').visible and shells(fx)==2,'death removes only the fallen hero veil immediately')
  var expired=false
  for i in 450:
   h._process(1./60.)
   if b.elapsed>=until:expired=true;break
   if i%6==0:await frames(1)
  ck(expired and shells(fx)==0 and not fx.get_node('PartyRallyWave').visible,'actual timer expiry clears every veil and opening')
  var weak=weakref(fx);app.close_hunt();await frames(3)
  ck(weak.get_ref()==null,'leaving battle frees veil resources')
 print('VEIL MANUAL RESULT ',checks,' checks ',failures,' failures')
 if failures==0:
  if not app.save_and_quit_windows():quit(8)
 else:app.queue_free();await process_frame;quit(1)

