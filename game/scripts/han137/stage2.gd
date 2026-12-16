extends Node2D
var home:Vector2
var goal:Vector2
var center:Vector2
var floorfx=Node2D.new()
var spirit=preload("res://scripts/han_res070/ultimate/summon.gd").new()
var plane=ColorRect.new()
var flash=Node2D.new()
var shards=preload("res://scripts/han137/hail_ice.gd").new()
var band=ColorRect.new()
var tex=GradientTexture2D.new()
var mist=ColorRect.new()
var f=0.
var hand:Vector2
var runner:Vector2
var ice=[]
var ice_offsets:=PackedVector2Array()
var dust=[]
# Keep the approved shard paths and colours. Batch the small faces on the
# foreground canvas only; the tall spires retain their own depth and rims.
var chip_points:=PackedVector2Array()
var chip_colors:=PackedColorArray()
var chip_indices:=PackedInt32Array()

const SPIRE_ROWS=[[.48,.96,.02,.44],[.65,1.,.055,.60],[.73,.93,.065,.72],[.86,.63,.052,.86],[.95,.38,.025,.94],[.99,.23,.008,.99],[1.,.085,0.,1.]]
var spire_cells:=PackedInt32Array()
var spire_colors:=PackedColorArray()

func prepare_ice_meshes():
 spire_colors.append_array(PackedColorArray([Color(.045,.31,.69),Color(.15,.53,.85),Color(.08,.39,.77)]))
 for row in SPIRE_ROWS:
  var j:=spire_colors.size()-3
  spire_cells.append_array(PackedInt32Array([j,j+3,j+4,j,j+4,j+1,j+1,j+4,j+5,j+1,j+5,j+2]))
  spire_colors.append(Color(.06,.36,.75).lerp(Color(.59,.91,1.),pow(row[3],2.3)))
  spire_colors.append(Color(.18,.58,.89).lerp(Color(.9,1.,1.),row[3]))
  spire_colors.append(Color(.1,.43,.78).lerp(Color(.68,.95,1.),pow(row[3],1.4)))
 # Five flat-shaded faces and a highlight. Each vertex belongs to one face.
 chip_indices.resize((22*3+72)*18)
 for i in chip_indices.size():chip_indices[i]=i

func flush_chips():
 if chip_points.is_empty():return
 var count:=chip_points.size()
 if count>chip_indices.size():
  var first:=chip_indices.size()
  chip_indices.resize(count)
  for i in range(first,count):chip_indices[i]=i
 RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),chip_indices.slice(0,count),chip_points,chip_colors)
 chip_points.clear()
 chip_colors.clear()


# Allocate the summon, materials and seeded particle layout once per battle.
func prepare():
 if plane.get_parent()!=null:return
 hide()
 prepare_ice_meshes()
 z_index=590
 plane.z_index=5;plane.mouse_filter=Control.MOUSE_FILTER_IGNORE
 plane.position=Vector2(-900,-600);plane.size=Vector2(3000,1800)
 var shader_mat=ShaderMaterial.new();shader_mat.shader=load("res://scripts/han137/split.gdshader")
 plane.material=shader_mat;add_child(plane)
 shader_mat.set_shader_parameter("amount",1.0)
 floorfx.z_as_relative=false
 add_child(floorfx);floorfx.draw.connect(ground)
 mist.mouse_filter=Control.MOUSE_FILTER_IGNORE
 band.mouse_filter=Control.MOUSE_FILTER_IGNORE
 mist.size=Vector2(448,181);floorfx.add_child(mist)
 var fm=ShaderMaterial.new();fm.shader=load("res://scripts/han137/hail_ground.gdshader");mist.material=fm
 add_child(spirit);spirit.z_as_relative=false
 spirit.setup("res://scripts/han_res070/ultimate",Rect2(0,0,960,540),.52,true)
 spirit.fade_start=3.4;spirit.fade_seconds=.6
 add_child(flash);flash.add_child(band);flash.add_child(shards)
 band.size=Vector2(660,200);band.position=Vector2(0,-100)
 var m=ShaderMaterial.new();m.shader=load("res://scripts/han137/hail_frost.gdshader");m.set_shader_parameter("frost",true);band.material=m
 var g1=Gradient.new();g1.offsets=PackedFloat32Array([0.,.2,.5,1.]);g1.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.74),Color(1,1,1,.24),Color.TRANSPARENT])
 tex.gradient=g1;tex.fill=GradientTexture2D.FILL_RADIAL;tex.fill_from=Vector2(.5,.5);tex.fill_to=Vector2(1,.5)
 var rng=RandomNumberGenerator.new();rng.seed=304
 for i in 110:
  var d=Vector2.from_angle(i*2.4)
  dust.append([d,rng.randf_range(42.,169.),rng.randf_range(1.,4.5),rng.randf_range(.4,1.)])
 for j in 22:
  var a=j*2.4
  var v=Vector2(cos(a),sin(a)*.42)
  var p=v*rng.randf_range(35.,73.)
  ice_offsets.append(p)
  var height=rng.randf_range(59.,110.)*(.42 if v.y>0. else 1.)
  ice.append([p,Vector2(v.x*.49,-1.)*height,rng.randf_range(7.,14.),228.+floor(j/4.)*3.+rng.randf_range(0.,2.),250.+(j%2)*5.])
func setup(h:Vector2,g:Vector2):
 prepare()
 home=h;goal=g;center=h.lerp(g,.54)
 floorfx.z_index=int(minf(h.y,g.y))-10
 spirit.z_index=int(h.y)-60
 for j in ice.size():ice[j][0]=goal+ice_offsets[j]
 f=0.;hand=home;runner=home
 spirit.reset_cuts()
 spirit.body.hide()
 spirit.smoke.hide()
 mist.hide()
 plane.hide()
 flash.hide()
 show()

func animate(frame,pos,tip):
 f=float(frame);runner=pos;hand=tip
 # hail_ground multiplies all channels by a zero field outside this interval.
 mist.visible=f>112. and f<302.
 if mist.visible:
  mist.position=center.lerp(goal,smoothstep(182.,231.,f))-mist.size*.5
  mist.material.set_shader_parameter("frame",f)
 spirit.visible=f<241
 if spirit.visible:spirit.sample(f/60.,Vector2(lerpf(home.x,runner.x,.65)-12.,home.y-87.),tip,0.,1.70)
 flash.visible=false
 plane.visible=f>=204. and f<=311.
 if plane.visible:
  var transform_uv=get_global_transform_with_canvas()
  var size_uv=get_viewport_rect().size
  var pivot=goal-Vector2(0.,29.)
  var direction=Vector2(9.771,-2.7565)
  plane.material.set_shader_parameter("point",(transform_uv*pivot)/size_uv)
  plane.material.set_shader_parameter("axis",transform_uv.basis_xform(direction)/size_uv)
  plane.material.set_shader_parameter("f",f)
 floorfx.queue_redraw();queue_redraw()
func glow(c,p,r,col):
 if col.a<=.001:return
 c.draw_texture_rect(tex,Rect2(p-r,2.*r),false,col)
func pulse(start,peak,end):
 return smoothstep(start,peak,f)*(1.-smoothstep(peak,end,f))
func ring(c:Node2D,p:Vector2,r:float,opacity:float,phase:float,span:float,width:float):
 if opacity<.01:return
 var q:=PackedVector2Array()
 q.resize(97)
 for i in 97:
  var a:=phase+span*i/96.
  q[i]=p+Vector2(cos(a),sin(a)*.39)*r
 c.draw_polyline(q,Color(.1,.6,1.,opacity*.24),width*5.,true)
 c.draw_polyline(q,Color(.53,.94,1.,opacity),width,true)
func ground():
 if f<=113. or f>=263.:return
 var a=smoothstep(113.,169.,f)*(1.-smoothstep(221.,263.,f))
 var p=center.lerp(goal,smoothstep(187.,236.,f))
 glow(floorfx,p,Vector2(219,92),Color(.02,.31,.88,.38*a))
 for i in 48:
  var r=135.+cos(i*13.+f*.058)*17.
  var t=i*2.4+f*.016
  glow(floorfx,p+Vector2(cos(t),sin(t)*.39)*r,Vector2(41,13),Color(.31,.83,1.,a*(.12+.11*sin(i+f*.12))))
 ring(floorfx,p,151.*smoothstep(115.,149.,f),.64*a,f*.035,TAU,.81)
 for i in 3:ring(floorfx,p,141.+11.*i,.79*a,f*.078+i*2.1,1.41,1.35)
 glow(floorfx,home,Vector2(40,16),Color(.01,.04,.09,.47*pulse(140.,162.,190.)))
 for e in ice:
  if e[0].y<goal.y:spire12(floorfx,e)
func spire12(c,e):
 var t=f-e[3]
 var k=smoothstep(0.,2.,t)*(1.-smoothstep(e[4],e[4]+2.,f))
 if k<.01:return
 var h=e[1]*(1.-pow(1.-clampf(t/7.,0.,1.),3.))
 glow(c,e[0]+h*.5,Vector2.ONE*e[2]*2.8,Color(.08,.54,1.,.48*k))
 crystal(c,e[0],h,e[2],k)
 glow(c,e[0]+h*.94,Vector2(15,12),Color(.69,.99,1.,k*(.45+.5*smoothstep(245.,251.,f))))
func crystal(c,p,v,w,a):
 if f<228. or w<5.:
  chip(c,p,v,w,a)
  return
 if a<.01 or v.length()<2.:return
 var n=v.normalized().orthogonal()*w*1.07
 var bias=sin(p.x*1.34+p.y*.31)
 var h=v*(.94+.022*bias)
 var left=p+n*.65
 var right=p-n*.62
 var mid=p-n*.17
 var rim=PackedVector2Array()
 var verts:=PackedVector2Array([left,mid,right])
 var colors:=spire_colors
 if a<1.:
  colors=spire_colors.duplicate()
  for i in colors.size():colors[i].a=a
 for row in SPIRE_ROWS:
  var u=row[0]
  var dx=n*(bias*u*u*.24)
  var l=p+h*(u-row[2]*(1.+bias*.55))+n*row[1]+dx
  var r=p+h*(u+row[2]*.45)-n*row[1]+dx
  var m=p+h*u-n*(.14*(1.-u))+dx
  verts.append(l)
  verts.append(m)
  verts.append(r)
  if u>.6:rim.append(l)
 RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),spire_cells,verts,colors)
 c.draw_polyline(rim,Color(.78,.98,1.,a*.55),.85,true)
 glow(c,p+h*.88,Vector2.ONE*w*1.65,Color(.42,.91,1.,.33*a))
func chip(_c,p,v,w,a):
 if a<.01 or v.length()<2.:return
 var n=v.normalized().orthogonal()*w
 var apex=p+v
 var l=p+v*.63+n;var r=p+v*.72-n;var b=p+v*.54-n*.21
 var base_l=p+n*.63
 var base_r=p-n*.58
 var side=(apex-l).normalized().orthogonal()*.38
 chip_points.append_array(PackedVector2Array([base_l,l,b,l,apex,b,apex,r,b,r,base_r,b,base_r,base_l,b,l-side,l+side,apex]))
 var c0:=Color(.02,.26,.63,a)
 var c1:=Color(.27,.83,1.,a)
 var c2:=Color(.81,.98,1.,a)
 var c3:=Color(.11,.58,.93,a)
 var c4:=Color(.06,.39,.83,a)
 var glint:=Color(.7,.97,1.,a*.84)
 chip_colors.append_array(PackedColorArray([c0,c0,c0,c1,c1,c1,c2,c2,c2,c3,c3,c3,c4,c4,c4,glint,glint,glint]))

func _draw():
 if f>130. and f<245.:
  # Submit the spark cores together, after their soft halos.
  var tips:=PackedVector2Array()
  var inks:=PackedColorArray()
  for i in 55:
   var a=i*2.4+f*.036
   var u=fmod(i*.037+f*.018,1.)
   var p=center+Vector2(cos(a),sin(a)*.39)*(134.+19.*sin(i*1.7))-Vector2(0,u*u*46.)
   var life=sin(PI*u)*pulse(130.,183.,245.)
   glow(self,p,Vector2(4,5),Color(.11,.66,1.,life*.74))
   tips.append(p)
   tips.append(p+Vector2(1.,-2.2))
   inks.append(Color(.59,.91,1.,life))
  draw_multiline_colors(tips,inks,.9,true)
 var swirl=pulse(132.,161.,198.)
 for i in 2:
  ring(self,runner-Vector2(0,35.+i*8.),92.+i*12.,swirl*.85,f*.153+PI*i,2.98,1.65)
 var light=(.55+.45*sin(f*.22))*smoothstep(19.,39.,f)*(1.-smoothstep(198.,211.,f))
 glow(self,hand,Vector2(26,22),Color(.09,.57,1.,light*.78))
 glow(self,hand,Vector2(24,2),Color(.67,1.,1.,light))
 finish12()
 flush_chips()
 if f<209. or f>253.:return
 var hit=goal-Vector2(0,38)
 var hot=pulse(209.,212.,221.)
 glow(self,hit,Vector2(66,57),Color(.09,.58,1.,hot))
 glow(self,hit,Vector2(28,34),Color(.86,1.,1.,hot))
 for i in 43:
  var e=dust[i]
  var u=clampf((f-211.)/(19.+23.*e[3]),0.,1.)
  var t=1.-pow(1.-u,3.)
  var p=hit+e[0]*e[1]*.57*t+Vector2(0,43.*u*u)
  var a=smoothstep(0.,.06,u)*(1.-smoothstep(.28,1.,u))
  crystal(self,p,e[0]*e[2]*4.*(1.-u),e[2]*.63,a)
  glow(self,p,Vector2(6,5),Color(.36,.88,1.,a*.76))
 flush_chips()

func finish12():
 if f<228.:return
 for e in ice:
  if e[0].y>=goal.y:spire12(self,e)
  var u=clampf((f-e[4])/28.,0.,1.)
  if u<=0. or u>=1.:continue
  var peak=e[0]+e[1]*.65
  glow(self,peak,Vector2(32,31),Color(.57,.96,1.,.81*(1.-smoothstep(0.,.23,u))))
  for j in 3:
   var v=Vector2.from_angle(e[3]*6.+j*1.6)
   var q=peak+v*(32.+j*16.)*u*(2.-u)+Vector2(0,104.*u*u-45.*u)
   crystal(self,q,v.rotated(u*6.)*(15.-j*2.),3.7-j*.6,1.-smoothstep(.32,1.,u))
 var age=f-20.
 var hit=pulse(249.,251.,262.)
 if age>=231. and age<251.:
  var u=(age-231.)/20.
  var r=1.-pow(1.-u,3.)
  var a=1.-smoothstep(.1,1.,u)
  ring(self,goal,12.+r*130.,a,0.,TAU,3.2-2.6*r)
  var epic=goal-Vector2(0,23)
  glow(self,epic,Vector2(28,183),Color(.57,.94,1.,hit*.9))
  for i in 21:
   var v=Vector2.from_angle(i*2.4);v.y*=.71
   var size=75.+42.*sin(i*13.)
   var start=epic+v*size*r*.76
   var finish=epic+v*size*(.38+.88*r)
   draw_colored_polygon(PackedVector2Array([start+v.orthogonal()*1.7*a,finish,start-v.orthogonal()*1.7*a]),Color(.67,.94,1.,a*.89))
   crystal(self,finish,v*11.,2.7,a)
 glow(self,goal-Vector2(0,30),Vector2(177,119),Color(.5,.89,1.,hit))
 glow(self,goal-Vector2(0,29),Vector2(248,10),Color(.86,1.,1.,hit))
 if age>=230. and age<305.:
  for i in 72:
   var d=dust[i]
   var t=clampf((age-230.)/(71.*d[3]),0.,1.)
   var v=d[0]*d[1]*.8;v.y*=.52
   var q=goal+v*t*(1.75-.75*t)-Vector2(0,4.*t*(1.-t)*d[1]*.73)
   var a=1.-smoothstep(.45,1.,t)
   if a>.01:
    crystal(self,q,d[0].rotated(t*6.)*d[2]*2.7,d[2]*.59,a)
    glow(self,q,Vector2(6,5),Color(.31,.86,1.,a*.64))
