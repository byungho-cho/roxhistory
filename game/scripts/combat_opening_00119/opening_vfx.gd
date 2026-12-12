extends Node2D
const ROOT="res://scripts/combat_opening_00119"
var option=2
var viewport_size=Vector2(960,540)
var age=0.
var endpoint=Vector2(480,60)
var end_size=Vector2(60,65)
var center=Vector2(480,245)
var logo_size=Vector2(220,234.56)
var letters=[]
var aura:Sprite2D
var whole:Sprite2D
var dim:ColorRect
var debris:Node2D
var burst:ColorRect
var front:Node2D
var rand=RandomNumberGenerator.new()
var particles=[]
func _ready():
 rand.seed=847261
 var add=CanvasItemMaterial.new();add.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD;material=add
 dim=ColorRect.new();dim.mouse_filter=Control.MOUSE_FILTER_IGNORE;dim.size=viewport_size;dim.color=Color(0,0,0,0);dim.z_index=-5;add_child(dim)
 burst=ColorRect.new();burst.mouse_filter=Control.MOUSE_FILTER_IGNORE;burst.size=viewport_size;var bm=ShaderMaterial.new();bm.shader=preload(ROOT+"/burst.gdshader");bm.set_shader_parameter("viewport_size",viewport_size);bm.set_shader_parameter("origin",center);burst.material=bm;add_child(burst)
 var tex=preload("res://assets/ui/combat-opening-00119/vs-source.png")
 aura=Sprite2D.new();aura.texture=tex;var am=ShaderMaterial.new();am.shader=preload(ROOT+"/stone_aura.gdshader");aura.material=am;add_child(aura)
 for i in 3:
  var s=Sprite2D.new();s.texture=tex;s.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
  var m=ShaderMaterial.new();m.shader=preload(ROOT+"/stone_light.gdshader");m.set_shader_parameter("letter",float(i));s.material=m;add_child(s)
  if i<2:letters.append(s)
  else:whole=s
 front=Node2D.new();front.set_script(preload(ROOT+"/vfx_front.gd"));front.owner_vfx=self;front.material=add;add_child(front)
 debris=Node2D.new();debris.set_script(preload(ROOT+"/debris.gd"));debris.owner_vfx=self;add_child(debris)
 for i in 96:
  var a=rand.randf_range(0,TAU);particles.append([Vector2(cos(a),sin(a)),rand.randf_range(200,570),rand.randf_range(.4,1.),rand.randf_range(1.0,3.2),rand.randf_range(-7,7)])
func set_age(t):
 age=t
 burst.material.set_shader_parameter("age",t)
 var back=smoothstep(1.38,1.92,t)
 var base=center.lerp(endpoint,back)
 var sz=logo_size.lerp(end_size,back)
 var arrival=[.32,.56] if option==1 else [.42,.42]
 var color=Color(.15,.65,1.) if option==1 else Color(1.,.58,.14)
 dim.color=Color(.014,.025,.045,(.26 if option==1 else .26)*smoothstep(0.,.15,t)*(1.-smoothstep(1.35,1.95,t)))
 for i in 2:
  var impact=arrival[i];var s=letters[i]
  var u=clampf((t-(impact-.19))/.19,0.,1.);var in_ease=pow(u,2.7)
  s.visible=t>=impact-.19 and t<.72
  s.position=base
  if option==1:s.position+=Vector2(0,-185*(1.-in_ease))
  else:s.position+=Vector2((-255 if i==0 else 255)*(1.-in_ease),-15*(1.-in_ease))
  var bounce=sin(clampf((t-impact)/.17,0,1)*PI)*.13 if t>=impact else 0.
  s.scale=sz/Vector2(s.texture.get_size())*(1.+bounce)
  s.rotation=0. if option==1 else (-.16 if i==0 else .16)*(1.-in_ease)
  s.modulate.a=clampf(u*4,0,1)
  s.material.set_shader_parameter("crop",back)
  s.material.set_shader_parameter("flash",exp(-maxf(t-impact,0)*22.)*.8 if t>=impact else 0.)
  s.material.set_shader_parameter("rim_energy",.6 if t>=impact else .1);s.material.set_shader_parameter("tint",color)
 aura.position=base;aura.scale=sz/Vector2(aura.texture.get_size())*1.035;aura.visible=t>=(.56 if option==1 else .42) and t<2.12
 aura.material.set_shader_parameter("tint",color);aura.material.set_shader_parameter("energy",(1.-smoothstep(1.15,2.12,t))*.9)
 whole.visible=t>=.72
 whole.position=base;whole.scale=sz/Vector2(whole.texture.get_size())
 whole.rotation=0.
 whole.material.set_shader_parameter("crop",back)
 whole.material.set_shader_parameter("tint",color)
 whole.material.set_shader_parameter("rim_energy",(1.-smoothstep(1.2,2.1,t))*(.5+.15*sin(t*48.)))
 whole.material.set_shader_parameter("flash",exp(-maxf(t-.72,0)*30.)*.12)
 if t>2.1:dim.color.a=0.
 queue_redraw();front.queue_redraw();debris.queue_redraw()
func col(c,a):return Color(c.r,c.g,c.b,clampf(a,0,1))
func glow(d,p,r,c,alpha):
 for k in range(8,0,-1):d.draw_circle(p,r*float(k)/8.,col(c,alpha*(1.-float(k)/9.)*.13))
func stroke(d,points,c,width,alpha=1.):
 if points.size()<2 or alpha<.002:return
 d.draw_polyline(points,col(c,alpha*.07),width*10.,true)
 d.draw_polyline(points,col(c,alpha*.14),width*4.5,true)
 d.draw_polyline(points,col(c,alpha*.7),width*1.8,true)
 d.draw_polyline(points,col(Color(1.,.98,.91) if option==2 else Color(.88,.98,1.),alpha),width,true)
func ellipse(d,p,r,c,alpha,width,portion=1.,start=0.):
 var a=PackedVector2Array()
 for i in 97:
  var theta=start+TAU*portion*i/96.;a.append(p+Vector2(cos(theta)*r.x,sin(theta)*r.y))
 stroke(d,a,c,width,alpha)
func bolt(d,start,end,seed_i,alpha,width):
 var rg=RandomNumberGenerator.new();rg.seed=seed_i
 var line=PackedVector2Array([start]);var delta=end-start;var norm=delta.orthogonal().normalized()
 for i in range(1,13):line.append(start+delta*i/13.+norm*rg.randf_range(-17.,17.)*sin(PI*i/13.))
 line.append(end);stroke(d,line,Color(.19,.63,1.),width,alpha)
 for k in [4,7,9]:
  var p=line[k];var target=p+Vector2(rg.randf_range(-45,45),rg.randf_range(18,40));stroke(d,PackedVector2Array([p,p.lerp(target,.55)+Vector2(8,-3),target]),Color(.22,.59,1.),width*.45,alpha*.55)
func _draw():
 var t=age;var q=t-.42
 if t<0. or t>1.6:return
 if q>=-.035 and q<.29:
  var strength=exp(-maxf(q,0.)*13.)*smoothstep(-.035,0.,q)
  var impact=center+Vector2(0,5)
  bolt(self,Vector2(center.x-55,-25),impact,930+int(t*30),strength,3.4)
  if q>=0:
   bolt(self,center+Vector2(-2,-125),center+Vector2(-48,-15),883+int(t*24),strength*.8,1.5)
   bolt(self,center+Vector2(0,-85),center+Vector2(54,4),223+int(t*24),strength*.75,1.4)
  glow(self,impact,160,Color(.45,.73,1.),strength*.5)
 if q>=0 and q<1.1:
  for i in particles.size():
   var item=particles[i];var dt=q/(item[2]+.15)
   if dt>=1.:continue
   var v=item[0]*item[1];var p=center+Vector2(0,15)+v*q+Vector2(0,85*q*q)
   var fade=pow(1.-dt,1.8);var rad=item[3]*(1.-dt)
   var color=Color(1.,.6,.14) if i%4!=0 else Color(.4,.76,1.)
   draw_circle(p,rad*2.5,col(color,fade*.1))
   draw_circle(p,rad,col(Color(1.,.94,.73),fade*.85))
   if i%3==0:draw_line(p,p-v.normalized()*minf(5.,v.length()*.012),col(color,fade*.5),maxf(.4,rad*.45),true)
func draw_front(d):
 var t=age;var q=t-.42
 if q>=0 and q<.18:
  var a=exp(-q*21.)
  glow(d,center+Vector2(0,8),90,Color(1.,.91,.70),a*.9)
 if q>.12 and q<.55:
  var fade=(1.-smoothstep(.25,.55,q))*.55
  if sin(q*53.)>-.2:
   bolt(d,center+Vector2(-65,-28),center+Vector2(68,42),int(t*22)*17,fade,.85)

func draw_debris(d):
 var q=age-.42
 if q<.03 or q>.9:return
 for i in range(0,particles.size(),6):
  var item=particles[i];var dt=q/(item[2]+.15)
  if dt>=1.:continue
  var p=center+item[0]*item[1]*q+Vector2(0,80*q*q)
  var fade=1.-smoothstep(.35,.9,q);var radius=maxf(.7,item[3]*(1.-dt)*1.5)
  if radius<.8:continue
  var shape=PackedVector2Array()
  for k in 4:
   var theta=k*TAU/4.+item[4]*q
   shape.append(p+Vector2(cos(theta),sin(theta))*radius*(1. if k%2==0 else .7))
  d.draw_colored_polygon(shape,Color(.56,.49,.38,fade))
  d.draw_line(shape[0],shape[1],Color(.87,.80,.65,fade*.65),.7,true)
