extends Control
var ui
var cards=[]
var labels=["일섬","일격"]
var prior=-1
var sheet
var added=[]
var rare_layer
var chosen=-1
var panel
var anchor=0.
var gold=Color("f8d48c")
var ivory=Color("fff1d7")
var mist=Color("c8dbdb")
var mint=Color("b7efa9")
var finger=-1
var down=-1
var card_y=0.
func build(screen):
 ui=screen
 ui.board.add_child(self)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 size=ui.DESIGN
 ui.skills.hide()
 for i in 2:
  var chip=Control.new()
  chip.mouse_filter=Control.MOUSE_FILTER_IGNORE
  ui.place(self,chip,Rect2(693+i*151,775,132,122))
  cards.append(chip)
  skin(chip,i)
 rare_layer=Control.new()
 rare_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ui.roster_content.add_child(rare_layer)
 for k in RARE.size():
  var b=ui.action(rare_layer,Rect2(k%2*126,floori(k/2.)*110,102,102),"Rare"+str(k),show_art.bind(k))
  added.append(b)
  decorate(b,k,102)
 var foot=ui.roster_frame.get_node("AllHeroes")
 plate(foot)
 text(foot,"모두 보기",60,0,164,86,27,gold)
 for i in 4:box(foot,Rect2(35+16*(i%2),29+16*floori(i/2.),12,12),gold,gold,0,2)
 layout()
func layout():
 fit_motion()
 if sheet:fit_sheet()
 for c in cards:c.position.y=772+ui.skills.position.y
 if chosen>=0:show_info(chosen)
func text(host,value,x,y,w,h,sz,col,align=1,strong=true):
 var t=ui.text_at(host,value,Rect2(x,y,w,h),sz,col,align,strong)
 t.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return t
func box(host,area,fill,edge,b,r,shadow=0,glow=false):
 var item=ui.panel_at(host,area,fill,edge,b,r)
 var style=item.get_theme_stylebox("panel")
 if shadow>0:
  style.shadow_size=shadow
  style.shadow_color=Color("fdb74e8a") if glow else Color("02122170")
  style.shadow_offset=Vector2(0,0 if glow else 5)
 return item
func skin(c,i):
 for item in c.get_children():
  c.remove_child(item)
  item.queue_free()
 var on=i==chosen
 var edge=gold if on else Color("96cbd4" if i==0 else "c9b18a")
 var area=Rect2(Vector2.ZERO,c.size)
 box(c,area,Color("10252d"),edge,3 if on else 2,16,11 if on else 6,on)
 var ramp=ui.make_ramp([Color("436878" if on else "345461"),Color("1b3f4d"),Color("0b2028")],[0.,.55,1.])
 ui.add_gradient(c,area.grow(-3),ramp,13.)
 box(c,area.grow(-5),Color.TRANSPARENT,Color("dbf8fb44"),1,11)
 var ico=ui.app.picture(c,ui.skill_art[i].texture,Rect2(9,-9,114,114))
 ico.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 var locked=i==1 and ui.chain_lock.visible
 if locked:
  ico.modulate=Color(.82,.89,.92,.87)
  box(c,Rect2(94,7,31,32),Color("112333eb"),Color("97b1b4"),1,9)
  var lk=ui.app.picture(c,ui.SILVER_LOCK,Rect2(99,10,21,25))
  lk.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 var lip=box(c,Rect2(4,84,124,34),Color("0b202af5"),Color.TRANSPARENT,0,10)
 box(c,Rect2(13,84,106,1),Color("d3af6c" if on else "9fc9c680"),Color.TRANSPARENT,0,0)
 text(c,labels[i],0,83,132,35,19 if labels[i].length()>5 else 22,gold if on else ivory)
func choose(i):
 chosen=i
 for j in 2:skin(cards[j],j)
 show_info(i)
func sync():
 if current>=0:
  sync_motion()
  return
 if prior!=ui.selected:chosen=-1
 prior=ui.selected
 labels=[["일섬","일격"],["도발","진각"],["금학의 축복","단검 투척"],["물화살 연타","생명의 샘"],["낙인 불기둥","화염 문양"]][prior]
 for j in 2:skin(cards[j],j)
 show_info(chosen)

func amount(id,i,stats,level):
 if id=="saebom" and i==0:
  return preload("res://scripts/hunt_duel_local_squad.gd").saebom_per_mille(level)*.1
 if id=="gahui" and i==1:return HeroGrowth.gahui_heal(stats.hp,level)
 if id=="uram" and i==0:return stats.get("taunt",roundi(stats.skill*.5))
 return stats.get("chain",stats.skill) if i==1 else stats.skill

func show_info(i):
 if is_instance_valid(panel):
  remove_child(panel)
  panel.queue_free()
  panel=null
 if i<0:return
 var state=ui.app.model.state
 var id=HeroGrowth.HEROES[ui.selected]
 var locked=i==1 and ui.chain_lock.visible
 var lv=HeroGrowth.read(state,id).level if HeroGrowth.owns(state,id) else 1
 var more=lv<HeroGrowth.cap(state,id)
 var promote=not more and HeroGrowth.can_breakthrough(state,id)
 var stats=HeroGrowth.equipped(state,id,lv)
 var future=HeroGrowth.preview_breakthrough(state,id) if promote else HeroGrowth.equipped(state,id,lv+1) if more else stats
 var a=amount(id,i,stats,lv)
 var b=amount(id,i,future,lv+int(more))
 var bless=id=="saebom" and i==0
 var unit="평타 강화 · 10초" if bless else "아군 치유" if id=="gahui" and i==1 else "도발 피해" if id=="uram" and i==0 else "반격 피해" if id=="uram" else "피해"
 var line="1-1 전장 클리어 후 해금" if locked else "현재 레벨 한도에 도달했어요" if not more and not promote else ""
 var w=550
 var h=218 if line else 173
 anchor=cards[i].position.x+66-835+w/2.
 panel=Control.new()
 panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ui.place(self,panel,Rect2(835-w/2.,cards[i].position.y-h-20,w,h))
 box(panel,Rect2(0,0,w,h),Color("0e202bf9"),Color("e2bd79"),2,15,9)
 ui.add_gradient(panel,Rect2(4,4,w-8,h-8),ui.make_ramp([Color("254953"),Color("112c36"),Color("0c212c")],[0.,.5,1.]),12.)
 text(panel,labels[i],24,6,210,51,28,ivory,0)
 text(panel,"일반 스킬" if i==0 else "궁극기",211,10,140,44,21,gold)
 text(panel,"소모  %d SP"%(i+2),361,10,161,44,22,ivory,2)
 text(panel,"현재  Lv. %d"%lv,12,66,206,40,21,mist)
 text(panel,"돌파 후" if promote else "다음  Lv. %d"%(lv+1) if more else "성장 한도",251,66,182,40,21,gold)
 var fmt="%.1f%%" if bless else "%d"
 text(panel,unit+"  "+fmt%a,9,104,221,49,22 if bless else 25,ivory)
 text(panel,fmt%b if more or promote else "—",271,104,137,49,28,gold)
 if more or promote:
  box(panel,Rect2(410,108,115,39),Color("234a3c"),Color("759c698f"),1,10)
  text(panel,("+%.1f%%p" if bless else "+%d")%(b-a),410,107,115,40,21,mint)
 if line:
  box(panel,Rect2(25,160,500,1),Color("98b6b644"),Color.TRANSPARENT,0,0)
  text(panel,line,0,165,w,40,21,mist)
 var trim=Control.new()
 trim.mouse_filter=Control.MOUSE_FILTER_IGNORE
 panel.add_child(trim)
 trim.draw.connect(draw_trim.bind(trim,w,h,anchor))
func draw_trim(c,w,h,ax):
 for side in [-1,1]:
  var ctr=Vector2(w*.5,62)
  c.draw_line(ctr+Vector2(side*11,0),ctr+Vector2(side*(w*.5-23),0),Color("e2c58899"),1.6,true)
  var x=21 if side<0 else w-21
  var p=Vector2(x,62)
  c.draw_colored_polygon(PackedVector2Array([p+Vector2(-3,0),p+Vector2(0,-3),p+Vector2(3,0),p+Vector2(0,3)]),gold)
 c.draw_colored_polygon(PackedVector2Array([Vector2(w*.5-6,62),Vector2(w*.5,57),Vector2(w*.5+6,62),Vector2(w*.5,67)]),gold)
 c.draw_colored_polygon(PackedVector2Array([Vector2(ax-16,h-3),Vector2(ax,h+12),Vector2(ax+16,h-3)]),Color("0e222c"))
 c.draw_polyline(PackedVector2Array([Vector2(ax-16,h-1),Vector2(ax,h+13),Vector2(ax+16,h-1)]),gold,2.5,true)
 c.draw_polyline(PackedVector2Array([Vector2(239,118),Vector2(249,127),Vector2(239,136)]),gold,4,true)
func take(e):
 if current>=0:return false
 var mouse=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT
 if not (mouse or e is InputEventScreenTouch) or e.device==InputEvent.DEVICE_ID_EMULATION:return false
 var hit=-1
 for j in 2:
  if cards[j].get_global_rect().has_point(e.position):hit=j
 var ptr=-2 if mouse else e.index
 if e.pressed:
  if hit<0:
   if chosen!=-1:choose(-1)
   return false
  finger=ptr
  down=hit
  return true
 if finger!=ptr:return false
 finger=-1
 if hit==down and (mouse or not e.canceled):choose(-1 if chosen==hit else hit)
 return true

const RARE=[
 ["단군왕검","Dangun",0],
 ["주몽","Jumong",1],
 ["온조","Onjo",1],
 ["박혁거세","Hyeokgeose",1],
 ["김수로","Suro",1],
 ["진흥왕","Jinheung",1],
 ["선덕여왕","Seondeok",1],
 ["김유신","KimYusin",1],
 ["광개토대왕","Gwanggaeto",1],
 ["을지문덕","EuljiMundeok",1],
 ["연개소문","Yeon",1],
 ["근초고왕","Geunchogo",1],
 ["문무왕","Munmu",1],
 ["원효","Wonhyo",2],
 ["장보고","JangBogo",2],
 ["대조영","DaeJoyoung",2],
 ["왕건","WangGeon",3],
 ["강감찬","GangGamchan",3],
 ["공민왕","Gongmin",3],
 ["최영","ChoeYeong",3],
 ["김윤후","KimYunhu",3],
 ["지눌","Jinul",3],
 ["이성계","YiSeonggye",4],
 ["세종","Sejong",4],
 ["이순신","YiSunsin",4],
 ["허준","HeoJun",4],
 ["정조","Jeongjo",4],
 ["전봉준","JeonBongjun",4]
]
const ERA=["고조선","삼국과 가야","남북국","고려","조선"]
const ROOT="res://folio272/"
func rows():return ceili(RARE.size()/2.)
func bonus_owned():return int(HeroGrowth.owns(ui.app.model.state,"dangun"))
func plate(b):
 var r=Rect2(Vector2.ZERO,b.size)
 box(b,r,Color("102c35"),gold,2,13,5)
 ui.add_gradient(b,r.grow(-3),ui.make_ramp([Color("426570"),Color("203d48"),Color("162936")],[0.,.35,1.]),11.)
 box(b,r.grow(-6),Color.TRANSPARENT,Color("ecc98255"),1,8)
 b.button_down.connect(func():b.modulate=Color(1.28,1.19,1.08))
 b.button_up.connect(func():b.modulate=Color.WHITE)
func decorate(b,k,side):
 var rare=k>=0
 var m=-1-k
 var title=RARE[k][0] if rare else ui.DATA[m][0]
 var locked=(k!=0 or not bonus_owned()) if rare else not HeroGrowth.owns(ui.app.model.state,HeroGrowth.HEROES[m])
 var rim=Color("d7b475") if rare else Color("99c4cb")
 box(b,Rect2(0,0,side,side),Color("152735"),rim,2,13)
 ui.add_gradient(b,Rect2(3,3,side-6,side-6),ui.make_ramp([Color("2b3037"),Color("745138") if rare else Color("295261")],[0.,1.]),10.)
 var file=ROOT+RARE[k][1]+"Face.res" if rare else ""
 if rare and Motion.PROFILES.has(RARE[k][1]):
  var pic=ui.app.picture(b,Motion.face(RARE[k][1]),Rect2(4,3,side-8,side-34))
  pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
  pic.self_modulate=Color(.76,.81,.86,.89) if locked else Color.WHITE
 elif not rare or ResourceLoader.exists(file):
  var pic=ui.app.picture(b,load(file) if rare else ui.ROSTER_PORTRAITS[m],Rect2(6,3,side-12,side-12))
  pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
 else:
  box(b,Rect2(side*.5-25,side*.5-36,50,50),Color("743f2d"),Color("efc17a"),2,12)
  text(b,title.left(1),0,0,side,side-22,31,ivory)
 box(b,Rect2(3,side-30,side-6,27),Color("0d1e28ef"),Color.TRANSPARENT,0,7)
 text(b,title,0,side-31,side,28,17 if title.length()>4 else 19,ivory)
 if locked:
  var disc=box(b,Rect2(side-34,4,30,32),Color("0a1927eb"),Color("b0c6d0"),1,10)
  disc.mouse_filter=Control.MOUSE_FILTER_IGNORE
  var lock=ui.app.picture(disc,ui.SILVER_LOCK,Rect2(5,3,20,25))
  lock.mouse_filter=Control.MOUSE_FILTER_IGNORE
func dismiss():
 if sheet:
  sheet.queue_free()
  sheet=null
func fit_sheet():
 var bounds=ui.valley_viewport
 var veil=sheet.get_node("Veil")
 veil.position=bounds.position-Vector2.ONE
 veil.size=bounds.size+Vector2(2,2)
 if sheet.has_node("Scene"):
  var scene=sheet.get_node("Scene")
  var dim=scene.texture.get_size()
  scene.size=dim*maxf(bounds.size.x/dim.x,bounds.size.y/dim.y)
  scene.position=bounds.position+(bounds.size-scene.size)*Vector2(sheet.get_meta("offset"),.5)
func begin():
 dismiss()
 choose(-1)
 ui.stop_hold()
 ui.reset_swipe()
 sheet=Control.new()
 ui.place(ui.board,sheet,Rect2(Vector2.ZERO,ui.DESIGN))
 sheet.z_index=150
 var veil=ColorRect.new()
 veil.name="Veil"
 veil.color=Color("061522eb")
 sheet.add_child(veil)
 fit_sheet()
func closer():
 var close=ui.action(sheet,Rect2(1432,60,142,62),"Return",dismiss)
 plate(close)
 text(close,"닫기",0,0,142,62,26,ivory)
func list_all():
 begin()
 box(sheet,Rect2(60,39,1550,856),Color("102733"),Color("d7b67e"),2,21,13)
 text(sheet,"영웅 목록",0,52,1670,68,39,ivory)
 text(sheet,"레어",105,123,272,42,28,gold,0)
 box(sheet,Rect2(207,145,1334,1),Color("d7b67e77"),Color.TRANSPARENT,0,0)
 for k in RARE.size():
  var host=Control.new()
  host.mouse_filter=Control.MOUSE_FILTER_IGNORE
  ui.place(sheet,host,Rect2(107+(k%10)*146,178+floori(k/10.)*151,132,132))
  decorate(host,k,132)
 text(sheet,"정예",105,637,220,48,28,gold,0)
 text(sheet,"등록 대기",105,719,250,50,23,mist,0)
 box(sheet,Rect2(435,647,1,202),Color("d7b67e55"),Color.TRANSPARENT,0,0)
 text(sheet,"일반",507,637,190,48,28,gold,0)
 for j in ui.DATA.size():
  var c=Control.new()
  ui.place(sheet,c,Rect2(507+j*151,699,132,132))
  decorate(c,-j-1,132)
 closer()
func show_art(k):
 if Motion.PROFILES.has(RARE[k][1]):
  show_motion(k)
  return
 begin()
 var row=RARE[k]
 var era=row[2]
 sheet.set_meta("offset",.5 if k==0 else [.12,.5,.88][(k-1)%3])
 var bg=ui.app.picture(sheet,load(ROOT+"scene%d.res"%era),Rect2())
 bg.name="Scene"
 bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
 fit_sheet()
 var file=ROOT+row[1]+".res"
 if ResourceLoader.exists(file):
  var p=ui.app.picture(sheet,load(file),Rect2(515,75,640,709))
  p.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 else:
  box(sheet,Rect2(635,380,400,90),Color("102733e8"),gold,2,16)
  text(sheet,"초상화 준비 중",635,380,400,90,30,ivory)
 box(sheet,Rect2(582,778,506,113),Color("0b202af2"),Color("e9c681"),2,16,12)
 text(sheet,ERA[era]+"   ·   레어   ·   "+("보유" if k==0 and bonus_owned() else "미리보기"),582,787,506,36,22,gold)
 text(sheet,row[0],582,819,506,61,37,ivory)
 closer()

# Rare heroes are display-only until the roster has real recruitment and growth data.
const Motion=preload("res://rare289/actor.gd")
var actor
var landscape
var selection
var nation
var diamond
var current=-1
var reset_visible=false
var actor_pointer=-99
var actor_down=Vector2.ZERO

func show_motion(k):
 if current==k:
  actor.act()
  return
 ui.stop_hold()
 ui.reset_swipe()
 ui.cancel_celebration()
 ui.touch_voice.stop()
 ui.auto_voice_pending=false
 ui.gear.cancel()
 dismiss()
 chosen=-1
 show_info(-1)
 if not landscape:
  landscape=ui.app.picture(ui.world_view,null,Rect2())
  landscape.mouse_filter=Control.MOUSE_FILTER_IGNORE
  nation=text(ui.growth_panel,"",28,89,224,29,19,gold,0)
  diamond=text(ui.growth_panel,"◆",277,27,60,42,25,gold)
  selection=box(rare_layer,Rect2(0,0,102,102),Color.TRANSPARENT,Color("fff2af"),4,12)
  selection.mouse_filter=Control.MOUSE_FILTER_IGNORE
 if actor:
  ui.world_view.remove_child(actor)
  actor.queue_free()
 actor_pointer=-99
 if current<0:reset_visible=ui.debug_growth_reset.visible
 ui.debug_growth_reset.hide()
 current=k
 actor=Motion.new()
 ui.world_view.add_child(actor)
 actor.configure(RARE[k][1])
 landscape.texture=load(ROOT+"scene%d.res"%RARE[k][2])
 for c in [nation,diamond,selection,landscape]:c.show()
 selection.position=added[k].position
 ui.active_scene.hide()
 if is_instance_valid(ui.hero_video):ui.hero_video.paused=true
 fit_motion()
 ui.refresh()

func fit_motion():
 if current<0:return
 var rect=ui.valley_viewport
 var dim=landscape.texture.get_size()
 landscape.size=dim*maxf(rect.size.x/dim.x,rect.size.y/dim.y)
 landscape.position=rect.position+(rect.size-landscape.size)*Vector2(actor.profile[3],.5)

func leave_motion():
 if current<0:return
 current=-1
 actor_pointer=-99
 ui.world_view.remove_child(actor)
 actor.queue_free()
 actor=null
 for c in [nation,diamond,selection,landscape]:c.hide()
 ui.active_scene.show()
 ui.previous.show()
 ui.forward.show()
 ui.role_art.show()
 ui.debug_growth_reset.visible=reset_visible
 ui.refresh()
 ui.show_nav_hints()

func sync_motion():
 ui.previous.hide()
 ui.forward.hide()
 ui.role_art.hide()
 ui.hero_name.text=RARE[current][0]
 ui.role_name.text="레어"
 nation.text=actor.profile[2]
 ui.level_text.text="Lv. —"
 ui.xp_text.text="— XP"
 ui.remaining_text.hide()
 ui.xp_fill.hide()
 for i in 3:
  ui.growth_stat_names[i].text=["체력","공격","스킬"][i]
  ui.before_text[i].text="—"
  ui.after_text[i].text="—"
 ui.meat_icon.show()
 ui.meat_text.text="보유 %d"%int(ui.app.model.state.get("meat",0))
 ui.growth_hint.text="영입 후에 성장할 수 있어요"
 ui.upgrade.disabled=true
 ui.status_plate.show()
 ui.upgrade.get_node("ApprovedCTA").hide()
 ui.cta_label.text="미영입"
 ui.upgrade.accessibility_name="미영입"
 ui.cta_label.add_theme_color_override("font_color",Color("e3e9e5"))
 ui.chain_lock.hide()
 labels=["일반 스킬","궁극기"]
 for i in 2:
  ui.skill_art[i].texture=null
  var c=cards[i]
  skin(c,i)
  var col=Color("8fc6d67a" if i==0 else "efc77e7a")
  for r in [12,17]:
   var d=box(c,Rect2(66-r,44-r,2*r,2*r),Color.TRANSPARENT,col,1,4)
   d.pivot_offset=d.size*.5
   d.rotation=PI*.25
  box(c,Rect2(63,41,6,6),col,col,1,3)

func motion_pointer(index,point,pressed):
 if pressed:
  if actor_pointer==-99 and not ui.growth_panel.get_global_rect().has_point(point) and ui.is_swipe_origin(point) and ui.is_hero_action_point(point):
   actor_pointer=index
   actor_down=point
   return true
 elif actor_pointer==index:
  actor_pointer=-99
  if point.distance_to(actor_down)<ui.SWIPE_SLOP*ui.board.scale.x:actor.act()
  return true
 return false
