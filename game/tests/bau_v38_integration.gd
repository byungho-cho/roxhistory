extends SceneTree
const Lab=preload("res://scripts/bau_motion_lab.gd")
const Source=preload("res://design_bau_v38/walk_sync.gd")
class QuietDiagnostics extends RefCounted:
 func enabled(_settings):return false
class ReviewApp extends Node:
 var application_active:=true
 var settings:=ConfigFile.new()
 var performance_diagnostics:=QuietDiagnostics.new()
 func select_motion_lab(_hero):pass
var checks:=0
var failures:=0
var events:Array=[]
var releases:Array=[]
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1;push_error(label)
 print("BAU443 ","PASS " if ok else "FAIL ",label)
func same_pose(a:Dictionary,b:Dictionary)->bool:
 for key in a:
  if not b.has(key) or a[key].origin.distance_to(b[key].origin)>.00001 or not a[key].basis.is_equal_approx(b[key].basis):return false
 return true
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 var app=ReviewApp.new();root.add_child(app)
 var lab=Lab.new();lab.app=app;lab.one_on_one=true;root.add_child(lab);lab.set_process(false)
 await process_frame
 var p=lab.approved
 p.visual_contact.connect(func(action,index,point):events.append([action,index,point]))
 p.shot_released.connect(func(index):releases.append(index))
 check(p.fx.pieces.size()==36 and p.props.size()==4,"one native FX instance with 36 rocks and four emitted totems")
 check(absf(p.skill_sound.players.reduce(func(sum,v):return sum+v.stream.get_length(),0.)-3.)<.001 and p.skill_sound.players.all(func(v):return v.pitch_scale==1.),"approved general WAV is three seconds at original pitch")
 check(p.basic_audio.stream.get_length()>0 and p.basic_audio.volume_db==-5.,"approved basic A sound and gain")
 var length:float=lab.players["Bau_Walk"].get_animation(lab.clip_names["Bau_Walk"]).length
 check(is_equal_approx(p.gait.clip_length,length),"walk length read from actual animation")
 lab._set_pose("Bau_Walk",.23);var a=p.gait.snapshot()
 lab._set_pose("Bau_Walk",length+.23);var b=p.gait.snapshot()
 check(same_pose(a,b),"walk samples wrap with fposmod past clip end")
 lab._play("Bau_Walk");var origin:Vector3=lab.actor.position
 lab._process(2.1);var mid=p.gait.snapshot();lab._process(.5)
 check(lab.motion=="Bau_Walk" and not same_pose(mid,p.gait.snapshot()),"legs still animate after 2.6 seconds")
 check(absf(lab.actor.position.distance_to(origin)-p.gait.phase*Source.AUTHORED_SPEED)<.00001,"movement and animation share accumulated phase")
 lab._process(1.4)
 check(lab.motion=="Bau_Walk" and p.gait.phase>3.8,"walking continues through four seconds")
 var before:Vector3=lab.actor.position;var bones=p.gait.snapshot()
 lab._play("Bau_08_Stop")
 check(lab.actor.position.distance_to(before)<.00001 and same_pose(bones,p.gait.snapshot()),"walk to stop has no root or bone pose jump")
 for i in 45:lab._process(1./60.)
 var stopped:Vector3=lab.actor.position;lab._process(.2)
 check(lab.motion==Lab.COMBAT_IDLE and lab.actor.position.distance_to(stopped)<.00001,"stop blends to back-carry idle without teleport")
 var start=p.gait.snapshot();var route_from:=Vector3(-1,0,2);var route_to:=Vector3(3,0,-2)
 p.gait.sample_travel(100.,route_from,route_to,start)
 check(lab.actor.position.distance_to(route_to)<.00001,"generic route adapts to actual distance without hardcoded preview travel")
 var distance:float=Source.AUTHORED_SPEED*(1.8-.18)
 p.gait.sample_travel(1.8,Vector3.ZERO,Vector3.FORWARD*distance,start)
 check(absf(p.gait.phase-1.62)<.00001 and absf(lab.actor.position.length()-1.67843974)<.00001,"approved 1.8-second travel matches 1.62 phase and original distance")
 p.gait.begin_stop();var pose_before=p.gait.snapshot();p.gait.sample_stop(0.)
 check(same_pose(pose_before,p.gait.snapshot()),"planned arrival to stop starts at identical named-bone poses")
 for attempt in 3:
  events.clear();releases.clear();lab._play(p.BASIC)
  for frame in 109:lab._process(1./60.)
  check(releases==[0,1] and events.size()==2,"two releases and two visual contacts per basic attempt %d"%attempt)
  check(lab.effects.orb==null,"legacy basic projectile and duplicate contact sound suppressed %d"%attempt)
 lab._play(p.BASIC);p.sample(.8);var spine=lab.rig.get_bone_pose(lab.rig.find_bone("Spine"))
 for i in 80:p.sample(.8)
 check(lab.rig.get_bone_pose(lab.rig.find_bone("Spine")).origin.distance_to(spine.origin)<.00001,"basic spine translation never accumulates")
 var chest:int=lab.rig.find_bone("Chest");var totem:int=lab.rig.find_bone("Totem")
 var carried=lab.rig.get_bone_global_pose(chest)*lab.rig.get_bone_global_rest(chest).affine_inverse()*lab.rig.get_bone_global_rest(totem)
 check(carried.origin.distance_to(lab.rig.get_bone_global_pose(totem).origin)<.00001,"basic totem stays on back rather than planted floor pose")
 for attempt in 3:
  events.clear();lab._play(p.SKILL)
  var instance=p.fx.get_instance_id()
  for frame in 181:lab._process(1./60.)
  check(events.map(func(e):return e[1])==[0,1,2,3],"four visual marks including one finisher per general attempt %d"%attempt)
  check(p.fx.get_instance_id()==instance and p.fx.pieces.size()==36,"FX reused instead of recreated during general %d"%attempt)
  check(lab.effects.tiger==null and p.skill_sound.players.all(func(v):return v.pitch_scale==1.),"old tiger and duplicate sound suppressed; approved sound keeps natural pitch %d"%attempt)
 lab._play(p.SKILL);lab._process(1.90)
 check(p.props[3].visible and p.fx.flame.visible,"finisher native rocks fire ring and totem active at 1.90")
 check(lab.model.find_children("*","MeshInstance3D",true,false).filter(func(m):return String(m.name).begins_with("Totem")).all(func(m):return not m.visible),"back totem hidden only during general summon window")
 lab._play("Bau_17_Death")
 check(not p.fx.under.visible and p.props.all(func(prop):return not prop.visible) and p.skill_sound.players.all(func(v):return not v.playing),"death interruption clears native FX and audio")
 lab._play(p.SKILL);lab._process(.8);lab.stop_preview_audio()
 check(not p.fx.under.visible and p.skill_sound.players.all(func(v):return not v.playing),"leaving or character switch cancels presentation")
 lab._play("Bau_12_3SP_Totem_Quake");lab._process(.2)
 check(lab.effects.quake==null and p.action==p.ULTIMATE and p.ultimate_fx.mode==1,"approved ultimate one replaces old quake after explicit approval")
 p.sample_general(1.95,Vector3(1,0,-1),Vector3(-2,0,1),[Vector3.ZERO,Vector3(1,0,-1),Vector3(3,0,2)])
 check(p.fx.protected_units.size()==3 and p.fx.center==Vector3(1,0,-1),"general accepts actual movable unit positions and arbitrary center")
 check(p.fx.find_children("*","CollisionObject3D",true,false).is_empty(),"rocks are visual meshes without collision blockers")
 var meshes=p.fx.pieces.duplicate();var props=p.props.duplicate()
 lab.queue_free();await process_frame;await process_frame
 check(meshes.all(func(m):return not is_instance_valid(m)) and props.all(func(m):return not is_instance_valid(m)),"exit disposes all world meshes")
 print("BAU443 checks ",checks," failures ",failures)
 quit(int(failures>0))
