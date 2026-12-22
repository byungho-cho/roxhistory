extends Control
const St=preload("res://scripts/stone218/screen.gd")
const FACE=preload("res://assets/fonts/NanumBrushScript-Regular.ttf")
const IV=Color("fff4d3")
const AU=Color("ffda8d")
const ICE=Color("92ebe3")
const INK=Color("091627")
const HERO=Vector2(860,469)
const PANEL=Rect2(1080,125,528,696)
var host
var tick=0.
var paid=false
var note=""
var go
var back
var action=false
var base
var rise
var who
var slot
var hero_label
var manual_name
var spine
var glow
var stock
static func metric(stat,stats):
 if stat=="heal":return ["치유",HeroGrowth.gahui_heal(stats.hp,20)]
 if stat=="counter":return ["반격",stats.chain]
 return ["스킬",stats.skill]


const Manuals=preload("res://scripts/awakening87/manuals.gd")
const Sound=preload("res://scripts/awakening87/chants.gd")
const CENTER=Vector2(871,441)
const BURST=2.02
const RESULT=4.86
const EXIT=7.94
var spec
var rear
var track=0
var skip
var hud_elements=[]
var previous_alpha=[]
var resting=Vector2.ZERO
var disposed=false
var values
static var glow_tex
func _ready():
 size=Vector2(1670,941)
 mouse_filter=Control.MOUSE_FILTER_STOP
 slot=host.selected
 who=HeroGrowth.HEROES[slot]
 hero_label=host.DATA[slot][0]
 spec=Manuals.theme(Manuals.MEMBERS[who])
 glow=spec.tint
 manual_name=spec.name
 spine=spec.art
 stock=host.app.model.state.dungeon_books[manual_name]
 base=HeroGrowth.equipped(host.app.model.state,who,20)
 rise=HeroGrowth.preview_breakthrough(host.app.model.state,who)
 var m=metric(spec.stat,base)
 values=[["체력",base.hp,rise.hp],["공격",base.attack,rise.attack],[m[0],m[1],metric(spec.stat,rise)[1]]]
 resting=host.world_view.position
 rear=Node2D.new()
 host.active_scene.add_child(rear)
 host.active_scene.move_child(rear,host.active_foreground.get_index())
 rear.draw.connect(backdrop)
 if glow_tex==null:
  var grad=Gradient.new()
  grad.offsets=PackedFloat32Array([0.,.13,.36,.67,1.])
  grad.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.73),Color(1,1,1,.32),Color(1,1,1,.068),Color(1,1,1,0)])
  glow_tex=GradientTexture2D.new()
  glow_tex.gradient=grad
  glow_tex.width=192
  glow_tex.height=192
  glow_tex.fill=GradientTexture2D.FILL_RADIAL
  glow_tex.fill_from=Vector2(.5,.5)
  glow_tex.fill_to=Vector2(.5,1.)
 hud_elements=[host.skills,host.roster_frame,host.roster_scroll,host.growth_panel,host.hero_details,host.bag_button,host.debug_growth_reset,host.screen_title,host.back_button,host.previous,host.forward]
 for c in hud_elements:previous_alpha.append(c.modulate.a)
 for i in 3:
  var btn=St.StoneButton.new()
  add_child(btn)
  btn.position=[Vector2(1113,703),Vector2(1272,703),Vector2(1443,42)][i]
  btn.size=[Vector2(144,73),Vector2(303,73),Vector2(165,62)][i]
  btn.accessibility_name=["취소","비기 3권 사용","건너뛰기"][i]
  St.ink_button(btn)
  btn.draw.connect(button.bind(btn,i))
  match i:
   0:
    back=btn
    btn.pressed.connect(dismiss)
   1:
    go=btn
    btn.pressed.connect(accept)
   2:
    skip=btn
    skip.hide()
    btn.pressed.connect(dismiss)
 Sound.warm()
func button(btn,i):
 var r=Rect2(1,1,btn.size.x-2,btn.size.y-2)
 if i==1:
  St.bevel(btn,r,Color("d2904b") if btn.is_pressed() else Color("fff1b0"),Color("cd883a"),AU,10)
  St.bevel(btn,r.grow(-5),Color.TRANSPARENT,Color.TRANSPARENT,Color("90531b"),7)
  btn.draw_string(St.weight(btn,820),Vector2(0,46),"비기 3권 사용",HORIZONTAL_ALIGNMENT_CENTER,btn.size.x,27,Color("3b220e"))
 else:
  St.bevel(btn,r,Color("243443db"),Color("15212ec9"),Color("af986e"),10)
  St.word(btn,btn.accessibility_name,btn.size.x*.5,39 if i==2 else 46,21 if i==2 else 25,IV,138)
func dismiss():
 if disposed:return
 if not paid or tick>=RESULT:
  finish()
  return
 skip.hide()
 for c in get_children():
  if c is AudioStreamPlayer:c.stop()
 track=7
 tick=RESULT+.98
 action=true
 host.world_view.position=resting
 host.gear.cancel()
 host.play_hero_motion(false)
 tone(2,-12.,1.)
func veil(a):
 for i in hud_elements.size():
  if is_instance_valid(hud_elements[i]):hud_elements[i].modulate.a=previous_alpha[i]*(1.-a)
func finish():
 if disposed:return
 disposed=true
 veil(0.)
 host.world_view.position=resting
 host.stop_hold()
 host.break_page=null
 if is_instance_valid(rear):rear.queue_free()
 queue_free()
func _exit_tree():
 if not disposed and is_instance_valid(host) and is_instance_valid(host.world_view):
  veil(0.)
  host.world_view.position=resting
  if is_instance_valid(rear) and not rear.is_queued_for_deletion():rear.queue_free()
func accept():
 if paid or disposed or host.selected!=slot:return
 if not HeroGrowth.try_breakthrough(host.app.model,who):
  note="수량과 저장 상태를 확인하세요."
  return
 paid=true
 tick=0.
 go.hide()
 back.hide()
 host.stop_hold()
 host.refresh()
 sound(St.TURN70,-6.,.92)
 if host.app.reduced_ui_motion():dismiss()
func sound(res,amount,pitch):
 if host.app.audio.enabled and host.app.application_active:St.cue665(self,res,amount,pitch)
func tone(index,db,speed):sound(Sound.bank[index],db,speed)
func _process(dt):
 if disposed:return
 if not host.is_visible_in_tree():finish();return
 for c in get_children():
  if c is AudioStreamPlayer:c.stream_paused=not host.app.application_active
 if not host.app.application_active:return
 tick+=dt
 veil(opacity())
 if paid:
  skip.visible=tick>.31 and tick<RESULT
  if tick>1.74 and not action:
   host.play_hero_motion(true)
   action=true
  while track<7 and tick>=[.76,1.08,1.40,BURST,RESULT+.43,RESULT+.68,RESULT+.92][track]:
   if track<3:tone(0,-10.+track,[1.,1.25,1.5][track]*spec.pitch)
   elif track==3:
    tone(1,-3.,spec.pitch)
    sound(St.OBTAIN70,-9.,spec.pitch)
   else:tone(2,-17.,[.75,1.,1.25][track-4])
   track+=1
  var elapsed=tick-BURST
  if elapsed>=0 and elapsed<.23 and not host.app.reduced_ui_motion():
   host.world_view.position=resting+Vector2(2.6*sin(elapsed*91),4.7*cos(elapsed*71))*pow(1.-elapsed/.23,2)
  else:host.world_view.position=resting
  if tick>=EXIT:finish();return
 else:
  go.modulate.a=opacity()
  back.modulate.a=opacity()
 rear.queue_redraw()
 queue_redraw()
func opacity():
 return (1.-smoothstep(EXIT-.38,EXIT-.02,tick)) if paid else smoothstep(0,.19,tick)
func haze(b,p,r,c,a,squash=1.):
 if a<=.004 or r<.5:return
 var s=Vector2(r,r*squash)
 b.draw_texture_rect(glow_tex,Rect2(p-s,2*s),false,Color(c,a))
func spark(b,p,r,c,a):
 if a<.02 or r<.6:return
 haze(b,p,3.1*r,c,.60*a)
 b.draw_line(p-Vector2(r,0),p+Vector2(r,0),Color(c,.81*a),1.25,true)
 b.draw_line(p-Vector2(0,r*1.36),p+Vector2(0,r*1.36),Color(c,.81*a),1.2,true)
 if r>2.:St.kite(b,p,r*.39,Color(IV,a))
func orbit(b,p,r,a,s,sy=1.):
 var pts=PackedVector2Array()
 for i in 101:pts.append(p+Vector2.from_angle(TAU*i/100.)*r*Vector2(1,sy))
 b.draw_polyline(pts,Color(s,a),1.7,true)
func halo(b,p,r,a,speed):
 if a<=.01:return
 for j in 3:b.draw_arc(p,r-j*10.,0,TAU,160,Color(AU if j!=1 else glow,[.65,.42,.34][j]*a),1.35,true)
 for j in 48:
  var d=Vector2.from_angle(j*TAU/48.+speed)
  var q=p+d*(r-10.)
  if j%6==0:
   spark(b,q,9,AU,a)
  else:b.draw_line(q-d*4,q+d*5,Color(AU,.64*a),1.6,true)
func backdrop():
 var b=rear
 var t=tick if paid else 0.
 var a=opacity()
 var p=CENTER
 var v=smoothstep(.05,.5,t)*(1.-smoothstep(RESULT-.48,RESULT+.06,t))
 var flash=smoothstep(BURST-.04,BURST+.06,t)*(1.-smoothstep(BURST+.06,BURST+.87,t))
 var charge=smoothstep(.45,1.76,t)*(1.-smoothstep(1.76,BURST,t))
 b.draw_rect(Rect2(-1660,-1040,5000,3000),Color("061120",(.41+.41*v+.13*charge)*a))
 haze(b,p,790,glow,.16*a+.12*v)
 haze(b,p,458,glow,.36*a+flash*.55)
 var k=smoothstep(1.69,1.96,t)
 var active=1.-smoothstep(RESULT-.7,RESULT+.1,t)
 var r=304.-71.*k+109.*smoothstep(2.,2.28,t)+32.*flash
 halo(b,p,r,a*(.48+.52*v),t*.21)
 if v<.001:return
 for i in 27:
  var angle=i*2.3999+.056*t
  var u=Vector2.from_angle(angle)
  var reach=221.+(i%8)*29.+flash*(136.+(i%3)*67.)
  var radius=9.+i%5*3.+flash*(18.+i%4*8.)
  var q=p+u*reach*.80
  b.draw_set_transform(q,angle,Vector2.ONE)
  var intensity=.11+.046*sin(i*4.+t*2.6)+flash*.37
  haze(b,Vector2.ZERO,reach*.96,glow if i%4 else AU,v*intensity,radius/reach)
 b.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
 if t>BURST:
  var wave=smoothstep(BURST,BURST+.65,t)
  b.draw_arc(p,97+wave*578,0,TAU,150,Color(IV,.7*(1.-wave)),3.,true)
  draw_motif(b,v,flash,t)
 for i in 68:
  var d=Vector2.from_angle(i*2.39996+t*.08)
  var u=fposmod(i*.783+t*(.18+i%4*.05),1.)
  var q=p+d*(136.+(1.-u if t<BURST else u)*402.+flash*77)
  var w=sin(PI*u)*v
  if i%6==0:spark(b,q,3.+i%9,AU,w)
  else:b.draw_line(q,q+d*(3.+flash*36),Color(IV if i%2 else glow,.84*w),1.3+i%2,true)
 for i in 3:
  var foot=Vector2(875,718)
  haze(b,foot,231+flash*91,glow,.26*v,.17)
  orbit(b,foot,151+34*i+flash*98,(.56 if i!=1 else .95)*v,AU if i!=1 else glow,.201)
func draw_motif(b,a,f,t):
 var p=CENTER
 var main=Color(glow,a*.94)
 var g=Color(AU,a*.96)
 var r=288.+f*26.
 for j in 2:
  var sx=1.-2.*j
  var theta=PI*j
  match spec.shape:
   "blade":
    for i in 3:
     var rot=theta-.43+i*.28+(t-2.)*.65
     var rad=r-29.+i*29.
     var pts=PackedVector2Array()
     for n in 35:
      var k=n/34.
      var d=Vector2.from_angle(rot+k*1.91)
      var u=p+d*rad
      var w=sin(k*PI)*(.71+i*.38)*a
      haze(b,u,25.,glow,.12*w)
      pts.append(u)
     b.draw_polyline(pts,g if i==1 else main,1.25+i*.53,true)
     spark(b,pts[34],10,IV,a)
    if spec.flourish=="plume":
     for i in 6:
      var m=p+Vector2(sx*(146+13*i),-46.+i*32.)
      var q=m+Vector2(sx*(208.-i*18.),-148.+12.*i-18.*sin(t*3.))
      b.draw_polygon([m,m.lerp(q,.48)+Vector2(0,7),q,m.lerp(q,.61)+Vector2(0,29),m+Vector2(0,14)],[Color(AU,.08*a),Color(AU,.32*a),main,Color(AU,.44*a),Color(AU,0.)])
   "guard":
    for i in 5:
     var u=theta+(i-2)*.382
     var d=Vector2.from_angle(u)
     var v=d.orthogonal()
     var q=p+d*(r-16.+6.*cos(3*t+i))
     var shield=PackedVector2Array([q-v*40-d*21,q-v*39+d*7,q+d*28,q+v*39+d*7,q+v*40-d*21,q-d*34,q-v*40-d*21])
     b.draw_polygon(shield.slice(0,6),[Color(glow,.14*a)])
     b.draw_polyline(shield,g,2.,true)
     b.draw_polyline([q-v*25-d*7,q+d*9,q+v*25-d*7],main,3.,true)
     spark(b,q-d*11,9,AU,a)
   "lotus":
    for i in 6:
     var d=Vector2.from_angle(theta+TAU*i/12.+.08*t)
     var q=p+d*146.
     var v=d.orthogonal()*69.
     var tip=p+d*(r+17.*cos(t*3.))
     haze(b,tip,72.,glow,.3*a)
     for h in [-1.,1.]:
      var pts=PackedVector2Array()
      for n in 23:pts.append(q.bezier_interpolate(q.lerp(tip,.36)+h*v*.73,q.lerp(tip,.72)+v*h*.58,tip,n/22.))
      b.draw_polyline(pts,main,2.,true)
     spark(b,tip,9,IV,a)
    for i in 15:
     var u=fposmod(i*.28+t*.36,1.)
     var m=p+Vector2(sx*(155+sin(i*7.+t)*95),280-u*520)
     b.draw_arc(m,3.+i%6,0,TAU,20,Color(glow,sin(PI*u)*a*.87),1.55,true)
   "spell":
    for i in 3:
     var u=theta+(i-1)*.53
     var q=p+Vector2.from_angle(u)*(r-24.)
     var rot=t*(.63 if i!=1 else -.5)
     haze(b,q,79,glow,a*.4)
     for k in 2:b.draw_arc(q,57.-k*11,rot+k*PI*.25,TAU+rot+k*PI*.25,5,g if k else main,2.45,true)
     b.draw_arc(q,30,0,TAU,36,main,1.6,true)
     spark(b,q,19,AU,a)
func book(p,sz,op,alpha):
 var c=Color(1,1,1,alpha)
 var w=sz*.46
 var h=sz*.5

 if op<.98:
  var vertices=PackedVector2Array()
  var uv=PackedVector2Array()
  var cover=PackedVector2Array([Vector2(5,235),Vector2(32,81),Vector2(41,58),Vector2(50,55),Vector2(168,52),Vector2(183,71),Vector2(159,246),Vector2(154,255),Vector2(17,251)])
  for v in cover:
   uv.append(Vector2((spine+v.x/184.)/5.,v.y/306.))
   vertices.append(p+Vector2((v.x-92.)/184.*sz*(1.-op*.72),(v.y-153.)/206.*sz))
  draw_polygon(vertices,[Color(c,alpha*(1.-op))],uv,St.BOOKS)
 if op<.02:return
 var v=alpha*op
 for j in [-1,1]:
  var q=p+Vector2(0,h*.04)
  var d=Vector2(j*w*(.11+1.31*op),0)
  var up=Vector2(0,-h*.82)
  for k in 3:
   var side=d*(1.-k*.06)
   var offset=Vector2(0,6.-k*4.)
   var pts=[q+up+offset,q+up*1.19+side*.44+offset,q+up*1.14+side+offset,q-up*.91+side+offset,q-up*.89+side*.5+offset,q-up+offset]
   var col=[Color("553420"),Color("dc8c39"),Color("ffefb9")][k]
   if k==2:
    var paper=Color("fff2c8",v)
    var fold=Color("bb8144",v)
    draw_polygon(pts,[fold,paper,Color(col,v),Color("deb068",v),paper,fold])
   else:draw_polygon(pts,[Color(col,v)])
  for l in 7:
   var u=q+up*(.76-l*.217)
   for n in 4:
    var segment=d*.16
    var start=u+d*.13+segment*n+up*(.137*sin(n*.78))
    if n<3 or l%2:draw_line(start,start+segment*.71+up*(.11*cos(n*.72)),Color("7e3f17",v*.78),1.7,true)
  haze(self,q,sz*.82,AU,.31*v)
 if op>.11 and op<.98:
  var x=w*cos(PI*op)
  if abs(x)>2:
   var v0=Vector2(x,-sz*.18*sin(PI*op))
   var l=Vector2(0,h*.83)
   draw_polygon([p-l,p+v0-l,p+v0+l,p+l],[Color("bd814a",v),Color("fff6d3",v),Color("f3c484",v),Color("bc8442",v)])
 draw_line(p+Vector2(0,-h),p+Vector2(0,h*.88),Color(IV,v),2.,true)
func stream(i,t):
 var from=Vector2(1202+142*i,340)
 var to=Vector2(871,486)
 var anchor=[Vector2(488,349),Vector2(776,107),Vector2(1244,378)][i]
 var u=smoothstep(.0+i*.06,.50+i*.063,t)
 var p=from.lerp(anchor,u)-Vector2(0,sin(u*PI)*[303,78,22][i])
 var k=t-i*.32
 var op=smoothstep(.39,.72,k)
 var alpha=1.-smoothstep(.72,1.03,k)
 if alpha>0:
  haze(self,p,154,glow,.77*u*alpha)
  book(p,98.+32*u,op,alpha)
 if k<.57 or k>1.31:return
 var control=p.lerp(to,.45)+[Vector2(-82,210),Vector2(233,-53),Vector2(73,220)][i]
 var d1=p.lerp(control,.84)
 var d2=control.lerp(to,.32)
 for j in 32:
  var x=(k-.61-j*.007)/.46
  if x<=0. or x>=1.:continue
  var q=p.bezier_interpolate(d1,d2,to,x)
  var c=Color(AU if j%3==1 else glow,1.-j/32.)
  haze(self,q,54-j*.59,c,.26*c.a)
  draw_circle(q,6.8*(1.-j/33.),Color(IV,c.a),true,-1,true)
  if j%4==0:
   var z=q+Vector2.from_angle(j*1.84+i)*(9.+j*.71)
   spark(self,z,6.,IV,c.a)
   if j%8==0:
    draw_string(St.weight(self,740),z+Vector2(6,-9),manual_name[(i+j/8)%2],0,-1,18,c)

func words(txt,x,y,font,c,width=480):
 St.word(self,txt,x,y,font,c,width,true)
func lock_icon(p,u):
 var w=1.-smoothstep(.41,.55,u)
 if w<.001:return
 var h=smoothstep(.18,.48,u)
 draw_arc(p+Vector2(0,-8-h*17),13,PI,TAU,32,Color(AU,w),4.,true)
 draw_line(p+Vector2(-13,-8-h*17),p+Vector2(-13,-5),Color(AU,w),3.6,true)
 for j in 9:
  var d=Vector2.from_angle(j*2.4)
  var v=p+d*h*57.
  if h>.01:draw_line(v,v+d*(4+j%5),Color(AU,w*h),2.,true)
 St.bevel(self,Rect2(p.x-18,p.y-8,36,27),Color(AU,w),Color("bc7033",w),Color(IV,w),4)
 draw_circle(p+Vector2(0,3),4,Color(INK,w))
func panel(alpha,sec):
 if alpha<.01:return
 var x=1344
 var g=Color(AU,alpha)
 var white=Color(IV,alpha)
 var label=Color("c9d5dd",alpha)
 var c=Color(glow,alpha)
 var blue=Color(ICE,alpha)
 var d=Rect2(1080,96,528,744)
 St.bevel(self,d.grow(4),Color("030819",alpha*.84),Color("161826",alpha*.78),Color(AU,alpha*.6),29)
 St.bevel(self,d,Color("1b303d",alpha),Color("060f1d",alpha),Color(AU,alpha*.91),26)
 St.bevel(self,d.grow(-10),Color.TRANSPARENT,Color.TRANSPARENT,Color(AU,alpha*.33),20)
 haze(self,Vector2(x,272),250,glow,.14*alpha,.82)
 for j in [-1,1]:
  for k in [-1,1]:
   var p=Vector2(x+j*242,468+k*343)
   spark(self,p,8,AU,alpha)
   draw_line(p-Vector2(j*10,0),p-Vector2(j*59,0),g,1.42,true)
   draw_line(p-Vector2(0,k*8),p-Vector2(0,k*41),g,1.42,true)
  draw_line(Vector2(x+j*112,157),Vector2(x+j*197,157),Color(AU,.42*alpha),1.6,true)
  St.kite(self,Vector2(x+j*112,157),3.8,g)
 words(hero_label+"   ·   첫 돌파",x,166,24,g)
 words("돌파 완료" if paid else manual_name+"의 경지",x,232,47,white)
 if not paid:
  for i in 3:
   var point=Vector2(1202+142*i,337+4*sin(2.2*tick+i))
   haze(self,point,90,AU,.29*alpha)
   book(point,108.,0.,alpha)
  words("%s 비기   %d권 보유"%[manual_name,stock],x,439,24,g)
  draw_line(Vector2(1139,463),Vector2(1549,463),Color(AU,.42*alpha),1.25,true)
  words("레벨 상한",1199,513,23,label,126)
  words("20",1326,513,27,white)
  words("→",1408,513,23,g)
  words("30",1512,513,28,blue)
 else:
  var phase=smoothstep(.26,.59,sec)
  var burst=sin(phase*PI)
  var p=Vector2(x,321)
  haze(self,p,161,glow,.42*alpha)
  halo(self,p,72+burst*16,alpha,tick*.38)
  if alpha>.94:lock_icon(p,sec)
  for i in 16:
   var m=p+Vector2.from_angle(i*2.399)*(26.+phase*(58+9*(i%5)))
   spark(self,m,6,AU,burst)
  words("30",x,339,53,Color(IV,phase*alpha))
  words("성장 상한      Lv.20   →   Lv.30",x,433,25,Color(AU,alpha*phase))
  words("기본 능력치   +8%",x,491,29,blue)
  draw_line(Vector2(1139,510),Vector2(1549,510),Color(AU,.42*alpha),1.25,true)
 for j in 3:
  var row=values[j]
  var u=smoothstep(.46+j*.207,.83+j*.207,sec) if paid else 1.
  var y=558+j*50
  var z=int(round(lerpf(row[1],row[2],u)))
  words(row[0],1196,y,23,label,105)
  words(str(row[1]),1313,y,24,white,101)
  words("→",1381,y,21,g)
  words(str(z),1442,y,26,blue,86)
  words("+%d"%(row[2]-row[1]),1532,y,19,Color(AU,alpha*u),77)
  if paid:haze(self,Vector2(1457,y-11),89,glow,.4*sin(u*PI),.38)
 if paid:
  words("%s 비기   %d권 → %d권"%[manual_name,stock,stock-Manuals.COST],x,734,24,g)
  words("현재 레벨은 Lv.20으로 유지됩니다",x,783,22,label)
 elif note!="":words(note,x,810,18,g)
func caption(t):
 var w=smoothstep(.05,.31,t)*(1.-smoothstep(2.32,2.65,t))
 if w<.005:return
 var p=Vector2(864,824)
 haze(self,p,1000,INK,w,.16)
 haze(self,p,760,INK,w*.94,.18)
 var title="한계돌파"
 for i in 4:
  var u=smoothstep(.03+.066*i,.25+.066*i,t)
  if u<=.01:continue
  var x=864.+(i-1.5)*103+(8 if i>1 else -8)
  var y=825+round(11.*(1.-u))
  var pos=Vector2(x,y)
  var sz=roundi(116.+31*(1.-u))
  draw_string_outline(FACE,pos-Vector2(95,-3),title[i],HORIZONTAL_ALIGNMENT_CENTER,190,sz,7,Color(INK,w*u))
  draw_string(FACE,pos-Vector2(95,0),title[i],HORIZONTAL_ALIGNMENT_CENTER,190,sz,Color(AU,w*u))
  spark(self,pos-Vector2(13,43),23.,IV,1.-u)
 for sign_i in [-1,1]:
  draw_line(Vector2(864+sign_i*160,888),Vector2(864+sign_i*340,888),Color(AU,w*.67),1.65,true)
  spark(self,Vector2(864+sign_i*160,888),8.,AU,w)
 words(hero_label+"   ·   "+manual_name+"의 경지",864,899,28,Color(IV,w),292)
func _draw():
 var a=opacity()
 if not paid:
  panel(a,0.)
  return
 var t=tick
 if t<2.:
  for i in 3:stream(i,t)
 var p=Vector2(877,480)
 var u=smoothstep(.93,1.78,t)*(1.-smoothstep(1.8,2.,t))
 if u>.005:
  haze(self,p,116*u,glow,.87*u)
  spark(self,p,46.*u,IV,u)
  draw_arc(p,21+107*(1.-u),0,TAU,90,Color(AU,u),2.,true)
 if t>=BURST:
  var wave=smoothstep(BURST,BURST+.48,t)
  var flash=1.-wave
  if flash>0.:
   haze(self,p,590,IV,flash*.47,.134)
   haze(self,p,267,glow,flash*.47)
   draw_arc(p,45.+wave*622,0,TAU,160,Color(AU,flash*.7),3.,true)
  var v=1.-smoothstep(4.19,4.84,t)
  if v>0:
   for n in 22:
    var k=fposmod(t*.44+n*.735,1.)
    var q=p+Vector2((-1 if n%2 else 1)*(140.+sin(n*2.33+t)*174.),265.-k*411)
    spark(self,q,4+n%6,glow,sin(k*PI)*v)
  caption(t-BURST)
 if t>RESULT:panel(a*smoothstep(RESULT,RESULT+.22,t),t-RESULT)
