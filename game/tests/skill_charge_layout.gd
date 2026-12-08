extends SceneTree
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
var failures:=0
var checks:=0
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1;print("CHARGE_LAYOUT ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 var app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
 app.application_active=true;app.model.start_new({},true);app.model.state[Catalog.INTRO_SEEN_KEY]=true
 app.model.state[Catalog.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true};app.model.state["hunt_party_selection"]=["han","uram","saebom"]
 await app.enter_game()
 for warm in 4:await physics_frame;await process_frame
 app.hunt_stage=Catalog.route_id(1);app.show_screen("hunt");await process_frame
 var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3;h.start_combat()
 for f in 400:
  h._process(1./60.)
  if is_instance_valid(h.chapter_story_battle):break
 var b=h.chapter_story_battle
 for screen in [Vector2i(1600,720),Vector2i(1280,966)]:
  root.size=screen
  for f in 5:await process_frame
  h._fit_party_skill_controls()
  for state in ["waiting","normal-peak","ultimate-peak"]:
   for hud in b.huds:
    if not hud.visible:continue
    hud.reset(hud.character);hud.sync(1.,100,100,true,true,0.)
    if state=="normal-peak":hud.sync(2.,100,100,true,true,0.);hud.sync(2.,100,100,true,true,.08)
    elif state=="ultimate-peak":hud.sync(3.,100,100,true,true,0.);hud.sync(3.,100,100,true,true,.08)
    for button in [hud.portrait_button,hud.chain_button]:
     var centre=button.get_global_transform_with_canvas()*button.circle_center
     var radius=button.circle_radius*button.get_global_transform_with_canvas().x.length()
     for chrome in [h.auto_button,h.speed_button,h.battle_settings_button,h.power_lock_button]:
      var bounds=chrome.get_global_rect();var near=centre.clamp(bounds.position,bounds.end)
      check(centre.distance_to(near)>radius+2.,str(screen)+state+hud.character+" input stays clear of "+str(chrome.name))
    var expected=hud.chain_button.get_global_transform_with_canvas()*hud.chain_button.circle_center
    var visual=hud.chain_frame.get_global_transform_with_canvas()*(hud.chain_frame.size*.5)
    check(visual.distance_to(expected)<.01,"ultimate visual and fixed touch centre remain aligned at pop peak")
    check(hud.badge_button.disabled,"normal indicator never becomes an action target")
   for lighting in ["bright","dark"]:
    h.ground.self_modulate=Color.WHITE if lighting=="bright" else Color(.35,.35,.35)
    await process_frame;await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("E:/RoxHistory/Renders/SkillCharge-Hud/"+str(screen.x)+"x"+str(screen.y)+"-"+state+"-"+lighting+".png")
 app.queue_free();await process_frame
 print("CHARGE_LAYOUT RESULT ",checks," checks ",failures," failures");quit(int(failures>0))
