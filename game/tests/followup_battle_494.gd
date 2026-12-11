extends SceneTree
const C=preload("res://scripts/hunt_chapter_one_catalog.gd")
const P=preload("res://scripts/hunt_party_picker.gd")
const OUT="D:/workspace/roxhistory/build/qa-followup494/battle"
var app
var checks=0
var failures=0
var completions=0
func _initialize():run.call_deferred()
func ck(ok,label):
 checks+=1;print("BATTLE494 ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func frames(n:=2):
 for i in n:
  if is_instance_valid(app):app.application_active=true
  await process_frame;await physics_frame;await RenderingServer.frame_post_draw
func shot(id):await frames(1);root.get_texture().get_image().save_png(OUT+"/"+id+".png")
func touch(s,kind:String,at:Vector2,index:=7,canceled:=false):
 var e:InputEvent
 if kind=="drag":e=InputEventScreenDrag.new();e.index=index
 else:e=InputEventScreenTouch.new();e.index=index;e.pressed=kind=="press";e.canceled=canceled
 e.position=s.get_global_transform_with_canvas()*at;root.push_input(e,true)
 await frames(1)
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 create_timer(240.).timeout.connect(func():quit(99))
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await frames()
 app.hunt_background_suppressed=true
 app.model=GameState.new(SaveStore.new("user://battle494_%d"%Time.get_ticks_usec()));app.model.start_new({},true)
 app.model.state[C.INTRO_SEEN_KEY]=true
 await app.enter_game();await frames()
 for dims in [Vector2i(1280,720),Vector2i(1280,966)]:
  root.size=dims;await frames()
  for party in [["han"],["uram","saebom","han"]]:
   app.model.state[C.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true}
   app.model.state[P.SAVE_KEY]=party;app.hunt_stage=C.route_id(1);app.show_screen("hunt");await frames()
   var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3;h._process(0.)
   h.zoom=1. if party.size()==1 else 1.25;h.pan=Vector2.ZERO if party.size()==1 else Vector2(20,-12);h.update_camera(0.)
   ck(h.placement_grid.z_index==-1,"static cells ground layer")
   h.start_combat();var o=h.stone_opening
   ck(o.boxes.z_index==-1 and o.boxes.get_parent()==h.battlefield,"domino stays below actor parent on same camera")
   ck(o.COMMIT==1.0 and o.age==0. and o.vfx.age==0.,"same one-second simultaneous opening")
   for age in [.20,.50,.99]:
    while o.age<age-.0001:h._process(minf(1./120.,age-o.age))
    ck(not o.committed and o.boxes.rows.size()==12,"one-second domino not committed early")
    if age==.50:await shot("ground-"+str(dims.y)+"-"+str(party.size()))
   while is_instance_valid(h.stone_opening):h._process(1./60.)
   for i in 100:
    h._process(1./60.)
    if is_instance_valid(h.chapter_story_battle) and not h.chapter_story_battle.story_controls_locked():break
   h.pause_battle();await frames();var s=h.pause_end
   s.completed.connect(func():completions+=1)
   ck(is_instance_valid(h.exit_popup) and s.instruction.modulate.a==0.,"pause starts with hidden instruction")
   ck(s.instruction.text=="끝까지 밀고 놓으면 즉시 종료됩니다." and s.instruction.get_line_count()==1,"single-line final instruction")
   ck(s.thumb.get_node("BoldArrow").texture.resource_path.ends_with("followup-00128/exit-slider-arrow.svg"),"approved thick arrow asset")
   var start=Vector2(24,23.5);var end=Vector2(s.size.x-24,23.5);var mid=(start+end)*.5
   var initial=completions
   await shot("pause-zero-"+str(dims.y))
   await touch(s,"press",start);await touch(s,"drag",mid)
   ck(s.progress>.4 and s.progress<.6 and s.instruction.modulate.a==s.progress and not s.label.visible,"middle instruction fades with same progress; covered track label hidden")
   await shot("pause-middle-"+str(dims.y));await touch(s,"release",mid);await frames(15)
   ck(completions==initial and h.exit_popup!=null and is_zero_approx(s.progress),"middle release returns and remains paused")
   await touch(s,"press",start);await touch(s,"drag",end)
   ck(s.track_art.size==s.size and s.thumb.get_node("GoldCircle").size==s.thumb.size,"rendered capsule/circle obey logical bounds")
   ck(s.progress>=.999 and completions==initial,"reaching end while held never exits")
   ck(is_equal_approx(s.thumb.position.x+s.thumb.size.x,s.size.x) and s.thumb.size.y>s.size.y,"gold circle fully covers right end")
   ck(s.instruction.modulate.a==1.,"completion instruction fully visible")
   await shot("pause-full-"+str(dims.y))
   await touch(s,"release",end,8);ck(completions==initial and s.pointer==7,"other pointer release ignored")
   await touch(s,"drag",mid);await touch(s,"release",mid);await frames(15)
   ck(completions==initial and h.exit_popup!=null and is_zero_approx(s.progress),"end then reverse then release remains paused")
   await touch(s,"press",start);await touch(s,"drag",end);await touch(s,"release",end,7,true);await frames(15)
   ck(completions==initial and h.exit_popup!=null and is_zero_approx(s.progress),"canceled input remains paused")
   await touch(s,"press",start);await touch(s,"drag",end);h.pause_for_background();await touch(s,"release",end)
   ck(completions==initial and h.exit_popup!=null,"lost release in background cannot terminate")
   h.resume_battle();ck(h.exit_popup==null,"resume retains normal behavior")
   h.pause_battle();await frames();s=h.pause_end;s.completed.connect(func():completions+=1)
   await touch(s,"press",start);await touch(s,"drag",end);await touch(s,"release",end);await frames()
   ck(completions==initial+1 and app.screen=="hunt_select","full release immediately exits once without timer")
 print("BATTLE494 RESULT ",checks," checks ",failures," failures")
 app.queue_free();await frames();quit(int(failures>0))
