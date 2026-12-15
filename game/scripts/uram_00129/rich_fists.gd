extends Node2D
var owner_ref:WeakRef
var slot:int
var battle:
 get:return owner_ref.get_ref() if owner_ref!=null else null
const AIR=preload("res://scripts/uram_00129/fist.gdshader")
const GROUND=preload("res://scripts/uram_00129/ground.gdshader")
const AMBER=preload("res://assets/uram501/amber.png")
const SHARDS=preload("res://assets/uram501/fracture.png")
var bursts=[]
var pool=[]
var prior=10.0
var fired=[false,false]
var events=[]
var pixel:Texture2D
var stats={"right":0,"left":0,"three_layers":true,"damage_added":false}
static var dust_disc:GradientTexture2D
# Geometry shared by both impacts. The radius and opacity still follow combat time.
static var ring:=PackedVector2Array()
static var rays_start:=PackedVector2Array()
static var rays_delta:=PackedVector2Array()
static var grains:=PackedVector4Array()
func _ready():
 if ring.is_empty():
  for i in 50:ring.append(Vector2.from_angle(TAU*i/49.))
  for i in 12:
   var direction:=Vector2.from_angle(i*2.399+.22)
   rays_start.append(direction*(.78+.55*absf(sin(i*23.))))
   rays_delta.append(direction*(7.+7.*absf(sin(i*7.))))
  for i in 18:
   grains.append(Vector4(absf(sin(i*7.)),14.+25.*absf(cos(i*8.)),11.*sin(i*12.47),.6+.55*absf(sin(i*22.))))
 if dust_disc==null:
  dust_disc=GradientTexture2D.new()
  dust_disc.width=32
  dust_disc.height=32
  dust_disc.fill=GradientTexture2D.FILL_RADIAL
  dust_disc.fill_from=Vector2(.5,.5)
  dust_disc.fill_to=Vector2(1.,.5)
  dust_disc.gradient=Gradient.new()
  dust_disc.gradient.offsets=PackedFloat32Array([0.,.90,1.])
  dust_disc.gradient.colors=PackedColorArray([Color.WHITE,Color.WHITE,Color(1.,1.,1.,0.)])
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
 for i in times.size():
  if t>=times[i]-.115 and t<.9 and not fired[i]:
   fired[i]=true;emit_pass(i)
 prior=t
 for i in range(bursts.size()-1,-1,-1):
  if b.elapsed-bursts[i].t>.54:bursts.remove_at(i)
 for i in range(events.size()-1,-1,-1):
  var e=events[i];var age=float(b.elapsed)-float(e.at)
  if age>1.55:
   e.air.hide();e.ground.hide();e.busy=false;events.remove_at(i);continue
  # Match the nonzero life intervals in fist and ground. Keep the event for dust.
  e.air.visible=b.effect_level<2 and age<(.31 if e.pass==0 else .36)
  e.ground.visible=b.effect_level==0 and age>.20 and age<1.40
  if e.air.visible:e.air.material.set_shader_parameter("age",age)
  if e.ground.visible:e.ground.material.set_shader_parameter("age",age)
 if not events.is_empty() or not bursts.is_empty() or had_art:queue_redraw()
 had_art=not events.is_empty() or not bursts.is_empty()
var had_art:=false
func emit_pass(pass_id):
 var b=battle;var u=b.units[slot];var victim=int(u.victim)
 if victim<b.ally_slots:return
 var view=u.actor.preview;var rig=view.combat_art.skeleton
 var hand=rig.find_bone("RightHand" if (pass_id==0)!=(mode==2) else "LeftHand")
 var start:Vector2=b._project_actor_point(view,rig.to_global(rig.get_bone_global_pose(hand).origin))
 var end:Vector2=b._combat_shoulder(b.units[victim],.72)
 var dir=start.direction_to(end);var length=start.distance_to(end)
 var pair=_available();pair.busy=true
 var air=pair.air;air.show();air.position=(start+end)*.5;air.rotation=dir.angle();air.scale=Vector2(length+32.,118. if mode==1 else (90. if pass_id==0 else 104.))
 air.material.set_shader_parameter("age",0.);air.material.set_shader_parameter("seed",float(pass_id)*7.)
 var feet:Vector2=u.feet;var prey:Vector2=b.units[victim].feet
 var ground=pair.ground;ground.visible=b.effect_level==0;ground.position=feet.lerp(prey,.55)+Vector2(0,6+pass_id*3);ground.scale=Vector2(feet.distance_to(prey)*1.2+40.,32.);ground.rotation=feet.direction_to(prey).angle()*.45;ground.z_index=int(minf(feet.y,prey.y))-14
 ground.material.set_shader_parameter("age",0.);ground.material.set_shader_parameter("seed",pass_id*8.)
 pair.merge({"at":float(b.elapsed),"start":start,"end":end,"feet":feet,"prey":prey,"pass":pass_id},true);events.append(pair)
 stats["right" if (pass_id==0)!=(mode==2) else "left"]+=1
func shatter(target:int,beat:int):
 if battle.effect_level==2 or beat not in [0,1]:return
 if mode==1:beat=1
 var foe=battle.units[target]
 bursts.append({"t":battle.elapsed,"p":battle._combat_shoulder(foe,.72),"foot":foe.feet,"h":beat})

func _draw():
 if battle==null or battle.effect_level==2:return
 var u=battle.units[slot]
 if u.move=="attack" and u.victim>=battle.ally_slots and u.victim<battle.units.size():
  var beat=int(u.get("uram_combo_hit",0))
  if beat<times.size():
   var phase=(float(u.age)*1.15-times[beat])/.115+1.
   if phase>0.:
    var view=u.actor.preview
    var rig=view.combat_art.skeleton
    var bone=rig.find_bone("RightHand" if (beat==0)!=(mode==2) else "LeftHand")
    if bone>=0:
     var hand:Vector2=battle._project_actor_point(view,rig.to_global(rig.get_bone_global_pose(bone).origin))
     var end:Vector2=battle._combat_shoulder(battle.units[u.victim],.72)
     # The rear hand winds up behind the shield. Launch beyond the silhouette.
     var chest:Vector2=battle._combat_shoulder(u,.72)
     var axis=chest.direction_to(end)
     hand+=axis*maxf(0.,22.-(hand-chest).dot(axis))
     var dir=hand.direction_to(end)
     var p=hand.lerp(end-dir*(20.+beat*8.),smoothstep(.05,1.,phase))
     draw_set_transform(p,dir.angle()-.17,Vector2.ONE)
     draw_texture_rect_region(AMBER,Rect2(-64,-32,96,64),Rect2(clampi(int(phase*5),0,4)*192,(1 if mode==1 else beat)*128,192,128))
     draw_set_transform(Vector2.ZERO)
 for e in bursts:
  var frame=int((battle.elapsed-e.t)*30.)
  if frame>=0 and frame<16:
   draw_texture_rect_region(SHARDS,Rect2(e.p-Vector2(128,96),Vector2(256,192)),Rect2((frame%4)*192,(floori(frame/4.)+4*e.h)*144,192,144))
 if battle.effect_level>0:return
 _draw_dust(battle.elapsed)
 for e in events:
  var age=float(battle.elapsed)-float(e.at)
  if age<.16 or age>1.05:continue
  var a=age-.16;var life=1.-smoothstep(.22,.89,a)
  var dir:Vector2=e.start.direction_to(e.end);var perp=dir.orthogonal()
  var sparks:=PackedVector2Array()
  for i in 9:
   var fraction=float(i)/9.;var drift=sin(float(i)*2.4+e.pass)*8.
   var p:Vector2=e.start.lerp(e.end,fraction)+perp*(drift+a*(float(i%3)-1.)*15.)+dir*a*22.
   sparks.append(p-dir*(2.+i%3))
   sparks.append(p+dir*(2.+i%3))
  draw_multiline(sparks,Color(1.,.57,.16,life*.42),.8,true)

func setup(owner,index:int):owner_ref=weakref(owner);slot=index
var mode:=0
var times:Array=[.32,.62]
func begin(pattern:int,contacts:Array):
 mode=pattern
 times=contacts
 prior=-1.
 fired=[false,false]
func clear():
 for e in pool:e.air.hide();e.ground.hide();e.busy=false
 bursts.clear();events.clear();prior=-1.;fired=[false,false];queue_redraw()
func _available():
 for pair in pool:
  if not pair.busy:return pair
 return _make_pair()
func _make_pair():
 var pair={"busy":false}
 for key in ["air","ground"]:
  var sprite=Sprite2D.new();sprite.texture=pixel
  var mat=ShaderMaterial.new();mat.shader=AIR if key=="air" else GROUND;sprite.material=mat
  if key=="air":
   sprite.show_behind_parent=true
   add_child(sprite)
  else:battle.add_child(sprite)
  sprite.hide();pair[key]=sprite
 pool.append(pair);return pair

func _draw_dust(clock):
 for e in bursts:
  var t=clock-e.t
  if t<0. or t>.4:continue
  var h=e.h
  var r=(22.+h*12.)*sqrt(min(1.,t/.21+.045))
  var fade=1.-smoothstep(.055,.26,t)
  var p=e.p
  if fade>0.:
   var circle:=Transform2D(0.,Vector2.ONE*r,0.,p)*ring
   for k in 3:
    draw_polyline(circle,Color(1.,.35+k*.21,.056+k*.14,fade*[.13,.32,.86][k]),[9.,4.,1.6][k],true)
   var rays:=PackedVector2Array()
   var stretch:float=(.4+h*.6)*fade
   for i in 12:
    var tip:Vector2=p+rays_start[i]*r
    rays.append(tip)
    rays.append(tip+rays_delta[i]*stretch)
   draw_multiline(rays,Color(1.,.68,.23,fade),1.55,true)
  for i in 18:
   var g:=grains[i]
   var f=t/(.27+.12*g.x)
   if f>=1.:continue
   var pos=e.foot+Vector2((f*(1.6+h*.5)-.5)*g.y,g.z-11.*f*g.x)
   _dust_disc(pos,(3.+7.*f)*g.w,Color(.79,.49,.24,(1.-f)*.175))
   if i%2==0:_dust_disc(pos-Vector2(0,14.*sin(PI*f)),1.18*(1.-f),Color(.47,.25,.074,.84*(1.-f)))

# Use one shared stamp so dust and grains keep painter order in the same batch.
func _dust_disc(center:Vector2,radius:float,ink:Color)->void:
 var r:=Vector2.ONE*(radius/.95)
 draw_texture_rect(dust_disc,Rect2(center-r,2.*r),false,ink)
