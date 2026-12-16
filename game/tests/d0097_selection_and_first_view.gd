extends SceneTree
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const Select=preload("res://scripts/hunt_stage_selection.gd")
const Playback=preload("res://scripts/chapter_record_playback.gd")
var app
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1
 print("D0097_UI ","PASS " if ok else "FAIL ",label)
 if not ok:failures+=1;push_error(label)
func selector():
 app.show_screen("hunt_select")
 await process_frame
 var s=app.stage.get_node("HuntStageSelection");s.set_process(false)
 return s
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 app=load("res://scenes/game.tscn").instantiate();root.add_child(app);app.set_process(false);await process_frame
 app.application_active=true;app.model.start_new({},true)
 app.hunt_stage=Catalog.route_id(1)
 app.model.state[Catalog.CLEARS_KEY]={Catalog.STAGE_KEYS[0]:true,Catalog.STAGE_KEYS[1]:true}
 var s=await selector()
 check(s.chapter_number.text=="제1장" and s.chapter_title.text=="초원","chapter title does not change with selected stage")
 check(s.auto_hunt_button.accessibility_name=="자동 전투" and s.prepare_button.accessibility_name=="전투 준비","footer actions use approved wording")
 check(s.stage_appearances[Catalog.route_id(1)].rock.texture.resource_path.ends_with("cleared_01.png"),"stage 1 uses baked cleared obsidian")
 check(s.stage_appearances[Catalog.route_id(2)].rock.texture.resource_path.ends_with("cleared_02.png"),"stage 2 uses baked cleared obsidian")
 check(s.stage_appearances[Catalog.route_id(3)].rock.texture.resource_path.ends_with("next_03.png"),"next stage 3 uses silver ore")
 check(s.stage_appearances[Catalog.route_id(3)].marker==null,"next challenge arrow removed")
 check(s.stage_appearances[Catalog.route_id(3)].rock.has_meta("next_sheen"),"next ordinary stone has local occasional sheen")
 var locked=s.footer.get_node("HuntStage%d"%Catalog.route_id(4))
 check(locked.get_node("StageLockedIcon").texture.resource_path.ends_with("lock_silver.png"),"locked stone has separate silver lock")
 var before=app.hunt_stage;s._locked_stage_feedback(locked);check(app.hunt_stage==before and not app.modal,"locked stone feedback keeps selection and opens no modal")
 check(s.enemy_info.visible and s.frame_index==0,"information appears before entry")
 s.finish_entry(true)
 check(s.enemy_info.shown_number==1 and s.entry_finished,"skip settles immediately")
 var box=s.enemy_info
 check(absf(box.get_global_rect().get_center().x-s.size.x*.5)<1.,"centered information")
 var reset=s.page.get_node("HuntSelectionReset")
 check(reset.position.x<100. and reset.position.y>s.prepare_button.position.y and reset.get_parent()==s.page,"reset stays at bottom left outside header")
 check(s.frame_index==s.REST_FRAME and s.boar_frame.atlas==s.BOAR,"settled boar uses Blender landing pose")
 check(s.prepare_button.get_node("FooterText").text=="전투 준비" and s.auto_hunt_button.get_node("FooterText").text=="자동 전투","native inset footer text uses approved wording")
 s.choose(Catalog.route_id(2));s.choose(Catalog.route_id(3));s.choose(Catalog.route_id(1))
 check(box==s.enemy_info and box.shown_number==1,"rapid valid changes keep shell and only last information")
 check(s.sparrow.name=="SelectedStageSparrow" and s.sparrow.get_parent()==s.footer,"one separate sparrow follows valid selection")
 var cleared={}
 for key in Catalog.STAGE_KEYS:cleared[key]=true
 app.model.state[Catalog.CLEARS_KEY]=cleared
 s=await selector();s.finish_entry(true)
 for number in [5,8,10]:
  s.choose(Catalog.route_id(number))
  check(s.enemy_info.shown_number==number,"select stage %d information"%number)
  var cards=s.enemy_info.cards(number)
  if number==5:check(cards[0].rank=="strong" and cards[0].level==2 and cards[0].parry,"stage 5 strong Lv2 and parry follow catalog")
  if number==8:check(cards.all(func(c):return c.rank=="normal") and cards.reduce(func(total,c):return total+c.count,0)==3,"stage 8 is actual normal 3, not mock classification")
  if number==10:check(cards[0].rank=="boss" and cards[0].level==5,"stage 10 boss Lv5 follows catalog")
  check(s.stage_appearances[Catalog.route_id(number)].number.scale==Vector2.ONE,"selected number size remains fixed")
 check(s.stage_appearances[Catalog.route_id(5)].rock.size.x<s.stage_appearances[Catalog.route_id(10)].rock.size.x,"midboss ruby is smaller than final ruby")
 app.hunt_intro_pending=true;app.prepare_intro();app.intro_preparing=false;await process_frame
 var p=app.hunt_record
 for size in [Vector2(1280,720),Vector2(1920,820),Vector2(1280,966)]:
  p.layout_first(size,Vector2(1920,1080),app.intro_sound)
  var margin=46.*minf(size.x/1280.,size.y/720.)
  var speaker=app.intro_sound.position+Playback.texture_ink_bounds(app.intro_sound.get_meta("speaker_icon")).position
  var skip=p.skip.position+Playback.button_text_ink_bounds(p.skip,p.skip.get_theme_font("font"),p.skip.get_theme_font_size("font_size")).position
  var skip_end=p.skip.position+Playback.button_text_ink_bounds(p.skip,p.skip.get_theme_font("font"),p.skip.get_theme_font_size("font_size")).end
  var arrow=p.fast.position+Playback.texture_ink_bounds(p.fast.arrows.get_child(0)).end
  check(speaker.distance_to(Vector2(48.*minf(size.x/1280.,size.y/720.),margin))<.1,"speaker is 48 from screen left and aligned with skip")
  check(absf(skip.y-margin)<.1 and absf(skip_end.x-(size.x-margin))<.1,"skip glyph bounds align top/right")
  check(arrow.distance_to(size-Vector2.ONE*margin)<.1,"fast-forward visible strokes align right/bottom")
 app.hunt_preloader.finish_pending()
 print("D0097_UI checks ",checks," failures ",failures)
 quit(int(failures>0))
