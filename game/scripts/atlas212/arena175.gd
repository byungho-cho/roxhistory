extends "res://scripts/atlas212/theme.gd"
const F=preload("res://scripts/atlas212/leader_frames.json")
const PRE=preload("res://era_art/pre.png")
const HAN2=preload("res://assets/ui/hunt-integrated-00117/han_normal_v3_chest.png")
const SK=preload("res://assets/ui/hunt-integrated-00117/han-ultimate.png")
const BOSS=preload("res://assets/ui/chapters541/Chief.png")
const TOWN=preload("res://scripts/atlas212/settlement.png")
const DO=preload("res://assets/fonts/DoHyeon-Regular.ttf")
const BR=preload("res://assets/fonts/NanumBrushScript-Regular.ttf")
const SKY=preload("res://assets/ui/hero-level-up/background-landscape-reconstructed.png")
const HORN=preload("res://assets/ui/hunt-result/icon-horn.png")
const LANCE=preload("res://assets/ui/hunting-match/png/power/stone-spear.png")
const MINT=Color("9cebdd")
const CY=Color("49d9fc")
const PINK=Color("ff8666")
const DARK=Color("071722")
const ROUTE_BACK=preload("res://scripts/atlas212/hae_route.res")
const Camp=preload("res://scripts/atlas212/campaign176.gd")
const Post5=preload("res://scripts/atlas212/post176_1.res")
const Post10=preload("res://scripts/atlas212/post176_2.res")
var cues=0
var detail=""
var caption176=""
const PostA=preload("res://scripts/atlas212/post176_0.res")
const Rock=preload("res://assets/environment/rock-v018.png")
const Flotilla=preload("res://scripts/atlas212/towns178_2.res")
const Jetty=preload("res://scripts/atlas212/towns178_0.res")
const Tower=preload("res://scripts/atlas212/towns178_1.res")
const Cliff=preload("res://scripts/atlas212/details178_1.res")
const Willow=preload("res://scripts/atlas212/details178_0.res")
const Pine=preload("res://scripts/atlas212/details178_2.res")
var ground
var units=[]
var w
var phase="hand"
var clock=0.
var elapsed=0.
var beat=0.
var hit=-5.
var showcast=false
var place=""
var finger=-99
var picked=""
var event=""
var state
const Impact=preload("res://scripts/atlas212/impact179.gd")
var fx179=Impact.new()
var finish179=false
var struck179=1
func _ready():
 fx179.setup(self)
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 ground=load("res://scripts/atlas212/ground175.res")
 for j in 2:units.append(load("res://scripts/atlas212/leader_%d.res"%j))
func sound(k,_level=-11.):
 if k in ["turn","paper"]:
  var fx=AudioStreamPlayer.new()
  fx.bus=&"SFX"
  fx.stream=preload("res://scripts/stone218/paper665.res") if k=="paper" else preload("res://scripts/stone218/turn665.res")
  fx.volume_db=_level
  add_child(fx)
  fx.finished.connect(fx.queue_free)
  fx.play()
  return
 get_parent().app.audio.cue("field_"+("troops" if k=="formation" else k))
func say(text,x,y,size=24,col=PAPER,font=DO,stroke=4):
 var q=Vector2(x-font.get_string_size(text,0,-1,size).x*.5,y).round()
 if stroke>0:draw_string_outline(font,q,text,0,-1,size,stroke,Color("08111ac4"))
 draw_string(font,q,text,0,-1,size,col)
func band(x,y,width,height,c,d):
 draw_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+width,y),Vector2(x+width,y+height),Vector2(x,y+height)]),PackedColorArray([c,c,d,d]))
func hem(p,r,c):
 draw_circle(p,r+3,Color("251807"),true,-1,true)
 draw_circle(p,r+2,c,true,-1,true)
 draw_circle(p,r,Color("0c1e29"),true,-1,true)
func crest(tex,p,r,c):
 hem(p,r,c)
 img(tex,p.x,p.y,r*1.85)
 draw_arc(p,r,0,TAU,52,c,1.5,true)
func ribbon(title,y,a=GOLD):
 var half=DO.get_string_size(title,0,-1,30).x*.5+28
 for d in [-1,1]:
  line(640+d*half,y-11,640+d*(half+114),y-11,a,1)
  jewel(640+d*half,y-11,4,a)
 say(title,640,y,30,PAPER)
func reset(v,title):
 w=v
 minimal=get_parent().app.reduced_ui_motion()
 state=w.s
 place=title
 var i=state.site
 if state.has("rid"):
  var name178=Camp.HOMES[state.rid]+" 원정"
  caption176=name178+"   ·   "+("중간 보스" if i==5 else ("최종 보스" if i==10 else "일반 거점"))+"   ·   %02d / 10"%i
  detail=w.q.tips(i)
  ground=load("res://scripts/atlas212/"+Camp.IDS[state.land]+"178.res")
 else:
  caption176="마을 출정"
  detail="마을 수비대"
 match state.mode:
  "reveal":
   picked=state.hand[state.slot]
   go("pick")
  "hand":go("trap" if state.loss>0 else "hand")
  "finish":go("result")
  _:go(state.mode)
func leave():
 get_parent().end_tactics()
func failed():
 get_parent().app.toast("전투를 저장하지 못했습니다. 교전 시작을 다시 눌러 주세요.")
 leave()
func go(k):
 if k=="duel_end":
  guard_time=elapsed
  if state.parry:fx179.start(clock,"guard",Vector2(640,320),false)
 phase=k
 elapsed=0.
 pressed=""
 buttons.clear()
 if k=="result":
  if not w.settle(Time.get_unix_time_from_system()):failed();return
  sound("oath" if w.s.outcome!="loss" and not state.get("invalidated",false) else "break")
 if k in ["aid","trap"]:sound("call")
 if k in ["hand","pick"]:cues=0
 if k=="line" and not showcast:sound("boots",-15)
 if k=="duel":sound("bind")
 if k=="prompt":sound("formation")
 queue_redraw()
func act(k):
 if phase=="result" and k=="done":leave();return
 if phase=="hand" and k in ["seal0","seal1","seal2"]:
  if not w.pick_slot(int(k.right(1))):failed();return
  picked=state.hand[state.slot]
  sound("paper",-10.)
  go("pick")
 elif phase=="aid" and w.counter(k):
  sound("rally")
  go("reinforce")
 elif phase=="duel" and k=="guard":
  if not w.parry(elapsed/2.35):failed();return
  sound("break" if state.parry else "clash_b")
  go("duel_end")
 elif phase=="line" and k=="skill" and w.skill():
  paused_frame=swing(state.turn-1+beat/.64)
  showcast=true
  sound("rally_b")
  go("cast")
 elif k!="":failed()
func pointer(e):
 if not (e is InputEventScreenTouch or e is InputEventMouseButton) or e.device==InputEvent.DEVICE_ID_EMULATION:return
 if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
 var idx=e.index if e is InputEventScreenTouch else -1
 var p=to_local(e.position)
 var k=""
 for id in buttons:
  if buttons[id].has_point(p):k=id
 if e.pressed:
  if finger!=-99:return
  finger=idx
  pressed=k
  if k=="guard":act(k)
 elif idx==finger:
  finger=-99
  if k!="" and k==pressed and not e.canceled:act(k)
  pressed=""
func _process(dt):
 if not is_visible_in_tree() or w==null:return
 var app=get_parent().app
 if not app.application_active or app.modal:
  pressed=""
  finger=-99
  return
 elapsed+=dt
 clock+=dt
 if phase=="hand" and cues<3 and elapsed>=cues*.095:
  sound("paper",-12.)
  cues+=1
 if phase=="pick" and cues<3 and elapsed>=[.62,2.,2.1][cues]:
  sound("turn",-7. if cues==0 else -15.)
  cues+=1
 if phase=="trap" and elapsed>2.7:go("hand")
 elif phase=="pick" and elapsed>=4.16:
  if not w.apply_pick():failed();return
  if state.mode=="duel":go("duel")
  elif state.mode=="finish":go("result")
  else:go("prompt")
 elif phase=="duel" and elapsed>2.35:
  if not w.parry(1.):failed();return
  go("duel_end")
 elif phase=="duel_end" and elapsed>1.7:go("line")
 elif phase=="prompt" and elapsed>1.65:go("line")
 elif phase=="reinforce" and elapsed>1.75:go("line")
 elif phase=="cast" and elapsed>1.25:
  beat=.27
  go("line")
 elif phase=="line":
  beat+=dt
  if beat>=.64:
   beat-=.64
   var strong=showcast
   showcast=false
   var prior_life=state.life
   if not w.exchange():failed();return
   struck179=1 if strong or state.life>=prior_life or state.last_hit>maxi(0,state.last_loss) else (0 if state.last_loss>state.last_hit else state.turn%2)
   finish179=state.mode=="finish" and state.outcome=="victory" and state.foes==0
   on_contact(strong)
   if finish179 or strong or (state.mode=="finish" and state.outcome=="victory"):
    fx179.start(clock,"finish" if finish179 else "rush",clash_point,finish179 or state.mode=="finish")
   hit=clock
   sound("break" if finish179 or strong or state.turn%4==0 else ("clash" if state.turn%2 else "clash_b"),-12.)
   if state.mode=="aid":go("warning")
   if state.mode=="finish":go("fall")
 elif phase=="warning" and elapsed>.8:go("aid")
 elif phase=="fall" and elapsed>.87:go("result")
 queue_redraw()
const Rules=preload("res://scripts/atlas212/tactics175.gd")
const WOODS=preload("res://assets/ui/forest-selection-preview/forest.webp")
const BANK=preload("res://assets/ui/forest-selection-preview/Ch05.png")
const BOW=preload("res://assets/ui/s40000/hunt-bow-stone-v001.png")
const SHACK=preload("res://scripts/dawn210/art/outpost.png")
const STORE=preload("res://scripts/dawn210/art/granary.png")
const FLAME=preload("res://assets/ui/hunt-integrated-00117/bau-ultimate.png")
const URAM=preload("res://assets/ui/hunt-integrated-00117/uram_normal_v3_chest.png")
const SAE=preload("res://assets/ui/hunt-integrated-00117/saebom_normal_v3_chest.png")
const GAH=preload("res://assets/ui/hunt-integrated-00117/gahui_normal_v3_chest.png")
const AXE=preload("res://assets/ui/s40000/craft-axe-v001.png")
const SIGN=preload("res://assets/ui/hunt-integrated-00117/saebom-general.png")
func scene_slice(tex,r,col):
 var sw=tex.get_height()*r.size.x/r.size.y
 draw_texture_rect_region(tex,r,Rect2((tex.get_width()-sw)*.5,0,sw,tex.get_height()),col)
func art175(k,r,c):
 if state.has("rid") and ((state.rid==1 and k in ["volley","trap"]) or (state.rid==2 and k in ["raid","siege"])):
  scene_slice(WOODS if state.rid==1 else BANK,r,Color("dce1ee") if state.rid==1 else Color("738fc4"))
  img({"volley":Tower,"trap":AXE,"raid":Flotilla,"siege":Jetty}[k],0,108,175)
  return
 var tone=Color("8b8baf") if k in ["scout","raid","trap"] else (Color("ef8552") if k in ["fire","last","duel"] else Color("cfdbda"))
 scene_slice(WOODS if k in ["trap","raid","medic","fire"] else (BANK if k in ["scout","siege","horn","volley"] else SKY),r,tone)
 if k=="peace":
  draw_texture_rect_region(PRE,r,Rect2(Vector2.ZERO,Vector2(PRE.get_width(),PRE.get_height()*.51)))
  return
 for j in range(9,0,-1):draw_circle(Vector2(0,106),j*10,Color(c,.042),true,-1,true)
 for j in 15:
  var a=j*2.4+clock*.13
  draw_line(Vector2(34,0).rotated(a)+Vector2(0,108),Vector2(85,0).rotated(a)+Vector2(0,108),Color(c,.16),2,true)
 match k:
  "raid":img(HAN2,0,113,199)
  "duel":img(BOSS,0,113,198)
  "volley":img(BOW,0,109,164)
  "scout":img(SAE,0,113,197)
  "medic":img(GAH,0,110,196)
  "shield":img(URAM,-6,110,192);img(SHIELD,65,143,118)
  "siege":img(STORE,0,122,201)
  "trap":img(SHACK,0,112,166)
  "horn":img(HORN,0,108,165)
  "last":img(AXE,0,111,167)
  "fire":img(FLAME,0,111,180)
 for j in 18:
  var h=Vector2(sin(j*31.16+clock*.2)*112.,177.-fposmod(j*7.7+18*clock,135.))
  draw_circle(h,1.+(j%3)*.43,Color(c,.6),true,-1,true)
func card(k,org,sz,angle,a,high):
 var title=a[0]
 var tag=a[1]
 var summary=a[2]
 var n=a[3]
 var c=Color(a[5])
 draw_set_transform(org,angle,sz)
 bevel(-143,6,286,399,19,Color("0d0f15ca"),Color("080813bc"),Color("120f0b5e"),4.)
 bevel(-141,-2,282,395,17,c.lightened(.25),Color("6c481e"),Color("402a15"),2)
 bevel(-137,2,274,387,14,Color("1c3544"),Color("091924"),Color("fff1b9") if high else GOLD,1.4)
 var r=Rect2(-131,10,262,199)
 art175(k,r,c)
 band(-131,115,262,106,Color("10223400"),Color("102332"))
 band(-131,9,262,56,Color("08121ab9"),Color("08121a00"))
 bevel(-125,17,70,30,5,Color("15232dfb"),Color("0d1c27"),c)
 say(tag,-90,39,18,c)
 say(title,0,240,38,PAPER)
 line(-110,257,-10,257,c)
 line(10,257,110,257,c)
 jewel(0,257,5,c)
 say(summary,0,292,22,c)
 say(n,0,324,19,DIM)
 bevel(-116,343,232,34,6,Color(c,.21),Color(c,.05),Color(c,.53))
 say(a[4],0,367,19,c)
 if high:
  for j in 12:
   var f=fposmod(j*.33+elapsed,1.)
   var at=Vector2(139.*(-1 if j%2 else 1),398.-397.*f)
   draw_circle(at,3.,Color(c,.65),true,-1,true)
 if high:
  var halo=.5 if minimal else .5+.5*cos(elapsed*4.)
  bevel(-147,-8,294,407,22,Color.TRANSPARENT,Color.TRANSPARENT,Color(GOLD,.14+halo*.15),6)
  bevel(-144,-5,288,401,20,Color("fff7bc0a"),Color("ffb7000a"),Color("ffe693"),3)
  bevel(34,17,91,30,5,Color("ffdf91"),Color("d79a45"),Color("ffebac"))
  say("선택",79,39,19,Color("39210f"),DO,0)
 draw_set_transform(Vector2.ZERO)
func sealed(i,hot,side):
 var t=elapsed
 var open=phase=="pick"
 var appear=1. if open else smoothstep(.095*i,.095*i+.38,t)
 var move=smoothstep(.035,.495,t) if open else 0.
 var turn=0.
 if open:
  var lag=0. if hot else (1.39 if side==0 else 1.48)
  turn=smoothstep(.61+lag,(1.17 if hot else 1.04)+lag,t)
 var lift=sin(PI*move)
 var x=lerpf(320.+i*320.,640. if hot else (318. if side==0 else 962.),move)+(1-i)*112*(1.-appear)
 var y=169.+(1.-appear)*36.+(-16.*move-16.*lift if hot else 13.*move+16.*lift)
 var btn="seal"+str(i)
 var down=pressed==btn and not open
 if not open:
  y+=sin(clock*2.2+.28*i)*1.9+(4. if down else 0.)
  if t>=.58:buttons[btn]=Rect2(x-141,y,282,393)
 var zoom=(.89+.11*appear)*(1.+.065*move+.035*lift if hot else 1.-.118*move-.10*lift)
 if down:zoom*=.97
 var sx=maxf(.014,absf(cos(turn*PI)))
 var angle=(i-1)*(.067*(1.-appear)+(.05 if hot else -.025)*lift)
 if hot:
  for j in range(7,0,-1):
   var r=41+j*16
   draw_circle(Vector2(x,y+194),r*1.68,Color(GOLD,.029*move*(1.-turn)),true,-1,true)
 var sz=Vector2(zoom*sx,zoom)
 var org=Vector2(x,y+196)-Vector2(0.,196.*zoom).rotated(angle)
 if turn<.5:
  draw_set_transform(org,angle,sz)
  bevel(-143,6,286,399,16,Color("01071399"),Color("000000a8"),Color("100f19"),2.)
  bevel(-141,0,282,393,13,Color("2d2423"),Color("091229"),GOLD if down or hot else Color("bf965d"),2.)
  bevel(-137,4,274,385,11,Color("091229"),Color("091229"),Color("fbd998"),1.)
  draw_texture_rect(ROUTE_BACK,Rect2(-134,7,268,379),false)
  var glow=(.06 if down else .0)+.45*turn+.10*float(hot)*move
  if glow>0.:bevel(-137,4,274,385,10,Color(GOLD,glow),Color(GOLD,glow*.4),GOLD)
  var a=fposmod(t*.42-i*.07,1.)*760.-370.
  for j in range(-4,5):
   var u=a+j*5.
   var ya=clampf((u-130.)*3.,10.,382.)
   var yb=clampf((u+130.)*3.,10.,382.)
   if yb>ya:draw_line(Vector2(u-ya/3.,ya),Vector2(u-yb/3.,yb),Color(GOLD,.078*(1.-absf(j)*.2)),5.,true)
  draw_set_transform(Vector2.ZERO)
 else:
  var k=state.hand[i]
  var a=Rules.card(state,k)
  card(k,org,sz,angle,a,hot)
 if not hot and open:
  draw_set_transform(org,angle,sz)
  bevel(-144,-2,288,402,16,Color("061020",.56*move),Color("041421",.68*move),Color("18222e",.45*move))
  draw_set_transform(Vector2.ZERO)
 if hot and t>.88:
  var wave=clampf((t-.88)/.91,0.,1.)
  var f=sin(PI*wave)
  for j in 30:
   var dir=Vector2.from_angle(j*2.4)
   var p=Vector2(x,y+200)+dir*Vector2(163,224)/maxf(absf(dir.x),absf(dir.y))*(.21+wave*.98)
   jewel(p.x,p.y,1.+j%4,Color(GOLD,f))
  if wave<.44:
   draw_line(Vector2(x,y-8),Vector2(x,y+420),Color(GOLD,.65*(1-wave/.44)),7.,true)
func deal():
 draw_rect(canvas_area(),Color("05121be4"))
 ribbon(place+"    ·    전술 뽑기",77)
 say(caption176,640,33,17,MINT)
 say("한결 Lv.%d   %d명     /     수비대 %d명      ·      "%[state.level,state.allies,state.foes]+detail,640,125,21,PAPER)
 var idx=state.get("slot",-1)
 var side=0
 for i in 3:
  if i==idx:continue
  sealed(i,false,side)
  side+=1
 if idx>=0:sealed(idx,true,1)
 if phase=="hand" or elapsed<.89:
  say("카드 한 장을 골라 뒤집으세요" if phase=="hand" else "전술을 확인합니다",640,628,30,GOLD)
  var tip="교섭 카드가 나오면 곡식 20을 사용합니다" if w.q.model.state.grain>=20 or idx>=0 else "곡식이 부족해 교섭 카드는 제외됩니다"
  say(("매복 피해 −%d%%    ·    "%state.loss if state.loss else "")+tip,640,670,20,DIM)
 else:
  var data=Rules.card(state,picked)
  say(data[0],640,632,34,GOLD)
  say(("선택한 한 장만 적용됩니다" if elapsed>=2.20 else data[6])+("    ·    곡식 −20" if picked=="peace" else ""),640,675,21,PAPER)
 if phase=="pick" and elapsed>3.82:draw_rect(canvas_area(),Color(DARK,smoothstep(3.82,4.16,elapsed)*.9))
func actor(key,frame,p,k,dir,tint,lean=0.,light=0.):
 var clip=F.data[key]
 var v=clip[clampi(int(frame),0,clip.size()-1)]
 if light>0.01:fx179.bleach(units[int(v[9])],v,p,k,dir,lean,light)
 draw_set_transform(p,lean,Vector2(dir*k,k))
 draw_texture_rect_region(units[int(v[9])],Rect2(Vector2(v[4],v[5]),Vector2(v[2],v[3])),Rect2(v[0],v[1],v[2],v[3]),tint)
 draw_set_transform(Vector2.ZERO)
func flash(p,t,strength):
 if t<0. or t>.42:return
 var u=t/.42
 for i in 14:
  var dir=Vector2.from_angle(i*2.4)
  var h=strength*(25+fposmod(i*17.,53.))
  draw_line(p+dir*h*(.1+u*.69),p+dir*h*(.45+u*.52),Color(GOLD if i%2 else PAPER,1.-u),3*(1.-u)+.5,true)
 draw_circle(p,(1.-u)*22*strength,Color(1.,.87,.47,.65*(1.-u)),true,-1,true)
func canvas_area():
 var space=get_viewport_rect()
 return get_global_transform_with_canvas().affine_inverse()*space.grow(2.)
func outpost():
 if state.has("rid"):
  if state.site in [5,10]:return [PostA,Post5,Post10][state.land]
  return [TOWN,Tower,Jetty][state.land]
 return TOWN
func field():
 var area=canvas_area()
 var size=Vector2(1290,860)*maxf(1.,maxf(area.size.x/1280.,area.size.y/844.))
 var coast=state.get("land",0)==2
 draw_texture_rect(ground,Rect2(fx179.kick+Vector2(640,313 if coast else 410)-size*.5,size),false,Color("f9f3de"))
 if state.has("land"):
  match state.land:
   1:
    img(Cliff,144,152,316)
    img(Cliff,1202,503,218)
   2:
    img(Pine,127,110,247)
    img(Flotilla,1073+sin(clock*.9)*9,640+sin(clock*2.)*4,189)
   0:
    img(Willow,144,155,289)
    img(Willow,1244,426,188)
 draw_rect(Rect2(area.position,Vector2(area.size.x,-area.position.y)),Color("031623f5"))
 draw_rect(Rect2(area.position.x,720,area.size.x,area.end.y-720),Color("041622e9"))
 img(outpost(),1042+fx179.kick.x,151+fx179.kick.y,293)
 band(area.position.x,0,area.size.x,218,Color("031623f5"),Color("06192300"))
 band(area.position.x,510,area.size.x,210,Color("07182400"),Color("041622e9"))
 field_motion()
 if state.has("land") and phase in ["line","prompt","reinforce","fall"]:terrain178()

func terrain178():
 if not minimal:
  for i in 19:
   var p=Vector2(fposmod(131*i+clock*(22+i%5*11),1370)-45.,fposmod(83*i+clock*21.+sin(i+clock)*9.,780.))
   var tint=[Color("ffe69080"),Color("ffab5477"),Color("d4f6ff90")][state.land]
   draw_line(p,p+Vector2(3.+i%4,sin(i+clock*3)*3.),tint,2.,true)
 if phase!="line":return
 var age=clock-hit
 if state.turn==2 and state.cliff and not Rules.defended(state) and state.effect not in ["shield","trap"]:
  for i in 3:
   var p=Vector2(483,261+i*68)
   draw_set_transform(p,0.,Vector2(1,.45))
   draw_circle(Vector2.ZERO,49,Color("ed471f40"))
   draw_arc(Vector2.ZERO,48.,0,TAU,40,Color("ffba51"),3.,true)
   draw_set_transform(Vector2.ZERO)
   var a=smoothstep(.11+.07*i,.64,beat)
   if a>0.:img(Rock,p.x+55*(1-a),p.y-310.*(1-a*a),64.*minf(a*5,1.))
 if state.turn==3 and state.get("rocks",false):
  for i in 3:
   var p=Vector2(483,261+i*68)
   dust(p,age,1,2.3)
   sparks(p,age,.65,Color("ffd67a"))
 if state.get("surge",false) and state.turn==3 and age<.62:
  for i in 26:
   var pt=Vector2(157.+i*22,572.-age*527.+sin(i*.42+age*11.)*16.)
   draw_arc(pt,21,PI,TAU,16,Color(.6,.96,1.,.8*(1.-age/.62)),5.,true)
 if state.turn<=2 and state.village and not Rules.defended(state) and state.effect!="fire":
  img(Tower,1034,339,129)

# Attack frames are indexed in leader_frames.json. Each two-hit clip reaches
# full extension on frames 19 and 55. Keep simulation time independent of art.
const ROWS=[0,1,-1,2,-2,1,-1,2,-2,0,1,-1,0,2]
const DEPTH=[0,102,-110,165,-172,64,-66,132,-135,0,101,-103,3,155]
const SWEEPS=[
 [Vector2(23,-83),Vector2(47,-94),Vector2(70,-96),Vector2(86,-86),Vector2(87,-65),Vector2(61,-36),Vector2(12,-15),Vector2(-31,-7)],
 [Vector2(-5,-73),Vector2(23,-44),Vector2(57,-29),Vector2(78,-16),Vector2(84,-9),Vector2(79,-8),Vector2(71,-11),Vector2(60,-17)],
 [Vector2(17,-134),Vector2(32,-142),Vector2(55,-139),Vector2(78,-113),Vector2(86,-69),Vector2(67,-19),Vector2(26,16),Vector2(-16,30)],
 [Vector2(-8,-18),Vector2(25,-15),Vector2(59,-18),Vector2(82,-27),Vector2(90,-40),Vector2(86,-52),Vector2(77,-60),Vector2(65,-67)]
]
var last_cast=-8.
var meets=[]
var fading=[]
var previous_units=[]
var clash_point=Vector2(640,330)
var guard_time=0.
var paused_frame=0.
var minimal=false

func swing(phase_u):
 # A slight hold at the point of contact, then recovery and acceleration.
 var u=fposmod(phase_u,2.)
 if u<.1:return lerpf(19.,20.,u*10.)
 if u<.86:return lerpf(20.,50.,(u-.1)/.76)
 if u<1.:return lerpf(50.,55.,(u-.86)/.14)
 if u<1.1:return lerpf(55.,56.,(u-1.)*10.)
 if u<1.52:return lerpf(56.,80.,smoothstep(1.1,1.52,u))
 if u<1.85:return 15.*smoothstep(1.52,1.85,u)
 return lerpf(15.,19.,(u-1.85)/.15)

func blade_glow(origin,k,frame,b,strong):
 if minimal:return
 var low=frame>40
 var phase_f=frame-(51. if low else 15.)
 if phase_f<.1 or phase_f>10.:return
 var trace=SWEEPS[int(b)*2+int(low)]
 var tint=Color("7df5ff") if not strong else Color("ffd772")
 var last=trace[0]
 for j in range(1,mini(8,ceili(phase_f)+1)):
  var end=last.lerp(trace[j],clampf(phase_f-j+1.,0.,1.))
  var alpha=(1.-smoothstep(.1,4.8,phase_f-j))*minf(1.,phase_f*.55)
  if alpha>.01:
   var a=origin+last*k
   var z=origin+end*k
   var width=(8. if strong else 5.)*alpha
   draw_line(a,z,Color(tint,alpha*.24),width*2.2,true)
   draw_line(a,z,Color(tint,alpha*.78),width,true)
   draw_line(a,z,Color(PAPER,alpha),1.6,true)
   draw_circle(a,width*.48,Color(tint,.62*alpha),true,-1,true)
  last=end

func sparks(at,age,force,c):
 if age<0. or age>.36:return
 var t=age/.36
 var f=(1.-t)*(1.-t)
 var n=4 if minimal else (15 if force>1. else 7)
 for i in n:
  var dir=Vector2.from_angle(2.4*i+at.y)
  var d=(23.+fmod(i*17.,34.))*force
  var v=at+dir*d*(1.-f)+Vector2.DOWN*t*t*21.
  draw_line(v-dir*d*.35*f,v,Color(c if i%3 else PAPER,f),(.65+1.8*f)*minf(force,1.2),true)
 if t<.39:
  draw_circle(at,force*22.*f,Color(c,.36*f),true,-1,true)
  draw_circle(at,force*10.*f,Color(PAPER,f),true,-1,true)

func dust(p,t,dir,amount):
 if t<0 or t>.34 or minimal:return
 var f=t/.34
 for j in 5:
  var x=dir*(6.+f*(18.+j*7.))
  var z=p+Vector2(x,-3.-sin(f*PI*.77)*(4.+j%3*6.))
  draw_circle(z,(2.+j%3+f*8.)*amount,Color(.96,.83,.55,.34*(1.-f)),true,-1,true)

# Snapshot the visible files on impact. Only poses change here, never the march.
var relief=[{},{}]
var last_paired=0
func plan_relief(side,remaining):
 var slots=relief[side]
 slots.clear()
 var prior={}
 for unit in previous_units:
  if unit[1]==side:prior[unit[2]]=unit
 if prior.size()<=remaining:return
 # The last four positions are the reserve. Move them into the second
 # rank while that rank fills an opening on the corresponding flank.
 var occupied={}
 for j in range(remaining,prior.size()):
  if not prior.has(j):continue
  if j<5 or remaining<2:
   fading.append(prior[j])
   continue
  var best=-1
  var cost=INF
  for lane in range(1,mini(remaining,5)):
   if occupied.has(lane) or not prior.has(lane):continue
   var next=lane+4
   var via=next if next<remaining else lane
   var d=absf(DEPTH[via]-DEPTH[j])
   # Keep relief on the same flank wherever a lane is available.
   if DEPTH[j]*DEPTH[via]<0:d+=220.
   if lane>=last_paired:d+=88.
   if j==next:d-=42.
   if d<cost:
    best=lane
    cost=d
  if best==-1:
   fading.append(prior[j])
   continue
  occupied[best]=true
  fading.append(prior[best])
  var second=best+4
  if second<remaining:
   slots[best]=prior[second][0]
   slots[second]=prior[j][0]
  else:
   slots[best]=prior[j][0]

func relieve(unit,from,t,dr):
 var front=unit[2]<=4
 var lane=signf(DEPTH[unit[2]])
 var stagger=.012*((unit[2]+unit[1]*2)%4)
 var delay=(.069 if front else .136)+stagger
 var duration=.365 if front else .403
 if t>=delay+duration:return
 var u=clampf((t-delay)/duration,0.,1.)
 var dest=unit[0]
 var length=from.distance_to(dest)
 # Each half-stride settles at foot contact. Lock the last footprint before raising the weapon.
 var s=.5*smoothstep(.0,.45,u)+.5*smoothstep(.47,.91,u)
 var p=from.lerp(dest,s)
 var lift=absf(sin(2.*PI*minf(u/.91,1.)))
 var arc=sin(PI*s)
 var outer=lane if absf(dest.y-from.y)<80. else signf(dest.y-from.y)
 p.y+=outer*arc*(10. if front else 6.)
 if not minimal:
  p.y-=lift*minf(3.2,length*.033)
  if absf(dest.y-from.y)>80.:p.x-=dr*arc*15.
  if u>.46:dust(from.lerp(dest,.5)+Vector2(0,outer*(10. if front else 6.)),t-delay-duration*.46,-dr,.46)
 unit[0]=p
 unit[7]=0.
 unit[4]="Patrol"
 unit[5]=fposmod(4.+minf(u/.91,1.)*53.,60.)
 if u>.9:
  unit[4]="Guard" if front else "Sentry"
  unit[5]=smoothstep(.9,1.,u)*6. if front else 0.

func on_contact(strong):
 if strong:last_cast=clock
 meets.clear()
 fading.clear()
 var live=mini(state.foes+state.last_hit,state.allies+state.last_loss)
 last_paired=live
 plan_relief(0,state.allies)
 plan_relief(1,state.foes)
 for obj in previous_units:
  var side=obj[1]
  var j=obj[2]
  if side==0 and j>0 and j<mini(live,5):
   meets.append(Vector2(640+sin(j*17.)*7.,obj[0].y-21.))
 var style=(state.turn-1)%4
 clash_point=Vector2(640+(32 if strong or finish179 else (22 if struck179 else -12)),398+[-78,-23,-83,-47][style])

func field_motion():
 var dual=phase in ["duel","duel_end"]
 var active=phase=="line"
 var post=phase=="duel_end"
 var raw=clock-hit
 var last=finish179 and phase=="fall" and not minimal
 var t=Impact.finish_age(raw) if last else raw
 var strong=clock-last_cast<.5
 var parry179=post and state.parry and not minimal
 var since=(Impact.age(elapsed,.078) if parry179 else elapsed) if post else t
 var advance=1.
 if phase in ["pick","hand","trap"]:advance=0.
 elif phase=="prompt":advance=.54*smoothstep(.38,1.65,elapsed)
 elif active and state.turn==0 and state.order!="duel":advance=.54+.46*smoothstep(0.,.49,elapsed)
 var duel_in=smoothstep(0.,.34,elapsed) if not post else 1.
 var duel_out=smoothstep(.72,1.69,elapsed) if post else 0.
 var duel_clock=guard_time if post else elapsed
 var roster=[]
 var carry=active and showcast
 var u=beat/.64
 var cast_intro=smoothstep(0.,.30,elapsed) if phase=="cast" else 0.
 var phase_u=state.turn-1+u
 if not active:phase_u=state.turn-1+clampf(t/.64,0.,.51)
 if carry:phase_u=state.turn-.47+.47*clampf((beat-.27)/.37,0.,1.)
 if last:phase_u=state.turn-1+minf(t/.64,.45)
 elif active and state.turn>0 and t<.32 and not minimal and not carry:
  phase_u=state.turn-1+Impact.age(beat,.078 if strong else .044)/.64
 var b=floori((phase_u+.48)*.5)%2!=0
 var frame=swing(phase_u)
 if state.turn==0 and phase in ["trap","hand","pick","prompt"]:frame=0.;b=false
 if state.turn==0 and active and u<.53:frame=0.;b=false
 if phase=="cast":frame=lerpf(paused_frame,0.,cast_intro)
 if dual:
  b=false
  frame=16.*smoothstep(.44,1.3,duel_clock)
  if post:frame=lerpf(frame,19.,smoothstep(0.,.08,since))+61.*smoothstep(.09,1.08,since)
 for side in 2:
  var total=state.foes if side else state.allies
  var dr=-1 if side else 1
  for j in total:
   var chief=j==0
   var rank=0 if chief else (1 if j<5 else (2 if j<9 else (3 if j<12 else 4)))
   var row=ROWS[j]
   var delay=0. if chief else .018*((j*3+state.turn+int(beat>.32))%5)+.005*side
   var hold=0. if minimal or last else ((.078 if strong else .044) if chief else .025)
   var lag=0. if chief else .01152*((j*3+state.turn)%5)+.0032*side
   var age=Impact.age(maxf(0.,t-lag),hold)
   var local_advance=clampf(advance-.32*delay*sin(advance*PI),0.,1.)
   var wind=sin(clock*3.4+j*2.7+side*.8)
   var v=clampf(u-delay,0.,1.)
   var prep=smoothstep(.17,.58,v)-smoothstep(.61,.95,v)
   var reach=15. if chief else (12.+float((j*5+side)%7))
   var thrust=smoothstep(.57,.99,v)
   var off=(74. if chief else 86.+(rank-1)*77.+abs(row)*3.)
   var rest=168.+rank*69.+abs(row)*6.
   off=lerpf(rest,off,local_advance)
   var key="Sentry"
   var f=fposmod(clock*39+j*19+side*13,84.)
   var k=1.24 if chief else .84
   var retreat=0.
   if dual:
    k+=.18*duel_in*(1.-duel_out) if chief else 0.
    off=lerpf(off,lerpf(rest,(146.-83.*smoothstep(.55,1.52,duel_clock)) if chief else rest+22.,duel_in),1.-duel_out)
    if chief:
     f=40.*smoothstep(.86,1.56,duel_clock)
     key="Guard"
     if post:
      var lost=side==int(state.parry)
      if lost:
       retreat=(39. if not minimal else 12.)*smoothstep(0.,.18,since)*(1.-smoothstep(.48,1.49,elapsed))
       if side:key="Stagger";f=minf(70.,since*51.)
      elif side:f=lerpf(f,70.,smoothstep(.0,.73,elapsed))
   elif phase=="reinforce" and side and j>=total-state.get("reinforced",1 if state.block else (2 if state.get("shore",false) or state.get("locals",false) else 4)):
    var join_t=clampf((elapsed-.066*(total-1-j))/1.47,0.,1.)
    off+=570.*(1.-smoothstep(0.,1.,join_t))
    if join_t<.96:
     key="Patrol";f=fposmod(join_t*185.+j*14,60.)
   elif (active or phase in ["fall","warning","cast"]) and rank<2 and (j<mini(state.foes,state.allies) or (t<.29 and j<last_paired)):
    var rel=age
    var recover=1.-smoothstep(.015,.27,rel)
    var counter=smoothstep(.005,.09,rel)*(1.-smoothstep(.09,.34,rel))
    var is_struck=side==struck179
    var push=(24. if strong else (9. if chief else 5.)) if is_struck else 2.
    if minimal:push*=.3
    if state.turn>0:
     retreat=push*counter
     off-=(19. if chief else reach)*recover
    if active:
     off+=prep*(9. if chief else reach*.34)-thrust*(19. if chief else reach)
     if carry and chief and not side:off+=14.*(1.-thrust)
    key="Guard"
    f=40.+30.*smoothstep(.02,.27,rel) if rel<.28 and state.turn>0 else 0.
    if active and v>.46:f=40.*smoothstep(.46,.98,v)
    if active and state.turn==0 and u<.44 and state.order!="duel":key="Patrol";f=fposmod(clock*56+j*14,60.)
   elif advance>0. and advance<1.:
    key="Patrol";f=fposmod(clock*56+j*14,60.)
   elif rank>1 and active:
    off+=wind*1.6
    if not minimal:
     var brace=smoothstep(.05,.15,age)*(1.-smoothstep(.15,.46,age))
     off+=brace*(3.3 if side==struck179 else -2.1)
   var p=Vector2(640-dr*(off+retreat),398+DEPTH[j])
   if phase=="fall" and state.outcome=="victory" and side and state.spirit<=0 and not minimal:
    var yield_t=smoothstep(.10+lag,.46+lag,raw)
    p.x+=yield_t*(19.+3.*j)
    if raw>.11+lag:
     key="Stagger";f=minf(39.,(raw-.11-lag)*92.)
   if last and chief and not side:p.x+=19.*smoothstep(0.,.108,t)*(1.-smoothstep(.18,.61,t))
   if carry and chief and not side and not minimal:
    p.x+=18.*smoothstep(.44,.635,beat)
   if chief and not side:
    key="HanBasicB" if b else "HanBasicA"
    f=frame
   var unit=[p,side,j,k,key,f,1.,retreat]
   if relief[side].has(j) and t<.59:relieve(unit,relief[side][j],t,dr)
   roster.append(unit)
 previous_units=roster.duplicate()
 if t<(.61 if last else .32):
  for old in fading:
   var ghost=old.duplicate()
   var age=Impact.age(t,0. if last or minimal else .03)
   ghost[6]=1.-smoothstep(.31,.605,age) if last else 1.-smoothstep(.092,.295,age)
   var knock=smoothstep(0.,.26 if last else .21,age)
   var span=7. if minimal else (38. if last else (22. if strong else 11.))
   var fallen=old[0]+Vector2((1 if old[1] else -1)*span*knock,10.*knock*knock-(16. if last else 4.)*sin(knock*PI))
   ghost[0]=fallen
   if (old[2]>0 or (last and old[1])) and (not last or t>.002):
    ghost[4]="Stagger"
    ghost[5]=minf(40.,age*94.)
    ghost[7]=1.
    if not minimal:dust(fallen,t-.065,1 if old[1] else -1,.92)
   roster.append(ghost)
 roster.sort_custom(func(a,b):
  if a[0].y!=b[0].y:return a[0].y<b[0].y
  if a[6]!=b[6]:return a[6]<b[6]
  if a[2]!=b[2]:return a[2]>b[2]
  return a[1]<b[1])
 for unit in roster:
  var p=unit[0]+fx179.kick
  var side=unit[1]
  var j=unit[2]
  var k=unit[3]
  var opacity=unit[6]
  var chief=j==0
  var ink=PINK if side else CY
  var pale=Color(1.,1.,1.,1.) if chief else (Color("c7f2ff") if side==0 else Color("ffb695"))
  pale.a=opacity
  var floor_pos=p
  if last and side and chief:
   floor_pos.y=398.+fx179.kick.y
   floor_pos.x+=24.*smoothstep(.15,.39,t)
   if t>.25:
    dust(floor_pos,t-.25,1,1.67)
    dust(floor_pos,t-.25,-1,1.12)
  draw_set_transform(floor_pos,0.,Vector2(k,.33*k))
  draw_circle(Vector2.ZERO,40.,Color(.09,.07,.04,.25*opacity),true,-1,true)
  draw_circle(Vector2.ZERO,28.,Color(.05,.05,.04,.34*opacity),true,-1,true)
  var rim=opacity*(1.-smoothstep(.085,.305,t)) if last and side else opacity
  draw_arc(Vector2.ZERO,36.,0,TAU,40,Color(ink,rim*(.93 if chief else .63)),2.6,true)
  if chief:draw_arc(Vector2.ZERO,42.,0,TAU,40,Color(ink,.56*rim),2.,true)
  draw_set_transform(Vector2.ZERO)
  if unit[7]>0. or (chief and since<.24):dust(p,since,1 if side else -1,1.2 if chief else .63)
  if chief and not side and opacity==1.:blade_glow(p,k,unit[5],b,carry or strong)
  var lean=0.
  var bright=0.
  if not minimal:
   if parry179 and chief and side:bright=.82*(1.-smoothstep(.035,.135,elapsed))
   if raw<.19 and not dual and (side==struck179 or opacity<1.):
    var delay=0. if chief else .01152*((j*3+state.turn)%5)+.0032*side
    var u179=raw-delay
    if u179>=0. and (chief or (j<mini(last_paired,5) and (strong or j==1+state.turn%4)) or unit[4]=="Stagger"):
     bright=(.68 if strong or last else (.38 if chief else .30))*(1.-smoothstep(.018,.117 if last else .081,u179))
   if unit[4]=="Stagger" and last and side:lean=1.28*smoothstep(.041,.34,t)
   elif not dual and unit[4]=="Guard" and unit[7]>0.:lean=(1. if side else -1.)*.007*unit[7]
  if opacity<1. and not chief and not minimal:
   lean=(1 if side else -1)*.94*smoothstep(.09,.32,t)
  actor(unit[4],unit[5],p,k,1 if chief or side else -1,pale,lean,bright*opacity)
 if post:
  sparks(Vector2(640,318),elapsed,1.8,CY if state.parry else PINK)
  if elapsed<.35 and state.parry:
   var a=elapsed/.35
   draw_arc(Vector2(584,315),53.+29.*a,-1.2,1.2,35,Color(CY,1.-a),5.-4.*a,true)
 if raw<.64:
  if not minimal and raw<.20:
   var fade=1.-raw/.20
   var extent=(46. if strong else 29.)*(1.-fade*fade)
   var col=CY if strong else GOLD
   for dir in [Vector2(.78,-.63),Vector2(.55,.83)]:
    draw_line(clash_point-dir*extent,clash_point+dir*extent,Color(col,.25*fade),8.*fade+1.,true)
    draw_line(clash_point-dir*extent,clash_point+dir*extent,Color(PAPER,fade),3.*fade+.5,true)
  sparks(clash_point,raw,1.26 if strong else 1.0,CY if strong else GOLD)
  for i in meets.size():sparks(meets[i],raw-.01152*(((i+1)*3+state.turn)%5),.43+.045*(i%3),GOLD)
  var alpha=smoothstep(0.,.041,raw)*(1.-smoothstep(.37,.56,raw))
  var y=345.-51.*(1.-pow(1.-raw/.64,3.))
  var pop=0. if minimal else (1.-smoothstep(.04,.19,raw))
  for side in 2:
   var count=state.last_hit if side else state.last_loss
   if count<=0 or alpha<=.02:continue
   var before=(state.foes if side else state.allies)+count
   var spread=152 if before<=5 else (234 if before<=9 else (300 if before<=12 else 362))
   var x=640+((spread+18) if side else -(spread+18))
   var size=roundi((45 if (last or strong) and side else 34)+pop*9)
   var col=Color(GOLD if side else PINK,alpha)
   var words="−%d"%count
   var origin=Vector2(x-DO.get_string_size(words,0,-1,size).x*.5,y).round()
   draw_string_outline(DO,origin,words,0,-1,size,6,Color(INK,alpha))
   draw_string(DO,origin,words,0,-1,size,col)
 if not minimal:fx179.burst(self,clock)
 if carry or strong:
  var charge=smoothstep(.33,.64,beat) if carry else 1.
  var dt=maxf(0.,clock-last_cast) if strong else 0.
  var energy=charge*(1.-smoothstep(.01,.37,dt))
  if not minimal and energy>.002:
   var center=Vector2(564.+charge*118.+dt*402.,343.)
   for i in 3:
    var d=Vector2(1.,-.22+.065*i)
    var end=center+Vector2(-i*24,16*i)
    var length=(125.+charge*71.-i*19.)*(1.-smoothstep(.02,.40,dt))
    for n in 12:
     var z=n/12.
     var start=end-d*length*z+Vector2.DOWN*z*z*16.
     var next=end-d*length*(z+.09)+Vector2.DOWN*(z+.09)*(z+.09)*16.
     var w=(1.-z)*energy
     draw_line(start,next,Color(CY,.43*w),w*10.+.7,true)
     draw_line(start,next,Color(PAPER,.95*w),w*2.+.4,true)
func status_meter(title,count,blocked,row,action="차단"):
 var y=131+row*60
 var remaining=count-state.turn
 var accent=MINT if blocked else (PINK if remaining==1 else GOLD)
 bevel(946,y,252,56,9,Color("102635f5"),Color("071726eb"),accent,1.4)
 say(title,1019,y+31,21,PAPER)
 say(action if blocked else str(remaining)+"합",1137,y+31,21,accent)
 var step=209./count
 for j in count:
  var fill=accent if j<remaining and not blocked else Color("425767")
  box(967+j*step,y+41,step-4,5,fill,Color.TRANSPARENT,2)
func top():
 for j in 2:
  var mirror=-1 if j else 1
  var c=PINK if j else CY
  var count=state.foes if j else state.allies
  var spirit=state.spirit if j else state.morale
  var x=902 if j else 43
  bevel(x,33,340,86,14,Color("112b36f8"),Color("071523fc"),Color(c,.85),1.6)
  crest(BOSS if j else HAN,Vector2(x+44,76),37,c)
  say("수비대" if j else "한결",x+126,71,25)
  say("%d명"%count,x+287,72,29,c)
  tx("사기",x+92,102,16,DIM)
  box(x+137,89,138,10,Color("33454d"),Color.TRANSPARENT,3)
  if spirit>0:box(x+137,89,138*spirit/100.,10,c,Color.TRANSPARENT,3)
  say(str(spirit),x+301,103,18)
 ribbon(place,70)
 say(caption176+"   ·   "+str(state.turn+1)+"합" if phase=="line" else caption176,640,108,20,GOLD)
 if phase=="line":
  var hint=""
  if state.get("shore",false) and state.block and state.turn<=7:hint="방어진   ·   받는 피해 −40%%    %d합"%(8-state.turn)
  if state.get("rush",false):
   var left=(8 if state.site==10 else 7)-state.turn
   if left>0:hint="역습   ·   공격 +%d%%    %d합"%[62 if state.get("locals",false) else 45,left]
  if state.turn%4==2 and not state.skill and state.power==100:hint="다음 합에 돌격하면 강타 반격"
  if state.turn%4==3 and not state.skill:hint="적 강타 임박   ·   지금 돌격!" if state.power==100 else ("적 강타 무효" if state.effect=="scout" and state.turn==3 else "적 강타 임박")
  if state.get("timed",false) and state.cast==state.turn:hint="강타 반격 성공"+("   ·   매복 피해 절반 회복" if state.has("rallied") else "")
  # Show terrain and relief separately from the command window.
  var guarded=Rules.defended(state)
  var local_guard=state.get("village",false)
  var has_wall=state.site==5 or local_guard
  if has_wall and state.turn<2:
   var broken=guarded or state.effect=="fire"
   status_meter("목책" if broken else "목책 −45%",2,broken,0,"돌파")
  var row=1 if has_wall and state.turn<2 else 0
  if state.effect=="alert" and state.turn<3 and not state.aid:
   status_meter("적 지원",3,false,row)
  elif state.get("cliff",false) and state.turn<3:
   status_meter("낙석",3,guarded or state.effect in ["trap","shield"],row,"회피")
  elif state.get("tide",false) and state.turn<3:
   status_meter("풍랑",3,guarded,row,"회피")
  elif not state.aid and (local_guard or state.get("shoreline",false)):
   var due=4 if state.site==5 else 5
   if state.turn<due:status_meter("주민 지원" if local_guard else "해안 증원",due,guarded,row)
  if hint!="":
   bevel(454,118,372,40,10,Color("071e30f0"),Color("0d202df0"),Color("a78a58"))
   say(hint,640,145,21,MINT if "성공" in hint or "차단" in hint else GOLD)
 if state.order in Rules.CARDS and phase=="line":
  var z=Rules.card(state,state.order)
  var cap=Color(z[5])
  bevel(45,585,277,90,11,Color("142935f6"),Color("061720fe"),cap,1.)
  say(z[0],184,623,24,cap)
  say(status_text(),184,657,19,PAPER)
 if state.loss>0:say("매복 피해   −%d%%"%state.loss,210,151,20,PINK)
func notice(title,detail,col=GOLD):
 band(canvas_area().position.x,523,canvas_area().size.x,197,Color("09162200"),Color("061521ea"))
 say(title,640,614,49,col,BR,6)
 say(detail,640,664,24,PAPER)
func reaction():
 if phase=="trap":
  for i in 20:
   var f=clampf((elapsed-i*.047)/.6,0.,1.)
   if f>0. and f<1.:
    var p=Vector2(880-i*14,121).lerp(Vector2(265+i*17,475-i%4*74),f)
    draw_line(p,p+Vector2(50,-32),Color("ffca73"),3,true)
    draw_line(p,p+Vector2(39,-32),Color("422514"),2,true)
   flash(Vector2(265+i*17,475-i%4*74),elapsed-.61-i*.047,.55)
  notice("적의 매복!","이번 전투력   %d  →  %d     (−%d%%)"%[state.before,state.after,state.loss],PINK)
 elif phase=="prompt":
  if state.effect=="breach":notice("기습 성공","첫 두 합 선제 돌파   ·   받는 피해 75% 감소",MINT)
  elif state.effect=="treaty":notice("교섭 성공","적 사기 −28   ·   "+("주민 지원 차단" if state.get("village",false) else ("낙석 차단" if state.site==5 else "해안 증원 차단")),MINT)
  elif state.effect=="ambush":notice("기습 성공","수비대가 진형을 갖추기 전에 돌격한다!",MINT)
  elif state.effect=="standard":notice("정면 승부","한결의 지휘에 맞춰 진격한다")
  elif state.effect in Rules.CARDS:
   var card_data=Rules.card(state,state.order)
   notice(card_data[0],"매복 피해 해제   ·   전투력 %d 복귀"%state.before if state.order=="scout" and w.s.get("prior_loss",0)>0 else card_data[6],Color(card_data[5]))
  else:notice("적에게 발각됐다!" if state.order=="raid" else "교섭 결렬","적이 이웃 마을에 지원을 요청했다",PINK)
 elif phase=="duel":
  say("적장이 공격하는 순간, 패링!",640,528,27)
  bevel(412,553,456,30,9,Color("162735"),DARK,GOLD)
  box(420+.55*440,558,.24*440,20,Color("67d4cd"),Color.TRANSPARENT,4)
  var px=420.+440.*minf(1.,elapsed/2.35)
  line(px,549,px,588,PAPER,5)
  button("guard","패링",535,605,210,65,true,25)
 elif phase=="duel_end":
  notice("일기토 승리" if state.parry else "일기토 패배","적 사기 −30    ·    아군 공격 강화" if state.parry else "아군 사기 −25    ·    적 지원 요청",MINT if state.parry else PINK)
 elif phase=="aid":
  draw_rect(canvas_area(),Color("08111d96"))
  bevel(274,179,732,378,22,Color("40252a"),Color("0a1c29"),GOLD,2.)
  crest(HORN,Vector2(640,182),51,GOLD)
  var village=state.get("locals",false)
  var coast=state.get("shore",false)
  say("주민 지원병" if village else ("해안 증원" if coast else "적 지원군 출현"),640,300,56,PINK,BR)
  say("목책 뒤에서 주민 2명이 합류합니다" if village else ("바닷길로 적 2명이 상륙합니다" if coast else "이웃 마을에서 적 4명이 달려옵니다"),640,352,26)
  button("cut","길목 차단",326,403,294,64,true,23)
  button("push","배수의 진",658,403,294,64,false,23)
  say("적 1명 · 적 사기 −7" if village else ("적 1명 · 3합 피해 −40%" if coast else "3명 저지 · 적 1명 합류"),473,510,20,MINT)
  say("적 2명 · 3합 공격 +62%" if village else ("적 2명 · 3합 공격 +45%" if coast else "적 4명 합류 · 기력 완충"),805,510,20,GOLD)
  if coast or village:say(("배수의 진  ·  적 사기 −6" if village else "배수의 진") + ("  ·  돌격 기력 완충" if not state.skill else ""),640,542,17,DIM)
 elif phase=="reinforce":
  var desc="적 %d명 합류"%state.get("reinforced",1)
  if state.get("locals",false):desc+="   ·   "+("적 사기 −7" if state.block else "세 합 동안 공격 +62%")
  if state.get("shore",false):desc+="   ·   "+("세 합 동안 피해 −40%" if state.block else "세 합 동안 공격 +45%")
  notice("길목 차단" if state.block else "배수의 진",desc)
 elif phase=="cast":
  var opening=smoothstep(0.,.16,elapsed)*(1.-smoothstep(.93,1.25,elapsed))
  band(-2000,225,5280,254,Color("082135",.94*opening),Color("082135",.91*opening))
  var shift=(1.-opening)*(0. if minimal else 64.)
  var portrait=HAN2.get_size()
  var side=portrait*244./maxf(portrait.x,portrait.y)
  draw_texture_rect(HAN2,Rect2(Vector2(415.-shift,350.)-side*.5,side),false,Color(Color.WHITE,opening))
  say("한결",766.+shift,306,28,Color(MINT,opening),DO,0)
  say("선봉 돌격",766.+shift,407,86,Color(GOLD,opening),BR,0)
  for dir in [-1,1]:
   var y=352+dir*125
   draw_line(Vector2(640-615*opening,y),Vector2(640+615*opening,y),Color(GOLD,.82*opening),1.5,true)
 elif phase=="line":
  var hot=state.power==100 and not state.skill
  var p=Vector2(640,603)
  hem(p,49,GOLD if hot else DIM)
  img(SK,640,603,91)
  if not hot:draw_circle(p,47,Color("05111e99"),true,-1,true)
  if state.power>0:draw_arc(p,52,-PI*.5,TAU*state.power/100.-PI*.5,72,GOLD if hot else CY,5.,true)
  if hot:
   draw_arc(p,55+6*sin(clock*5.),0,TAU,64,Color(GOLD,.6),2,true)
   buttons["skill"]=Rect2(558,544,164,155)
  say("선봉 돌격   ·   사용 완료" if state.skill else ("선봉 돌격   ·   지금 터치!" if hot else "기력   %d / 100"%state.power),640,691,22,GOLD if hot else PAPER)
func result():
 var loss=state.outcome=="loss" or state.get("invalidated",false)
 var peace=state.outcome=="peace"
 var c=PINK if loss else GOLD
 draw_rect(canvas_area(),Color("04121bb5"))
 bevel(331,145,618,424,22,Color("3a2526fa") if loss else Color("123b43fa"),Color("061523fb"),c,2)
 bevel(340,154,600,406,16,Color.TRANSPARENT,Color.TRANSPARENT,Color(c,.41))
 img(outpost(),640,163,213)
 say("퇴각" if loss else ("무혈입성" if peace else "승리"),640,323,75,c,BR,6)
 ribbon(place+"   ·   "+("점령 실패" if loss else ("통합 완료" if w.q.has_method("finish176") else "전투 승리")),376,c)
 var desc="수비대가 스스로 문을 열었습니다" if peace else ("아군 사기가 무너졌습니다" if loss and state.allies>0 else ("다시 병력을 모아야 합니다" if loss else ("적군이 무기를 내려놓았습니다" if state.foes else "적 수비대를 격파했습니다")))
 if loss and not state.get("invalidated",false):
  desc="정찰대로 매복을 막거나 강타에 맞춰 돌격하세요" if state.has("rallied") or state.loss>0 else ("화공이나 보급 차단으로 목책을 무너뜨리세요" if state.site==5 else ("정찰대나 보급 차단으로 상륙을 막아 보세요" if state.site==10 else "강타 직전에 선봉 돌격을 사용해 보세요"))
 if loss and state.get("village",false):desc="정찰대나 보급 차단으로 주민 지원을 막아 보세요"
 if state.get("invalidated",false):desc="후방 거점을 먼저 되찾아야 합니다"
 say(desc,640,423,22,DIM)
 line(388,453,892,453,LINE)
 say("귀환  %d명      손실  %d명"%( [state.allies,10-state.allies] )+("      %s  +%d"%[Camp.NAMES[state.site],state.reward] if state.get("reward",0) else ""),640,506,25,c)
 button("done","귀환 확인",520,595,240,64,true,24)
func _draw():
 if w==null:return
 fx179.step(self,clock,minimal)
 draw_rect(canvas_area(),DARK)
 buttons.clear()
 field()
 if phase in ["hand","pick"]:deal()
 else:
  tactic_fx()
  top()
  reaction()
  if phase=="result":result()

func status_text():
 var n=state.turn
 if state.effect=="treaty":return "교섭 성공"
 if state.effect=="breach":return "선제 돌파"
 match state.order:
  "medic":return "구호 완료" if state.has("healed") else "7합 이내 부상병 구호"
  "volley":return "일제 사격 완료" if n>=1 else "화살비 준비"
  "fire","shield":return ("남은 효과  %d합"%(5-n)) if n<5 else "효과 종료"
  "trap":return "길목 진입 대기" if n<2 else ("함정 발동" if n<5 else "함정 해제")
  "horn":return "진군 중" if n<6 else "효과 종료"
  "last":return "전열 유지" if state.allies>5 else "공격력 +70%"
  "scout":return "적 특수 공격 저지" if n>=4 else "적의 움직임 감시 중"
  "siege":return "적 특수 공격 약화"
  "duel":return "공격 강화" if state.parry else "적 지원군 경계"
  _:return "기습 성공" if state.effect=="ambush" else ("지원군 도착" if state.aid else "지원군 경계")
func tactic_fx():
 if phase not in ["line","fall","cast","prompt"]:return
 var k=state.order
 var t=state.turn
 var f=clock-hit
 if k=="fire" and t>0 and t<=5:
  for j in 5:
   var origin=Vector2(770+26.*sin(j*14.),311+j*60.)
   var glow=1.-smoothstep(.35,.65,f) if t==5 else 1.
   draw_set_transform(origin,0.,Vector2(1.,.38))
   for z in 4:draw_circle(Vector2.ZERO,61.-z*9,Color(1.,.25,.02,.10*glow),true,-1,true)
   draw_set_transform(Vector2.ZERO)
   for a in 9:
    var q=origin+Vector2((a-4.)*10,6*sin(a*14.+j))
    var height=16.+20.*(.5+.5*sin(a*11.+clock*12.+j))
    var dir=Vector2(10.*cos(clock*7.+a),-height)
    draw_line(q,q+dir*.68,Color(1.,.25,.01,.43*glow),10.,true)
    draw_line(q,q+dir,Color(1.,.66,.03,.72*glow),3.,true)
    draw_line(q,q+dir*.42,Color(1.,.95,.4,glow),4.,true)
  for i in 64:
   var u=fposmod(i*.317+clock*(1.15+i%4*.08),1.)
   var p=Vector2(729+fposmod(i*73.2,161.)+10.*sin(clock*6.+i),308+i%5*58-76*u)
   var c=Color("ffbd37") if i%2==0 else Color("ff5525")
   draw_circle(p,4+9*(1.-u),Color(c,.32*(1.-u)),true,-1,true)
   draw_line(p,p+Vector2(1,-12*(1.-u)),Color(c,.90*(1.-u)),3.,true)
 if k=="volley" and t==0 and phase=="line":
  for i in 16:
   var frac=clampf((elapsed-.012*i)/.44,0.,1.)
   var end=Vector2(727+fposmod(i*74.,155.),283+i%5*58)
   var p=Vector2(267,295+i%5*46).lerp(end,frac)-Vector2(0,140*sin(frac*PI))
   draw_line(p,p+Vector2(-48,27*cos(frac*PI)),GOLD,3,true)
   flash(end,elapsed-.46-i*.012,.5)
 if k=="shield" and t<5 and phase=="line":
  for i in 5:
   var h=Vector2(600,260+i*60)
   draw_arc(h,38,-1.21,1.21,32,Color(CY,.29),13,true)
   draw_arc(h,37,-1.21,1.21,32,Color(CY,.84),3,true)
 if k=="trap" and t>=2 and t<5:
  for j in 3:
   var p=Vector2(772,305+j*84)
   draw_set_transform(p,0.,Vector2(1.,.4))
   draw_arc(Vector2.ZERO,65+6.*sin(clock*5.),0,TAU,48,Color("d3a4ff"),4,true)
   draw_set_transform(Vector2.ZERO)
 if k=="medic" and state.has("healed") and t==state.healed:
  say("부상병 구호  +1.5명분",360,203-f*44,25,MINT)
  for j in 12:
   var p=Vector2(348+fposmod(j*51.,228.),260+j%5*62-f*85)
   draw_line(p-Vector2(8,0),p+Vector2(8,0),MINT,4,true)
   draw_line(p-Vector2(0,8),p+Vector2(0,8),MINT,4,true)
 if k=="scout" and t==4:say("특수 공격 차단",430,196,27,MINT)
 if k=="last" and state.allies<=5:
  for i in 4:draw_arc(Vector2(539,397),95.+i*15.,0,TAU,49,Color(PINK,.23),3,true)
 if k=="siege" and t>0 and t%4==0:say("보급 차단",820,215,26,GOLD)
 if k=="horn" and t<6:
  draw_arc(Vector2(441,375),140+fposmod(clock*69,75),-1.3,1.3,48,Color(GOLD,.6),3.,true)
