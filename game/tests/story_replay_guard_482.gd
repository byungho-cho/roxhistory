extends SceneTree
const C=preload('res://scripts/hunt_chapter_one_catalog.gd')
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
 checks+=1;print('REPLAY482 ','PASS ' if ok else 'FAIL ',label)
 if not ok:failures+=1
func tap(at:Vector2):
 var event=InputEventScreenTouch.new();event.index=12;event.position=at;event.pressed=true;root.push_input(event,true);await process_frame
 event=InputEventScreenTouch.new();event.index=12;event.position=at;root.push_input(event,true);await process_frame
func run():
 if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
 root.size=Vector2i(1280,720);root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 create_timer(150.).timeout.connect(func():quit(99))
 for number in [3,4]:
  var app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await process_frame
  app.application_active=true;app.hunt_background_suppressed=true;app.model.start_new({},true);app.model.state[C.INTRO_SEEN_KEY]=true
  var clears={}
  for i in number:clears[C.STAGE_KEYS[i]]=true
  app.model.state[C.CLEARS_KEY]=clears;app.model.state['hunt_party_selection']=['uram','han'];app.model.state['hunt_formation_cells']={'uram':0,'han':5}
  await app.enter_game();await physics_frame;await physics_frame
  app.hunt_stage=C.route_id(number);app.show_screen('hunt');await process_frame
  var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
  ck(h.prep_ally_indices==[1,0] and h.assigned_cells[1]==0 and h.assigned_cells[0]==5,'cleared stage preserves chosen party order and cells '+str(number))
  h.start_combat()
  while h.stone_opening.age<1.01:h._process(1./120.)
  var b=h.chapter_story_battle
  ck(is_instance_valid(b) and b.story_join_slot==-1 and b.story_demo==null,'cleared stage has no first-entry tutorial')
  var chosen=b.story_allied_placement.duplicate()
  ck(b.units[0].feet.is_equal_approx(chosen[0]) and b.units[1].feet.is_equal_approx(chosen[1]),'actual battle inherits selected locations')
  while is_instance_valid(h.stone_opening):h._process(1./60.)
  for frame in 180:h._process(1./60.)
  ck(b.story_entry_clock==0. and not b.story_deer_shove_done and b.story_demo==null,'replay never enters join after3sec')
  var casts=[];b.skill_started.connect(func(id,key,cost):casts.append([id,key,cost]))
  for i in [1,0]:
   while i==0 and is_finite(b.han_entry_draw_at) and b.elapsed<b.han_entry_draw_at+b.HanHuntGrip.DURATION:h._process(1./60.)
   b._play(b.units[i],'idle');b.units[i].sp=3.;b._draw_pose(0.);h._fit_party_skill_controls()
   ck(not b.huds[i].portrait_button.disabled,'replay portrait input becomes ready')
   await process_frame
   await tap(b.huds[i].portrait_button.get_global_rect().get_center())
   ck(b.units[i].sp==0. and b.units[i].move=='chain','actual manual replay input consumes3SP')
  ck(casts==[['uram','chain',3],['hangyeol','chain',3]],'manual inputs retain order without scripted extra casts')
  app.queue_free();for i in 6:await process_frame
 print('REPLAY482 RESULT ',checks,' checks ',failures,' failures');quit(int(failures>0))

