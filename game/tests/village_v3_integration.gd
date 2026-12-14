extends SceneTree
const Village=preload('res://scripts/village_han_visual.gd')
var app
var checks=0
var failures=0
var cues=[]
func _initialize():run.call_deferred()
func ck(ok,label):
 checks+=1;print('VILLAGE463 ','PASS ' if ok else 'FAIL ',label)
 if not ok:failures+=1
func wait(seconds):
 var remaining=float(seconds)
 while remaining>0.:
  await process_frame
  remaining-=app.get_process_delta_time()
func digest(data):
 var hash=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(data);return hash.finish().hex_encode()
func cue(key):
 if key in ['wood','stone']:
  var voice=app.audio.recorded_work
  cues.append({'kind':key,'age':app.task_total-app.task_remaining,'path':voice.stream.resource_path,'db':voice.volume_db,'pitch':voice.pitch_scale,'tip_error':app.world.feedback.impact_point.distance_to(app.world.player.hybrid.tool_contact_world()),'legacy_playing':app.audio.voices.any(func(v):return v.playing and v.stream in [app.audio.streams.wood_0,app.audio.streams.wood_1,app.audio.streams.stone_0,app.audio.streams.stone_1])})
func target(kind):
 for n in app.model.nodes():
  if n.kind==kind and app.world.art_nodes.has(n.id) and not app.world.exhausted(n):return n
 return {}
func begin(node):
 var p=app.world.player;p.position=DemoConfig.point(node.position)+Vector2(-72,60);p.work_destination=Vector2.INF;p.travel_waypoints.clear();p.direction=Vector2.ZERO
 return app.gather_action(node.id)
func run():
 if '--test-ui' not in OS.get_cmdline_user_args():quit(90);return
 app=load('res://scenes/game.tscn').instantiate();root.add_child(app);await process_frame
 app.application_active=true;app.model.start_new({},true);await app.enter_game(false,false);await wait(.1)
 var p=app.world.player;var view=p.hybrid;var v=view.v3_adapter
 app.world.feedback.sound_cue.connect(cue)
 ck(digest(app.audio.streams.recorded_wood.data)=='68c101d67a61a0010b46baef0879471abcbc2d530468f0ab601f8cbd254eb20b','mounted encoded wood bytes match approved-source import')
 ck(digest(app.audio.streams.recorded_stone.data)=='5d2e5aa9804d287c28bfa2880110170e0935cf76c2bd90c18ff598dfddf01ab4','mounted encoded stone v02 bytes match approved-source import')
 ck(v!=null and v.rig.get_bone_count()==24,'village uses approved V3 24-bone rig')
 var triangles=0
 for mesh in v.model_meshes:
  for surface in mesh.mesh.get_surface_count():triangles+=mesh.mesh.surface_get_array_index_len(surface)/3
 ck(triangles==10000,'approved village model has 10000 triangles')
 ck(v.donor_meshes.all(func(m):return not m.visible),'only V3 body and one copied axe render')
 ck(view._core_clip(&'angry').length>=7.99 and view.tracks.has(&'angry'),'original eight-second angry motion is registered')
 var camera=view.camera.transform;var size=view.camera.size
 var zoom_display=view.display.scale.y*view.viewport.size.y
 view.set_render_zoom(1.6)
 ck(absf(view.display.scale.y*view.viewport.size.y-zoom_display)<.001 and view.camera.transform==camera and view.camera.size==size,'render zoom preserves projected size and actual camera')
 view.set_render_zoom(1.)
 var wood=target('wood')
 ck(begin(wood),'native gather request accepted')
 ck(app.task=='gather' and p.activity=='gather_prepare' and app.task_total==3. and app.task_remaining==3.,'draw/ready is separate from unchanged 3-second work')
 await wait(.25);var age=p.action_time;app.modal=true;await wait(.4)
 ck(absf(p.action_time-age)<.035 and app.task_remaining==3. and cues.is_empty(),'modal pauses preparation without premature hits or work progress')
 app.modal=false;await wait(.2);app.cancel_task();await wait(.95)
 ck(app.task.is_empty() and app.model.state.wood==0 and cues.is_empty(),'cancel during draw grants no stock and plays no contact')
 ck(v.mode=='carry' and not view.gather_finished_hold,'canceled preparation returns to carry')
 ck(begin(wood),'second native gather request accepted')
 await wait(2.0);app.cancel_task();var at_cancel=cues.size();await wait(1.4)
 ck(cues.size()==at_cancel and app.model.state.wood==0,'cancel after first strike has no late hits or inventory award')
 for kind in ['wood','stone']:
  var node=target(kind);cues.clear();var before=app.model.state.get(kind)
  ck(begin(node),kind+' native request accepted')
  var changed_camera=false
  var frames=0
  while app.task!='' and frames<1500:
   await process_frame;frames+=1
   changed_camera=changed_camera or view.camera.transform!=camera or not is_equal_approx(view.camera.size,size)
  ck(not changed_camera,kind+' camera never doubles at prepare/work boundaries')
  ck(app.task.is_empty() and app.model.state.get(kind)>before,kind+' completes and credits once through native model')
  ck(cues.size()==3,kind+' has exactly three contact cues')
  ck(cues.all(func(c):return not c.legacy_playing),kind+' never stacks old wood/stone variant voices')
  for i in cues.size():
   ck(cues[i].kind==kind and absf(cues[i].age-[.6,1.6,2.6][i])<.018,kind+' contact '+str(i)+' at approved frame')
   ck(cues[i].path==('res://assets/audio/recorded-actions-v001/wood-hit.wav' if kind=='wood' else 'res://assets/audio/village-sfx-v02/stone-gather-v02.wav') and cues[i].pitch==1. and cues[i].db==-2.,kind+' exact stream, original pitch and -2dB')
   ck(cues[i].tip_error<.01,kind+' VFX contact uses displayed axe head')
  var total=cues.size();await wait(1.4)
  ck(cues.size()==total and v.mode=='carry',kind+' recover/stow is silent and returns to carry')
 ck(v.bad==0 and v.max_scale_error<.00001,'no invalid bone transforms or scale accumulation')
 print('VILLAGE463_GRIP ',v.max_grip_error,' ',v.max_left_grip_error,' modes=',v.mode_errors)
 ck(v.max_grip_error<.005 and v.max_left_grip_error<.005,'both hands remain on approved grip anchors')
 ck(v.donor_meshes.all(func(m):return not m.visible),'donor remains invisible after all transitions')
 view.on_village_activity_change('','build',0.)
 view.animate(1./60.,Vector2.ZERO,0.,false,'build',HeroMotion.CONTACT,false)
 ck(v.mode=='chop' and absf(v.mode_age-.6)<.0001 and view.work_block.visible,'existing construction contact retains held axe and timber')
 view.on_village_activity_change('build','',5.);view.animate(1./60.,Vector2.ZERO,0.,false,'',0.,false)
 ck(v.mode=='stow' and v.stow_from_current and not view.work_block.visible,'construction cancel stows axe without changing work rules')
 var references=[weakref(v),weakref(v.model),weakref(v.rig)]
 app.world.feedback.sound_cue.disconnect(cue)
 app.queue_free();app=null;p=null;view=null;v=null
 for frame in 8:await process_frame
 for ref in references:ck(ref.get_ref()==null,'new V3 actor/rig/adapter released')
 print('VILLAGE463 RESULT ',checks,' checks ',failures,' failures')
 quit(int(failures>0))
