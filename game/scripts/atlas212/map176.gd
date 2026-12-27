extends "res://scripts/atlas212/theme.gd"
# 173 | first Amsa campaign route. All positions use the same projection as atlas263.
const Info=preload("res://atlas263/data.gd").MAP
const terrain=preload("res://atlas263/terrain.png")
const compass=preload("res://atlas263/compass.png")
const back=preload("res://assets/ui/combat-stone-00119/back.png")
const DO=preload("res://assets/fonts/DoHyeon-Regular.ttf")
const F=preload("res://scripts/atlas212/leader_frames.json")
const Red=Color("dc6645")
const Hearth=preload("res://assets/chief-retouch/l2.png")
const House=preload("res://scripts/dawn210/art/hut_a.png")
const Lookout=preload("res://scripts/dawn210/art/outpost.png")
const old=Vector2(640,360)
var names=[]
var rid=0
var advance_key=0
var arrive_anim=0.
const Camp=preload("res://scripts/atlas212/campaign176.gd")
var pts=[]
var art=[]
var view=Vector2(746,358)
var z=1.22
var age=0.
var flash=0.
var phase="route"
var note=""
var orders
var f
var until=0.
var stamp=-1
var finger=-99
var bg
func _ready():
 var pieces=[preload("res://scripts/atlas212/post176_0.res"),preload("res://scripts/atlas212/post176_1.res"),preload("res://scripts/atlas212/post176_2.res")]
 rid=orders.region_id()
 names=Camp.STOPS[rid]
 pts=Camp.route(rid)
 var pier=preload("res://scripts/atlas212/towns178_0.res")
 var watch=preload("res://scripts/atlas212/towns178_1.res")
 var boats=preload("res://scripts/atlas212/towns178_2.res")
 art=[[pieces[0],House,watch,pier,Lookout,pieces[1],House,Hearth,House,boats,pieces[2]],
  [pieces[1],watch,Lookout,pier,Hearth,pieces[0],House,watch,Hearth,Lookout,pieces[2]],
  [pieces[2],boats,pier,House,Lookout,pieces[1],watch,boats,House,Hearth,pieces[0]]][rid]
 refresh()
 bg=ColorRect.new()
 bg.show_behind_parent=true
 bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var land=ShaderMaterial.new()
 land.shader=preload("res://scripts/atlas212/route176.gdshader")
 land.set_shader_parameter("land",terrain)
 land.set_shader_parameter("origin",pts[0])
 land.set_shader_parameter("focus",pts[1])
 bg.material=land
 add_child(bg)
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 land.set_shader_parameter("origin",Vector2(-990,-240))
 land.set_shader_parameter("focus",Vector2(-990,-240))
 land.set_shader_parameter("zoom",z)
 land.set_shader_parameter("centre",view)
 land.set_shader_parameter("light",1.)
 land.set_shader_parameter("total",1.)
 fit()

func fit():
 var rect=get_global_transform_with_canvas().affine_inverse()*get_viewport_rect().grow(2.)
 if rect.size!=bg.size:
  bg.size=rect.size
  bg.position=old-bg.size*.5
  bg.material.set_shader_parameter("viewport",bg.size)

func refresh():
 stamp=int(Time.get_unix_time_from_system())
 orders.advance(stamp)
 f=orders.front()
 if f.d.last!=advance_key:
  advance_key=f.d.last
  arrive_anim=age
 if not f.sync(stamp).is_empty():
  if not orders.clock(stamp):
   f=orders.front()
   command("거점 정보를 저장할 수 없습니다")
 if age>=until:
  note="방어 실패  ·  최전방 거점을 되찾으세요" if f.d.alarm=="lost" else ("방어 성공  ·  최전방을 지켜냈습니다" if f.d.alarm=="held" else "정찰이 끝나면 24시간 안에 정비하거나 다음 마을을 통합하세요")
  if f.target()<0:note=names[0]+" 원정 완료  ·  10개 마을 통합"
 queue_redraw()
func pos(v):
 return (v-view)*z+old
func pin(i):
 return pos(pts[i])
func label(s,p,size,c=PAPER,align=1):
 var w=DO.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 var q=(p-Vector2(w*align*.5,0)).round()
 draw_string_outline(DO,q,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color("091923ee"))
 draw_string(DO,q,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)
func ellipse(p,k,c):
 draw_set_transform(p,0,Vector2(k,k*.36))
 draw_circle(Vector2.ZERO,1.,c,true,-1,true)
 draw_set_transform(Vector2.ZERO)
func flag(p,k,side,i):
 var color=[Color("d69b39"),Color("1863a1"),Color("b13625")][side]
 draw_set_transform(p,0,Vector2.ONE*k)
 line(0,3,0,-43,Color("412717"),3.8)
 line(-.6,3,-.6,-43,Color("f4c479"),1.3)
 jewel(0,-45,2.6,Color("ffe39a"))
 var a=sin(age*3.4+i)*2.3
 var pts1=PackedVector2Array([Vector2(1,-42),Vector2(11,-43),Vector2(23,-41+a),Vector2(33,-42+a),Vector2(27,-33+a),Vector2(33,-24+a),Vector2(19,-23+a),Vector2(10,-25),Vector2(1,-24)])
 draw_colored_polygon(pts1,color)
 pts1.append(pts1[0])
 draw_polyline(pts1,Color("ffdc93"),1.2,true)
 jewel(12,-33,4.,Color("ffecb1"))
 draw_set_transform(Vector2.ZERO)
func segment(i,u):
 var a=pts[i-1]
 var b=pts[i]
 var mid=(a+b)*.5+Vector2(-1,1)*8.
 if rid==0 and i==1:mid=Vector2(572,246)
 if rid==0 and i==6:mid=Vector2(423,257)
 if rid==0 and i==9:mid=Vector2(618,428)
 return a.lerp(mid,u).lerp(mid.lerp(b,u),u)
func plate(title,p,hot=false):
 var span=DO.get_string_size(title,0,-1,21).x+32
 var x=p.x-span*.5
 bevel(x,p.y-16,span,33,7,Color("8b4d20") if hot else Color("183f49"),Color("512812") if hot else Color("091d29"),Color("ffdc98") if hot else Color("d4b078"),1.35)
 label(title,p+Vector2(0,7),21,Color("ffedc2"))
func _process(dt):
 if not is_visible_in_tree() or not get_parent().app.application_active or get_parent().app.modal:
  finger=-99
  pressed=""
  return
 fit()
 if int(Time.get_unix_time_from_system())!=stamp:refresh()
 age+=dt
 flash=maxf(0.,flash-dt)
 queue_redraw()
func time_text(v):
 var left=maxi(0,v)
 return "%02d:%02d:%02d"%[int(left/3600.),int(left/60.)%60,left%60]
func command(title):
 note=title
 flash=.55
 until=age+3.
func pointer(e):
 if not (e is InputEventScreenTouch or e is InputEventMouseButton) or e.device==InputEvent.DEVICE_ID_EMULATION:return
 if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
 var idx=e.index if e is InputEventScreenTouch else -1
 var pos_local=to_local(e.position)
 if e.pressed:
  if finger!=-99:return
  finger=idx
  pressed=""
  for k in buttons:
   if buttons[k].has_point(pos_local):pressed=k
 elif idx==finger:
  finger=-99
  var key=pressed
  pressed=""
  if not e.canceled and key!="" and buttons.get(key,Rect2()).has_point(pos_local):act(key)

func act(key):
 var host=get_parent()
 var now=int(Time.get_unix_time_from_system())
 buttons.clear()
 if key=="exit":
  host.end_tactics()
  return
 if key=="train":
  host.end_tactics()
  host.act("train_button")
  return
 if key=="begin":
  host.start176(orders)
  return
 if key=="repair":
  if f.d.armed and now<f.d.due and orders.clock(now,true):command("최전방 정비 완료")
  else:command("거점 상황이 바뀌었습니다")
 elif key=="start":
  var missing=orders.missing()
  if missing!="":command(missing)
  elif orders.launch(now,f.target(),int(orders.record().get("serial",0))):command("출정  ·  "+names[f.target()])
  else:command("출정 조건과 보유 자원을 확인해 주세요")
 refresh()

func _draw():
 buttons.clear()
 var n=f.d.last
 var next=f.target()
 var d=f.d
 var wait=maxi(0,d.open-d.at)
 var left=maxi(0,d.due-d.at)
 var guarded=left>0 and wait==0
 var urgent=guarded and left<3600
 var red=Color("ff8d6d")
 var blue=Color("87e6f6")
 var bounds=get_global_transform_with_canvas().affine_inverse()*get_viewport_rect().grow(2.)
 band174(bounds.position.x,bounds.position.y,bounds.size.x,140.-bounds.position.y,Color("071824fa"),Color("07182400"))
 for i in range(1,11):
  var p=PackedVector2Array()
  for j in 25:p.append(pos(segment(i,j/24.)))
  if i<=n:
   if i==n:
    var k=smoothstep(0.,1.,age-arrive_anim)
    if k<1.:
     p=p.slice(0,maxi(2,ceili(k*25)))
     draw_circle(p[-1],14.,GOLD,true,-1,true)
     draw_arc(p[-1],29.+k*18,0,TAU,45,Color(GOLD,1.-k),4.,true)
   draw_polyline(p,Color("0567a343"),55.,true)
   draw_polyline(p,Color("064d6a"),7.,true)
   draw_polyline(p,Color("90e3ff"),3.,true)
  else:
   draw_polyline(p,Color("2a1c0fae"),5.,true)
   for j in range(0,24,4):draw_line(p[j],p[j+2],GOLD if i==next else DIM,2.5,true)
   if i==next:
    var u=fposmod(age*.52,1.)
    var trip178=orders.record()
    if orders.phase()=="out":
     u=clampf((Time.get_unix_time_from_system()-trip178.depart)/(trip178.arrive-trip178.depart),0.,1.)
    var loc=pos(segment(i,1.-u if urgent else u))
    draw_circle(loc,8,Color("130f0cd9"),true,-1,true)
    draw_circle(loc,5,red if urgent else GOLD,true,-1,true)
 for j in 11:
  var p=pin(j)
  var key=j==n or j==next
  var b=j==0 or j==5 or j==10
  var w=77 if key or b else 46
  var q=Color("ffc15e") if j==0 else (blue if j<=n else red)
  if j==next:
   var beacon=p+Vector2(0,-64.)
   if rid==2 and j==7:beacon=p+Vector2(-51,-32)
   if rid==2 and j==8:beacon=p+Vector2(47,-34)
   draw_circle(beacon,14,Color("12202a"),true,-1,true)
   draw_arc(beacon,13.,0,TAU,30,GOLD,1.7,true)
   draw_colored_polygon(PackedVector2Array([beacon+Vector2(-8,-4),beacon+Vector2(8,-4),beacon+Vector2(0,6)]),GOLD)
  if key:
   draw_arc(p,48.+sin(age*3)*4.,0,TAU,54,q,2,true)
   draw_circle(p,46,Color(q,.17),true,-1,true)
  ellipse(p,w*.65,Color("121c20ae"))
  img(art[j],p.x,p.y-w*.21,w)
  flag(p+Vector2(-w*.38,-9),.74 if b or key else .55,0 if j==0 else (1 if j<=n else 2),j)
  if b or key:
   var dx=-114 if j in [5,6,7] else (109 if j in [2,9,10] else 0)
   if j==4:dx=-129
   if j==3:dx=121
   var pp=p+Vector2(dx,0 if dx!=0 else 26)
   if j==2:pp.y+=28
   if j==3:pp.y-=34
   if j==4:pp.y+=4
   if j==5:pp.y+=14
   if j==0:pp=p+Vector2(-107,6) if rid==1 else (p+Vector2(105,0) if rid==2 else p+Vector2(-103,9))
   if rid==1 and j==1:pp=p+Vector2(-112,-5)
   if rid==1 and j==2:pp=p+Vector2(114,-31)
   if rid==1 and j==4:pp=p+Vector2(103,6)
   if rid==1 and j==6:pp=p+Vector2(-103,9)
   if rid==2:
    if j in [1,2,3]:pp=p+Vector2(109,0)
    if j==4:pp=p+Vector2(99,0)
    if j==5:pp=p+Vector2(97,20)
    if j==6:pp=p+Vector2(113,-32)
    if j in [7,8,9]:pp=p+Vector2(-100,6)
    if j==10:pp=p+Vector2(109,29)
   plate(names[j],pp,j==next)
   if j in [5,10]:
    var badge=pp-Vector2(0,33)
    bevel(badge.x-49,badge.y-13,98,26,6,Color("301d1bf5"),Color("23171ced"),Color("be8f5e"))
    label("중간 보스" if j==5 else "최종 보스",badge+Vector2(0,6),17,GOLD)
  else:
   draw_circle(p+Vector2(0,7),12,Color("13222c"),true,-1,true)
   label(str(j),p+Vector2(0,13),17,q)
 label("해동여지도",Vector2(127,62),33)
 label(names[0]+" 원정",Vector2(289,60),21,GOLD)
 var area=["강변과 들녘","협곡과 고갯길","해안과 뱃길"][rid]
 label(area+"   ·   "+("다음 거점 "+names[next] if next>=0 else "10개 마을 통합"),Vector2(1210,58),20,GOLD,2)
 var x=804
 bevel(x,128,413,423,15,Color("163846fa"),Color("071925fd"),GOLD,1.7)
 bevel(x+7,135,399,409,10,Color.TRANSPARENT,Color.TRANSPARENT,Color("cfad6f66"))
 tx("마을 통합",x+34,184,22,GOLD)
 tx("%d / 10"%n,x+378,184,23,PAPER,1,2)
 for j in 10:
  box(x+34+j*35,205,29,8,blue if j<n else Color("496065"),Color.TRANSPARENT,2)
  if j in [4,9]:jewel(x+49+j*35,209,5,GOLD)
 if next>=0:
  var i=next
  var trip=orders.record()
  var mode=orders.phase()
  if mode in ["out","ready"]:i=int(trip.target)
  label(names[i],Vector2(841,277),29,PAPER,0)
  tx("권장 Lv.%d"%Camp.RECOMMEND[i],1184,276,20,GOLD,1,2)
  tx(orders.tips(i),842,311,18,DIM)
  line(840,327,1180,327,LINE)
  tx("보병 %d / 10"%orders.standby(),842,361,20,PAPER)
  tx("곡식 %d"%orders.model.state.grain,1184,361,20,PAPER,1,2)
  var message="정찰 중" if wait else ("방어 잔여" if d.armed else ("원정 진행" if mode!="idle" else "출정 준비"))
  var ink=red if urgent else (GOLD if wait else MINT174)
  tx(message,842,400,19,ink)
  if wait or d.armed:tx(time_text(wait if wait else left),1061,400,22,PAPER,1,2)
  if d.armed:button("repair","정비",1081,372,101,39,false,17)
  if mode=="ready":button("begin","교전 계속" if trip.has("tactics175") else "교전 시작",841,438,340,65,true,22)
  elif mode in ["out","back"]:
   var lead="출정 중" if mode=="out" else "귀환 중"
   var number=int(trip.get("size",0)) if mode=="out" else int(trip.left)
   label("%s   ·   %d명     %s"%[lead,number,time_text(int(trip.arrive)-stamp)],Vector2(1010,481),23,GOLD)
  elif orders.standby()<10:button("train","훈련소",841,438,340,65,true,22)
  elif wait:label("정찰이 끝나면 출정할 수 있어요",Vector2(1010,481),22,GOLD)
  else:
   button("start","출정하기",841,425,340,61,true,22)
   var cost=orders.rules.cost
   label("곡식 %d   ·   목재 %d   ·   석재 %d"%[cost.grain,cost.wood,cost.stone],Vector2(1010,523),18,DIM)
 else:
  img(art[0],x+207,300,146)
  label("모든 마을 통합",Vector2(x+207,438),36,GOLD)
  if orders.phase()=="back":
   label("귀환 중   ·   %d명     "%int(orders.record().left)+time_text(int(orders.record().arrive)-stamp),Vector2(x+207,493),23,GOLD)
  else:label("이웃 마을의 위협이 사라졌습니다",Vector2(x+207,493),22,PAPER)
 button("exit","지역 지도로",892,562,241,55,false,21)
 if flash>0.:bevel(x,128,413,423,15,Color.TRANSPARENT,Color.TRANSPARENT,Color(GOLD,flash),4)
 bevel(250,634,780,65,16,Color("183545f9"),Color("081924f9"),Color("c0965c"),1.5)
 label(note,Vector2(640,676),25,PAPER)
const MINT174=Color("91e8c6")
func band174(x,y,width,height,c,d):
 draw_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+width,y),Vector2(x+width,y+height),Vector2(x,y+height)]),PackedColorArray([c,c,d,d]))
