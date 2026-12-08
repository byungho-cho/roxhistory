extends SceneTree
const Guest=preload('res://scripts/hunt_guest_actor.gd')
const Battle=preload('res://scripts/hunt_duel_local_squad.gd')
const Catalog=preload('res://scripts/hunt_chapter_one_catalog.gd')
const Summon=preload('res://scripts/han_res070/ultimate/summon.gd')
const Rain=preload('res://scripts/han_res070/ultimate/rain.gd')
var checks=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1;print('MOTION461 ','PASS ' if ok else 'FAIL ',label)
 if not ok:failures+=1
func run():
 if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
 var a=Guest.new();a.character='gahui';root.add_child(a);await process_frame
 var v=a.gahui_v3
 check(v!=null and v.model!=null and v.rig.get_bone_count()==24,'approved V3 body created once with 24 bones')
 check(v.missing.is_empty(),'all retarget bones resolve')
 check(v.hidden_meshes.all(func(m):return not m.visible),'old body hidden, motion donor retained')
 check(a.source.rig.wand.visible,'existing separate staff retained')
 var triangles=0
 for mesh in v.meshes:
  for surface in mesh.mesh.get_surface_count():triangles+=mesh.mesh.surface_get_array_index_len(surface)/3
 check(triangles==12000,'approved 12000-triangle model')
 for key in ['idle','attack','skill','chain']:
  a.start_action(key)
  for frame in 90:
   var t=frame/30.;a.sample_action(key,t);await process_frame
  check(v.bad==0,key+' no invalid transforms')
  check(v.max_hand_ik_error<.00001,key+' arm IK remains on target')
  check(v.max_wrist_degrees<=24.001,key+' wrist correction bounded')
 a.start_action('skill');a.sample_action('skill',.60)
 check(is_equal_approx(v.action_age,.60) and is_equal_approx(a.source.rig.local_time,.60),'skill uses authored seconds once, no legacy pose remap')
 var count=v.samples;var wand=a.source.rig.wand.global_transform
 a.sample_action('skill',.60)
 check(v.samples==count and a.source.rig.wand.global_transform.is_equal_approx(wand),'duplicate same-frame sampling does not reapply retarget or staff offset')
 a.start_action('walk');a.sample_action('walk',0.)
 var previous=a.gahui_walk_phase
 for frame in 90:
  a.position+=Vector2(.8,-.24);a.sample_action('walk',(frame+1)/30.);await process_frame
 check(a.source.rig.clip=='06_Walk','approved walk clip is used')
 check(a.source.rig.local_time>=.30 and a.source.rig.local_time<1.90,'walk remains inside approved loop window')
 check(a.gahui_walk_phase>previous,'gait follows actual travel')
 previous=a.gahui_walk_phase;a.sample_action('walk',3.1)
 check(is_equal_approx(a.gahui_walk_phase,previous),'no travel means no sliding gait advancement')
 a.start_action('idle');a.sample_action('idle',0.);await process_frame
 check(a.source.rig.old_pose.size()>0,'walk to ready retains source transition blend')
 var b=Battle.new();b.ally_slots=5;root.add_child(b)
 var row=Catalog.encounter(1);row.party=['gahui'];row.opening_party=['gahui'];row.first_visit=false;row.story_join=[];row.free_formation=true
 check(b.configure_story_encounter(row),'real free-formation replay encounter accepted');b.setup(Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),1.15,Callable(),Callable(),Callable(),Callable(),Callable(),true)
 check(b.units[3].actor.preview.gahui_v3!=null,'real hunting uses the same V3 adapter')
 check(b._guest_contacts('gahui','skill')==[.80,1.20,77./30.],'three existing damage contacts unchanged')
 check(b._guest_contacts('gahui','chain')==[1.72],'heal contact unchanged')
 var s=Summon.new();root.add_child(s);var field=Rect2(0,0,960,540);s.setup('res://scripts/han_res070/ultimate',field,960./1333.)
 var rain=Rain.new();root.add_child(rain);rain.setup(field,Vector2(620,300));s.fade_start=rain.fall_starts_at()
 var anchor=Vector2(624,300)
 s.sample(.9,anchor,anchor,0.,1.7);var first=s.body.scale.x
 s.sample(1.65,anchor,anchor,0.,1.7);check(s.body.scale.x>first*1.8,'spirit stays small for first cut and grows for second')
 s.sample(s.fade_start,anchor,anchor,0.,1.7);var opacity=s.body.modulate.a
 s.sample(s.fade_start+.32,anchor,anchor,0.,1.7);check(s.body.modulate.a<opacity and s.body.modulate.a>0.,'spirit fades as the original rain starts')
 s.sample(s.fade_start+.65,anchor,anchor,0.,1.7);check(not s.body.visible,'spirit finishes fading during rain')
 check(s.body.z_as_relative and s.body.z_index==0 and s.smoke.z_as_relative and s.smoke.z_index<0,'body and smoke cannot escape caster-relative layering')
 check(rain.shafts.size()==71,'original full-field rain retained')
 check(Battle.HanCastMotion.ULTIMATE_FRACTIONS==[0.,.20,.50,1.],'original three damage fractions retained')
 var multi=Battle.new();multi.ally_slots=5;root.add_child(multi)
 var team=Catalog.encounter(1);team.party=['han','uram','gahui'];team.opening_party=team.party.duplicate();team.first_visit=false;team.story_join=[];team.free_formation=true
 check(multi.configure_story_encounter(team),'multi-ally production encounter accepted');multi.setup(Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),Callable(),1.15,Callable(),Callable(),Callable(),Callable(),Callable(),true)
 multi.story_entry_done=true;multi.han_entry_draw_at=-INF
 for u in multi.units:u.next=INF;multi._play(u,'idle')
 var health={}
 for i in [0,1,3]:multi.units[i].hp=20;health[i]=mini(int(multi.units[i].max_hp),58)
 var enemy_hp=multi.units[5].hp
 multi.units[3].sp=3.;multi._request('chain',3)
 for f in 75:
  multi.tick(1./60.,false)
  for u in multi.units:u.next=INF
  if f%15==0:await process_frame
 for i in [0,1,3]:check(multi.units[i].hp==health[i],'group heal includes living ally '+str(i))
 check(multi.units[5].hp==enemy_hp,'heal never damages the enemy')
 var caster=multi._campaign_cast_caster()
 for i in [0,1,3]:check(multi._campaign_cast_lights(i,caster),'group heal keeps actual ally '+str(i)+' above dim')
 check(not multi._campaign_cast_lights(5,caster),'non-target enemy remains below dim')
 check(absf(multi.campaign_cast_dim()-.60)<.001,'ultimate retains sixty-percent dim')
 multi.units[0].sp=3.;multi._request('chain',0)
 var cast=multi.story_han_res070
 var anchor_before=cast.summon_anchor
 var screen_anchor=cast.get_global_transform_with_canvas()*anchor_before
 check(absf(screen_anchor.x/cast.get_viewport_rect().size.x-.65)<.0001,'real ultimate captures sixty-five percent screen anchor')
 var moved_target=multi.units[5].feet+Vector2(53.,-17.)
 cast.follow_target(moved_target)
 check(cast.summon_anchor==anchor_before,'moving enemy cannot move the guardian anchor')
 check(cast.impact.target==moved_target and cast.impact.shafts[-1].at==moved_target,'actual rain contact still follows the real target')
 check(cast.avatar.z_index==int(multi.units[0].feet.y)-1 and cast.avatar.body.z_as_relative and cast.avatar.smoke.z_as_relative,'real cast keeps body ribbons and smoke behind the caster')
 var references=[weakref(v),weakref(v.model),weakref(v.rig)]
 a.queue_free();b.queue_free();multi.queue_free();s.queue_free();rain.queue_free()
 for f in 5:await process_frame
 for ref in references:check(ref.get_ref()==null,'new V3 actor/rig/adapter released with guest')
 print('MOTION461 RESULT ',checks,' checks ',failures,' failures')
 quit(int(failures>0))
