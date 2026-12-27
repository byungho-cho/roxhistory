extends RefCounted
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
uniform sampler2D grab : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 pulse;
void fragment(){
 vec2 p=2.0*UV-1.0;
 float d=length(p);
 float z=d-pulse.x;
 float rim=1.0-smoothstep(0.0,0.105,abs(z));
 float sheen=1.0-smoothstep(0.0,0.015,abs(z+0.012));
 vec2 push=(p/max(0.03,d))*rim*pulse.y*SCREEN_PIXEL_SIZE;
 vec3 col=textureLod(grab,SCREEN_UV-push,0.0).rgb;
 vec3 tint=mix(vec3(0.43,0.92,1.),vec3(1.,0.76,0.32),pulse.w);
 float angular=.26+.74*pow(abs(dot(p,vec2(.79,.61)))/max(.02,d),2.);
 COLOR=vec4(col+tint*(.068*rim+.38*sheen)*pulse.z*angular, 1.-smoothstep(.94,.99,d));
}
"""
var masks=[]
var used=0
var copy:BackBufferCopy
var lens:ColorRect
var kind=""
var born=-10.
var at=Vector2.ZERO
var warm=false
var kick=Vector2.ZERO

func material(code):
 var sh=Shader.new()
 sh.code=code
 var m=ShaderMaterial.new()
 m.shader=sh
 return m

func setup(node):
 var shine=material(LIGHT)
 for i in 6:
  var sp=Sprite2D.new()
  sp.region_enabled=true
  sp.centered=false
  sp.material=shine
  sp.hide()
  node.add_child(sp)
  masks.append(sp)
 copy=BackBufferCopy.new()
 copy.copy_mode=BackBufferCopy.COPY_MODE_DISABLED
 node.add_child(copy)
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

func step(node,clock,reduced):
 for i in used:masks[i].hide()
 used=0
 kick=Vector2.ZERO
 var t=clock-born
 var finish=kind=="finish"
 var length=.39 if finish else .285
 if t<0. or t>=length or reduced or kind=="":
  if lens.visible:
   copy.copy_mode=BackBufferCopy.COPY_MODE_DISABLED
   lens.hide()
  return
 var a=t/length
 var e=(1.-a)*(1.-a)
 kick=Vector2(-cos(t*95.),sin(t*128.)*.45)*e*(5.8 if finish else 3.6)
 var radius=180. if finish else 142.
 lens.size=Vector2.ONE*radius*2.
 lens.position=at-lens.size*.5
 var px=node.get_global_transform_with_canvas().x.length()
 copy.rect=Rect2(lens.position,lens.size).grow(12.)
 copy.copy_mode=BackBufferCopy.COPY_MODE_RECT
 var power=1.-smoothstep(.21,1.,a)
 lens.material.set_shader_parameter("pulse",Vector4(.057+.77*(1.-pow(1.-a,2)),px*power*(6. if finish else 4.),power,float(warm)))
 lens.show()

func bleach(tex,v,pos,k,dir,angle,strength):
 if strength<.025 or used>=masks.size():return
 var sp=masks[used]
 used+=1
 sp.texture=tex
 sp.region_rect=Rect2(v[0],v[1],v[2],v[3])
 sp.offset=Vector2(v[4],v[5])
 sp.position=pos
 sp.rotation=angle
 sp.scale=Vector2(dir*k,k)
 sp.self_modulate=Color(1.,1.,1.,strength)
 sp.show()

static func age(t,hold):
 if t<=hold:return 0.
 return (t-hold)/(1.-hold/.34) if t<.34 else t

static func finish_age(t):
 # Keep the contact pose, then resolve the final sweep inside the original fall window.
 if t<=.112:return 0.
 if t<.46:return (t-.112)*.54
 return .18792+(t-.46)*1.45

func burst(n,clock):
 var dt=clock-born
 if kind=="" or dt<0. or dt>.43:return
 var a=dt/.43
 var peak=kind=="finish"
 var col=Color("ffb438") if warm else Color("72eaff")
 var paper=Color("fff7d6")
 var energy=1.-smoothstep(.02,.69,a)
 var normal=Vector2.from_angle(.31 if warm else -.64)
 var across=normal.orthogonal()
 for axis in [normal,across]:
  var width=(100. if peak else 81.)*(1. if axis==normal else .53)*energy
  var tip=axis*width
  for s in [-1,1]:
   var to=at+s*tip
   n.draw_line(at,to,Color(col,energy*.28),energy*10.+.1,true)
   n.draw_line(at,to,Color(paper,energy),energy*3.+.1,true)
 for j in (24 if peak else 16):
  var dir=Vector2.from_angle(2.4*j+float(warm)*.3+sin(j*1.38)*.19)
  var dist=(36.+fmod(j*61.+j*j*3.,117.))*(1.12 if peak else .88)
  var q=at+dir*dist*(1.-pow(1.-a,3.))+Vector2.DOWN*84.*a*a
  var tail=dir*(5.+j%4*6.)*pow(1.-a,2.)
  var tint=Color(col if j%3 else paper,1.-a*a)
  n.draw_line(q-tail,q,tint,1.+(1.-a)*1.35,true)
  if j%3==0:n.draw_circle(q,2.4*(1.-a),tint)

 # Two tapered swipes fan out from the tip. The dust follows contact, not the HUD.
 if dt<.245:
  for j in 2:
   var dir=Vector2.from_angle((.20 if peak else -.31)+.095*j)
   if kind=="guard":dir=Vector2.from_angle(-.94+.13*j)
   var axis=dir.orthogonal()
   var u=dt/.245
   var end=at+dir*((147.-46.*j)*(1.-pow(1.-u,3.)))
   var base=at-dir*68.*(1.-u)
   var center=base.lerp(end,.54)+axis*(5.+21.*j)
   var tip=center+axis*(3.+8.*(1.-u))
   n.draw_colored_polygon(PackedVector2Array([base,center,end,tip]),Color(col,.71*(1.-u)))
   n.draw_line(center,end,Color(paper,.9*(1.-u)),3.1*(1.-u)+.4,true)
 if dt>.105:
  var f=(dt-.105)/.325
  for j in 13:
   var dir=1 if j%4 else -1
   var p=Vector2(at.x+dir*(16.+(41.+(j*37)%94)*f),401.+(j%4)*2.-(15.+(j*21)%38)*sin(f*PI))
   var u=Vector2(dir*(1.+j%3),f*6.-3.)
   n.draw_line(p-u,p+u,Color("ffe39b" if j%3 else "734524",1.-f),1.8,true)
