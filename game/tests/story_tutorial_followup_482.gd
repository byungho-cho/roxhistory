extends SceneTree
const C=preload('res://scripts/hunt_chapter_one_catalog.gd')
var out:=OS.get_user_data_dir().path_join('qa-story482')
var checks:=0
var failures:=0
var traces=[]
func _initialize():run.call_deferred()
func ck(ok:bool,text:String):
 checks+=1;print('STORY482 ','PASS ' if ok else 'FAIL ',text)
 if not ok:failures+=1
func shot(name:String):
 if DisplayServer.get_name()=='headless':return
 await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(out+'/'+name+'.png')
func run():
 if '--test-ui' not in OS.get_cmdline_user_args() or not OS.get_user_data_dir().contains('HanVs-571'):quit(90);return
 DirAccess.make_dir_recursive_absolute(out)
 create_timer(240.).timeout.connect(func():quit(99))
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 for dims in [Vector2i(1280,720),Vector2i(1280,966)]:
  root.size=dims
  for number in [3,4]:
   var app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await process_frame
   app.model=GameState.new(SaveStore.new('user://qa_story_%d'%number))
   app.application_active=true;app.hunt_background_suppressed=true;app.model.start_new({},true);app.model.state[C.INTRO_SEEN_KEY]=true
   var clears={}
   for i in number-1:clears[C.STAGE_KEYS[i]]=true
   app.model.state[C.CLEARS_KEY]=clears
   await app.enter_game();await physics_frame;await physics_frame
   app.hunt_stage=C.route_id(number);app.show_screen('hunt');await process_frame
   var h=app.hunt;h.set_process(false);h.advance_arrival(h.arrival_duration);h.settle_age=.3;h._process(0.)
   ck(h.location_brush.texture==null and h.location_caption.text=='1-%d. 초원'%number and h.location_caption.horizontal_alignment==HORIZONTAL_ALIGNMENT_LEFT,'stone arrow retained with unbacked current-stage white title')
   for control in [h.preparation.find_child('StartBattle',true,false),h.preparation.find_child('QuickDeploy',true,false)]:
    var labels=control.find_children('*','Label',true,false)
    ck(labels.size()==1 and labels[0].get_theme_font('font').has_char('투'.unicode_at(0)),'preparation uses complete approved Korean font')
   var assigned=h.assigned_cells.duplicate();h.start_combat()
   var casts=[];var connected=false;var b;var seen={};var frozen=[];var done=false
   for frame in 1800:
    h._process(1./30.);b=h.chapter_story_battle
    if not is_instance_valid(b):continue
    if not connected:
     connected=true
     b.skill_started.connect(func(id,key,cost):
      var index=b.units.map(func(u):return u.id).find(id)
      casts.append({'hero':id,'key':key,'cost':cost,'sp':b.units[index].sp}))
    if b.story_entry_active() and b.story_entry_fraction()>=.99:b.dismiss_story_entry()
    if b.story_demo!=null:
     var demo=b.story_demo
     if demo.waiting_for_input() and not seen.has("input-%d"%demo.target):
      var slot:int=demo.target
      var hud_now=b.huds[slot]
      ck(demo.cursor.ring and demo.caption.text=="지금 누르세요!" and not hud_now.portrait_button.disabled,"same frame signal "+str(slot))
      var up=InputEventScreenTouch.new()
      up.position=hud_now.portrait_button.get_global_rect().get_center()
      root.push_input(up,true)
      seen["input-%d"%slot]=true
      var frozen_at=b.elapsed
      var cast_count:int=casts.size()
      for wait_frame in 60:h._process(1./30.)
      ck(b.elapsed==frozen_at and demo.waiting_for_input() and casts.size()==cast_count,"no automatic cast; wait for slot %d"%slot)
      for down in [true,false]:
       var bad=InputEventScreenTouch.new()
       bad.position=b.huds[0 if slot!=0 else 1].portrait_button.get_global_rect().get_center()
       bad.pressed=down
       root.push_input(bad,true)
      ck(demo.waiting_for_input() and casts.size()==cast_count,"wrong portrait ignored for slot %d"%slot)
      for down in [true,false]:
       var ev=InputEventScreenTouch.new()
       ev.position=b.huds[slot].portrait_button.get_global_rect().get_center()
       ev.pressed=down
       root.push_input(ev,true)
     if demo.phase=='arrive' and number==4:
      var other=b.units.filter(func(u):return u.id!='saebom').map(func(u):return [u.feet,u.hp])
      if frozen.is_empty():frozen=other
      else:ck(other==frozen,'other combatants stay frozen until Saebom reaches the front') if 'arrival_checked' not in seen else null
      if not frozen.is_empty() and demo.age>.2:seen['arrival_checked']=true
     var key=demo.phase+'-'+str(demo.target)
     if demo.phase=='ready' and demo.age>.76 and 'ready-'+str(demo.target) not in seen:
      seen['ready-'+str(demo.target)]=true
      var locked=b.huds[demo.target]
      ck(locked.portrait_button.disabled and not demo.cursor.ring and not locked.linked_outer_glow.visible,"locked during explanation")
      for down in [true,false,true]:
       var early=InputEventScreenTouch.new()
       early.pressed=down
       early.position=locked.portrait_button.get_global_rect().get_center()
       root.push_input(early,true)
     if demo.phase=='press' and key not in seen:
      seen[key]=true;var hud=b.huds[demo.target]
      ck(demo.cursor.visible and demo.caption.text=='입력 완료' and not demo.cursor.ring,'ready icon and actual pressed touch target '+key)
      ck(demo.cursor.get_global_transform().origin.distance_to(hud.portrait_button.get_global_rect().get_center())<.1,'touch marker points to actual portrait input '+key)
      ck(casts.size()==(0 if demo.target==1 else 1 if demo.target==2 or number==3 else 2),'tap precedes skill emission '+key)
      await shot('verified-'+str(number)+'-'+str(dims.y)+'-'+key)
     if demo.phase=='cast' and demo.target==1 and demo.age>.2 and 'uram_type' not in seen:
      seen['uram_type']=true
      ck(not b.uram_res072.slam.is_empty() if number==3 else not b.uram_res072.parry.is_empty(),'approved Uram ultimate/parry path rather than generic stun')
     if demo.phase=='cast' and demo.target==1 and demo.age>(.4 if number==4 else 1.20) and 'uram_fx' not in seen:
      seen['uram_fx']=true;await shot('verified-'+str(number)+'-'+str(dims.y)+'-uram-spirit')
     if not demo.active:
      var expected=['uram','hangyeol'] if number==3 else ['uram','saebom','hangyeol']
      ck(casts.map(func(c):return c.hero)==expected,'manual ordered ultimate demonstration '+str(number))
      var order_events:Array=demo.events.map(func(e):return e.kind)
      var arrived_at:int=order_events.find("arrived")
      var advance_at:int=order_events.find("han_advance_done")
      var input_at:int=order_events.find("await_input")
      if number==3:ck(arrived_at>=0 and advance_at>arrived_at and input_at>advance_at and demo.han_from.distance_to(demo.han_to)>15.,'Han returns to forward lane before Uram tap')
      ck(casts.all(func(c):return c.key=='chain' and c.cost==3 and c.sp==0.),'real ultimate request charges3SP once per hero')
      var parried=b.hits.filter(func(hit):return hit.get('result')=='parried')
      ck(parried.is_empty() if number==3 else parried.size()==1,'no parry in1-3; one genuine parry in1-4')
      ck(demo.events.filter(func(e):return e.kind=='parry_success').size()==(0 if number==3 else 1),'link opens only after actual successful counter')
      ck(h.assigned_cells==assigned,'HUD reordering preserves preparation deployment')
      var order=b.ordered_skill_huds().filter(func(hud):return hud.visible)
      ck(order[0]==b.huds[1] and order[-1]==b.huds[0] and (number==3 or order[1]==b.huds[2]),'bottom HUD follows Uram Saebom Han chain priority')
      ck(not b.story_controls_locked() and b.battle_elapsed()<4.,'demonstration releases controls without advancing battle timer')
      if number==4:practice(h,b,dims.y==720,casts)
      traces.append({'stage':number,'size':str(dims),'events':demo.events,'casts':casts,'hits':b.hits})
      done=true;break
    if frame%2==0:await process_frame
   ck(done,'first-entry demonstration completes after every required touch')
   if is_instance_valid(b) and number==4:
    # Simulate the mobile camera branch that diverged when story controls took ownership.
    h.pc_hunt_frame_locked=false;h.zoom=1.1;h.update_camera(0.)
    var p=b.units[0].feet;var uv=(b.get_global_transform()*p-h.ground.position)/h.ground.size
    b.story_entry_done=false;b.story_entry_clock=3.;h.zoom=1.3;h.update_camera(0.)
    var moved=(b.get_global_transform()*p-h.ground.position)/h.ground.size
    ck(uv.distance_to(moved)<.00001 and h.battlefield.get_transform().is_equal_approx(b.get_transform()),'mobile story camera shares terrain/actors/rings affine transform')
   app.queue_free();for i in 6:await process_frame
 DirAccess.make_dir_recursive_absolute(out)
 var f=FileAccess.open(out+'/verified-story-traces.json',FileAccess.WRITE);f.store_string(JSON.stringify(traces));f.close()
 print('STORY482 RESULT ',checks,' checks ',failures,' failures');quit(int(failures>0))

func practice(h,b,attempt:bool,casts):
 var start:float=b.battle_elapsed()
 var full=[-1.,-1.,-1.]
 var window=-1.
 var prior=b.hits.size()
 for frame in 360:
  h._process(1./30.)
  var sec:float=b.battle_elapsed()-start
  for i in 3:
   if full[i]<0 and b.units[i].sp>=2.999999:full[i]=sec
  if window<0 and b._squad_guard_candidate()>=0 and b._free_to_cast(1) and b.units[1].sp>=2.999999:
   window=sec
   ck(not b.huds[1].portrait_button.disabled,"practice button unlocked")
   if attempt:b.huds[1].requested.emit("chain")
  if attempt and b.chain_window.guard_confirmed and b.chain_window.actionable()!=&"":
   if casts.size()==4:b._request("chain",2)
   elif casts.size()==5:b._request("chain",0)
 print("TIMING ",full," ",window," ",casts.slice(3)," ",b.hits.slice(prior).filter(func(x):return x.type=="skill"))
 ck(full.all(func(x):return x>=2. and x<=3.) and window>=4. and window<=5.,"practice timing")
 ck(casts.slice(3).map(func(c):return c.hero)==(["uram","saebom","hangyeol"] if attempt else []),"practice casts")
 ck(casts.slice(3).all(func(c):return c.cost==3 and c.sp==0.),"manual costs")
 ck(b.hits.slice(prior).filter(func(x):return x.type=="skill" and x.from==3).map(func(x):return x.result)==["parried" if attempt else "hit"],"real guard result")
