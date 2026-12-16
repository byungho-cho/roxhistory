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
 if "--capture" not in OS.get_cmdline_user_args():return
 await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("E:/RoxHistory/Renders/BauV3-Held/"+label+".png")
func press_recruit(p, id, duration, drag := false):
 var area = p.find_child("HuntPartyRecruit_"+id,true,false)
 var point = area.get_global_transform_with_canvas() * (area.size * .5)
 var ev := InputEventScreenTouch.new()
 ev.index = 2
 ev.position = point
 ev.pressed = true
 root.push_input(ev,true)
 if drag:
  var movement := InputEventScreenDrag.new()
  movement.position = point + Vector2(50,0)
  movement.index = 2
  root.push_input(movement,true)
 await create_timer(duration).timeout
 ev = InputEventScreenTouch.new()
 ev.index = 2
 ev.position = point
 ev.pressed = false
 root.push_input(ev,true)
 await process_frame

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
 check(p.video.stream==p.level_up_media.LEVEL_UP_CLIPS[2][0],"Saebom uses existing animated idle")
 p.preview_roster_row(0)
 check(p.video.stream==p.level_up_media.LEVEL_UP_CLIPS[0][1],"Han uses original approved action clip, no live 3D preview")
 p.finish_motion()
 check(p.video.stream==p.level_up_media.LEVEL_UP_CLIPS[0][0],"Han action returns to original approved idle")
 for i in 30:await process_frame
 await capture("party-han-animation")
 check(not HeroGrowth.owns(app.model.state,"bau") and not HeroGrowth.owns(app.model.state,"gahui"),"test heroes start locked without an explicit recruit")
 var saved=app.model.state.get(Catalog.RECRUITS_KEY,[]).duplicate()
 await press_recruit(p,"bau",.12)
 check(p.preview_index==4,"short tap previews Bau")
 check(not HeroGrowth.owns(app.model.state,"bau") and not is_instance_valid(app.overlay),"short press does not recruit or open popup")
 await press_recruit(p,"bau",.8,true)
 check(not HeroGrowth.owns(app.model.state,"bau"),"drag cancels hold")
 for id in ["gahui","bau"]:
  await press_recruit(p,id,.85)
  check(HeroGrowth.owns(app.model.state,id) and id in p.eligible and id in h._eligible_hunt_party(),"QA long press enables "+id)
  check(p.find_child("HuntPartyCheck_"+id,true,false)!=null,"enabled recruit shows selection checkbox "+id)
  p.pending.append(id)
  await press_recruit(p,id,.85)
  check(not HeroGrowth.owns(app.model.state,id) and id not in p.eligible and id not in p.pending,"second hold disables and unselects "+id)
  await press_recruit(p,id,.85)
  check(HeroGrowth.owns(app.model.state,id),"third hold re-enables "+id)
  p.preview_roster_row(HeroGrowth.HEROES.find(id))
  check(p.video.stream!=null,"recruited hero preview uses an existing approved clip "+id)
 check(app.model.state.get(Catalog.RECRUITS_KEY,[])==saved,"test recruits never change saved campaign recruitment")
 Policy.disable_test_recruit("gahui")
 check("gahui" in Policy.roster(["gahui"],{},true),"actual story recruit cannot be toggled off")
 check("gahui" not in Policy.roster([],{"ch1-04":true},true),"explicit test OFF overrides auto-grant in formation review")
 Policy.recruit_for_test("gahui")
 p.pending.assign(["bau"]);p.refresh();p.confirmed.emit(p.pending.duplicate());await process_frame
 var ready_until=Time.get_ticks_msec()+12000
 while app.hunt_preparing and Time.get_ticks_msec()<ready_until:await process_frame
 check(app.hunt.prep_ally_indices==[4],"confirmed Bau-only party is preserved in preparation")
 app.hunt.set_process(false);app.hunt.advance_arrival(app.hunt.arrival_duration);app.hunt.settle_age=.3
 app.hunt._open_party_picker();await process_frame
 check(app.hunt.party_picker.preview_index==4,"reentry previews first recruited party hero")
 for i in 30:await process_frame
 var before_cancel=app.model.state[Policy.SAVE_KEY].duplicate()
 await press_recruit(app.hunt.party_picker,"bau",.85)
 check(not HeroGrowth.owns(app.model.state,'bau'),'revoke actively deployed Bau')
 app.hunt._close_party_picker()
 ready_until=Time.get_ticks_msec()+12000
 while app.hunt_preparing and Time.get_ticks_msec()<ready_until:await process_frame
 check(4 not in app.hunt.prep_ally_indices and not app.hunt.prep_ally_indices.is_empty(),"cancel cannot restore disabled test hero")
 check(app.model.state[Policy.SAVE_KEY]==before_cancel,"turning OFF and cancelling leaves stored selection alone")
 # An isolated empty picker checks the explicit fallback without changing valid battle rules.
 var fallback=preload("res://scripts/hunt_party_picker.gd").new();fallback.app=app;root.add_child(fallback)
 check(fallback.preview_index==0,"empty party preview falls back to Han")
 fallback.queue_free();await process_frame
 Policy.test_recruits.clear()
 check(not HeroGrowth.owns(app.model.state,"bau") and app.model.state.get(Catalog.RECRUITS_KEY,[])==saved,"clearing temporary grants restores actual ownership")
 app.show_screen("hunt_select");await process_frame
 var selector=app.stage.find_child("HuntStageSelection",true,false)
 check(selector.find_child("LegacyModelSwitch",true,false)==null,"retired model comparison switch is absent")
 app.queue_free();await process_frame;await process_frame
 # Current two-circle HUD is covered by hud_final_*_465 and real battle tests.
 print("HELD_UI RESULT ",checks," checks ",failures," failures")
 quit(int(failures>0))
