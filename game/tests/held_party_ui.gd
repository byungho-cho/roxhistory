extends SceneTree
const Policy=preload("res://scripts/hunt_formation_policy.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const HUD=preload("res://scripts/duel_skill_hud.gd")
var app
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1
 print("HELD_UI ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func capture(label):
 await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("E:/RoxHistory/Renders/BauV3-Held/"+label+".png")
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 Policy.test_recruits.clear()
 app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
 app.application_active=true;app.model.start_new({},true);app.model.state[Catalog.INTRO_SEEN_KEY]=true
 app.model.state[Catalog.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true}
 app.model.state["hunt_party_selection"]=["saebom"]
 await app.enter_game();await physics_frame;await physics_frame
 app.hunt_stage=Catalog.route_id(1);app.show_screen("hunt");await process_frame
 var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
 h._open_party_picker();await process_frame
 var p=h.party_picker
 check(p.preview_index==2 and p.pending==["saebom"],"first entry previews first selected hero, Saebom")
 check(p.video.stream==p.LEVEL_UP.LEVEL_UP_CLIPS[2][0],"Saebom uses existing animated idle")
 p.preview_roster_row(0)
 check(p.video.stream==p.LEVEL_UP.LEVEL_UP_CLIPS[0][1],"Han uses original approved action clip, no live 3D preview")
 p.finish_motion()
 check(p.video.stream==p.LEVEL_UP.LEVEL_UP_CLIPS[0][0],"Han action returns to original approved idle")
 for i in 30:await process_frame
 await capture("party-han-animation")
 check(not HeroGrowth.owns(app.model.state,"bau") and not HeroGrowth.owns(app.model.state,"gahui"),"test heroes start locked without an explicit recruit")
 var saved=app.model.state.get(Catalog.RECRUITS_KEY,[]).duplicate()
 p.find_child("HuntPartyRecruit_bau",true,false).pressed.emit();await process_frame
 check(p.recruit_target=="bau" and is_instance_valid(app.overlay),"recruit button opens confirmation")
 await capture("recruit-confirmation")
 app.overlay.find_child("ModalClose",true,false).pressed.emit();await process_frame
 check(p.recruit_target.is_empty() and not HeroGrowth.owns(app.model.state,"bau") and app.modal,"cancel keeps hero locked and picker modal")
 p.find_child("HuntPartyRecruit_bau",true,false).pressed.emit()
 app.close_modal();await create_timer(.3).timeout
 check(p.recruit_target.is_empty() and app.modal and not HeroGrowth.owns(app.model.state,"bau"),"system Back dismissal restores picker without recruiting")
 for id in ["gahui","bau"]:
  p.find_child("HuntPartyRecruit_"+id,true,false).pressed.emit()
  var actions=app.overlay.find_child("ModalActions",true,false)
  actions.get_child(actions.get_child_count()-1).pressed.emit();await process_frame
  check(HeroGrowth.owns(app.model.state,id) and id in p.eligible and id in h._eligible_hunt_party(),"confirmed test recruit becomes selectable "+id)
  check(p.find_child("HuntPartyCheck_"+id,true,false)!=null,"recruit icon replaced by selection checkbox "+id)
  p.preview_roster_row(HeroGrowth.HEROES.find(id))
  check(p.video.stream!=null,"recruited hero preview uses an existing approved clip "+id)
 check(app.model.state.get(Catalog.RECRUITS_KEY,[])==saved,"test recruits never change saved campaign recruitment")
 p.pending.assign(["bau"]);p.refresh();p.confirmed.emit(p.pending.duplicate());await process_frame
 var ready_until=Time.get_ticks_msec()+12000
 while app.hunt_preparing and Time.get_ticks_msec()<ready_until:await process_frame
 check(app.hunt.prep_ally_indices==[4],"confirmed Bau-only party is preserved in preparation")
 app.hunt.set_process(false);app.hunt.advance_arrival(app.hunt.arrival_duration);app.hunt.settle_age=.3
 app.hunt._open_party_picker();await process_frame
 check(app.hunt.party_picker.preview_index==4,"reentry previews first recruited party hero")
 app.hunt.party_picker.pending.clear();app.hunt._close_party_picker()
 # An isolated empty picker checks the explicit fallback without changing valid battle rules.
 var fallback=preload("res://scripts/hunt_party_picker.gd").new();fallback.app=app;root.add_child(fallback)
 check(fallback.preview_index==0,"empty party preview falls back to Han")
 fallback.queue_free();await process_frame
 Policy.test_recruits.clear()
 check(not HeroGrowth.owns(app.model.state,"bau") and app.model.state.get(Catalog.RECRUITS_KEY,[])==saved,"clearing temporary grants restores actual ownership")
 app.show_screen("hunt_select");await process_frame
 var selector=app.stage.find_child("HuntStageSelection",true,false)
 check(selector.legacy_model_button is SettingsSwitch,"model selection reuses existing settings switch")
 var previous=preload("res://scripts/hunt_model_selection.gd").legacy
 selector.legacy_model_button.pressed.emit()
 check(preload("res://scripts/hunt_model_selection.gd").legacy!=previous and selector.legacy_model_button.enabled_state!=previous,"switch preserves actual model selection and stored state")
 selector.legacy_model_button.pressed.emit()
 await capture("model-selection-switch")
 app.queue_free();await process_frame;await process_frame
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.content_scale_size=Vector2i.ZERO
 var panel=Control.new();root.add_child(panel)
 for i in 4:
  var hud=HUD.new();panel.add_child(hud);hud.position=Vector2(160+i*290,210);hud.sync(float(i),100,100,true,true,.2)
  check(hud.badge.size==Vector2.ONE*70.5 and hud.chain_frame.size==Vector2.ONE*94.05,"only both skill visuals grow 1.5x")
  check(hud.portrait_button.size.is_equal_approx(Vector2.ONE*118) and hud.orbs[0].size.is_equal_approx(Vector2.ONE*23),"portrait and orb retain existing size")
  check(hud.normal_border_arc.visible==(i>=2) and hud.badge_border_arc.visible==(i>=2),"portrait and normal icon electricity follow 2SP readiness")
  check(hud.linked_outer_glow.visible==(i>=3),"ultimate electricity follows 3SP readiness")
 await capture("enlarged-skills-electricity")
 panel.queue_free();await process_frame
 print("HELD_UI RESULT ",checks," checks ",failures," failures")
 quit(int(failures>0))
