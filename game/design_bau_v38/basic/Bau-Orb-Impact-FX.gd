extends Node2D
## Pass seconds since palm contact. Launch at CHARGE, hit at CHARGE + FLIGHT.
const CHARGE := 0.24
const FLIGHT := 0.075
const EMBER := Color("#e83d27")
const HEAT := Color("#ff8b44")
const CORE := Color("#fff3c4")
var origin:=Vector2.ZERO
var impact:=Vector2.ZERO
var age:=-1.
var pixel_scale:=1.
const PROJECTILE_SCALE := 2.0
const BODY_ALPHA := 0.5
var veil:=Polygon2D.new()
var light:=ShaderMaterial.new()
var bloom:=Polygon2D.new()
var bloom_mat:=ShaderMaterial.new()
func _ready():
 var program:=Shader.new()
 program.code="""
shader_type canvas_item;
render_mode unshaded;
varying vec2 loc;
uniform float phase;
uniform float body_alpha=.50;
void vertex(){loc=VERTEX;}
float hash(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float noise3(vec3 p){
 vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
            mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void fragment(){
 vec2 p=loc/7.5;
 float r=length(p);
 float t=phase;
 float turbulence=noise3(vec3(p*4.,t*2.3))+.4*noise3(vec3(p*8.,t*3.));
  float angle=atan(p.y,p.x+.00001);
 float lick=.5+.5*sin(6.*angle-7.*t+1.3*sin(3.*angle+9.*t)+2.6*r);
 float outline=.90+.13*(turbulence-.65)+.23*pow(lick,3.);
 float d=r-outline;
 float inside=1.-smoothstep(-.025,.04,d);
 vec3 sphere=vec3(p,sqrt(max(0.,1.-min(r*r,1.))));
 float c=cos(t*5.0),s=sin(t*5.0);
 sphere.xz=mat2(vec2(c,s),vec2(-s,c))*sphere.xz;
 vec3 q=sphere*2.7;
 float n=noise3(q+vec3(0.,t,0.));
 float folds=noise3(q*1.05+vec3(2.6*n,-2.*n+t*1.3,n));
 float sheets=exp(-4.4*abs(folds-.48));
 float hot=clamp(sheets*(.60+.4*n)+.2*n,0.,1.);
 vec3 color=mix(vec3(.76,.065,.012),vec3(1.,.40,.036),hot);
 color=mix(color,vec3(1.,.95,.56),smoothstep(.62,.96,hot));
 float rim=exp(-abs(d)*10.)*(.50+.5*turbulence);
 color=mix(color,vec3(1.,.68,.19),.75*rim);
 float flame=exp(-max(d,0.)*5.)*clamp(.26+1.7*(turbulence-.47),0.,1.);
 float haze=.24*exp(-max(d,0.)*3.)+.50*flame;
 COLOR=vec4(mix(vec3(1.,.29,.045),color,inside),mix(haze,body_alpha+.36*hot+.11*rim,inside));
}
"""
 light.shader=program
 light.set_shader_parameter("body_alpha",BODY_ALPHA)
 veil.material=light
 veil.polygon=PackedVector2Array([Vector2(-20,-20),Vector2(20,-20),Vector2(20,20),Vector2(-20,20)])
 veil.visible=false
 add_child(veil)
 var burst:=Shader.new()
 burst.code="""
shader_type canvas_item;
render_mode unshaded;
varying vec2 p;
uniform float sec;
void vertex(){p=VERTEX;}
void fragment(){
 float t=clamp(sec/.61,0.,1.);
 float grow=1.-pow(1.-clamp(sec/.27,0.,1.),2.5);
 vec2 q=vec2(p.x,p.y*1.12+7.*t*t);
 float a=atan(q.y,q.x+.0001);
 float r=length(q);
 float outer=4.+grow*(24.+3.9*sin(5.*a+sec*5.)+2.2*sin(8.*a-sec*9.));
 float dist=abs(r-outer);
 float broken=.54+.46*sin(3.*a+sec*7.+.7*sin(5.*a));
 float band=exp(-dist/(2.+1.4*grow))*smoothstep(.01,.065,sec)*(1.-smoothstep(.14,.42,sec))*(.30+.70*broken);
 float flash=exp(-2.5*r*r/(31.+210.*grow))*exp(-sec*11.);
 float wash=exp(-r*r/(125.+290.*grow))*exp(-sec*5.);
 vec3 col=mix(vec3(.96,.17,.045),vec3(1.,.65,.19),clamp(band*1.25+wash*.38,0.,1.));
 col=mix(col,vec3(1.,.97,.8),clamp(flash+band*band*.86,0.,1.));
 COLOR=vec4(col,clamp(wash*.74+flash*.94+band*.98,0.,1.));
}
"""
 bloom_mat.shader=burst
 bloom.material=bloom_mat
 bloom.polygon=PackedVector2Array([Vector2(-48,-48),Vector2(48,-48),Vector2(48,48),Vector2(-48,48)])
 bloom.visible=false
 add_child(bloom)
func aim_flame():
 var u:=clampf(age/FLIGHT,0.,1.)
 var size:=pixel_scale*PROJECTILE_SCALE*lerpf(.77,1.,smoothstep(0.,.17,u))
 veil.visible=age>=-CHARGE and age<FLIGHT
 if not veil.visible:return
 veil.position=origin if age<0. else flight_point(u)
 if age<0.:size*=lerpf(.34,1.12,smoothstep(0.,1.,(age+CHARGE)/CHARGE))
 veil.rotation=0. if age<0. else (impact-origin).angle()
 veil.scale=Vector2.ONE*size if age<0. else Vector2(size*1.28,size*.92)
 light.set_shader_parameter("phase",age)
func present(source:Vector2, target:Vector2, seconds:float, size_ratio:float=1.):
 origin=source
 impact=target
 age=seconds-CHARGE
 if is_instance_valid(prey):
  mantle.set_shader_parameter("sec",age-FLIGHT)
  mantle.set_shader_parameter("world_to_unit",prey.global_transform.affine_inverse())
 pixel_scale=maxf(.01,size_ratio)
 aim_flame()
 bloom.visible=age>=FLIGHT and age<FLIGHT+.61
 if bloom.visible:
  bloom.position=impact
  bloom.scale=Vector2.ONE*pixel_scale*2.
  bloom_mat.set_shader_parameter("sec",age-FLIGHT)
 queue_redraw()
func glow(p:Vector2,r:float,a:float):
 for i in range(5,0,-1):
  draw_circle(p,r*i/5.,Color(EMBER,a*.09),true,-1.,true)
func flight_point(f:float)->Vector2:
 var dir:=(impact-origin).normalized()
 return origin.lerp(impact-dir*minf(14.*pixel_scale,.25*origin.distance_to(impact)),f)
func _draw():
 if age < -CHARGE-.0001 or age>FLIGHT+.61:return
 var k:=pixel_scale
 var dir:=(impact-origin).normalized()
 var side:=dir.orthogonal()
 if age<0.:
  var charge:=clampf((age+CHARGE)/CHARGE,0.,1.)
  var power:=smoothstep(0.,.88,charge)
  glow(origin,k*(6.+14.*power),power*1.7)
  draw_circle(origin,k*(1.5+5.*power),Color(HEAT,power*.84),true,-1.,true)
  draw_circle(origin,k*(.8+2.3*power),Color(CORE,power),true,-1.,true)
  # Two opposing streams follow the cupping palms into one fireball.
  for strand in 2:
   var pts:=PackedVector2Array()
   for j in 28:
    var u:=float(j)/27.
    var theta:=charge*TAU*1.35+strand*PI+u*PI*1.30
    var radius:=k*lerpf(23.,12.,power)*(1.-.18*u)
    pts.append(origin+Vector2(cos(theta)*radius,sin(theta)*radius*.72))
   for j in range(1,pts.size()):
    var fade:=float(j)/float(pts.size())
    draw_line(pts[j-1],pts[j],Color(HEAT.lerp(CORE,fade*.65),power*fade*.82),maxf(.7,k*(.8+1.1*fade)),true)
  # Broken orbiting rims around the front sphere, adapted to Bau's warm fire palette.
  for band in 3:
   var points:=PackedVector2Array()
   var radius:=k*(15.+band*3.)*(.65+.35*power)
   for j in 28:
    var u:=float(j)/27.
    var theta:=charge*TAU*(1.2 if band%2==0 else -.9)+band*2.1+u*PI*1.35
    points.append(origin+side*sin(theta)*radius+dir*cos(theta)*radius*.42)
   draw_polyline(points,Color(CORE if band==1 else HEAT,(.32+band*.1)*power),maxf(.7,k*(1.2-band*.2)),true)
  # One continuous glint grows on the crystal, peaking at discharge.
  var glint:=smoothstep(.46,.98,charge)
  if glint>.02:
   for axis in [Vector2(.97,-.24),Vector2(.24,.97)]:
    var ray:Vector2=axis*k*(2.+8.*glint)
    draw_line(origin-ray,origin+ray,Color(CORE,.67*glint),k,true)
  return
 # A short casting seal expands from the palms as the fireball leaves.
 if age>=0. and age<.20:
  var pulse:=clampf(age/.20,0.,1.)
  var release_ring:=PackedVector2Array()
  for j in 49:
   var theta:=TAU*float(j)/48.
   var radius:=(13.+18.*(1.-pow(1.-pulse,2.)))*k
   release_ring.append(origin+side*sin(theta)*radius+dir*cos(theta)*radius*.26)
  draw_polyline(release_ring,Color(HEAT,(1.-pulse)*.70),maxf(.7,2.2*k*(1.-pulse)),true)
 var flash:=1.-smoothstep(.012,.115,age)
 if flash>.01:
  glow(origin,(9.+10.*flash)*k,flash*1.8)
  draw_circle(origin,(2.+3.3*flash)*k,Color(CORE,flash),true,-1.,true)
  var reach:=k*(25.-13.*flash)
  for j in [-1,0,1]:
   var axis:=dir.rotated(j*.35)
   var p:=origin+axis*reach*(1.-.23*absf(j))
   draw_line(origin+axis*4.*k,p,Color(HEAT,.9*flash),maxf(.6,2.5*k*flash),true)
 if age<FLIGHT:
  var u:=clampf(age/FLIGHT,0.,1.)
  var at:=flight_point(u)
  var stretch:=minf(33.*k,origin.distance_to(at))
  if stretch>1.:
   for j in [-1,0,1]:
    var offset:=side*float(j)*3.2*k
    draw_line(at+offset-dir*stretch,at+offset,Color(HEAT,.56-.12*absf(j)),maxf(.7,k*(2.6-absf(j))),true)
  if stretch>1.:draw_line(at-dir*stretch*.86,at,Color(CORE,.74),maxf(.8,1.25*k),true)
  return
 var dt:=age-FLIGHT
 for j in 15:
  var delay:=.024*(j%3)
  var t:=clampf((dt-delay)/(.41+.13*fmod(j*.618,1.)),0.,1.)
  if dt<delay or t>=1.:continue
  var spread:=1.-pow(1.-t,2.4)
  var outward:=Vector2.from_angle(TAU*j/15.+.20*sin(j*3.7))
  var offset:=outward*(5.+(22.+fmod(j*9.,17.))*spread)+Vector2.DOWN*6.*t*t
  var pos:=impact+offset*k*2.
  var fade:=pow(1.-t,1.2)
  var span:=(3.5+fmod(j*7.,4.))*k*fade
  draw_line(pos-outward*span,pos,Color(EMBER,fade),maxf(.4,3.3*k*fade),true)
  draw_line(pos-outward*.56*span,pos,Color(CORE if j%3==0 else HEAT,fade),maxf(.35,1.7*k*fade),true)




# The two travelling flame fronts adhere to the rendered target, including its recoil.
var prey:Node3D
var mantle:=ShaderMaterial.new()
func bind_target(target:Node3D):
 prey=target
 var shader:=Shader.new()
 shader.code="""
shader_type spatial;
render_mode unshaded,depth_draw_never,cull_back;
uniform mat4 world_to_unit;
uniform float sec=-1.;
varying vec3 unit_pos;
void vertex(){
 unit_pos=(world_to_unit*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 VERTEX+=NORMAL*.002;
}
void fragment(){
 float t=clamp(sec/.57,0.,1.);
 float live=step(0.,sec)*(1.-smoothstep(.38,.57,sec));
 // The nose is at positive Z. The crest wraps both flanks and converges
 // along the back as the boar recoils, exposing patches of coat in its wake.
 vec3 p=unit_pos;
 float a=atan(p.x,(p.y-.53)*.96+.00001);
 float f=1.-pow(1.-t,2.3);
 float rip=sin(a*4.+p.z*12.-sec*16.)*.034+sin(p.z*21.+a*5.+sec*19.)*.021;
 float crest=.64-1.35*f+.16*cos(a-f*3.)+rip;
 float delta=p.z-crest;
 float band=exp(-abs(delta)*13.);
 float wake=exp(-max(0.,delta)*5.)*smoothstep(-.09,.08,delta);
 float curls=.5+.5*sin(a*6.+p.z*17.-sec*19.+2.1*sin(a*2.+p.z*9.+sec*8.));
 float flames=band*(.5+.5*curls)+.48*wake*pow(curls,2.);
 float upper=smoothstep(.14,.31,p.y);
 ALBEDO=mix(vec3(1.,.12,.025),vec3(1.,.91,.56),pow(band*curls,2.));
 ALPHA=clamp(flames*upper*live*.93,0.,.93);
}
"""
 mantle.shader=shader
 mantle.render_priority=2
 for mesh in target.find_children("*","MeshInstance3D",true,false):
  mesh.material_overlay=mantle
