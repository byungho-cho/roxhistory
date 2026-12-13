extends RefCounted

const Skill := preload("res://scripts/hunt_duel_saebom_2p_effect.gd")
var fx_canvas:Node2D
var prey_art:=preload("res://scripts/hunt_production_prey_effects.gd").new()
var hit_at:Vector2
var hit_dir:Vector2
var start:Vector2
var finish:Vector2
var viewport:SubViewport

func install(owner:Node)->void:
 viewport=SubViewport.new()
 viewport.size=Vector2i(160,160)
 viewport.transparent_bg=true
 viewport.own_world_3d=true
 owner.add_child(viewport)
 var blade:Node3D=(load("res://assets/characters/saebom-approved/projectile.glb") as PackedScene).instantiate()
 viewport.add_child(blade)
 var camera:=Camera3D.new()
 viewport.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=2.35
 camera.position=Vector3(0.,0.,-4.)
 camera.look_at(Vector3.ZERO)
 var light:=DirectionalLight3D.new()
 viewport.add_child(light)
 light.rotation_degrees=Vector3(-30,150,0)
 var anim:=blade.find_child("AnimationPlayer",true,false) as AnimationPlayer
 if anim:anim.play("Gentle_Fire")
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func flight(layer:Node2D,a:Vector2,b:Vector2,phase:float,heavy:bool)->void:
 if a.distance_squared_to(b)<.01:return
 fx_canvas=layer
 start=a
 finish=b
 var direction:=a.direction_to(b)
 var point:=a.lerp(b,clampf(phase,0.,1.))
 if heavy:
  Skill.draw_trail(layer,prey_art.soft,PackedVector2Array([a.lerp(b,maxf(0.,phase-.7)),point]),1.)
 else:draw_basic_trail(phase)
 if phase>1.:return
 layer.draw_set_transform(point,direction.angle())
 layer.draw_texture_rect(viewport.get_texture(),Rect2(-15.,-15.,30.,30.),false)
 layer.draw_set_transform_matrix(Transform2D.IDENTITY)
 if not heavy:gold_front(point+direction*10.,direction)

func impact(layer:Node2D,a:Vector2,b:Vector2,age:float,heavy:bool)->void:
 fx_canvas=layer
 hit_dir=a.direction_to(b)
 hit_at=b
 if heavy:Skill.draw_hit(layer,prey_art.soft,b,hit_dir,age)
 elif age>=0 and age<.43:gold_contact(age)

func basic_trail_point(phase:float)->Vector2:
 return start.lerp(finish,phase)+Vector2.UP*3.*sin(PI*phase)

func gleam(center:Vector2, radius:Vector2, color:Color):
 fx_canvas.draw_texture_rect(prey_art.soft,Rect2(center-radius,2.*radius),false,color)

func gold_front(tip:Vector2,forward:Vector2):
 var side:=forward.orthogonal()
 gleam(tip-forward*3.,Vector2(22.,13.),Color(1.,.61,.07,.48))
 # Both arms sweep back from the nose, with open air between the arc and the blade.
 for layer in 3:
  var path:=PackedVector2Array()
  var length:float=[20.,16.,12.][layer]
  var span:float=[15.,12.,10.][layer]
  for i in 31:
   var u:=(i-15.)/15.
   path.append(tip+forward*(2.-length*u*u)+side*span*u)
  var color:Color=[Color(1.,.55,.04,.35),Color(1.,.78,.19,.84),Color(1.,.96,.71,.98)][layer]
  fx_canvas.draw_polyline(path,color,[4.8,2.8,1.35][layer],true)
 gleam(tip,Vector2(5.,5.),Color(1.,.97,.80,.98))

func gold_contact(age:float):
 var t:=clampf(age/.43,0.,1.)
 var life:=1.-smoothstep(.12,1.,t)
 var opening:=1.-pow(1.-t,3.)
 var center:=hit_at+hit_dir*2.5*opening
 gleam(center,Vector2(32.,29.)*(.7+.55*opening),Color(1.,.53,.045,.75*life))
 gleam(center,Vector2(12.,11.)*(1.-.65*t),Color(1.,.965,.71,1.-smoothstep(.04,.64,t)))
 for i in 9:
  var a:=TAU*i/9.+.21*sin(float(i)*12.4)
  var ray:=Vector2.from_angle(a+hit_dir.angle())
  var side:=ray.orthogonal()
  var reach:=lerpf(9.,29.+6.*sin(i*2.13),opening)
  var at:=center+ray*reach
  var root_pt:=center+ray*maxf(2.,reach-lerpf(16.,3.,t))
  var mid:=root_pt.lerp(at,.47)
  var half:=lerpf(2.9,.35,t)
  fx_canvas.draw_colored_polygon(PackedVector2Array([root_pt,mid+side*half,at,mid-side*half]),Color(1.,.75,.18,life*.92))
  fx_canvas.draw_line(mid,at,Color(1.,.97,.74,life),1.35,true)
 for i in 3:
  var r:=lerpf(7.,28.,opening)
  var angle:=float(i)*TAU/3.+.14
  fx_canvas.draw_arc(center,r,angle,angle+1.22,15,Color(1.,.84,.39,.66*life),1.5,true)

func draw_basic_trail(phase:float):
 var begin:=maxf(0.,phase-.76)
 var end:=minf(phase,1.)
 if end<=begin:return
 var life:=1.-smoothstep(1.,1.76,phase)
 for i in 23:
  var u:float=float(i)/23.
  var v:float=float(i+1)/23.
  var a:=basic_trail_point(lerpf(begin,end,u))
  var b:=basic_trail_point(lerpf(begin,end,v))
  if a.distance_to(b)<.08:continue
  var side:=a.direction_to(b).orthogonal()
  for lane in [-1.,1.]:
   var widen_a:=2.6+2.4*sin(PI*u)
   var widen_b:=2.6+2.4*sin(PI*v)
   var alpha:=life*(.06+.65*v)*smoothstep(0.,.18,v)
   var p:Vector2=a+side*lane*widen_a
   var q:Vector2=b+side*lane*widen_b
   fx_canvas.draw_line(p,q,Color(.87,.34,.035,alpha*.81),2.+6.*v,true)
   fx_canvas.draw_line(p,q,Color(1.,.96,.69,minf(1.,alpha*1.6)),1.0+2.4*v,true)
  gleam(b,Vector2(5.+2.*v,4.+2.*v),Color(1.,.64,.14,.14*life*v))

func hit_accent(layer:Node2D,hit_shoulder:Vector2,clock_t:float):
 fx_canvas=layer
 var u:=clock_t/.23
 if u<0. or u>=1.:return
 var at:=hit_shoulder
 var gain:=1.-u
 gleam(at,Vector2(13.,10.)*lerpf(.75,1.2,u),Color(1.,.73,.46,.69*gain))
 for j in 5:
  var ray:=Vector2.from_angle(-2.48+j*.39)
  var tip:=at+ray*(4.+13.*u)
  fx_canvas.draw_line(tip-ray*lerpf(6.,1.,u),tip,Color(1.,.89,.67,gain),1.45,true)
