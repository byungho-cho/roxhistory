extends Node2D
var boss=preload("boss_parry.gd").new()
var source=-1
var event_start=0
var dim_weight=1.0
var focus=ColorRect.new()

var a:Vector2
var p:Vector2
var pop_start:=0.
var pop_scale:=1.
var mark:Vector2
var h:Vector2
var t=0.
var age=0.
var live=false
var lit=false
var hit=-1.
var ok=false
var glow
var gold=Color("ffbd44")
var red=Color("ff5733")
var ink=Color("381918")
var white=Color("fffad6")
var ground=Node2D.new()
var halos=[]
var last_lit=false
func _ready():
 glow=GradientTexture2D.new()
 glow.fill=GradientTexture2D.FILL_RADIAL
 glow.fill_from=Vector2(.5,.5)
 glow.fill_to=Vector2(1.,.5)
 glow.gradient=Gradient.new()
 glow.gradient.offsets=PackedFloat32Array([0.,.25,.6,1.])
 glow.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.7),Color(1,1,1,.16),Color(1,1,1,0)])
 var shader=Shader.new()
 shader.code="""shader_type canvas_item;
 uniform vec3 dye;
 uniform float angle;
 uniform float erosion;
 uniform float gain;
 float hash(vec2 p){return fract(sin(dot(p,vec2(12.71,78.26)))*4375.57);}
 float noise(vec2 p){
  vec2 i=floor(p),u=fract(p);
  u=u*u*(3.-2.*u);
  return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
 }
 void fragment(){
  vec2 p=(UV-.5)*156.;
  float r=length(p);
  float d=abs(r-53.);
  float phi=atan(p.y,p.x+.0001)-angle;
  float w=abs(mod(phi+.785398,1.570796)-.785398);
  float band=1.-smoothstep(.635,.655,w);
  float hot=1.-smoothstep(1.3,2.25,d);
  float edge=1.-smoothstep(3.,4.3,d);
  float glow=exp(-d*d*.014);
  float point=1.-smoothstep(6.8,8.,abs(r-60.)+w*48.);
  float shine=max(point,hot*band);
  float rim=1.-smoothstep(.45,1.6,abs(r-45.));
  float lum=max(shine,max(.62*rim,max(.52*glow,edge*mix(.26,1.,band))));
  vec3 col=mix(dye*.59,dye,glow);
  col=mix(col,vec3(1.,1.,.91),shine*.94);
  float field=noise(p*.19)*.63+noise(p*.57)*.37-d*.033;
  float mask=smoothstep(-.07,.07,field-mix(-.55,1.1,erosion));
  col+=vec3(.6,.47,.25)*(1.-mask)*1.7;
  COLOR=vec4(col,lum*mask*gain);
 }"""
 for i in 2:
  var panel=ColorRect.new()
  panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
  panel.z_index=12
  panel.size=Vector2(156,76)
  panel.material=ShaderMaterial.new()
  panel.material.shader=shader
  panel.hide()
  get_parent().add_child(panel)
  halos.append(panel)
 focus.mouse_filter=Control.MOUSE_FILTER_IGNORE
 focus.position=Vector2(-1400,-1400)
 focus.size=Vector2(2800,2800)
 focus.z_index=1
 var sh=Shader.new()
 sh.code="""shader_type canvas_item;
 uniform vec2 hero;
 uniform vec2 foe;
 uniform float amount;
 void fragment(){
 vec2 pt=UV*2800.-1400.;
 vec2 size=vec2(83.,43.);
 float r=min(length((pt-hero)/size),length((pt-foe)/size));
 float field=1.-smoothstep(.83,1.10,r);
 float haze=1.-smoothstep(.72,1.57,r);
 float lit=field*.84+haze*.16;
 float shadow=.44*(1.-lit);
 float warm=.17*lit*(1.-.36*smoothstep(.0,1.,r));
 vec3 glow=vec3(1.,.87,.52)*warm+vec3(.017,.025,.06)*shadow;
 COLOR=vec4(glow/max(.001,warm+shadow),amount*(warm+shadow));
 }"""
 focus.material=ShaderMaterial.new()
 focus.material.shader=sh
 focus.hide()
 get_parent().add_child(focus)
 ground.z_index=20
 get_parent().add_child(ground)
 ground.draw.connect(impact.bind(false))
 z_index=1800

func clear():
 boss.reset()
 live=false
 hit=-1.
 source=-1
 dim_weight=1.
 focus.hide()
 for halo in halos:halo.hide()
 ground.queue_redraw()
 queue_redraw()

func step(b):
 var u=b.units[1]
 if b.ended or u.hp<=0 or b.effect_level==2:
  clear()
  return
 var incoming=b._pending_uram_skill()
 if live and incoming>=b.ally_slots and incoming!=source and u.move!="chain":
  clear()
 if incoming>=b.ally_slots and not live and (hit<0 or b.elapsed-hit>=.5):
  source=incoming
  pop_start=b.elapsed
  live=true
  last_lit=false
  hit=-1.
  event_start=b.hits.size()
 if source<0:return
 var e=b.units[source]
 if live and e.hp>0 and e.move=="skill" and e.contact>e.age and e.victim==1:
  age=e.age
  t=e.contact-age
  a=u.feet
  p=e.actor.preview.position
  var hu:Vector3=b.status_pose(u,"warning",b.elapsed-pop_start)
  h=Vector2(hu.x,hu.y)
  pop_scale=hu.z
  var he:Vector3=b.status_pose(e,"warning",b.elapsed-pop_start)
  mark=Vector2(he.x,he.y)
  lit=b._squad_guard_candidate()==source and u.sp>=3. and b._free_to_cast(1) and b.story_allows(1,"chain")
  if u.move=="chain" and u.get("guard_source",-1)==source:lit=true
 elif live:
  live=false
  # Resolve only the tracked attack. An interruption is not a failed parry.
  for index in range(event_start,b.hits.size()):
   var event=b.hits[index]
   if event.from==source and event.target==1 and event.type=="skill" and event.result in ["parried","hit"]:
    hit=b.elapsed
    ok=event.result=="parried"
    break
  if hit<0:
   clear()
   return
 if hit>=0:
  var dt=b.elapsed-hit
  if dt>=2. or b.elapsed<hit:
   clear()
   return
  t=-dt
  if not ok and u.move in ["idle","hit"] and u.actor.preview.combat_art!=null and not u.has("lab_knockdown_at"):
   var v=u.actor.preview
   var art=v.combat_art
   var clip="15_Knockdown" if dt<1.0 else "16_Stand"
   var f=dt if dt<1.0 else dt-1.0
   art.sample_authored(clip,f*art.authored_length(clip))
   v.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
  if ok and dt<.5 and e.id in ["forest","stag"] and e.hp>0:
   var pos=p.lerp(e.feet,smoothstep(0.,.32,dt))
   e.actor.preview.position=pos-Vector2(0,14*sin(PI*minf(1.,dt/.32)))
   e.ring.position=pos
 boss.sync(self,b,e)
 if live and t>.07:last_lit=lit
 for i in 2:
  var halo=halos[i]
  halo.visible=live or (hit>=0. and t>-.34)
  if not halo.visible:continue
  var loc=a if i==0 else e.ring.position
  var col=(Color("29ecff") if last_lit else Color("ffae17")) if i==0 else Color("ff3210")
  var life=smoothstep(.0,.18,age)
  var erosion=clampf((.10-t)/.44,0.,1.)
  halo.position=loc-halo.size*.5
  halo.pivot_offset=halo.size*.5
  halo.scale=Vector2.ONE*(1.+.17*(1.-life)+.025*sin(age*7.)+.055*erosion)
  halo.material.set_shader_parameter("dye",Vector3(col.r,col.g,col.b))
  halo.material.set_shader_parameter("gain",life)
  halo.material.set_shader_parameter("angle",(age+maxf(-t,0.))*(-1.4 if i==0 else 1.7))
  halo.material.set_shader_parameter("erosion",erosion)
 dim_weight=1.
 var exposure=0.
 if live or hit>=0:
  exposure=(1.-smoothstep(.48,1.28,t))*smoothstep(-.64,.03,t)
  if (live and u.move=="chain" and u.get("guard_source",-1)==source) or (not live and ok):
   var blend=smoothstep(0.,.59,float(u.age)) if u.move=="chain" else 1.
   exposure=1.-blend
   dim_weight=blend
 focus.visible=exposure>0.
 focus.material.set_shader_parameter("hero",u.feet)
 focus.material.set_shader_parameter("foe",e.ring.position)
 focus.material.set_shader_parameter("amount",exposure)
 ground.queue_redraw()
 queue_redraw()
func light(pos,r,c):
 draw_texture_rect(glow,Rect2(pos-r,2.*r),false,c)
func stroke(points,col,w):
 draw_polyline(PackedVector2Array(points),col,w,true)
func impact(front):
 if not front:boss.draw_floor(self)
 if ok or hit<0.:return
 var dt=-t-.20
 if dt<0. or dt>.69:return
 var canvas=self if front else ground
 var center=a+Vector2(-14,4)
 var q=clampf(dt/.36,0.,1.)
 if not front and q<1.:
  var radius=24.+67.*(1.-pow(1.-q,2.5))
  canvas.draw_set_transform(center,0.,Vector2(1.,.42))
  for j in 9:
   var ang=j*TAU/9.+.04*sin(j*43.)
   var r=radius+sin(j*27.)*q*6.
   for pair in [[Color(.48,.24,.08,.36),12.],[Color(1.,.85,.54,.62),6.],[Color(1.,.97,.81,.93),2.]]:
    var col=pair[0]
    col.a*=pow(1.-q,1.35)
    canvas.draw_arc(Vector2.ZERO,r,ang+.09*q,ang+.69-.26*q,14,col,pair[1],true)
  canvas.draw_set_transform(Vector2.ZERO)
 for i in 42:
  var ang=i*2.39996
  var n=Vector2.from_angle(ang)
  if (n.y>.32)!=front:continue
  var life=(dt-.034*fposmod(i*.63,1.))/(.38+.26*fposmod(i*.438,1.))
  if life<=0. or life>=1.:continue
  var force=fposmod(.387*i,1.)
  var dist=17.+(34.+force*35.)*(1.-pow(1.-life,3.))
  var pt=center+Vector2(n.x*dist,n.y*dist*.41)
  var sz=Vector2(16,10)*(.65+life+force*.73)
  var strength=(1.-life)*(.95 if not front else .51)
  pt.y-=life*(8.+force*14.)
  canvas.draw_texture_rect(glow,Rect2(pt-sz,sz*2.),false,Color(.62,.32,.12,.64*strength))
  pt.y-=4.+force*4.
  canvas.draw_texture_rect(glow,Rect2(pt-sz,sz*2.),false,Color(1.,.87,.65,.78*strength))
  if i%2==0:
   var rock=pt+Vector2(n.x*8.,-sin(life*PI)*(6.+24.*force))
   var rr=(1.-life)*(.9+force*1.7)
   if rr<.3:continue
   canvas.draw_set_transform(rock,ang,Vector2(rr,rr))
   canvas.draw_colored_polygon([Vector2(-1,1),Vector2(-.6,-1),Vector2(1,-.4),Vector2(.6,1)],Color(.42,.22,.1,1.-life))
   canvas.draw_set_transform(Vector2.ZERO)
func _draw():
 impact(true)
 if not live or t<.07:
  modulate=Color.WHITE
  return
 var q=smoothstep(0.,.21,age)
 var fade=smoothstep(.025,.17,t)
 var k=1.-smoothstep(.6,.9,t)
 var c=Color("58faff") if lit else gold
 var d=p.direction_to(a)
 modulate=Color(1.,1.,1.,q*fade)


 for i in 4:
  var f=fposmod(age*.94+i*.25,1.)
  var x=p.lerp(a,f)
  var n=d.orthogonal()*4.
  if x.distance_to(a)<58 or x.distance_to(p)<58:continue
  stroke([x+n-d*4.,x,x-n-d*4.],Color(white,.72*fade),1.45)
 var m=mark
 light(m,Vector2(22,22),Color(1,.12,.015,.68))
 draw_set_transform(m,0.,Vector2.ONE*.52*pop_scale)
 var diamond=PackedVector2Array([Vector2(0,-14),Vector2(13,0),Vector2(0,14),Vector2(-13,0),Vector2(0,-14)])
 draw_colored_polygon(diamond,ink)
 stroke(diamond,red,2.8)
 stroke(diamond,white,.8)
 draw_line(Vector2(0,-6),Vector2(0,1),white,3.,true)
 draw_circle(Vector2(0,5),1.45,white)
 stroke([Vector2(-8,13),Vector2(0,19),Vector2(8,13)],white,2.)
 draw_set_transform(Vector2.ZERO)
 var r=.54*pop_scale
 light(h,Vector2(37,37)*r,Color(c,.62))
 draw_set_transform(h,0.,Vector2.ONE*r)
 draw_circle(Vector2.ZERO,16.,Color("202131"))
 draw_arc(Vector2.ZERO,16.,-PI*.5,TAU-PI*.5,60,Color(c,.48),1.6,true)
 draw_arc(Vector2.ZERO,16.,-PI*.5,TAU*age/(age+t)-PI*.5,60,c,2.5,true)
 var shield=PackedVector2Array([Vector2(0,-10),Vector2(9,-7),Vector2(8,2),Vector2(5,7),Vector2(0,11),Vector2(-5,7),Vector2(-8,2),Vector2(-9,-7),Vector2(0,-10)])
 draw_colored_polygon(shield,Color(c,.49))
 stroke(shield,white,1.35)
 draw_colored_polygon([Vector2(0,-8),Vector2(7,-5),Vector2(6,2),Vector2(0,9)],c)
 if lit:
  for j in [-1,1]:
   var x=j*(21.+t*8.)
   stroke([Vector2(x+j*5,-6),Vector2(x,0),Vector2(x+j*5,6)],white,2.3)
 draw_set_transform(Vector2.ZERO)
