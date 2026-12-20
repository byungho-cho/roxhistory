extends SceneTree
const C=preload('res://scripts/hunt_chapter_one_catalog.gd')
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1;print('FLOW461 ','PASS ' if ok else 'FAIL ',label)
 if not ok:failures+=1
func height(view,h):
 var raw=h.projected_body_height(view)
 var local_scale=absf(view.scale.y)
 return raw*view.visual_correction()*view.get_global_transform_with_canvas().y.length()/maxf(.001,local_scale)
func run():
 if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
 preload("res://scripts/hunt_formation_policy.gd").recruit_for_test("gahui")
 var app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await process_frame
 app.application_active=true;app.model.start_new({},true)
 app.model.state[C.INTRO_SEEN_KEY]=true;app.model.state[C.CLEARS_KEY]={'ch1-01':true};app.model.state[C.RECRUITS_KEY]=['gahui'];app.model.state['hunt_party_selection']=['gahui']
 await app.enter_game()
 for f in 4:await physics_frame;await process_frame
 app.hunt_stage=C.route_id(1);app.show_screen('hunt');await process_frame
 var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3;h.update_actors(0.)
 check(h.prep_ally_indices==[3],'real replay preparation is Gahui alone')
 if failures:quit(1);return
 var prepared=h.hunters[3];var expected=height(prepared,h)
 check(prepared.pivot.get_meta('gahui_visible_rig')==prepared.source.rig.sk,'preparation projects current visible v28 rig')
 var scale=prepared.source.rig.get_child(0).scale
 h.start_combat()
 for f in 300:
  h._process(1./60.)
  if h.running:break
  if f%30==0:await process_frame
 var b=h.chapter_story_battle;var view=b.units[3].actor.preview
 check(h.running and not b.story_encounter.first_visit,'actual cleared first stage starts normal replay')
 check(b.units[0].hp==0 and b.units[3].hp>0,'Han is not reinserted')
 check(view.source.rig.get_child(0).scale.is_equal_approx(scale),'same native v28 proportions in preparation and combat')
 var actual=height(view,h)
 print('FLOW461 HEIGHT prepared=',expected,' battle=',actual,' ratio=',actual/expected)
 check(absf(actual/expected-1.)<.02,'rendered body height continuity within two percent')
 check(h.power_header.z_as_relative==false and h.power_header.z_index>602,'VS and ratings remain above all battle VFX')
 check(view.pivot.find_children("*","Skeleton3D",true,false).size()==1,'production battle never renders the donor body')
 var actor=b.units[3].actor
 var previous=-1
 var valid=true
 for cycle in 100:
  var group=[]
  for pattern in 3:
   actor.play("attack")
   var id=view.source.basic.pick
   valid=valid and id!=previous and not group.has(id) and actor.duration==(1.05 if id==1 else 1.6)
   group.append(id)
   previous=id
 check(valid,"shuffle bags, boundary repeats and initial clip lengths")
 check(b._guest_contacts("gahui","attack")==[.60] and b._guest_contacts("gahui","skill")==[18.*1.3/30.,27.*1.3/30.,59.*1.3/30.] and b._guest_contacts("gahui","chain")==[1.72],"authored combat contacts")
 app.queue_free()
 for f in 4:await process_frame
 print('FLOW461 RESULT ',checks,' checks ',failures,' failures')
 quit(int(failures>0))
