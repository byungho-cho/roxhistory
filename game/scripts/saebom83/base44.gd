extends "res://scripts/saebom_approved/projectile_fx.gd"
var battle
var events=[]
var style=0
var launched={}
var second_done=false
var previous_age=0.
var previous_move=""
static var soft_tex:Texture2D
var second_count=0
func _init():
 if soft_tex!=null:return
 var im=Image.create(96,96,false,Image.FORMAT_RGBA8)
 for y in 96:
  for x in 96:
   var r=Vector2((x-47.5)/47.5,(y-47.5)/47.5).length()
   im.set_pixel(x,y,Color(1.,1.,1.,pow(maxf(0.,1.-r*r),3.)))
 soft_tex=ImageTexture.create_from_image(im)
func update():
 if battle==null or battle.campaign_saebom==null:return
 var now=float(battle.elapsed)
 var u=battle.units[2]
 var donor=battle.campaign_saebom
 for m in battle.missiles:
  if m.get("campaign_throw",false) and m.get("kind","")=="attack":
   var key=str(m.launched_at)
   if not launched.has(key):
    launched[key]=true
    events.append({"style":style,"a":donor.palm(),"b":m.get("visual_end",m.destination),"at":now,"second":false})
 if u.move!=previous_move or float(u.age)<previous_age:second_done=false
 if u.move=="attack" and float(u.age)>=(.56 if style==2 else .60) and style!=1 and not second_done:
  var target=int(u.victim)
  if target>=battle.ally_slots:
   events.append({"style":style,"a":donor.palm(),"b":Vector2(battle.units[target].feet)-Vector2(0.,28.),"at":now,"second":true});second_count+=1
  second_done=true
 previous_age=float(u.age);previous_move=u.move
 while not events.is_empty() and now-float(events[0].at)>.65:events.pop_front()
func gleam(center:Vector2,radius:Vector2,color:Color):
 fx_canvas.draw_texture_rect(soft_tex,Rect2(center-radius,radius*2.),false,color)
func feather(points:PackedVector2Array,widths:PackedFloat32Array,alphas:PackedFloat32Array,color:Color):
 preload("res://scripts/combat_retouch_00125/ribbon.gd").draw(fx_canvas,points,widths,alphas,color,8)

# Both layers follow the same tangent. Keep the core after the full halo
# in index order, so a curved trail does not paint over its own bright edge.
# A wave submits up to four consecutive halo/core pairs. Cache the UVs
# and indices by strip lengths, keeping the painter order of all layers.
static var paired_strips:Dictionary={}
var vertices:=PackedVector2Array()
var colors:=PackedColorArray()
var counts:=PackedInt32Array()
func flush_pairs()->void:
 if counts.is_empty():return
 if not paired_strips.has(counts):
  var uv:=PackedVector2Array()
  var indices:=PackedInt32Array()
  for count in counts:
   for layer in 2:
    for i in count:
     var j:=uv.size()
     uv.append(Vector2(.5/9.,.5))
     uv.append(Vector2(.5,.5))
     uv.append(Vector2(8.5/9.,.5))
     if i==0:continue
     for k in range(j,j+2):
      indices.append_array(PackedInt32Array([k-3,k,k+1,k-3,k+1,k-2]))
  paired_strips[counts.duplicate()]=[uv,indices]
 var layout:Array=paired_strips[counts]
 var profile=preload("res://scripts/combat_retouch_00125/ribbon.gd").prepare(8)
 RenderingServer.canvas_item_add_triangle_array(fx_canvas.get_canvas_item(),layout[1],vertices,colors,layout[0],PackedInt32Array(),PackedFloat32Array(),profile.get_rid())
 vertices.clear()
 colors.clear()
 counts.clear()

func feather_pair(points:PackedVector2Array,widths:PackedFloat32Array,alphas:PackedFloat32Array,halo:Color,ratio:float,core:Color)->void:
 var count:=points.size()
 if count<2:return
 var stride:=count*3
 var start:=vertices.size()
 counts.append(count)
 vertices.resize(start+stride*2)
 colors.resize(start+stride*2)
 for i in count:
  var center:=points[i]
  var tangent:=points[mini(count-1,i+1)]-points[maxi(0,i-1)]
  var side:=tangent.normalized().orthogonal()*widths[i]
  var outer:=Color(halo,halo.a*alphas[i])
  var inner:=Color(core,core.a*alphas[i])
  var j:=start+i*3
  vertices[j]=center-side
  vertices[j+1]=center
  vertices[j+2]=center+side
  vertices[j+stride]=center-side*ratio
  vertices[j+stride+1]=center
  vertices[j+stride+2]=center+side*ratio
  for k in 3:
   colors[j+k]=outer
   colors[j+stride+k]=inner

func motion():
 if battle==null or battle.campaign_saebom==null:return
 fx_canvas=battle.paint;fx_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
 for ev in events:wave(ev)
 var u=battle.units[2]
 if u.move!="attack":return
 var age=float(u.age)
 var second=age>13./30. and style!=1
 var t=clampf((age-(.43 if second else .12))/(.19 if second else .32),0.,1.)
 var life=sin(PI*t)
 if life<.005:return
 var hand:Vector2=battle.campaign_saebom.palm();var axis=Vector2(1.,-.1)
 if int(u.victim)>=0:axis=(battle.units[int(u.victim)].feet-u.feet).normalized()
 var side=axis.orthogonal();var center=hand-axis*20.+Vector2(0.,7.)
 var points=PackedVector2Array();var widths=PackedFloat32Array();var alphas=PackedFloat32Array()
 if style==2:second=not second
 var lead=lerpf(.8,-2.5,t) if second else lerpf(-2.5,.8,t)
 for k in 41:
  var f=float(k)/40.;var a=lead+(-1. if second else 1.)*(f-1.)*2.1
  points.append(center+(axis*cos(a)+side*sin(a)*.7).rotated(-.74 if style==1 else (.22 if second else -.22))*(66. if style==1 else 58.))
  widths.append(25.*pow(sin(PI*f),.65)*life);alphas.append(pow(sin(PI*f),.45)*.72)
 feather_pair(points,widths,alphas,Color(1.,.65,.10,.55),.42,Color(1.,.97,.73,.9))
 flush_pairs()
func cutpath(ev,u):
 var a:Vector2=ev.a
 var b:Vector2=ev.b
 var axis=a.direction_to(b)
 var side=Vector2(-axis.y,axis.x)
 var span=minf(16.,a.distance_to(b)*.14)
 if ev.style==1:return a.lerp(b,u)+side*(18.*u-35.*sin(PI*u))
 if ev.style==2:return a.lerp(b,u)+side*(1. if not ev.second else -1.)*sin(PI*u)*23.
 var height=span*(-1. if ev.second else 1.)
 var offset=height*(smoothstep(.24,.90,u)*1.84-.94)*smoothstep(.0,.24,u)
 return a.lerp(b,u)+side*offset+Vector2(0.,-3.*sin(PI*u))
# Endpoints and style are fixed for the lifetime of one projectile.
# Partial cuts still follow the moving tip. Never retain data beyond the event.
func path_samples(ev:Dictionary,count:int,end:float)->PackedVector2Array:
 if end==1. and ev.has(count):return ev[count]
 var points:=PackedVector2Array()
 points.resize(count)
 for i in count:points[i]=cutpath(ev,float(i)/float(count-1)*end)
 if end==1.:ev[count]=points
 return points

func wave(ev):
 var age=(float(battle.elapsed)-float(ev.at))*battle.basic_rate
 var phase=age/.10
 var a:Vector2=ev.a;var b:Vector2=ev.b
 var axis=a.direction_to(b);var side=axis.orthogonal()
 var end=minf(1.,phase)
 if end<=0.:return
 # The tail ages first; each section dissolves independently.
 if age<.56:
  var pts:=path_samples(ev,41,end);var widths=PackedFloat32Array();var alpha=PackedFloat32Array()
  for i in 41:
   var u=float(i)/40.*end
   var local_age=age-u*.10
   var life=1.-smoothstep(.045,.36+u*.10,local_age)
   widths.append((5.+10.*sin(PI*u))*smoothstep(0.,.10,u))
   alpha.append(life*(.38+.62*u))
  feather_pair(pts,widths,alpha,Color(1.,.80,.24,.72) if ev.second else Color(1.,.55,.045,.76),.30,Color(1.,.99,.84,.93))
 if phase<=1.:
  var point=cutpath(ev,end);var arc=PackedVector2Array();var aw=PackedFloat32Array();var aa=PackedFloat32Array()
  for i in 41:
   var f=(float(i)-20.)/20.
   arc.append(point+axis*(7.-25.*f*f+(-18. if ev.second != (ev.style==2) else 18.)*f)+side*f*39.)
   aw.append(12.*pow(maxf(0.,1.-f*f),.6));aa.append(1.-f*f)
  feather_pair(arc,aw,aa,Color(1.,.77,.18,.78),.33,Color(1.,1.,.86,.95))
 flush_pairs()
 if phase<=1.:
  gleam(cutpath(ev,end),Vector2(38.,24.),Color(1.,.75,.15,.32))
 ground(ev,age,end)
 for i in 9:
  var u=.08+float(i)*.10
  if u>end:continue
  var pa=age-u*.10;var life=1.-smoothstep(.04,.40,pa)
  if life<=0.:continue
  var off=side*sin(i*4.3)*(5.+22.*pa)
  gleam(cutpath(ev,u)+off-Vector2(0.,pa*13.),Vector2(2.5,2.5),Color(1.,.92,.51,.55*life))
 if age>=.10 and age<.36:
  var life=1.-smoothstep(.11,.36,age)
  gleam(b,Vector2(33.,29.),Color(1.,.75,.17,.30*life))
  gleam(b,Vector2(11.,10.),Color(1.,1.,.85,.65*life))
func ground(ev,age,end):
 if age>=.52:return
 var axis=Vector2(ev.a).direction_to(ev.b);var side=axis.orthogonal()
 var low=Vector2(battle.units[2].feet)+axis*14.;var high=Vector2(battle.units[maxi(battle.ally_slots,int(battle.units[2].victim))].feet)-axis*10.
 var pts=PackedVector2Array();var widths=PackedFloat32Array();var alpha=PackedFloat32Array()
 for i in 29:
  var u=float(i)/28.*end
  pts.append(low.lerp(high,u)+side*sin(u*24.)*1.8)
  widths.append(5.+3.*sin(PI*u));alpha.append((1.-smoothstep(.03,.32+u*.10,age-u*.10))*.22)
 feather(pts,widths,alpha,Color(.15,.09,.04,.7))
 for i in 5:
  var u=.14+float(i)*.16
  if u>end:continue
  var life=1.-smoothstep(.04,.34+u*.10,age-u*.10)
  if life<=0.:continue
  var p=low.lerp(high,u);var sign_side=-1. if i%2==0 else 1.
  var q=p+side*sign_side*8.+axis*4.
  for spread in 3:
   fx_canvas.draw_line(p,q,Color(.16,.10,.04,[.035,.055,.075][spread]*life),[7.,4.,1.4][spread],true)
  gleam(q+Vector2(0.,-8.*age),Vector2(14.,7.),Color(.53,.35,.15,.09*life))
func flight(layer:Node2D,a:Vector2,b:Vector2,phase:float,heavy:bool)->void:
 if heavy:super.flight(layer,a,b,phase,true)
func impact(layer:Node2D,a:Vector2,b:Vector2,age:float,heavy:bool)->void:
 if heavy:super.impact(layer,a,b,age,true)
