extends Node2D
var actor
var floorfx=Node2D.new()
var pv
var jets=[]
const H=[.62,.90,1.18,1.86]
const F=[.215,.465,.715,1.]
const S=Vector2(1.,.54)
var pts=[]
var t=0.
func setup():
 pv=actor.lab.get_parent()
 var sh=preload("res://scripts/bau18/amber.gdshader")
 for j in 4:
  var jet=ColorRect.new()
  jet.mouse_filter=Control.MOUSE_FILTER_IGNORE
  jet.size=Vector2(264,235) if j==3 else Vector2(129,145)
  jet.material=ShaderMaterial.new()
  jet.material.shader=sh
  jet.material.set_shader_parameter("idx",float(j))
  add_child(jet)
  jet.hide()
  jets.append(jet)
func attach(view):
 pv=view
 pv.add_child(floorfx)
 pv.move_child(floorfx,0)
 floorfx.draw.connect(ground)
 make_ring()
var pillars=[]
var sites=[]
var angles=[]
var jets2=[]
func make_ring():
 for j in 8:
  var prop=actor.props[0].duplicate()
  actor.props[0].get_parent().add_child(prop)
  prop.hide()
  pillars.append(prop)
  var jet=jets[0].duplicate()
  jet.material=jets[0].material.duplicate()
  jet.material.set_shader_parameter("idx",float(j+5))
  jet.size=Vector2(120,120)
  add_child(jet)
  jets2.append(jet)
  angles.append(TAU*j/8.+.08*sin(j*1.9))
func sample():
 visible=actor.action==actor.SKILL
 floorfx.visible=visible
 for prop in pillars:prop.hide()
 if not visible:return
 t=actor.previous
 self_modulate.a=1.-smoothstep(2.31,2.46,t)
 modulate.a=1.-smoothstep(2.31,2.46,t)
 floorfx.transform=pv.overlay.transform
 actor.fx.under.hide()
 actor.fx.flame.hide()
 for rock in actor.fx.pieces:rock.hide()
 pts.clear()
 for j in 4:
  actor.plumes[j].hide()
  var dt=t-H[j]
  var site=actor.origin.lerp(actor.center,[.22,.46,.70,1.][j])
  var p=actor.px(site)
  pts.append(p)
  if j==3 and dt>0. and t<2.46:
   var main=actor.props[3]
   var sink0=smoothstep(2.12,2.45,t)
   var dir=actor.origin.direction_to(actor.center)
   main.visible=true
   main.global_position=site+Vector3.UP*2.6*(.39-1.09*sink0)+dir*.38
  var jet=jets[j]
  jet.visible=dt>-.08 and dt<.85
  jet.position=p-jet.size*Vector2(.5,.895)
  jet.material.set_shader_parameter("sec",dt if j==3 else dt*1.44)
 sites.clear()
 for j in 8:
  var theta=angles[j]
  var site=actor.center+Vector3(cos(theta),0,sin(theta))*(2.85+.12*sin(j))
  site=actor.fx.safe_position(site,.82)
  var pt=actor.px(site)
  sites.append(pt)
  var prop=pillars[j]
  var dt=t-2.06
  var rise=1.-pow(1.-clampf(dt/.115,0.,1.),3.)
  var sink=smoothstep(2.27,2.45,t)
  prop.visible=dt>0. and sink<1.
  if prop.visible:
   prop.basis=Basis(Vector3.UP,.55)
   prop.scale=Vector3.ONE*1.30
   prop.global_position=site+Vector3.UP*1.30*(-.68+1.10*rise*(1.-sink))
  var jet=jets2[j]
  jet.position=pt-jet.size*Vector2(.5,.895)
  jet.visible=dt>-.04 and dt<.72
  jet.material.set_shader_parameter("sec",dt*1.48)
 floorfx.queue_redraw()
 queue_redraw()
func stripe(path,a,w):
 if a<.01 or path.size()<2:return
 for i in 4:
  floorfx.draw_polyline(path,Color([Color("d95326"),Color("903a1b"),Color("e7792b"),Color("ffd888")][i],a*[.29,.77,.86,.82][i]),w*[3.2,1.46,1.,.35][i],true)
func circle_arc(c,r,x,y,k,w):
 var line=PackedVector2Array()
 for i in 25:
  var a=lerpf(x,y,i/24.)
  line.append(actor.px(c+Vector3(cos(a),0,sin(a))*r))
 stripe(line,k,w)
func stream(j,f):
 var d=sites[j]-pts[3]
 var sway=sin(f*PI)*(sin(f*13.+j*8.)*4.+sin(f*30.+j)*2.+sin(f*PI)*10.)
 return pts[3]+d*f+d.orthogonal().normalized()*sway
func ground():
 var u=t-1.86
 if u<0.:return
 var life=1.-smoothstep(.40,.60,u)
 var pulse=exp(-absf(u-.33)*9.)
 var front=smoothstep(0.,.32,u)
 var spread=smoothstep(.19,.34,u)
 if front<.01:return
 circle_arc(actor.center,.85*front,0.,TAU,life,7.)
 for j in 8:
  var line=PackedVector2Array()
  for i in 31:line.append(stream(j,i/30.*front))
  stripe(line,life*(1.-.5*smoothstep(.32,.7,u)),9.-4.*spread)
  if spread<.01:continue
  if pulse>.04:
   circle_arc(actor.center,2.82,TAU*j/8.,TAU*j/8.+TAU/8.,.33*pulse,15.)
  var theta=angles[j]
  for sign0 in [-1.,1.]:
   var end=theta+sign0*.48*spread
   circle_arc(actor.center,2.85,theta,end,life,5.8+2.*pulse)
   circle_arc(actor.center,2.57,theta,end,life,2.7)
   var path=PackedVector2Array()
   for v in [Vector2(0.,2.94),Vector2(.14,3.24),Vector2(.31,2.94),Vector2(.393,3.12)]:
    var a=theta+v.x*sign0*spread
    path.append(actor.px(actor.center+Vector3(cos(a),0,sin(a))*v.y))
   stripe(path,spread*life,3.5)
  floorfx.draw_set_transform(sites[j],0.,S)
  floorfx.draw_arc(Vector2.ZERO,32.,0.,TAU,36,Color(1.,.46,.04,life*spread),5.,true)
  floorfx.draw_arc(Vector2.ZERO,32.,0.,TAU,36,Color(1.,.96,.56,life*spread),2.,true)
  floorfx.draw_set_transform(Vector2.ZERO)
func _draw():
 var u=t-1.86
 if u<0.:return
 for j in 8:
  for n in 22:
   var f=n/22.
   var dt=u-.3*f
   if dt<0. or dt>.24:continue
   var k=sin(PI*dt/.24)
   var q=stream(j,f)
   var v=Vector2(5.*sin(n+j),-k*(11.+fmod(n*7.,21.)))
   draw_line(q,q+v,Color(.89,.27,.07,k*.65),7.,true)
   draw_line(q,q+v*.7,Color(.96,.73,.27,k*.87),3.1,true)
  for n in 18:
   var h=(u-.28-fmod(n*.17,.1))/.52
   if h<=0. or h>=1.:continue
   var v=Vector2.from_angle(n*2.4+j)*S
   var p=sites[j]+v*(15.+h*48.)-Vector2.DOWN*4.*h*(1.-h)*(22.+fmod(n*23.,68.))
   draw_circle(p,3.3*(1.-h),Color("df6429"))
   draw_circle(p,1.9*(1.-h),Color("ffda87"))
