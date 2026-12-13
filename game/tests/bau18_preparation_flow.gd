extends SceneTree
const C=preload('res://scripts/hunt_chapter_one_catalog.gd')
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1;print('BAU18 ','PASS ' if ok else 'FAIL ',label)
 if not ok:failures+=1
func height(view,h):
 var raw=h.projected_body_height(view)
 var local_scale=absf(view.scale.y)
 return raw*view.visual_correction()*view.get_global_transform_with_canvas().y.length()/maxf(.001,local_scale)
func run():
 if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
 preload("res://scripts/hunt_formation_policy.gd").recruit_for_test("bau")
 var app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await process_frame
 app.hunt_background_suppressed=true
 app.model=GameState.new(SaveStore.new("user://bau18_%d"%Time.get_ticks_usec()))
 app.application_active=true;app.model.start_new({},true)
 app.model.state[C.INTRO_SEEN_KEY]=true;app.model.state[C.CLEARS_KEY]={'ch1-01':true};app.model.state[C.RECRUITS_KEY]=['bau'];app.model.state['hunt_party_selection']=['bau']
 await app.enter_game()
 for f in 4:await physics_frame;await process_frame
 app.hunt_stage=C.route_id(1);app.show_screen('hunt');await process_frame
 var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3;h.update_actors(0.)
 check(h.prep_ally_indices==[4],'real replay preparation is Bau alone')
 if failures:quit(1);return
 var prepared=h.hunters[4];var expected=height(prepared,h)
 check(prepared.skeleton==prepared.source.rig,'preparation projects current visible v18 rig')
 var scale=prepared.source.model.scale
 h.start_combat()
 for f in 300:
  h._process(1./60.)
  if h.running:break
  if f%30==0:await process_frame
 var b=h.chapter_story_battle;var view=b.units[4].actor.preview
 check(h.running and not b.story_encounter.first_visit,'actual cleared first stage starts normal replay')
 check(b.units[0].hp==0 and b.units[4].hp>0,'Han is not reinserted')
 check(view.source.model.scale.is_equal_approx(scale),'same native v18 proportions in preparation and combat')
 var actual=height(view,h)
 print('BAU18 HEIGHT prepared=',expected,' battle=',actual,' ratio=',actual/expected)
 check(absf(actual/expected-1.)<.02,'rendered body height continuity within two percent')
 check(h.power_header.z_as_relative==false and h.power_header.z_index>602,'VS and ratings remain above all battle VFX')
 check(view.pivot.find_children("*","Skeleton3D",true,false).size()==1,'production battle never renders the donor body')
 var actor=b.units[4].actor
 var previous=-1
 var valid=true
 for cycle in 100:
  var group=[]
  for pattern in 3:
   actor.play("attack")
   var id=view.source.approved.pattern
   valid=valid and id!=previous and not group.has(id) and is_equal_approx(actor.duration,1.8) and view.source.approved.balls.all(func(ball):return ball.pattern==id)
   group.append(id)
   previous=id
 check(valid,"shuffle bags, boundary repeats and initial clip lengths")
 check(b._guest_contacts("bau","attack")==[.555,1.095] and b._guest_contacts("bau","skill")==[.62,.90,1.18,1.86] and b._guest_contacts("bau","chain")==[2.30],"authored combat contacts")
 var tempo=preload("res://scripts/combat_action_tempo.gd")
 check(is_equal_approx(tempo.seconds("bau","attack",1.8),1.25) and tempo.rate("bau","skill")==1. and tempo.rate("bau","chain")==1.,"v18 tempo")
 for key in view.BA_KEYS:
  view.start_action(key)
  view.sample_action(key,.32)
  check(view.source.animator.assigned_animation==view.BA_KEYS[key] and view.source.palm(0).is_finite(),key)
 var ult=view.source.approved.ultimate_fx
 var prev=[]
 for repeat in 4:
  ult.prepare(view,b)
  var sizes=[ult.quake.plumes.size(),ult.quake.blocks.size(),ult.quake.branches.size()]
  if repeat>0:check(prev==sizes,"recast clears previous fissures")
  prev=sizes
  view.start_action("chain")
  view.sample_action("chain",.32)
  check(ult.anchor.distance_to(view.source.palm(0,.085))<.001 and not view.source.gear.get_child(0).visible,"hand grip / back hidden")
  view.sample_action("chain",2.31)
  check(ult.quake.visible and ult.px(ult.center).distance_to(ult.mid)<.01,"impact alignment")
  view.start_action("idle")
  check(not ult.quake.visible and view.source.gear.get_child(0).visible,"restored")
  await process_frame
 app.queue_free()
 for f in 4:await process_frame
 print('BAU18 RESULT ',checks,' checks ',failures,' failures')
 quit(int(failures>0))
