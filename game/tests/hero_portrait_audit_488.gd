extends SceneTree
const C=preload('res://scripts/hunt_chapter_one_catalog.gd')
const Policy=preload('res://scripts/hunt_formation_policy.gd')
const HUD=preload('res://scripts/duel_skill_hud.gd')
const R=preload('res://scripts/hunt_result.gd')
const IDS=['han','uram','saebom','gahui','bau']
const KEYS=['hangyeol','uram','saebom','gahui','bau']
const OUT='D:/workspace/roxhistory/build/qa-portraits488'
var app
var checks=0
var failures=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
 checks+=1;print('PORTRAIT488 ','PASS ' if ok else 'FAIL ',label)
 if not ok:failures+=1
func frames(n:int):
 for i in n:
  if is_instance_valid(app):app.application_active=true
  await process_frame;await RenderingServer.frame_post_draw
func normal(i:int)->String:return 'res://assets/ui/hunt-integrated-00117/'+IDS[i]+'_normal_v3_chest.png'
func face(i:int)->String:return 'res://assets/ui/hunt-roster-00110/'+IDS[i]+'_roster.png'
func shot(label:String):await frames(2);root.get_texture().get_image().save_png(OUT+'/'+label+'.png')
func run():
 if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
 create_timer(180.).timeout.connect(func():quit(99))
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await frames(1)
 app.model.start_new({},true);app.hunt_background_suppressed=true
 app.model.state[C.INTRO_SEEN_KEY]=true;app.model.state[C.CLEARS_KEY]={'ch1-01':true,'ch1-02':true,'ch1-03':true,'ch1-04':true}
 await app.enter_game();await physics_frame;await physics_frame
 ck(app.focus_han_icon.texture.resource_path==normal(0),'village focus icon uses approved Han')
 for dims in [Vector2i(1280,720),Vector2i(1280,966)]:
  root.size=dims;Policy.test_recruits.clear();app.show_screen('hero_level_up');await frames(3)
  for i in 5:
   var v=app.hero_level_up
   ck(v.roster[i].get_node('Portrait').texture.resource_path==normal(i),'level-up roster correct identity '+IDS[i]+' '+str(dims.y))
   var card=HUD.new();root.add_child(card);card.reset(KEYS[i]);card.enable_portrait_damage_feedback();card.sync(3.,85,100,true,true,0.)
   ck(card.portrait.texture.resource_path==normal(i),'normal battle HUD uses approved '+IDS[i])
   card.sync(0.,0,100,false,false,0.)
   ck(card.portrait_feedback_material.get_shader_parameter('defeated_art').resource_path.ends_with(IDS[i]+'_ko_v3.png'),'KO remains separate approved state '+IDS[i])
   card.queue_free()
  await shot('levelup-'+str(dims.y))
  for group in [['han','uram','saebom'],['gahui','bau','han']]:
   Policy.recruit_for_test('gahui');Policy.recruit_for_test('bau');app.model.state[Policy.SAVE_KEY]=group.duplicate()
   app.hunt_stage=C.route_id(1);app.show_screen('hunt');await frames(2)
   var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3;h._process(0.)
   for id in group:
    var i=IDS.find(id);var image=h.find_child('HunterPortrait_'+id,true,false)
    ck(image!=null and image.texture.resource_path==face(i),'preparation slot latest face '+id+' '+str(dims.y))
    h.select_hunter(i)
    ck(h.preparation_han_portrait.texture.resource_path==normal(i),'preparation power header latest '+id)
    ck(h.hunter_portrait(i).resource_path==normal(i) and h._vs_hunter_portrait(i).resource_path==normal(i),'legacy header and VS latest '+id)
   await shot('preparation-'+str(dims.y)+'-'+str(group[0]))
   h._open_party_picker();await frames(2)
   var p=h.party_picker
   for i in 5:
    var row=p.find_child('HuntPartyRosterPortrait_'+IDS[i],true,false)
    ck(row!=null and row.texture.resource_path==face(i),'picker row latest '+IDS[i])
    ck(p.faces[i].resource_path==face(i) and not p.faces[i] is AtlasTexture,'picker footer keeps approved crop without legacy recrop '+IDS[i])
   for i in group.size():ck(p.footer_slots[i].face.texture.resource_path==face(IDS.find(group[i])),'selected footer matches row '+group[i])
   var before=p.pending.duplicate();p.remove_slot(0);ck(p.pending.size()==before.size()-1,'remove-slot input preserved');p.toggle(before[0]);var expected_order=before.duplicate();expected_order.sort_custom(func(a,b):return IDS.find(a)<IDS.find(b));ck(p.pending==expected_order,'selection input and existing canonical sort preserved')
   await shot('picker-'+str(dims.y)+'-'+str(group[0]));h._close_party_picker();await frames(2)
   h.result_shown=true;h.rules.outcome='loss';h.canvas.hide()
   var result=R.new();result.app=app;result.won=false;result.first_story_attempt=false
   for i in group.size():result.participants.append({'id':group[i],'name':group[i],'dead':i==0})
   h.add_child(result);result.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);await frames(2)
   result.set_process(false);result.elapsed=5.;result.update_reveal();result.result_video.stop();result.finish_actor_motion();await frames(2)
   for i in group.size():
    var button=result.find_child('ResultLevelUp_'+group[i],true,false);var image=button.get_child(0).get_child(0)
    var expected='res://assets/ui/hunt-integrated-00117/'+group[i]+'_ko_v3.png' if i==0 else normal(IDS.find(group[i]))
    ck(image.texture.resource_path==expected,'result participant correct normal/KO '+group[i])
   result.queue_free();await frames(2);app.close_hunt();await frames(2)
  Policy.test_recruits.clear();app.model.state[Policy.SAVE_KEY]=['han'];app.show_screen('hunt');await frames(1)
  var locked=app.hunt;locked.set_process(false);locked.advance_arrival(locked.arrival_duration);locked.settle_age=.3;locked._open_party_picker();await frames(2)
  for i in [3,4]:
   var row=locked.party_picker.find_child('HuntPartyRosterPortrait_'+IDS[i],true,false)
   ck(row.texture.resource_path==face(i) and bool(row.material.get_shader_parameter('desaturate')),'locked roster dims current art '+IDS[i])
  locked._close_party_picker();app.close_hunt();await frames(2)
 print('PORTRAIT488 RESULT ',checks,' checks ',failures,' failures')
 Policy.test_recruits.clear()
 if failures==0:
  if not app.save_and_quit_windows():quit(8)
 else:app.queue_free();await process_frame;quit(1)

