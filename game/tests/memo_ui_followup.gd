extends SceneTree
const HUD=preload('res://scripts/duel_skill_hud.gd')
const Catalog=preload('res://scripts/hunt_chapter_one_catalog.gd')
const Policy=preload('res://scripts/hunt_formation_policy.gd')
var checks=0
var failures=0
var calls=[]
func _initialize():run.call_deferred()
func ck(ok,label):
 checks+=1;print('MEMO462 ','PASS ' if ok else 'FAIL ',label)
 if not ok:failures+=1
func tap(at,mouse=false):
 for down in [true,false]:
  if mouse:
   var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=at;e.global_position=at;e.pressed=down;root.push_input(e,true)
  else:
   var e=InputEventScreenTouch.new();e.index=0;e.position=at;e.pressed=down;root.push_input(e,true)
  await process_frame
func capture(name):
 await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png('E:/RoxHistory/Renders/Memo-Patch-462/'+name+'.png')
func run():
 if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.content_scale_size=Vector2i.ZERO
 for viewport in [Vector2i(1280,720),Vector2i(1280,966)]:
  root.size=viewport
  for id in ['hangyeol','uram','saebom','gahui','bau']:
   var cards=[]
   for i in 3:
    var h=HUD.new();root.add_child(h);h.position=Vector2(600,65+i*HUD.RIGHT_ROW_PITCH);h.scale=Vector2.ONE*HUD.RIGHT_HUD_SCALE;h.reset(id);h.sync(3.,100,100,true,true,0.);h.requested.connect(func(action):calls.append([i,action]));cards.append(h)
   await process_frame
   var h=cards[1]
   for mouse in [false,true]:
    for key in ['portrait_button','badge_button','chain_button']:
     var b=h.get(key);var at=b.get_global_transform_with_canvas()*b.circle_center
     calls.clear();await tap(at,mouse)
     ck(calls==[[1,'chain' if key=='chain_button' else 'skill']],str(viewport.y)+' '+id+' '+key+' '+('mouse' if mouse else 'touch')+' routes once to middle hero')
   h.sync(1.,100,100,true,true,0.);calls.clear();await tap(h.badge_button.get_global_transform_with_canvas()*h.badge_button.circle_center)
   ck(calls.is_empty() and h.badge_button.disabled==h.portrait_button.disabled,id+' insufficient SP blocks both normal targets')
   h.sync(3.,100,100,true,false,0.,false,{'paused':true});calls.clear();await tap(h.badge_button.get_global_transform_with_canvas()*h.badge_button.circle_center)
   ck(calls.is_empty(),id+' pause blocks new icon input')
   h.sync(3.,100,100,true,true,0.,null,{'normal_unlocked':false});ck(h.badge_button.disabled and h.portrait_button.disabled,id+' tutorial unlock gates both targets')
   ck(h.normal_off.position.x>0. and h.normal_off.get_rect().end.x<h.badge.size.x and h.ultimate_off.position.y>0. and h.ultimate_off.get_rect().end.y<h.chain_frame.size.y,id+' both exact OFF composites have AA padding without clipping')
   for card in cards:card.queue_free()
   await process_frame
 var app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await process_frame
 app.application_active=true;app.model.start_new({},true);app.model.state[Catalog.INTRO_SEEN_KEY]=true;app.model.state[Catalog.CLEARS_KEY]={'ch1-01':true,'ch1-02':true,'ch1-03':true,'ch1-04':true};app.model.state['hunt_party_selection']=['han','gahui','bau']
 Policy.test_recruits.clear();Policy.recruit_for_test('gahui');Policy.recruit_for_test('bau')
 await app.enter_game();await physics_frame;await physics_frame;app.hunt_stage=Catalog.route_id(1);app.show_screen('hunt');await process_frame
 var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3
 var old=[h.power_header.visible,h.preparation_power.visible]
 h._open_party_picker();await process_frame
 ck(not h.power_header.visible and not h.preparation_power.visible,'opening actual picker hides both combat headers')
 ck(h.exit_button.z_index>h.power_header.z_index and h.prep_sound_button.z_index>h.power_header.z_index,'back/preparation settings above cloud/VS group')
 ck(h.party_picker.z_index>h.exit_button.z_index and h.party_picker.z_index<2000,'picker covers elevated chrome but remains below recruit modal')
 for viewport in [Vector2i(1280,720),Vector2i(1280,966)]:
  root.size=viewport
  for f in 5:await process_frame
  var p=h.party_picker
  for i in 5:
   var face=p.find_child('HuntPartyRosterPortrait_'+HeroGrowth.HEROES[i],true,false)
   ck(face!=null and face.texture==p.ROSTER_FACES[i] and face.size==Vector2(68,68),'roster approved face '+str(i)+' at '+str(viewport.y))
  await capture('roster-'+str(viewport.y))
 h._close_party_picker();await process_frame
 ck([h.power_header.visible,h.preparation_power.visible]==old,'cancel restores exact prior header state')
 h._open_party_picker();await process_frame;h.party_picker.confirmed.emit(h.party_picker.pending.duplicate());await process_frame
 ck(not is_instance_valid(h.party_picker) and [h.power_header.visible,h.preparation_power.visible]==old,'same-party confirm restores header state')
 Policy.test_recruits.clear();app.model.state['hunt_party_selection']=['han'];h._open_party_picker();await process_frame
 var p=h.party_picker;p.request_recruit('gahui');await process_frame
 ck(is_instance_valid(app.overlay) and app.overlay.z_index>p.z_index,'recruit modal remains above picker')
 p.cancel_recruit();h._close_party_picker();await process_frame
 ck([h.power_header.visible,h.preparation_power.visible]==old,'recruit cancel then picker close restores header')
 Policy.recruit_for_test('gahui');Policy.recruit_for_test('bau')
 root.size=Vector2i(1280,720);await process_frame
 h.start_combat()
 for frame in 240:
  h._process(1./60.);await process_frame
  if h.running and h.transition_elapsed<0.:break
 ck(h.running and h.battle_settings_button.visible,'saved-party real battle starts with settings visible')
 await capture('battle-chrome')
 ck(h.battle_settings_button.z_index>h.power_header.z_index and not h.battle_settings_button.z_as_relative,'actual battle settings above clouds')
 h._open_battle_pause(false);await process_frame
 ck(is_instance_valid(h.exit_popup) and h.exit_popup.z_index>h.battle_settings_button.z_index,'pause modal still above chrome')
 app.queue_free();await process_frame;Policy.test_recruits.clear()
 root.size=Vector2i(1280,720)
 for i in 5:
  var h2=HUD.new();root.add_child(h2);h2.position=Vector2(125+i*230,160);h2.reset(['hangyeol','uram','saebom','gahui','bau'][i]);h2.sync(.25,100,100,true,true,0.)
  var active=HUD.new();root.add_child(active);active.position=Vector2(125+i*230,420);active.reset(['hangyeol','uram','saebom','gahui','bau'][i]);active.sync(3.,100,100,true,true,0.)
 await capture('five-hero-inactive-active')
 print('MEMO462 RESULT ',checks,' checks ',failures,' failures');quit(int(failures>0))
