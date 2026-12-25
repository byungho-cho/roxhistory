extends Node2D
# 960 x 960 hero-local coordinates. All effects follow the action player's own clock.
var hero=""
var bow:bool:
 get:return hero=="Jumong"
var rear=false
var video:VideoStreamPlayer
var gems=[]
var bloom:GradientTexture2D
var frame=-1.
var gold=Color("ffb027")
var silk=Color("fff4b0")
var ice=Color("74eeff")
var sea=Color("159cff")
func _ready():
 var mat=CanvasItemMaterial.new()
 mat.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
 material=mat
 var gr=Gradient.new()
 gr.offsets=PackedFloat32Array([0.,.095,.3,.58,1.])
 gr.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.78),Color(1,1,1,.28),Color(1,1,1,.073),Color.TRANSPARENT])
 bloom=GradientTexture2D.new()
 bloom.width=192
 bloom.height=192
 bloom.fill=GradientTexture2D.FILL_RADIAL
 bloom.fill_from=Vector2(.5,.5)
 bloom.fill_to=Vector2(1.,.5)
 bloom.gradient=gr
func _process(_delta):
 var f=60.+video.stream_position*24. if is_instance_valid(video) and video.is_playing() and video.visible else -1.
 if f!=frame:
  frame=f
  queue_redraw()
func halo(p,r,c,a,aspect=1.):
 if a<=.001:return
 var ext=Vector2(r,r*aspect)
 draw_texture_rect(bloom,Rect2(p-ext,ext*2.),false,Color(c,a))
func glint(p,r,c,a,phi=0.):
 if a<=.001:return
 halo(p,r*1.3,c,.61*a)
 var vs=PackedVector2Array()
 for k in 8:
  vs.push_back(p+Vector2.from_angle(phi+PI*k/4.)*r*([1.,.115,.62,.115][k%4]))
 draw_colored_polygon(vs,Color(c,a))
 draw_circle(p,2.6,Color(Color.WHITE,a),true,-1,true)
func ray(p,q,c,a,width):
 if a<=.003:return
 for k in [5.,2.,1.]:
  draw_line(p,q,Color(c,a/(k*k*1.05+.32)),k*width,true)
func ellipse(p,r,rot,start,end,c,a,width):
 if a<=.003:return
 var pts=PackedVector2Array()
 for k in 73:
  var d=lerpf(start,end,k/72.)
  pts.push_back(p+(Vector2.from_angle(d)*r).rotated(rot))
 draw_polyline(pts,Color(c,a),width,true)
func pulse(t,a,b,c,d):
 return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))
func _draw():
 var t=frame
 if t<62 or t>140 or gems.size()==0:return
 var gem=Vector2(gems[clampi(int(t)-60,0,gems.size()-1)][0],gems[clampi(int(t)-60,0,gems.size()-1)][1])
 var power=pulse(t,68.,84.,111.,132.) if bow else pulse(t,70.,81.,116.,133.)
 var launch=112. if bow else 81.
 var kick=clampf((t-launch)/15.,0.,1.)
 var tint=gold if bow else sea
 var color=silk if bow else ice
 var ground=Vector2(446.,856.) if bow else Vector2(470.,855.)
 # Flecks lift behind the weapon at the same pace as the foot seal.
 if rear:
  floor_light(t,ground,tint,color,power)
  return
 if bow:
  draw_arrow(t,gem,power,kick)
 else:
  draw_ward(t,gem,power,kick)
func floor_light(t,ground,tint,color,power):
 halo(ground,431.,tint,power*.32,.18)
 for k in 27:
  var s=fposmod(k*.618+(t-66.)/38.,1.)
  var p=ground+Vector2(315.*sin(k*2.29+s*.55),-13.-s*(180.+170.*sin(k*1.62)*.84))
  var a=power*sin(s*PI)*.81
  ray(p,p+Vector2(1.,-5.-8.*s),color,a,1.7)
  halo(p,11.,tint,a*.65)
 var spread=smoothstep(69.,87.,t)
 for k in 3:
  var st=t*.047+k*TAU/3.
  ellipse(ground,Vector2(310.,39.)*spread,0.,st,st+1.57,tint,.7*power,2.)
func draw_arrow(t,gem,power,kick):
  var pull=pulse(t,87.,99.,111.9,112.4)
  var hit=pulse(t,110.,112.,112.6,117.)
  var tip=Vector2(745.,246.)
  var nock=Vector2(434.,255.)
  halo(gem,57.,ice,.68*power)
  glint(gem,17.,ice,.79*power,t*.06)
  if pull>.01:
   var p=tip.lerp(Vector2(829.,231.),1.-smoothstep(87.,96.,t))
   ray(nock,p,gold,pull*.8,5.)
   ray(nock,p,silk,pull*.75,1.8)
   for i in 17:
    var z=fposmod(float(i)*.632+t*.042,1.)
    var pt=p+Vector2(-z*264.,sin(3.1*i+t*.18)*z*62.)
    halo(pt,8.,gold,pull*.9)
    draw_circle(pt,1.55,Color(silk,pull))
   halo(p,88.,gold,.63*pull)
   glint(p,32.*pull+.2,silk,pull,t*.014)
   for j in 2:
    ellipse(p,Vector2(15.,52.)*(1.+j*.47),-.09,t*.15+j*PI,t*.15+j*PI+4.2,gold,.79*pull,2.15)
  if hit>0:
   var s=clampf((t-111.6)/3.3,0.,1.)
   if t>=112.:
    var front=tip+Vector2(275.+s*670.,-7.-s*20.)
    var start=tip+Vector2(-29.+s*s*619.,3.-s*19.)
    var v=(front-start).normalized()
    var end=front-v*39.
    ray(start,end,gold,hit,8.)
    ray(start,end,silk,hit,2.9)
    draw_colored_polygon(PackedVector2Array([front,end+v.orthogonal()*7.,end-v*3.,end-v.orthogonal()*7.]),Color(silk,hit))
    halo(end,127.,gold,.8*hit,.22)
   halo(tip,155.,gold,hit*.83,.44)
  if t>112:
   for i in 24:
    var v=Vector2.from_angle(sin(i*5.)*.78)*(65.+fposmod(77.*i,265.))
    ray(tip+v*kick,tip+v*(kick+.095),silk,pow(1.-kick,2.),1.9)
   ellipse(tip,Vector2(55.,171.)*(kick+.18),0.,0.,TAU,gold,.97*(1.-kick),3.)
func draw_ward(t,gem,power,kick):
  var hit=pulse(t,78.,81.,82.,89.)
  var hold=pulse(t,78.,86.,115.,124.)
  halo(gem,122.,sea,power*.93)
  glint(gem,36.+22.*hit,ice,power*.95,t*.029)
  if t>79 and t<125:
   var size=(.32+.68*smoothstep(79.,86.,t))*(1.-.22*smoothstep(118.,125.,t))
   var radii=Vector2(118.,212.)*size
   ellipse(gem,radii,-.28,0.,TAU,ice,.82*hold,3.1)
   ellipse(gem,radii*1.085,-.28,0.,TAU,gold,.65*hold,2.)
   for k in 12:
    var a=TAU*k/12.+t*.034
    var pt=gem+(Vector2.from_angle(a)*radii*1.046).rotated(-.28)
    glint(pt,9. if k%3 else 17.,silk,.92*hold,a)
    ellipse(gem,radii*.93,-.28,a,a+.23,sea,.87*hold,2.)
   if t<96:
    ellipse(gem,Vector2(150.,203.)*(.75+kick*.74),-.28,0.,TAU,ice,(1.-kick)*.94,4.)
    halo(gem,252.,sea,hit*.8)
    for i in 30:
     var v=Vector2.from_angle(-1.8+i*.119)*(183.+fposmod(i*47.,157.))
     ray(gem+v*kick,gem+v*(kick+.12),ice,hit*.87,2.6)
