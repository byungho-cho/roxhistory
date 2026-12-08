extends SceneTree
const Models=preload("res://scripts/hunt_model_selection.gd")
const Uram=preload("res://scripts/uram_combat_presentation.gd")
const Style=preload("res://design_han_v3/uram_style.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
var checks:=0
var failures:=0
var app
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1
 print("CLEANUP452 ","PASS " if ok else "FAIL ",label)
func check_style(node:Node):
 var count:=0
 for mesh in node.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh==null:continue
  for surface in mesh.mesh.get_surface_count():
   var material=mesh.get_active_material(surface)
   if material is StandardMaterial3D:
    check(material.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED or material.emission_enabled or material.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED,"only protected VFX keep original material")
   elif material is ShaderMaterial and material.shader==Style.SHADER:count+=1
 check(count>0,"approved style covers delayed rig "+str(node.name))
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(90);return
 for driver in ["han","uram","saebom"]:
  var rig=load("res://combat_drivers/"+driver+"-motion.scn").instantiate()
  check(rig.find_children("*","MeshInstance3D",true,false).is_empty(),driver+" driver has no retired mesh/weapon")
  rig.free()
 Models.legacy=false
 var stage=Node3D.new();root.add_child(stage)
 var art=Uram.new();stage.add_child(art)
 art.sample("idle",.2)
 art.sample_review_walk(.3)
 art.sample_review_ready(.2)
 art.sample_spirit_bash(.5,null)
 art.sample_spirit_taunt(.5)
 art.sample_authored("11_GroundPress",.3)
 art.sample_review_slam(.5)
 art.sample_review_parry(.5,.5,true)
 art.sample_review_parry(.5,.5,false)
 for rig in [art.standard_rig,art.action_rig,art.spirit_guard_rig]:
  check(is_instance_valid(rig),"Uram action rig initialized")
  if is_instance_valid(rig):check_style(rig)
 var cached_meshes:=Style.mesh_cache.size()
 for i in 30:art.sample_spirit_taunt(i*.02)
 check(Style.mesh_cache.size()==cached_meshes,"pose sampling reuses cached style meshes")
 stage.queue_free();await process_frame
 app=load("res://scenes/game.tscn").instantiate();root.add_child(app);await process_frame
 app.application_active=true;app.model.start_new({},true);app.model.state[Catalog.INTRO_SEEN_KEY]=true
 app.model.state[Catalog.CLEARS_KEY]={"ch1-01":true,"ch1-02":true,"ch1-03":true,"ch1-04":true}
 await app.enter_game();await process_frame
 app.start_parry_lab();await process_frame
 var lab=app.parry_lab
 check(is_instance_valid(lab) and lab.name=="D0090ParryLab","laboratory opens parry battle directly")
 check(lab.find_child("RestartParryLab",true,false)!=null,"parry restart retained")
 check(lab.find_child("CharacterSelector",true,false)==null and not app.has_method("start_motion_lab"),"retired 1v1 selector has no entry")
 lab.set_process(false)
 var battle=lab.battle
 for unit in battle.units:unit.hp=1000000;unit.max_hp=1000000
 for frame in 3720:
  battle.tick(1./60.,false)
  if frame%240==0:await process_frame
 check(battle.battle_elapsed()>61. and not battle.ended,"parry fixture continues beyond 61 seconds")
 var old_id=battle.get_instance_id();lab.restart_battle()
 check(lab.battle.get_instance_id()!=old_id and lab.battle.battle_elapsed()<1.,"restart replaces only disposable parry battle")
 app.exit_parry_lab();await process_frame
 check(app.parry_lab==null and app.screen=="play","closing parry returns to town")
 check(Catalog.encounter(5).seconds==60,"campaign stage 1-5 still has 60 second deadline")
 app.queue_free();await process_frame
 print("CLEANUP452 RESULT ",checks," checks ",failures," failures")
 quit(int(failures>0))
