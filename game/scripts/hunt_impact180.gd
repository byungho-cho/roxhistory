extends Node2D
# Local presentation clock only. Never delay orders, settlement, input or the HUD.
const LIGHT = """
shader_type canvas_item;
render_mode unshaded;
void fragment(){
 float a=COLOR.a;
 COLOR=vec4(1.0,0.96,0.82,a);
}
"""
const LENS = """
shader_type canvas_item;
render_mode unshaded;

uniform vec4 pulse;
void fragment(){
 vec2 p=2.0*UV-1.0;
 float d=length(p);
 float z=d-pulse.x;
 float rim=1.0-smoothstep(0.0,0.105,abs(z));
 float sheen=1.0-smoothstep(0.0,0.015,abs(z+0.012));

 vec3 tint=mix(vec3(0.43,0.92,1.),vec3(1.,0.76,0.32),pulse.w);
 float angular=.26+.74*pow(abs(dot(p,vec2(.79,.61)))/max(.02,d),2.);
 float alpha=(.17*rim+.88*sheen)*pulse.z*angular;
 COLOR=vec4(mix(tint,vec3(1.),.40*sheen),alpha);
}
"""
var masks=[]
var used=0

var lens:ColorRect
var kind=""
var born=-10.
var at=Vector2.ZERO
var warm=false

func material(code):
 var sh=Shader.new()
 sh.code=code
 var m=ShaderMaterial.new()
 m.shader=sh
 return m

func setup(node):
 var shine=material(LIGHT)
 for i in 4:
  var sp=Sprite2D.new()
  sp.region_enabled=false
  sp.centered=false
  sp.material=shine
  sp.hide()
  node.add_child(sp)
  masks.append(sp)

 lens=ColorRect.new()
 lens.mouse_filter=Control.MOUSE_FILTER_IGNORE
 lens.material=material(LENS)
 lens.hide()
 node.add_child(lens)

func start(now,action,point,gold):
 kind=action
 born=now
 at=point
 warm=gold

func step(_node,clock,reduced):
 for i in used:masks[i].hide()
 used=0

 var t=clock-born
 var finish=kind=="finish"
 var length=.39 if finish else .285
 if t<0. or t>=length or reduced or kind=="":
  if lens.visible:

   lens.hide()
  return
 var a=t/length

 var radius=108. if finish else (88. if kind=='guard' else 67.)
 lens.size=Vector2.ONE*pulse_scale*radius*2.
 lens.position=at-lens.size*.5

 var power=1.-smoothstep(.21,1.,a)
 lens.material.set_shader_parameter("pulse",Vector4(.057+.77*(1.-pow(1.-a,2)),0.0,power,float(warm)))
 lens.show()

var active_hits=[]
var held={}
var stamps={}
func _ready():
 z_index=599
 setup(self)
 set_process(false)
func restore(id):
 var p=held[id]
 if is_instance_valid(p[0]) and p[0].render_target_update_mode==SubViewport.UPDATE_DISABLED:
  p[0].render_target_update_mode=p[1]
 held.erase(id)
func _exit_tree():
 for i in held.keys():restore(i)
# Rank belongs to the actual victim, not the stage artwork used by a dungeon.
static func tier(row:Dictionary,run:Dictionary,enemy:int)->int:
 if enemy!=0:return 0
 if not run.is_empty():return 2 if int(run.get("wave",0))==3 else 0
 match row.get("rank",""):
  "midboss":return 1
  "finalboss":return 2
 return 0

var pulse_scale=1.
func hit(id,view,pt,feet,dir,action,source,rank):
 var clock=now
 var size=[.61,.85,1.][rank]
 var ordinary=rank==0
 if ordinary and action=="finish":action="heavy"
 if dir.is_zero_approx():dir=Vector2.RIGHT
 var big=action!="basic"
 var final=action=="finish"
 if action!="guard" and not final and clock-stamps.get(id,-10.)<(.10 if big else (.21 if ordinary else .164)):return
 if final:
  active_hits=active_hits.filter(func(h):return h[1]!=id)
  if held.has(id):restore(id)
 stamps[id]=clock
 var gold=action!="guard" and (source!=0 or final)
 if big and (not ordinary or action=="guard") and (final or action=="guard" or clock-born>.31):
  pulse_scale=size
  start(clock,action,pt,gold)
 if active_hits.size()>=10:active_hits.pop_front()
 var col=Color("ffac32") if gold else Color("51dbff")
 if source==2 and not final:col=Color("ffdd67")
 active_hits.append([clock,id,view,pt,feet,dir,action,col,source,size,ordinary])
 # Only the rendered local pose is briefly held. No global time scaling.
 var vp=view.get('viewport')
 if not view.has_meta("duel_world") and is_instance_valid(vp) and vp.render_target_update_mode==SubViewport.UPDATE_ALWAYS and not held.has(id):
  held[id]=[vp,vp.render_target_update_mode,clock+size*(.066 if final else (.049 if big else .029))]
  vp.render_target_update_mode=SubViewport.UPDATE_DISABLED

 set_process(true)
 sync(clock,false)

var now=0.
func _process(delta):
 sync(now+delta,false)
 if active_hits.is_empty() and held.is_empty():set_process(false)

func sync(t,reduced):
 now=t
 for i in held.keys():
  if reduced or now>=held[i][2]:restore(i)
 if reduced:
  active_hits.clear()
  kind=""
 while active_hits.size() and now-active_hits[0][0]>.48:active_hits.pop_front()
 step(self,now,reduced)
 for h in active_hits:
  var dt=now-h[0]
  if dt<0 or dt>.115 or used>=4:continue
  if not is_instance_valid(h[2]) or not h[2].is_visible_in_tree():continue
  var img=h[2].get('display')
  if not is_instance_valid(img) or not img.is_visible_in_tree() or img.texture==null:continue
  var sp=masks[used]
  used+=1
  sp.texture=img.texture
  sp.flip_h=img.flip_h
  sp.flip_v=img.flip_v
  sp.centered=img.centered
  sp.offset=img.offset
  var xf=global_transform.affine_inverse()*img.global_transform
  if img.material is ShaderMaterial and img.material.shader==preload("res://shaders/hunt_actor_visual_scale.gdshader"):
   var origin=img.material.get_shader_parameter("foot_origin")
   var visual=img.material.get_shader_parameter("visual_scale")
   var ally=img.material.get_shader_parameter("ally_presentation_scale")
   var k=(visual if visual!=null else 1.)*(ally if ally!=null else 1.)
   if origin!=null:xf=xf*Transform2D(Vector2.RIGHT*k,Vector2.DOWN*k,origin*(1.-k))
  sp.transform=xf
  sp.self_modulate.a=h[9]*(1.-smoothstep(.018,.102,dt))*(.26 if h[6]=="basic" else .43)
  sp.show()
 queue_redraw()
func _draw():
 for h in active_hits:
  var dt=now-h[0]
  var big=h[6]!="basic"
  var peak=h[6]=="finish"
  var r=1.32 if peak else (1.06 if big else (.87 if h[8]==0 else .65))
  r*=h[9]
  var a=dt/(.43 if big else .275)
  if a<0 or a>=1:continue
  var col=h[7]
  var p=h[3]
  var dir=h[5]
  var white=Color("fff9dd")
  var e=1.-smoothstep(.02,.58,a)
  var blade=dir.rotated([-.86,.04,.79][h[8]%3])
  if big:blade=dir.rotated(-.69)
  for axis in [blade,blade.orthogonal()]:
   var ext=axis*r*e*(59. if axis==blade else 22.)
   draw_line(p-ext,p+ext,Color(col,e*.35),.1+7.*r*e,true)
   draw_line(p-ext,p+ext,Color(white,e),.1+2.6*r*e,true)
  draw_circle(p,11.*r*e,Color(col,e*.48))
  draw_circle(p,6.*r*e,Color(white,e))
  for k in ((9 if big else 5) if h[10] else (20 if big else 9)):
   var travel=dir.rotated(k*2.4+.26*h[8])
   var dist=r*(24.+fmod(k*44.+k*k*3.,64.))
   var tip=p+travel*dist*(1.-pow(1.-a,3.))+Vector2.DOWN*a*a*25.
   var tail=travel*(6.+k%4*4.)*pow(1.-a,2.)
   draw_line(tip-tail,tip,Color(col if k%3 else white,1.-a*a),.65+(1.-a)*1.7,true)
  if peak:
   var radius=h[9]*(17.+102.*(1.-pow(1.-a,2.)))
   for quadrant in [0.,PI]:
    for s in 9:
     var start=quadrant+float(s)*.27-.72+a*.24
     var prev=h[4]+Vector2.from_angle(start)*Vector2(radius,radius*.34)
     var end=h[4]+Vector2.from_angle(start+.27)*Vector2(radius,radius*.34)
     draw_line(prev,end,Color(white if s<3 else col,(1.-a)*.95),.4+float(9-s)*.45*(1.-a),true)
  if big and not h[10]:
   for k in 2:
    var arm=dir.rotated(-.68+.18*k)
    var edge=p+arm*h[9]*(98.-24.*k)*(1.-pow(1.-a,3.))
    var mid=p+arm.orthogonal()*(4.+9.*k)
    var base=p-arm*h[9]*44.*(1.-a)
    draw_line(base,mid,Color(col,.46*(1.-a)),3.8*(1.-a)+.12,true)
    draw_line(mid,edge,Color(col,.72*(1.-a)),6.*(1.-a)+.12,true)
    draw_line(mid,edge,Color(white,1.-a),1.9*(1.-a)+.1,true)
   if a>.13:
    var f=(a-.13)/.87
    for k in 11:
     var dx=(-1. if k%2 else 1.)*(14.+(k*13%46)*f)
     var dot=h[4]+Vector2(dx,3.-(11.+k*9%18)*sin(f*PI))
     draw_line(dot,dot+Vector2(sign(dx)*2.,f*5.-3.),Color("ffd587" if k%3 else "864224",1.-f),1.7,true)
