extends RefCounted

const GOLD:=Color("#ffc446")
const AMBER:=Color("#e47b16")
const PALE:=Color("#fff4c8")
const LIGHT_GOLD:=Color("#ffdf70")
const DEEP_AMBER:=Color("#a9570a")
var strength_mark:=preload("res://assets/characters/saebom-approved/strength.svg")
var feather_tex:=preload("res://assets/characters/saebom-approved/gold-feather.png")

func glow(c:Node2D,tex:Texture2D,p:Vector2,span:Vector2,color:Color,alpha:float):
 if alpha>.003:c.draw_texture_rect(tex,Rect2(p-span*.5,span),false,Color(color,alpha))

func spark(c:Node2D,p:Vector2,r:float,color:Color,alpha:float):
 if alpha<.01 or r<.25:return
 var pts:=PackedVector2Array()
 for i in 8:
  pts.append(p+Vector2.from_angle(i*TAU/8.)*(r if i%2==0 else r*.24))
 c.draw_colored_polygon(pts,Color(color,alpha))

func arc(c:Node2D,p:Vector2,r:float,aspect:float,a:float,b:float,color:Color,width:float,alpha:float):
 if alpha<.006 or r<2. or b-a<.005:return
 var pts:=PackedVector2Array()
 for k in 61:
  var t:=lerpf(a,b,k/60.)
  pts.append(p+Vector2(cos(t),aspect*sin(t))*r)
 c.draw_polyline(pts,Color(color,alpha),width,true)

func feather(c:Node2D,p:Vector2,a:Vector2,b:Vector2,tip:Vector2,w:float,tone:Color,life:float):
 if life<.009 or p.distance_to(tip)<2.0:return
 var pts:=PackedVector2Array();var uv:=PackedVector2Array();var colors:=PackedColorArray();var idx:=PackedInt32Array()
 for i in 19:
  var u:=i/18.;var mid:=p.bezier_interpolate(a,b,tip,u)
  var n:=p.bezier_derivative(a,b,tip,u).normalized().orthogonal()*w
  pts.append(mid-n);pts.append(mid+n)
  uv.append(Vector2(u,0.));uv.append(Vector2(u,1.))
  var col:=Color(tone,life)
  colors.append(col);colors.append(col)
  if i>0:
   var j:=i*2-2
   idx.append_array(PackedInt32Array([j,j+1,j+3,j,j+3,j+2]))
 RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),idx,pts,colors,uv,PackedInt32Array(),PackedFloat32Array(),feather_tex.get_rid())

func wing(c:Node2D,tex:Texture2D,root:Vector2,t:float):
 var life:=smoothstep(.20,.54,t)*(1.-smoothstep(1.46,2.38,t))
 if life<.006:return
 var spread:=smoothstep(.48,.94,t)
 var sweep:=spread+.095*exp(-pow((t-.96)/.13,2))
 for far in [true,false]:
  var shoulder:=root+Vector2(-4.,-4.)
  var sgn:=1. if far else -1.
  var tip_top:=Vector2(69,-138) if far else Vector2(-160,-107)
  var top1:=Vector2(-12,-51) if far else Vector2(-44,-13)
  var top2:=Vector2(9,-86) if far else Vector2(-92,-98)
  for rank in 3:
   var count:=10-rank
   for j in range(count-1,-1,-1):
    var u:=j/float(count-1)
    var f:=clampf((spread-.055*u)/.945,0.,1.)
    var attach:=Vector2.ZERO.bezier_interpolate(top1,top2,tip_top,.10+.62*(1.-u))
    var end:=Vector2(65.+28.*sin(u*PI)-37.*u,-140.+83.*u) if far else Vector2(-158.+62.*u-17.*sin(PI*u),-108.+97.*u)
    var length:float=[1.,.66,.40][rank]
    end=attach.lerp(end,length)
    var fold:=Vector2(-10.+sgn*(5.-4.*u),-24.-10.*(1.-u))
    var tail:=shoulder+fold.lerp(attach,sweep)*(.81 if rank==2 else 1.)
    var head:=shoulder+(fold*.82).lerp(end,f)
    var delta:=head-tail
    var n:=delta.orthogonal().normalized()*sgn
    var tone:Color=[Color("#ffdc91"),Color("#ffe9ae"),Color("#fff5cd")][rank]
    feather(c,tail,tail+delta*.29-n*(8.+9.*u)*f,tail+delta*.65-n*5.*f,head,(14.+4.*sin(PI*u))*(1.-rank*.17)*(.35+.65*f),tone,life)
  # Covert feathers around the shoulder keep the large primaries joined at their root.
  for j in 5:
   var k:=j/4.
   var shoulder_tip:=Vector2(-16.+21.*k,-65.+20.*k) if far else Vector2(-73.+17.*k,-44.+24.*k)
   var shoulder_end:=shoulder+Vector2(-10.,-22.).lerp(shoulder_tip,sweep)
   var d:=shoulder_end-shoulder
   feather(c,shoulder,shoulder+d*.22+Vector2(-8.,-3.),shoulder+d*.67+Vector2(-7.,-2.),shoulder_end,9.+3.*sweep,Color.WHITE,life*.92)
  var small_tip:=shoulder+top2*(.18+.43*sweep)
  feather(c,shoulder,shoulder+Vector2(-9,-16),small_tip+Vector2(-4,4),small_tip,8.+5.*sweep,Color("#ffe69b"),life)
 var flash:=exp(-pow((t-.94)/.15,2))
 glow(c,tex,root+Vector2(-14,-15),Vector2(64,68),GOLD,life*(.42+.42*flash))
 for i in 19:
  var side:float=-1. if i%2==0 else 1.
  var f:float=(t-.78-fmod(i*.087,.44))/.81
  if f<=0. or f>=1.:continue
  var d:=Vector2(side*(49.+fmod(i*29.,110.)),-36.-fmod(i*23.,76.))
  var p:=root+d*(.73+.35*f)+Vector2(0,-16.*f+17.*f*f)
  spark(c,p,2.3+float(i%3),PALE,sin(PI*f)*.92)

func arrival(i:int)->float:return 1.62+.35*i
func flight(a:Vector2,b:Vector2,u:float,i:int)->Vector2:
 var sign_x:float=-1. if i==0 else 1.
 return a.bezier_interpolate(a+Vector2(sign_x*70,-48),b+Vector2(-sign_x*33,-55),b,u)

func gold_flight(c:Node2D,tex:Texture2D,t:float,root:Vector2,dest:Vector2,i:int):
 var start:=.88+i*.13
 var u:float=(t-start)/(arrival(i)-start)
 if u<0. or u>1.:return
 var origin:=root+Vector2(-22 if i==0 else 8,-55)
 var p:=flight(origin,dest,u,i)
 glow(c,tex,p,Vector2(50.,40.),GOLD,.94)
 var dir:=flight(origin,dest,minf(u+.02,1.),i)-flight(origin,dest,maxf(u-.02,0.),i)
 dir=dir.normalized()
 var n:=dir.orthogonal()
 var path:=PackedVector2Array()
 for k in 16:path.append(flight(origin,dest,maxf(0.,u-.42*(1.-k/15.)),i))
 if u>.005:
  c.draw_polyline(path,Color(AMBER,.53),9.,true)
  c.draw_polyline(path,Color(GOLD,.89),3.6,true)
 for j in [-1.,1.]:
  feather(c,p-dir*31.,p-dir*22.+n*float(j)*10.,p-dir*9.+n*float(j)*12.,p,7.5,Color.WHITE,.97)
 glow(c,tex,p,Vector2(31,31),GOLD,.87)
 spark(c,p,7.2,PALE,.98)

func ground_path(a:Vector2,b:Vector2,u:float,i:int)->Vector2:
 var side:=a.direction_to(b).orthogonal()
 return a.lerp(b,u)+side*sin(PI*u)*(19. if i==0 else -23.)

func sigil(c:Node2D,tex:Texture2D,p:Vector2,r:float,t:float,life:float):
 if life<.006:return
 glow(c,tex,p,Vector2(2.3*r,1.1*r),DEEP_AMBER,.73*life)
 arc(c,p,r,.42,0,TAU,DEEP_AMBER,9.,life*.88)
 arc(c,p,r,.42,0,TAU,LIGHT_GOLD,3.4,life)
 arc(c,p,r*.70,.42,0,TAU,GOLD,2.2,life)
 for i in 8:
  var a:=i*TAU/8.+t*.47
  var pts:=PackedVector2Array()
  for v in [Vector2(.32,0),Vector2(.65,.13),Vector2(.91,0),Vector2(.65,-.13),Vector2(.32,0)]:
   var d:=Vector2(v).rotated(a)*r
   pts.append(p+Vector2(d.x,d.y*.42))
  c.draw_colored_polygon(PackedVector2Array([pts[0],pts[1],pts[2],pts[3]]),Color(DEEP_AMBER,life*.69))
  c.draw_polyline(pts,Color(PALE,.93*life),1.45,true)
  arc(c,p,r+6.,.42,a,a+.36,GOLD,2.9,life)

func ground_surge(c:Node2D,tex:Texture2D,t:float,origin:Vector2,dest:Vector2,i:int):
 var birth:=.88+.13*i
 var u:float=(t-birth)/(arrival(i)-birth)
 if u<=0. or u>1.40:return
 var head:=clampf(u,0,1)
 var g:=1.-smoothstep(1.,1.40,u)
 var center:=ground_path(origin,dest,head,i)
 var d:=(dest-origin).normalized()
 for j in range(22):
  var a:=maxf(0.,head-.45+.45*j/22.)
  var b:=maxf(0.,head-.45+.45*(j+1)/22.)
  if b<=a:continue
  var p:=ground_path(origin,dest,a,i);var q:=ground_path(origin,dest,b,i)
  var k:=(j+1)/22.
  c.draw_line(p,q,Color(DEEP_AMBER,g*k*.9),5.+k*14.,true)
  c.draw_line(p,q,Color(LIGHT_GOLD,g*k*.96),1.8+k*5.,true)
 var n:=d.orthogonal()
 for j in 3:
  var tip:=center-d*j*9.
  var width:=22.-j*4.
  var pts:=PackedVector2Array()
  for k in 33:
   var v:float=k/16.-1.
   pts.append(tip+n*v*width-d*(v*v*13.))
  c.draw_polyline(pts,Color(DEEP_AMBER,g*.91),5.4,true)
  c.draw_polyline(pts,Color(PALE,g*(1.-j*.21)),2.6,true)
 glow(c,tex,center,Vector2(52,30),FLARE,g*.96)
 spark(c,center,5.2,PALE,g*.86)

func reception(c:Node2D,tex:Texture2D,p:Vector2,chest:Vector2,t:float,v:int,front:bool,marker_base:=Vector2.INF):
 if t<0. or t>1.5:return
 var life:=1.-smoothstep(.75,1.50,t)
 var pulse:=sin(PI*clampf(t/.46,0.,1.))
 var accent:=GOLD if v==1 else LIGHT_GOLD
 var contrast:=AMBER if v==1 else DEEP_AMBER
 if not front:
  if v==2:aurora(c,tex,p,chest-Vector2(0,24),34.,t,life,smoothstep(0.,.46,t),false)
  var radius:=lerpf(13.,50.,smoothstep(0.,.22,t))
  glow(c,tex,p,Vector2(radius*2.6,radius*1.05),contrast,life*.88)
  arc(c,p,radius,.39,0,TAU,contrast,7.,life*.84)
  arc(c,p,radius,.39,0,TAU,accent,3.,life)
  arc(c,p,radius*.76,.39,0,TAU,PALE,1.7,life)
  return
 # Two motions distinguish the buffs: a small pair of gold pinions, or a rising helix.
 if v==1:
  var open:=smoothstep(0.,.25,t)
  for side in [-1.,1.]:
   for j in 3:
    var start:=chest+Vector2(side*12.,8.)
    var end:=chest+Vector2(side*(21.+21.*open+j*3.),(-38.+15.*j)*open)
    var d:=end-start
    feather(c,start,start+d*.3+Vector2(side*8.,3.),start+d*.6,end,8.-j*.6,Color.WHITE,life)
 else:
  aurora(c,tex,p,chest-Vector2(0,24),34.,t,life,smoothstep(0.,.46,t),true)
 glow(c,tex,chest,Vector2(49,54),accent,.48*pulse)
 for j in 9:
  var u:float=(t-j*.033)/.64
  if u<=0 or u>=1:continue
  var ray:=Vector2.from_angle(j*2.4)
  var pos:=p.lerp(chest,u)+ray*Vector2(38,18)*sin(u*PI)+Vector2(0,-22.*u)
  spark(c,pos,3.+float(j%3),PALE,.90*sin(PI*u))

func draw_under(c:Node2D,tex:Texture2D,v:int,t:float,back:Vector2,feet:Vector2,targets:PackedVector2Array,chests:PackedVector2Array,above_head:Vector2):
 if v==1:
  wing(c,tex,back,t)
  var flash:=sin(PI*clampf((t-.74)/.52,0.,1.))
  if flash>.01:arc(c,feet,18.+smoothstep(.74,1.26,t)*52.,.41,0,TAU,GOLD,3.,flash*.93)
 else:
  var life:=smoothstep(.06,.52,t)*(1.-smoothstep(1.4,2.13,t))
  sigil(c,tex,feet,lerpf(10.,59.,smoothstep(.03,.49,t)),t,life*(1.-.89*smoothstep(.44,.84,t)))
  rising_seal(c,tex,feet,above_head,t,false)
  reception(c,tex,feet,feet.lerp(above_head,.62),t-SELF_ARRIVAL,v,false)
  var beat:=clampf((t-.80)/.52,0.,1.)
  if beat>0. and beat<1.:
   arc(c,feet,34.+beat*62.,.41,0,TAU,LIGHT_GOLD,6.*(1.-beat)+1.,sin(beat*PI))
 for i in targets.size():reception(c,tex,targets[i],chests[i],t-arrival(i),v,false)

func draw_front(c:Node2D,tex:Texture2D,v:int,t:float,chest:Vector2,back:Vector2,feet:Vector2,targets:PackedVector2Array,chests:PackedVector2Array,above_head:Vector2):
 if v==2:
  rising_seal(c,tex,feet,above_head,t,true)
  reception(c,tex,feet,feet.lerp(above_head,.62),t-SELF_ARRIVAL,v,true,above_head-Vector2(0,7.))
 for i in targets.size():
  if v==1:gold_flight(c,tex,t,back,chests[i],i)
  reception(c,tex,targets[i],chests[i],t-arrival(i),v,true)



# Depth-split ribbons: the rear turn is behind the actor, the near turn crosses the costume.
const SUN:=Color("#fffbd1")
const FLARE:=Color("#ffd02d")
const EMBER:=Color("#fd931f")

# The winding strips change depth at different rows each frame, but each
# pair of adjacent rows uses the same six quads at a given vertex offset.
const STRIP_TINTS:=[EMBER,EMBER,FLARE,SUN,FLARE,EMBER,EMBER]
static var strip_rows:Array[PackedInt32Array]=[]

static func _static_init():
 # Two strands of 76 segments, each split at most twice by the actor plane.
 for row in 158:
  var indices:=PackedInt32Array()
  for k in 6:
   var j:=row*7+k
   indices.append_array(PackedInt32Array([j,j+1,j+8,j,j+8,j+7]))
  strip_rows.append(indices)

func aurora(c:Node2D,tex:Texture2D,feet:Vector2,top:Vector2,radius:float,t:float,life:float,rise:float,front:bool):
 if life<.006 or rise<.012:return
 var pts:=PackedVector2Array()
 var cols:=PackedColorArray()
 var tris:=PackedInt32Array()
 var axis:=top-feet
 const OFFSETS:=[-1.5,-.82,-.35,-.08,.12,.45,1.0]
 const OPACITY:=[0.,.16,.54,.97,.94,.56,0.]
 for strand in 2:
  var base_angle:=t*3.6+strand*PI
  var last_step:=-2
  for step in 76:
   var u:=(step+.5)/76.
   var theta:=base_angle+TAU*.83*u
   if (sin(theta)>=0.)!=front:continue
   # Contiguous segments share the same seven boundary vertices.
   var shared:=last_step==step-1
   var offset:=pts.size()-(OFFSETS.size() if shared else 0)
   last_step=step
   for end in range(1 if shared else 0,2):
    var f:=(step+end)/76.
    var h:=f*rise
    var angle:=base_angle+TAU*.83*f
    var envelope:=smoothstep(0.,.10,f)*(1.-smoothstep(.90,1.,f))
    var flutter:=sin(f*13.5+t*5.+strand)*2.3
    var width:=lerpf(15.,20.,sin(f*PI))*(.8+.20*sin(f*16.-t*3.4))
    var r:=radius*(1.-.24*h)+flutter
    var center:=feet+axis*h+Vector2(cos(angle)*r,sin(angle)*r*.30)+Vector2(0,flutter)
    var curl:=(1.+sin(f*51.+t*4.))*-1.9
    var ca:=cos(angle)
    for k in OFFSETS.size():
     var edge:=float(OFFSETS[k])
     var y:=edge*width+maxf(-edge,0.)*curl
     pts.append(center+Vector2(ca*edge*1.9,y))
     var tint:Color=STRIP_TINTS[k]
     var opacity:=float(OPACITY[k])*envelope*life*(.86 if front else 1.0)
     cols.append(Color(tint,opacity))
   tris.append_array(strip_rows[offset/7])
 if not tris.is_empty():RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),tris,pts,cols)
 if not front:
  var mid:=feet.lerp(top,rise*.49)
  glow(c,tex,mid,Vector2(radius*2.9,axis.length()*rise*.96+20),GOLD,.44*life)
  # Vertical light veils under the winding core soften the boundary on moving frames.
  for k in 7:
   var a:=k*TAU/7.+t*.8
   var lane:=feet.lerp(top,rise*(.42+.12*sin(t*3.+k)))+Vector2(cos(a)*radius*.92,sin(a)*4.)
   glow(c,tex,lane,Vector2(10.+4.*sin(a),25.+36.*rise),FLARE,.42*life)
 else:
  for k in 13:
   var phase:=fposmod(k*.173+t*.81,1.)
   var a:=k*2.4+t*1.3
   var mote:=feet.lerp(top,phase*rise)+Vector2(cos(a)*radius*(1.04-.2*phase),sin(a)*6.)
   var alpha:=sin(PI*phase)*life
   if k%4==0:glow(c,tex,mote,Vector2(16.,23.),GOLD,alpha*.79)
   glow(c,tex,mote,Vector2(8.,13.),FLARE,alpha*.85)
   if k%3==0:spark(c,mote,2.5,PALE,alpha)

func rising_seal(c:Node2D,tex:Texture2D,feet:Vector2,above_head:Vector2,t:float,front:bool):
 var appear:=smoothstep(.03,.35,t)
 var fade:=1.-smoothstep(1.60,2.04,t)
 var u:=smoothstep(.46,1.66,t)
 var life:=appear*fade
 if life<.005:return
 var p:=feet.lerp(above_head,u)
 var size:=lerpf(9.,57.,smoothstep(.03,.49,t))*lerpf(1.,.46,u)
 aurora(c,tex,feet,above_head,36.,t,life,u,front)
 var start:=0. if front else PI
 var stretch:=.37-.10*u
 # Carry the same segmented seal and its eight inlaid marks up the figure.
 arc(c,p,size*.66,stretch,start,start+PI,GOLD,1.8,.85*life)
 arc(c,p,size,stretch,start,start+PI,AMBER,8.,.43*life)
 arc(c,p,size,stretch,start,start+PI,FLARE,4.,.92*life)
 arc(c,p,size,stretch,start,start+PI,PALE,1.4,.98*life)
 for k in 8:
  var a:=t*.53+k*TAU/8.
  if (sin(a)>=0.)!=front:continue
  var q:=p+Vector2(cos(a)*size*.84,sin(a)*size*.84*stretch)
  var d:=Vector2(cos(a)*size*.16,sin(a)*size*.16*stretch)
  var n:=Vector2(-sin(a)*size*.081,cos(a)*size*.081*stretch)
  c.draw_colored_polygon(PackedVector2Array([q-d,q+n,q+d,q-n]),Color(PALE,.89*life))
  glow(c,tex,q,Vector2(16,8),FLARE,.57*life)
 var pop:=exp(-pow((t-1.62)/.15,2.))
 if front and pop>.015:
  glow(c,tex,p,Vector2(70.,25.),GOLD,.81*pop)
  spark(c,p+Vector2(-size*.63,-2),7.*pop,PALE,pop)




const STRENGTH_SECONDS:=5.0
const WARNING_START:=4.0
const SELF_ARRIVAL:=1.66

func draw_strength_mark(c:Node2D,tex:Texture2D,base:Vector2,age:float)->bool:
 if age<0. or age>=STRENGTH_SECONDS:return false
 var warning:=maxf(age-WARNING_START,0.)
 # Integrating frequency keeps the slow and quick pulses phase-continuous.
 var turns:=.85*age+1.10*warning*warning
 var pulse:=.5+.5*cos(TAU*turns)
 var dim:=lerpf(.55,.10,smoothstep(0.,.45,warning))
 var alpha:=lerpf(dim,1.,pulse)*lerpf(.22,1.,smoothstep(0.,.14,age))*(1.-smoothstep(4.93,5.,age))
 var crest:=base-Vector2(0.,10.*smoothstep(0.,.25,age))
 var size:=Vector2.ONE*(31.+3.*sin(PI*clampf(age/.46,0.,1.)))
 glow(c,tex,crest,Vector2(42.,39.),GOLD,alpha*.47)
 c.draw_texture_rect(strength_mark,Rect2(crest-size*.5,size),false,Color(1.,1.,1.,alpha))
 return true
