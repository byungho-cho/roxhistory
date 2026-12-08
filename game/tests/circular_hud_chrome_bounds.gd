extends SceneTree
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1;print("CHROME456 ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 var app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
 app.application_active=true;app.model.start_new({},true);app.model.state[Catalog.INTRO_SEEN_KEY]=true
 app.model.state[Catalog.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true};app.model.state["hunt_party_selection"]=["han","uram","saebom"]
 await app.enter_game();await physics_frame
 app.hunt_stage=Catalog.route_id(1);app.show_screen("hunt");await process_frame
 var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3;h.start_combat()
 for f in 400:
  h._process(1./60.)
  if is_instance_valid(h.chapter_story_battle):break
 await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("E:/RoxHistory/Renders/BauV3-456/three-row.png")
 for hud in h.chapter_story_battle.huds:
  if not hud.visible:continue
  for circle in [hud.portrait_button,hud.badge_button,hud.chain_button]:
   var center=circle.get_global_transform_with_canvas()*circle.circle_center
   var radius=circle.circle_radius*circle.get_global_transform_with_canvas().x.length()
   for control in [h.auto_button,h.speed_button,h.battle_settings_button,h.power_lock_button]:
    var box=control.get_global_rect()
    var nearest=center.clamp(box.position,box.end)
    check(center.distance_to(nearest)>radius+2.,hud.character+" skill/portrait does not overlap "+String(control.name))
 print("CHROME456 RESULT ",checks," checks ",failures," failures")
 app.queue_free();await process_frame;quit(int(failures>0))
