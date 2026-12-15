extends Node2D
var p
var pv
var t
var ult
var soft
var layers=[]
var offset=Vector2.ZERO
var density=1.
func setup(pres,b):
 p=pres
 pv=p.lab.get_parent()
 soft=p.balls[0].lightmap
 pv.add_child(self)
 z_as_relative=false
 z_index=19
 density=.78 if b.units.size()-b.ally_slots>1 else 1.
 if is_instance_valid(b.combat_ground):layers.append(b.combat_ground)
 for u in b.units:
  if u.get("actor")!=null and is_instance_valid(u.actor.preview) and u.actor.preview.visible:layers.append(u.actor.preview)
  if is_instance_valid(u.get("ring")):layers.append(u.ring)
func shift(v):
 for a in layers:
  if is_instance_valid(a):a.position+=v
func reset():
 if offset!=Vector2.ZERO:shift(-offset)
 offset=Vector2.ZERO
func tick():
 visible=p.action in [p.SKILL,p.ULTIMATE]
 if not visible:return
 transform=pv.overlay.transform
 ult=p.action==p.ULTIMATE
 t=p.previous
 if ult and t>=2.30 and t<2.46:
  var u=t-2.30
  offset=Vector2(.52,2.25)*cos(80.*u)*exp(-21.*u)
  shift(offset)
 queue_redraw()
func glow(pt,s,col,a):
 if a<.003:return
 draw_texture_rect(soft,Rect2(pt-s,2.*s),false,Color(col,a*density))
func cloud(c,dt,sz,seed0):
 if dt<0. or dt>.95:return
 var k=1.-smoothstep(.46,.94,dt)
 var s=Vector2(49.,18.)*sz
 glow(c,s*1.42,Color("54260d"),.72*k)
 glow(c,s,Color("271604"),.75*k)
 for i in 13:
  var a=i*2.4+seed0
  var v=Vector2(cos(a),sin(a)*.42)
  var bias=fposmod(i*.618+seed0,.98)
  var d=dt-.034*bias
  if d<0.:continue
  var dist=1.-exp(-8.*d)
  var q=c+v*sz*(14.+dist*(28.+42.*bias))
  var life=1.-smoothstep(.05,.33+.19*bias,d)
  var w=(9.+23.*dist)*sz
  glow(q+Vector2.UP*sz*d*41.,Vector2(w,w*.64),Color("bd6e30") if i%3==0 else Color("ffe1a0"),life*.46)
  var progress=d/(.20+.15*bias)
  if progress>=1.:continue
  var stone=q+Vector2.UP*sz*progress*(1.-progress)*(82.+bias*101.)
  var r=(2.6+3.1*bias)*sz*(1.-smoothstep(.64,1.,progress))
  if r>.4:
   draw_circle(stone,r,Color("814525"),true,-1,true)
   draw_circle(stone+Vector2.UP*r*.4,r*.64,Color("dfa358"),true,-1,true)
func _draw():
 if not visible:return
 if not ult:
  if p.fire.pts.size()<4:return
  for i in 4:cloud(p.fire.pts[i],t-p.fire.H[i],1.48 if i==3 else .76,i*.13)
  if t>2.06:
   for i in p.fire.sites.size():cloud(p.fire.sites[i],t-2.06,.54*(1.-smoothstep(2.31,2.46,t)),i*.07)
  return
 var c=p.ultimate_fx.mid
 var dt=t-2.30
 if dt<0.:return
 var reach=1.-exp(-dt*12.)
 var fade=1.-smoothstep(.02,.36,dt)
 var radius=reach*minf(282.,192.+p.ultimate_fx.extent.x*.44)
 glow(c,Vector2(142.,55.),Color("ff9128"),.92*exp(-dt*16.))
 draw_set_transform(c,0.,Vector2(1,.43))
 if radius>1. and fade>.01:
  for i in 4:
   draw_arc(Vector2.ZERO,radius,0.,TAU,88,Color([Color("ef5111"),Color("ff7e18"),Color("ffbe45"),Color("fff0a0")][i],fade*[.15,.23,.48,.88][i]*density),[38.,23.,10.,3.][i],true)
 draw_set_transform(Vector2.ZERO)
 for j in 38:
  var ang=j*2.39996
  var q=Vector2(cos(ang),sin(ang)*.43)
  var f=fposmod(j*.617,1.)
  var u=dt/(.31+.36*f)
  if u>=1.:continue
  var at=c+q*(56.+129.*f)*(1.-exp(-dt*10.))+Vector2.UP*32.*u*(1.-u)
  glow(at,Vector2(11.,8.),Color("ff5410"),1.-smoothstep(.22,1.,u))
  glow(at,Vector2(5.,4.),Color("fff5a0"),1.-smoothstep(.10,.88,u))
