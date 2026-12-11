extends Node2D
var owner_ref:WeakRef
var slot:int
var battle:
 get:return owner_ref.get_ref() if owner_ref!=null else null
const AIR=preload("res://scripts/uram_00129/fist.gdshader")
const GROUND=preload("res://scripts/uram_00129/ground.gdshader")
var pool=[]
var prior=10.0
var fired=[false,false]
var events=[]
var pixel:Texture2D
var stats={"right":0,"left":0,"three_layers":true,"damage_added":false}
func _ready():
 z_index=590
 var im=Image.create(1,1,false,Image.FORMAT_RGBA8);im.fill(Color.WHITE);pixel=ImageTexture.create_from_image(im)
func sync():
 if battle==null:return
 var b=battle;var u=b.units[slot]
 if b.ended or u.hp<=0:
  clear();return
 if b.effect_level==2:
  clear();return
 if pool.is_empty():
  for i in 8:_make_pair()
 var t=float(u.age)*1.15 if u.move=="attack" else -1.0
 if t>=0.0 and (prior<0.0 or t<prior):fired=[false,false]
 for i in 2:
  if t>=[.24,.54][i] and t<.9 and not fired[i]:
   fired[i]=true;emit_pass(i)
 prior=t
 for i in range(events.size()-1,-1,-1):
  var e=events[i];var age=float(b.elapsed)-float(e.at)
  if age>1.55:
   e.air.hide();e.ground.hide();e.busy=false;events.remove_at(i);continue
  e.air.visible=b.effect_level<2;e.ground.visible=b.effect_level==0
  e.air.material.set_shader_parameter("age",age);e.ground.material.set_shader_parameter("age",age)
 queue_redraw()
func emit_pass(pass_id):
 var b=battle;var u=b.units[slot];var victim=int(u.victim)
 if victim<b.ally_slots:return
 var view=u.actor.preview;var art=view.combat_art;var rig=art.skeleton
 var hand=rig.find_bone("RightHand" if pass_id==0 else "LeftHand")
 var start:Vector2=b._project_actor_point(view,rig.to_global(rig.get_bone_global_pose(hand).origin))
 var end:Vector2=b._combat_shoulder(b.units[victim],.72)
 var dir=start.direction_to(end);var length=start.distance_to(end)
 var pair=_available();pair.busy=true
 var air=pair.air;air.show();air.position=(start+end)*.5;air.rotation=dir.angle();air.scale=Vector2(length+32.,90. if pass_id==0 else 104.)
 air.material.set_shader_parameter("age",0.);air.material.set_shader_parameter("seed",float(pass_id)*7.)
 var feet:Vector2=u.feet;var prey:Vector2=b.units[victim].feet
 var ground=pair.ground;ground.visible=b.effect_level==0;ground.position=feet.lerp(prey,.55)+Vector2(0,6+pass_id*3);ground.scale=Vector2(feet.distance_to(prey)*1.2+40.,32.);ground.rotation=feet.direction_to(prey).angle()*.45;ground.z_index=int(minf(feet.y,prey.y))-14
 ground.material.set_shader_parameter("age",0.);ground.material.set_shader_parameter("seed",pass_id*8.)
 pair.merge({"at":float(b.elapsed),"start":start,"end":end,"feet":feet,"prey":prey,"pass":pass_id},true);events.append(pair)
 stats["right" if pass_id==0 else "left"]+=1
func _draw():
 if battle==null or battle.effect_level>0:return
 for e in events:
  var age=float(battle.elapsed)-float(e.at)
  if age<.16 or age>1.05:continue
  var a=age-.16;var life=1.-smoothstep(.22,.89,a)
  var dir:Vector2=e.start.direction_to(e.end);var perp=dir.orthogonal()
  for i in 9:
   var u=float(i)/9.;var drift=sin(float(i)*2.4+e.pass)*8.
   var p:Vector2=e.start.lerp(e.end,u)+perp*(drift+a*(float(i%3)-1.)*15.)+dir*a*22.
   var color=Color(1.,.57,.16,life*.42)
   draw_line(p-dir*(2.+i%3),p+dir*(2.+i%3),color,.8,true)

func setup(owner,index:int):owner_ref=weakref(owner);slot=index
func begin():prior=-1.;fired=[false,false]
func clear():
 for e in pool:e.air.hide();e.ground.hide();e.busy=false
 events.clear();prior=-1.;fired=[false,false];queue_redraw()
func _available():
 for pair in pool:
  if not pair.busy:return pair
 return _make_pair()
func _make_pair():
 var pair={"busy":false}
 for key in ["air","ground"]:
  var sprite=Sprite2D.new();sprite.texture=pixel
  var mat=ShaderMaterial.new();mat.shader=AIR if key=="air" else GROUND;sprite.material=mat
  if key=="air":add_child(sprite)
  else:battle.add_child(sprite)
  sprite.hide();pair[key]=sprite
 pool.append(pair);return pair
