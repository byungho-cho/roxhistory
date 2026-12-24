extends Node2D
# Village vignette. No gameplay timers, jobs, inventory, save entries or hit targets.
const Anim=preload("res://scripts/resident_sprite.gd")
const Mini=preload("res://scripts/settlement_ambience.gd")
const Training=preload("res://assets/characters/residents/training-hq.res")
const Brush=preload("res://assets/environment/shrub.png")
const Reed=preload("res://assets/environment/grass.png")
const Rock=preload("res://assets/environment/rock-v018.png")
var town=""
var coast=false
var t=0.
var hold=false
var art:TextureRect
var haze:GradientTexture2D
var tiles={}
var coords={}
var host
var wet:ShaderMaterial

func _ready():
 host=get_parent()
 name="LivingSite"
 var grad=Gradient.new()
 grad.offsets=PackedFloat32Array([0.,.25,.63,1.])
 grad.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.69),Color(1,1,1,.14),Color(1,1,1,0)])
 haze=GradientTexture2D.new()
 haze.gradient=grad
 haze.fill=GradientTexture2D.FILL_RADIAL
 haze.fill_from=Vector2(.5,.5)
 haze.fill_to=Vector2(1,.5)
 haze.width=96
 haze.height=96
 art=TextureRect.new()
 art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 art.mouse_filter=Control.MOUSE_FILTER_IGNORE
 art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 art.show_behind_parent=true
 add_child(art)
 var kit=Mini.new()
 kit.large=true
 wet=kit.shore_material()
 wet.set_shader_parameter("focus",.72)
 kit.free()
 hide()
 set_process(false)

func sync():
 var a=host.visit_opacity()
 if host.visiting=="" or a<=0.001 or not host.visible:
  hide()
  set_process(false)
  town=""
  return
 if town!=host.visiting:
  town=host.visiting
  t=0.
  coast=town=="dongsam"
  hold=host.app.reduced_ui_motion()
  art.texture=RegionMarkers.miniature(town)
  art.size=art.texture.get_size()*((370. if coast else 282.)/art.texture.get_width())
  art.position=-art.size*.5
  art.material=wet if coast else null
  wet.set_shader_parameter("time_s",0.)
  queue_redraw()
 position=host.size*.5
 scale=Vector2.ONE*minf(host.size.x/960.,host.size.y/540.)
 modulate.a=a
 show()
 set_process(not hold)

func _process(delta):
 if not is_visible_in_tree() or host.visiting!=town:
  hide()
  town=""
  set_process(false)
  return
 if host.app.modal or not host.app.application_active:return
 t+=minf(delta,.08)
 if coast:wet.set_shader_parameter("time_s",t)
 queue_redraw()

func soft(p:Vector2,s:Vector2,c:Color):
 draw_texture_rect(haze,Rect2(p-s,2*s),false,c)

func prop(texture,p:Vector2,width:float):
 var dim=texture.get_size()*width/texture.get_width()
 soft(p,Vector2(width*.71,width*.145),Color("48281085"))
 draw_texture_rect(texture,Rect2(p-dim*Vector2(.5,.95),dim),false)

func shadow(pos,sz):
 soft(pos+Vector2(4,0)*sz,Vector2(23,6)*sz,Color("331908b8"))
 soft(pos+Vector2(1,0)*sz,Vector2(14,3)*sz,Color("321c108c"))

func actor(at,pose,phase,facing,sz,female=false):
 var sheet=Anim.APPROVED_WOMAN if female else Anim.APPROVED_MAN
 if pose=="walk":sheet=Anim.WALK_WOMAN if female else Anim.WALK_MAN
 if pose=="stone":sheet=Anim.STONE_WOMAN if female else Anim.STONE_MAN
 if pose.begins_with("carry_"):sheet=Anim.CARRY_WOMAN if female else Anim.CARRY_MAN
 if not tiles.has(sheet):
  tiles[sheet]=sheet.get_meta("rects")
  coords[sheet]=sheet.get_meta("offsets")
 var row=Anim.APPROVED_ROWS[pose]
 var tile=(row.x+floori(fposmod(phase,1.)*row.y))*4+facing
 var r:Vector4=tiles[sheet][tile]
 var frame=Rect2(r.x,r.y,r.z,r.w)
 var scale_s=sz*.5
 var origin=Vector2(80,178)*(1.5 if pose.begins_with("carry_") else 1.)
 shadow(at,sz)
 draw_texture_rect_region(sheet,Rect2(at+(coords[sheet][tile]-origin)*scale_s,frame.size*scale_s),frame)

func portage(from:Vector2,to:Vector2,dt,sz):
 var span=6.2
 var clock=fposmod(dt,span*2.)
 var back=clock>=span
 var step=fposmod(clock,span)
 var u=clampf(step/4.9,0.,1.)
 var dist=from.distance_to(to)
 var foot=from.lerp(to,1.-u if back else u)
 foot.y+=sin(PI*u)*(1. if coast else 7.)
 var stride=u*dist/(sz*149.)
 if step<4.9:
  actor(foot,"walk" if back or coast else "carry_wood",stride,3 if back else 1,sz,true)
 else:
  actor(foot,"idle" if back else "grain",(step-4.9)/1.32,3 if back else 1,sz,true)

func fire():
 var center=art.position+art.size*Vector2(.333,.741)
 var heat=.55+.22*sin(13*t)+.1*sin(24*t+.7)+.07*sin(t*8.)
 soft(center+Vector2(0,5),Vector2(64,20),Color(1,.41,.04,.14+heat*.31))
 soft(center,Vector2.ONE*(20+15*heat),Color(1,.45,.035,.45+heat*.38))
 for i in 8:
  var f=fposmod(.3*t+i/8.,1.)
  var p=center+Vector2(26*f*f+5*sin(t*1.7-i*1.56)*f,-12-f*78)
  soft(p,Vector2(7+f*12,12+f*10),Color(.94,.91,.81,.22*sin(PI*f)))
 for j in 5:
  var k=fposmod(t*(1.39+.16*j)+j*.31,1.)
  var pt=center+Vector2(sin(4*t+float(j)*4.)*(3.+4.*k),4.-k*(13+6*heat))
  soft(pt,Vector2(5,10)*(1.2-k*.64),Color(1.,.48+.46*k,.1,sin(PI*k)))
  soft(pt,Vector2(2.4,6),Color(1.,.96,.4,sin(PI*k)))
 for i in 11:
  var f=fposmod(.55*t+i*.387,1.)
  var p=center+Vector2(5*sin(i)+f*11*sin(i+t*3.)+20*f*f,-52*f*(.65+.55*sin(i*3.6)*.5))
  var ink=Color(1.,.84,.25,sin(f*PI))
  soft(p,Vector2(2,3),ink)
  draw_line(p,p+Vector2(.6,-1.4),ink,1.1,true)

func highland():
 prop(Brush,Vector2(177,63),31)
 prop(Reed,Vector2(154,63),23)
 prop(Brush,Vector2(-208,7),30)
 prop(Reed,Vector2(-223,12),19)
 prop(Brush,Vector2(-229,119),30)
 prop(Reed,Vector2(-293,116),19)
 prop(Brush,Vector2(259,108),43)
 prop(Rock,Vector2(121,129),32)
 prop(Reed,Vector2(106,128),19)
 fire()
 var work=Vector2(-202,58)
 actor(work,"stone",t,1,.69)
 var beat=fposmod(t-.835,1.)
 if beat<.32:
  var u=beat/.32
  for j in 5:
   var chip=work+Vector2(24+(j*6-9)*u,-3-19*sin(u*PI)*(.6+.4*sin(j)))
   draw_circle(chip,1.42,Color(.95,.81,.53,1-u))
  soft(work+Vector2(26,-1-u*12),Vector2(18,11),Color(.94,.78,.55,sin(u*PI)*.6))
 portage(Vector2(-170,17),Vector2(-85,83),t+.28,.68)
 var pos=Vector2(79,119)
 var step=fposmod(t+.48,3.65)
 var frame=clampi(floori(step*32./2.2),0,31)
 shadow(pos,1.)
 var r=Rect2((frame%8)*224,floori(frame/8.)*208,224,208)
 draw_texture_rect_region(Training,Rect2(pos-Vector2(112,178)*.5,r.size*.5),r)
func ripple(at:Vector2,u:float,r:float,alpha:float):
 draw_set_transform(at,-.066,Vector2(1,.3))
 var radius=2.+r*u
 var tint=Color(.85,1.,.99,sin(PI*u)*alpha)
 draw_arc(Vector2.ZERO,radius,.16,2.9,26,tint,1.5,true)
 draw_arc(Vector2.ZERO,radius,3.4,5.9,25,Color(tint,tint.a*.68),1.4,true)
 draw_set_transform(Vector2.ZERO)

func droplets(at:Vector2,u:float):
 if u<0 or u>=1.:return
 for i in 9:
  var pt=at+Vector2((i-4)*u*4.4,-(7.+16*absf(sin(float(i)*1.73)))*4*u*(1.-u))
  draw_line(pt,pt+Vector2((i-4)*.42,3*(u-.5)),Color(.78,1,1,1.-u),1.6,true)

func basket(p):
 shadow(p,.75)
 var band=PackedVector2Array([p+Vector2(-9,-13),p+Vector2(9,-13),p+Vector2(7,0),p-Vector2(7,0)])
 draw_colored_polygon(band,Color("875023"))
 for j in 4:
  var edge=Vector2(6.9+.47*j,0)
  var center=p-Vector2(0,2.+3*j)
  draw_line(center-edge,center+edge,Color("df9e4c"),1.8,true)
 draw_set_transform(p+Vector2(0,-13),0,Vector2(1,.33))
 draw_circle(Vector2.ZERO,9.8,Color("e8b464"))
 draw_circle(Vector2.ZERO,7.9,Color("593319"))
 draw_set_transform(Vector2.ZERO)
 for j in 3:
  draw_circle(p+Vector2(-4+4*j,-13-sin(j*3.7)),2.,Color("c6dbcf"))

func fishing():
 var origin=Vector2(270,-12)
 var age=fposmod(t+.15,5.4)
 var jerk=smoothstep(2.04,2.45,age)-smoothstep(3.1,4.08,age)
 var bite=sin(25.*age)*smoothstep(1.4,1.9,age)*(1.-smoothstep(2.,2.2,age))
 actor(origin,"grain",.342+.18*jerk,1,.76)
 var grip=origin+Vector2(14.-6.*jerk,-20.-5.*jerk)
 var tip=grip+Vector2(56-16*jerk,-20.-28.*jerk+1.6*sin(3.*t)+2.*bite)
 var hook=origin+Vector2(88.+sin(2*t)*3.-9.*jerk,48.+1.6*sin(t*4.)+bite*2.-21.*jerk)
 var start=grip+(grip-tip)*.21
 var mid=grip.lerp(tip,.55)-Vector2(0,3.+jerk)
 draw_line(start,mid,Color("46240f"),2.7,true)
 draw_line(start-Vector2(0,.45),mid-Vector2(0,.45),Color("f6c775"),1.3,true)
 draw_line(mid,tip,Color("845122"),1.9,true)
 draw_line(mid-Vector2(0,.32),tip,Color("eace8f"),.8,true)
 draw_circle(grip,2.3,Color("f6b179"))
 var line_mid=tip.lerp(hook,.5)+Vector2(2.+sin(t*3.),1.)
 draw_polyline(PackedVector2Array([tip,line_mid,hook]),Color("fff5cfac"),.8,true)
 var water=Vector2(hook.x,43.)
 for k in 2:ripple(water,fposmod(.69*t+k*.5,1.),20.,.72)
 draw_line(hook-Vector2(0,3),hook+Vector2(0,2),Color("fff2d8"),3.,true)
 draw_circle(hook-Vector2(0,2),2.,Color("fa582c"))
 droplets(water,(age-2.13)/.62)
 droplets(water,(age-3.68)/.46)
 var u=(age-2.12)/.67
 if u>0. and u<1.:
  var p=water+Vector2(-15+38*u,-23.*4.*u*(1.-u))
  draw_set_transform(p,atan2(92*(2*u-1),38),Vector2.ONE)
  draw_colored_polygon(PackedVector2Array([Vector2(-4,0),Vector2(-8,-3),Vector2(-8,3)]),Color("57a19c"))
  draw_set_transform(p,atan2(92*(2*u-1),38),Vector2(1,.42))
  draw_circle(Vector2.ZERO,5.,Color("256878"))
  draw_circle(Vector2(.3,1.2),4.1,Color("e6f7e8"))
  draw_set_transform(Vector2.ZERO)
 if age>=2.79:
  droplets(water+Vector2(23,0),(age-2.79)/.45)
  if age<3.79:ripple(water+Vector2(23,0),age-2.79,30.,.9)

func shore():
 prop(Brush,Vector2(-212,-29),30)
 prop(Reed,Vector2(-184,-22),25)
 prop(Brush,Vector2(-297,90),35)
 prop(Reed,Vector2(-218,94),19)
 prop(Reed,Vector2(251,-31),22)
 prop(Brush,Vector2(185,-62),29)
 for i in 18:
  var at=Vector2(-68+fposmod(i*73.,370.),116.+21*sin(i*4.6)-i%4*4)
  var phase=fposmod(t*.36+i*.618,1.)
  at.x+=phase*9.
  var bright=pow(sin(PI*phase),8.)
  var light=Color(.79,1.,1.,.76*bright)
  soft(at,Vector2(9,1.6),light)
  if i%3==0:soft(at,Vector2(1.2,4.5),light)
 for i in 3:
  ripple(Vector2(-45,93),fposmod(t*.41+i/3.,1.),28.,.64)
  ripple(Vector2(114,73),fposmod(t*.35+i/3.,1.),22.,.6)
 actor(Vector2(-136,100),"grain",t/2.6,1,.65,true)
 basket(Vector2(-153,104))
 portage(Vector2(-98,67),Vector2(58,36),t+1.5,.63)
 basket(Vector2(251,-10))
 fishing()

func _draw():
 if town=="jeongok":highland()
 elif coast:shore()
