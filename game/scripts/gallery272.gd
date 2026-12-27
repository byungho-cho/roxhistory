extends Control
const Decor=preload("res://scripts/portrait_fx/ornament.gd")
const AIR=[Color("ffcf87"),Color("ffd8a4"),Color("ffca8a"),Color("c1e7da"),Color("e1eaff")]
var paper
var seal
const Trim=preload("res://scripts/popup_trim.gd")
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
 ui.place(ui.roster_frame,Decor.new(Decor.Part.TITLE,gold),Rect2(0,0,280,58))
 for j in ui.roster.size():
  var base=ui.roster[j]
  decorate(base,-1-j,102)
  ui.locks.append(base.get_node("SilverLock"))
  box(base,Rect2(0,0,102,102),Color.TRANSPARENT,Color("fff7c7"),4,10).name="ActiveEdge"
  base.move_child(base.get_node("Ascended"),-1)
 for k in HISTORICAL.size():
  var b=ui.action(rare_layer,Rect2(ui.ROSTER_GUTTER+(k+ui.DATA.size())%2*126,floori((k+ui.DATA.size())/2.)*ROSTER_STEP+ROSTER_TOP,ROSTER_SIDE,ROSTER_SIDE),"Person"+str(k),show_art.bind(k))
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
  var lk=ui.app.picture(c,ui.SILVER_LOCK,Rect2(97,10,25,25))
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
 Trim.rim(panel,"clip",.94)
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

# Name, stable art key, era, display tier. Ownership and progression use HeroGrowth.
const HISTORICAL=[
 ["단군왕검", "Dangun", 0, 1],
 ["주몽", "Jumong", 1, 1],
 ["온조", "Onjo", 1, 1],
 ["박혁거세", "Hyeokgeose", 1, 1],
 ["김수로", "Suro", 1, 1],
 ["진흥왕", "Jinheung", 1, 1],
 ["선덕여왕", "Seondeok", 1, 1],
 ["김유신", "KimYusin", 1, 1],
 ["광개토대왕", "Gwanggaeto", 1, 1],
 ["을지문덕", "EuljiMundeok", 1, 1],
 ["연개소문", "Yeon", 1, 1],
 ["근초고왕", "Geunchogo", 1, 1],
 ["문무왕", "Munmu", 1, 1],
 ["원효", "Wonhyo", 2, 1],
 ["장보고", "JangBogo", 2, 1],
 ["대조영", "DaeJoyoung", 2, 1],
 ["왕건", "WangGeon", 3, 1],
 ["강감찬", "GangGamchan", 3, 1],
 ["공민왕", "Gongmin", 3, 1],
 ["최영", "ChoeYeong", 3, 1],
 ["김윤후", "KimYunhu", 3, 1],
 ["이성계", "YiSeonggye", 4, 1],
 ["세종", "Sejong", 4, 1],
 ["이순신", "YiSunsin", 4, 1],
 ["허준", "HeoJun", 4, 1],
 ["정조", "Jeongjo", 4, 1],
 ["전봉준", "JeonBongjun", 4, 1],
 ["위만", "H001", 0, 2],
 ["김춘추", "H107", 1, 2],
 ["고국천왕", "H110", 1, 2],
 ["장수왕", "H114", 1, 2],
 ["무령왕", "H121", 1, 2],
 ["구형왕", "H126", 1, 2],
 ["의상", "H202", 2, 2],
 ["신문왕", "H203", 2, 2],
 ["최치원", "H207", 2, 2],
 ["발해 무왕", "H209", 2, 2],
 ["발해 문왕", "H210", 2, 2],
 ["견훤", "H212", 2, 2],
 ["궁예", "H213", 2, 2],
 ["서희", "H302", 3, 2],
 ["현종", "H303", 3, 2],
 ["윤관", "H305", 3, 2],
 ["양규", "H306", 3, 2],
 ["최충헌", "H310", 3, 2],
 ["지눌", "H312", 3, 2],
 ["배중손", "H315", 3, 2],
 ["최무선", "H321", 3, 2],
 ["이종무", "H403", 4, 2],
 ["최윤덕", "H404", 4, 2],
 ["김종서", "H405", 4, 2],
 ["장영실", "H406", 4, 2],
 ["권율", "H413", 4, 2],
 ["김시민", "H414", 4, 2],
 ["곽재우", "H415", 4, 2],
 ["임경업", "H417", 4, 2],
 ["준왕", "H002", 0, 3],
 ["우거왕", "H003", 0, 3],
 ["지증왕", "H101", 1, 3],
 ["이사부", "H102", 1, 3],
 ["법흥왕", "H103", 1, 3],
 ["자장", "H106", 1, 3],
 ["미천왕", "H111", 1, 3],
 ["소수림왕", "H112", 1, 3],
 ["혜자", "H115", 1, 3],
 ["양만춘", "H118", 1, 3],
 ["성왕", "H122", 1, 3],
 ["법명", "H123", 1, 3],
 ["허황옥", "H125", 1, 3],
 ["혜초", "H204", 2, 3],
 ["김대성", "H205", 2, 3],
 ["발해 선왕", "H211", 2, 3],
 ["광종", "H301", 3, 3],
 ["묘청", "H307", 3, 3],
 ["김부식", "H308", 3, 3],
 ["정중부", "H309", 3, 3],
 ["의천", "H311", 3, 3],
 ["최우", "H313", 3, 3],
 ["일연", "H316", 3, 3],
 ["박서", "H317", 3, 3],
 ["노국대장공주", "H319", 3, 3],
 ["문익점", "H320", 3, 3],
 ["정몽주", "H323", 3, 3],
 ["태종", "H402", 4, 3],
 ["성종", "H407", 4, 3],
 ["이황", "H410", 4, 3],
 ["이이", "H411", 4, 3],
 ["류성룡", "H412", 4, 3],
 ["광해군", "H416", 4, 3],
 ["정약용", "H420", 4, 3],
 ["김만덕", "H421", 4, 3],
 ["흥선 대원군", "H422", 4, 3],
 ["최제우", "H423", 4, 3]
]
const ERA=["고조선","삼국과 가야","남북국","고려","조선"]
func plate(b):
 var r=Rect2(Vector2.ZERO,b.size)
 box(b,r,Color("102c35"),gold,2,13,5)
 ui.add_gradient(b,r.grow(-3),ui.make_ramp([Color("426570"),Color("203d48"),Color("162936")],[0.,.35,1.]),11.)
 box(b,r.grow(-6),Color.TRANSPARENT,Color("ecc98255"),1,8)
 b.button_down.connect(func():b.modulate=Color(1.28,1.19,1.08))
 b.button_up.connect(func():b.modulate=Color.WHITE)
# Stable historical art IDs only. Never add gallery entries to the playable party.
const TOUCH_AUDIO={
 "Dangun": [preload("res://assets/audio/touch326/Dangun.ogg"), -11.9],
 "Jumong": [preload("res://assets/audio/touch326/Jumong.ogg"), -11.0],
 "Onjo": [preload("res://assets/audio/touch326/Onjo.ogg"), -12.5],
 "Hyeokgeose": [preload("res://assets/audio/touch326/Hyeokgeose.ogg"), -11.9],
 "Suro": [preload("res://assets/audio/touch326/Suro.ogg"), -12.3],
 "Jinheung": [preload("res://assets/audio/touch326/Jinheung.ogg"), -12.2],
 "Seondeok": [preload("res://assets/audio/touch326/Seondeok.ogg"), -10.9],
 "KimYusin": [preload("res://assets/audio/touch326/KimYusin.ogg"), -9.7],
 "Gwanggaeto": [preload("res://assets/audio/touch326/Gwanggaeto.ogg"), -11.3],
 "EuljiMundeok": [preload("res://assets/audio/touch326/EuljiMundeok.ogg"), -11.5],
 "Yeon": [preload("res://assets/audio/touch326/Yeon.ogg"), -9.9],
 "Geunchogo": [preload("res://assets/audio/touch326/Geunchogo.ogg"), -10.7],
 "Munmu": [preload("res://assets/audio/touch326/Munmu.ogg"), -10.3],
 "Wonhyo": [preload("res://assets/audio/touch326/Wonhyo.ogg"), -10.3],
 "JangBogo": [preload("res://assets/audio/touch326/JangBogo.ogg"), -9.5],
 "DaeJoyoung": [preload("res://assets/audio/touch326/DaeJoyoung.ogg"), -13.6],
 "WangGeon": [preload("res://assets/audio/touch326/WangGeon.ogg"), -10.6],
 "GangGamchan": [preload("res://assets/audio/touch326/GangGamchan.ogg"), -10.3],
 "Gongmin": [preload("res://assets/audio/touch326/Gongmin.ogg"), -13.1],
 "ChoeYeong": [preload("res://assets/audio/touch326/ChoeYeong.ogg"), -10.1],
 "KimYunhu": [preload("res://assets/audio/touch326/KimYunhu.ogg"), -9.4],
 "YiSeonggye": [preload("res://assets/audio/touch326/YiSeonggye.ogg"), -12.0],
 "Sejong": [preload("res://assets/audio/touch326/Sejong.ogg"), -11.4],
 "YiSunsin": [preload("res://assets/audio/touch326/YiSunsin.ogg"), -9.2],
 "HeoJun": [preload("res://assets/audio/touch326/HeoJun.ogg"), -7.5],
 "Jeongjo": [preload("res://assets/audio/touch326/Jeongjo.ogg"), -13.1],
 "JeonBongjun": [preload("res://assets/audio/touch326/JeonBongjun.ogg"), -11.4],
 "elite": [preload("res://assets/audio/touch326/elite.ogg"), -3.8],
 "normal": [preload("res://assets/audio/touch326/normal.ogg"), -5.7],
}
func play_touch(k):
 var row=HISTORICAL[k]
 var key=row[1] if row[3]==1 else {2:"elite",3:"normal"}.get(row[3],"")
 var track=TOUCH_AUDIO.get(key)
 if current==k and actor is Still and actor.sound:track=[actor.sound,-2. if row[3]==2 else -3.]
 var player=ui.touch_voice
 if not track or not track[0]:
  player.stop()
  push_error("Missing level-up touch sound: "+str(row[1]))
  return
 if player.playing and player.stream==track[0]:return
 player.stop()
 player.stream=track[0]
 player.volume_db=track[1]
 player.stream_paused=false
 player.play()

func dismiss():
 ui.touch_voice.stop()
 ui.auto_voice_pending=false
 grid_pointer=-10
 if is_instance_valid(grid):scroll_y=grid.scroll_vertical
 grid=null
 if sheet:
  sheet.hide()
  sheet.queue_free()
  sheet=null
func fit_sheet():
 var bounds=ui.valley_viewport
 if sheet.has_node("Header") and sheet.has_node("Grid"):
  var safe=ui.app.safe/ui.board.scale.x
  var scale_x=clampf((bounds.size.x-2*maxf(0,safe.x-26))/1670.,.5,1.12)
  sheet.scale=Vector2.ONE*scale_x
  var panel_size=bounds.size/scale_x
  var start_y=maxf(0.,safe.y/scale_x-15.)
  sheet.position=Vector2(835.,bounds.position.y)-Vector2(835.*scale_x,0)
  sheet.get_node("Header").position.y=start_y
  grid.position=Vector2(32,116+start_y)
  grid.size=Vector2(1606,maxf(140,panel_size.y-124-start_y-safe.y/scale_x))
  bounds=Rect2(Vector2((1670.-panel_size.x)*.5,0),panel_size)
 var veil=sheet.get_node("Veil")
 veil.position=bounds.position-Vector2.ONE
 veil.size=bounds.size+Vector2(2,2)
func begin():
 dismiss()
 if current<0:choose(-1)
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
const ROSTER_TOP=15
const ROSTER_STEP=119
const ROSTER_SIDE=102
const GRID_SIDE=171
const GRID_STEP=196
const GRID_TOP=22
const RANK=["전체","레어","정예","일반"]
const TAGS=["고조선","삼국·가야","남북국","고려","조선"]
const EDGES=[Color("ffe2aa"),Color("ffcf6c"),Color("7dcaff"),Color("dce4e8")]
const SHADES=[Color("574224"),Color("704218"),Color("174780"),Color("3f505e")]
const LIGHT=[Color("ffffff"),Color("ffd376"),Color("67bbff"),Color("e4eaec")]
const RIBBON_SHEET=preload("res://folio300/era_ribbon.res")
var ribbon_cache={}
func ribbon_for(fabric,variant):
 var key=fabric*3+variant
 if not ribbon_cache.has(key):
  var t=AtlasTexture.new()
  t.atlas=RIBBON_SHEET
  t.region=Rect2(4+fabric*210,2+variant*64,[128,162,202][variant],60)
  t.filter_clip=true
  ribbon_cache[key]=t
 return ribbon_cache[key]
const ROOT="res://folio272/"
const ART="res://folio275/"
var selected_rank=0
var listing=[]
var ramps={}
func rows():return ceili((HISTORICAL.size()+ui.DATA.size())/2.)
func bonus_owned():return int(HeroGrowth.owns(ui.app.model.state,"dangun"))
func rank_of(k):return 1 if k<0 else HISTORICAL[k][3]
func tier(k):return RANK[rank_of(k)]
func tag(k):return "가상인물" if k<0 else TAGS[HISTORICAL[k][2]]
const FOUNDERS=["hangyeol","uram","saebom","gahui","bau"]
func portrait(k):
 var key=FOUNDERS[-1-k] if k<0 else HISTORICAL[k][1]
 return load("res://folio295/"+key+".res")
func figure(k):
 return load((ROOT if rank_of(k)==1 else ART)+HISTORICAL[k][1]+".res")
# Local blur on the nameplate only. One shared material, no viewport capture.
var plate_blur:ShaderMaterial
var bottom_dim:Texture2D
func blurred_art():
 if plate_blur==null:
  var sh=Shader.new()
  sh.code="""
shader_type canvas_item;
varying vec4 modulation;
void vertex(){modulation=COLOR;}
void fragment(){
 vec2 x=vec2(0.013,0.0);
 vec2 y=vec2(0.0,0.013);
 vec4 c=texture(TEXTURE,UV)*4.0;
 c+=(texture(TEXTURE,UV-x)+texture(TEXTURE,UV+x)+texture(TEXTURE,UV-y)+texture(TEXTURE,UV+y))*2.0;
 c+=texture(TEXTURE,UV-x-y)+texture(TEXTURE,UV+x-y)+texture(TEXTURE,UV-x+y)+texture(TEXTURE,UV+x+y);
 COLOR=c*(1.0/16.0)*modulation;
}
"""
  plate_blur=ShaderMaterial.new()
  plate_blur.shader=sh
 return plate_blur
func decorate(b,k,side):
 var title=HISTORICAL[k][0] if k>=0 else ui.DATA[-1-k][0]
 var rank=rank_of(k)
 var rim=EDGES[rank]
 var big=side>115
 var label=tag(k)
 b.set_meta("semantic_text",title)
 b.accessibility_name=title+" · "+label+" · "+tier(k)
 b.set_process(false)
 if not ramps.has(rank):
  ramps[rank]=ui.make_ramp([SHADES[rank].darkened(.38),LIGHT[rank].darkened(.24),SHADES[rank].darkened(.56)],[0.,.55,1.])
 box(b,Rect2(0,0,side,side),Color("343537"),Color.TRANSPARENT,0,10)
 var gap=9 if big else 7
 var bar=32 if big else 22
 var plate=Rect2(2,side-bar-2,side-4,bar)
 ui.add_gradient(b,Rect2(2,2,side-4,side-4),ramps[rank],8.)
 var field=Control.new()
 field.clip_contents=true
 field.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ui.place(b,field,Rect2(3,3,side-6,side-9))
 # Keep the tag one third above the rim. Anchor the artwork to the same baseline.
 var th=24 if big else 18
 var tag_y=-th/3.0
 var inset=th+tag_y-field.position.y
 var width=field.size.x-inset
 ui.place(field,Decor.new(Decor.Part.PORTRAIT,rim),Rect2(Vector2.ZERO,field.size))
 var pic=ui.app.picture(field,portrait(k),Rect2(inset*.5,inset,width,width))
 pic.name="Portrait"
 pic.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var frost=Control.new()
 frost.name="PlateBlur"
 frost.mouse_filter=Control.MOUSE_FILTER_IGNORE
 frost.clip_contents=true
 ui.place(b,frost,Rect2(3,plate.position.y,side-6,bar-5))
 var soft=ui.app.picture(frost,pic.texture,Rect2(pic.position+field.position-frost.position,pic.size))
 soft.stretch_mode=pic.stretch_mode
 soft.mouse_filter=Control.MOUSE_FILTER_IGNORE
 soft.material=blurred_art()
 if not bottom_dim:bottom_dim=ui.make_ramp([Color("090b0e00"),Color("090b0e54"),Color("090b0ec4")],[0.,.52,1.])
 ui.add_gradient(b,Rect2(2,plate.position.y-gap,side-4,bar+gap),bottom_dim,8.)
 var shade=box(b,plate,Color(0.025,0.03,0.04,0.90),Color.TRANSPARENT,0,8)
 shade.name="Nameplate"
 var style=shade.get_theme_stylebox("panel")
 style.corner_radius_top_left=0
 style.corner_radius_top_right=0
 style.anti_aliasing=true
 style.anti_aliasing_size=1.25
 # Draw the outer edge last, independent of the portrait and nameplate.
 box(b,Rect2(0,0,side,side),Color.TRANSPARENT,rim,2,10).name="CardRim"
 var fs=24 if big else 17
 while fs>10 and ui.bold.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>plate.size.x-6:fs-=1
 text(b,title,plate.position.x,plate.position.y-1,plate.size.x,bar,fs,Color("fffdf5")).name="HeroName"
 var sz=18 if big else 14
 var n=27 if big else 19
 var tw=ceili(ui.bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x)+(31 if big else 22)
 # Keep the reference layout at 1280x720, scaled together with the cards.
 var tag_x=-8.0/(0.7493 if big else 720.0/ui.DESIGN.y)
 var badge=Control.new()
 badge.name="EraTag"
 badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ui.place(b,badge,Rect2(tag_x,tag_y,tw,th))
 badge.z_index=1
 var fabric=0 if k<0 else rank
 var variant=clampi(label.length()-2,0,2)
 var stamp=ui.app.picture(badge,ribbon_for(fabric,variant),Rect2(0,0,tw,th*1.25))
 stamp.name="Ribbon"
 stamp.mouse_filter=Control.MOUSE_FILTER_IGNORE
 stamp.stretch_mode=TextureRect.STRETCH_SCALE
 var caption=text(b,label,tag_x+(4 if big else 3),tag_y-(2 if big else 2.5),tw,th,sz,Color("fff7de") if rank==1 else Color.WHITE)
 caption.name="EraName"
 caption.z_index=1
 caption.add_theme_color_override("font_shadow_color",Color("100904cc"))
 caption.add_theme_constant_override("shadow_offset_x",0)
 caption.add_theme_constant_override("shadow_offset_y",1)

 if k!=0 or not bonus_owned():
  box(b,Rect2(side-n-gap-2,gap-2,n+4,n+4),Color("051420de"),Color(rim,.65),1,10).name="LockSeat"
  var lock=ui.app.picture(b,ui.SILVER_LOCK,Rect2(side-n-gap,gap,n,n))
  lock.name="SilverLock"
  var seat=b.get_node("LockSeat")
  lock.visibility_changed.connect(func():seat.visible=lock.visible)
  lock.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  lock.mouse_filter=Control.MOUSE_FILTER_IGNORE
  if k<0:lock.visible=not HeroGrowth.owns(ui.app.model.state,HeroGrowth.HEROES[-1-k])
  seat.visible=lock.visible
 b.button_down.connect(func():b.modulate=Color(1.18,1.14,1.07))
 b.button_up.connect(func():b.modulate=Color.WHITE)
func back():
 dismiss()
func top_button(label,rect,key,cb):
 var b=ui.action(sheet,rect,key,cb)
 plate(b)
 text(b,label,0,0,rect.size.x,rect.size.y,26,ivory)
 return b
enum { BY_NAME, BY_ERA }
var sort_mode=BY_NAME
func sort_by(mode):
 if sort_mode==mode:return
 sort_mode=mode
 scroll_y=0
 if grid:grid.scroll_vertical=0
 list_all(selected_rank)
func name_for(k):return ui.DATA[-1-k][0] if k<0 else HISTORICAL[k][0]
func era_for(k):return -1 if k<0 else HISTORICAL[k][2]
func list_all(rank=0):
 begin()
 if selected_rank!=rank:scroll_y=0
 selected_rank=rank
 sheet.get_node("Veil").color=Color("091d25")
 var head=Control.new()
 head.name="Header"
 ui.place(sheet,head,Rect2(0,0,1670,126))
 box(head,Rect2(32,109,1606,2),Color("92764b"),Color.TRANSPARENT,0,0)
 text(head,"영웅 목록",43,20,193,68,38,ivory,0)
 var counts=[HISTORICAL.size()+ui.DATA.size(),ui.DATA.size(),0,0]
 var arr=[]
 for j in ui.DATA.size():arr.append(-j-1)
 for k in HISTORICAL.size():
  counts[rank_of(k)]+=1
  arr.append(k)
 for t in RANK.size():
  var on=rank==t
  var b=ui.action(head,Rect2(247+181*t,22,168,64),"Grade"+str(t),list_all.bind(t))
  box(b,Rect2(0,0,168,64),SHADES[t] if on else Color("0b232d"),EDGES[t] if on else Color("40606a"),2 if on else 1,11)
  if on:box(b,Rect2(19,60,130,3),EDGES[t],EDGES[t],0,1)
  text(b,"%s(%d)"%[RANK[t],counts[t]],0,0,168,64,26,ivory if on else EDGES[t])
 box(head,Rect2(1088,24,348,60),Color("061419"),Color("34535b"),1,10)
 for j in [BY_NAME,BY_ERA]:
  var b=ui.action(head,Rect2(1092+j*170,27,168,54),"Sort"+str(j),sort_by.bind(j))
  if j==sort_mode:box(b,Rect2(0,0,168,54),Color("25434b"),Color("b5935c"),1,8)
  text(b,["이름별","시대별"][j],0,0,168,54,24,ivory if j==sort_mode else Color("a2bbbf"))
 var close=ui.action(head,Rect2(1494,22,130,64),"Return",dismiss)
 Trim.face(close,"teal",false)
 text(close,"닫기",0,0,130,64,26,ivory)
 listing=arr.filter(func(k):return not rank or rank_of(k)==rank)
 listing.sort_custom(func(a,b):
  if rank_of(a)!=rank_of(b):return rank_of(a)<rank_of(b)
  if sort_mode==BY_ERA and era_for(a)!=era_for(b):return era_for(a)<era_for(b)
  if sort_mode==BY_ERA and a<0 and b<0:return a>b  # Base hero ids follow roster order: -1 to -5.
  return name_for(a)<name_for(b))
 var cols=8
 var side=GRID_SIDE
 var sx=196
 var sy=GRID_STEP
 grid=ScrollContainer.new()
 grid.name="Grid"
 grid.clip_contents=true
 grid.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 grid.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
 ui.place(sheet,grid,Rect2(83,146,1504,748))
 var rail=grid.get_v_scroll_bar()
 for key in ["scroll","grabber","grabber_highlight","grabber_pressed"]:
  var skin_bar=StyleBoxFlat.new()
  skin_bar.bg_color=Color("36505a") if key=="scroll" else Color("deb36e")
  skin_bar.set_corner_radius_all(6)
  skin_bar.content_margin_left=6
  skin_bar.content_margin_right=6
  rail.add_theme_stylebox_override(key,skin_bar)
 var cells=Control.new()
 cells.name="Cards"
 cells.mouse_filter=Control.MOUSE_FILTER_IGNORE
 cells.custom_minimum_size=Vector2(1580,0)
 grid.add_child(cells)
 var row_y=GRID_TOP if sort_mode==BY_NAME else 2
 var col=0
 var last_era=-2
 var last_grade=-1
 for k in listing:
  var era=era_for(k)
  var grade=rank_of(k)
  if sort_mode==BY_ERA and (grade!=last_grade or era!=last_era):
   if col!=0:row_y+=sy
   col=0
   last_era=era
   last_grade=grade
   var title="가상인물" if era<0 else ERA[era]
   if rank==0:title=RANK[grade]+"  ·  "+title
   var line_start=57+ceili(ui.bold.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x)
   var section=text(cells,title,25,row_y,line_start,54,30,EDGES[grade],0)
   section.name="Era%d_%d"%[grade,era+1]
   box(cells,Rect2(line_start,row_y+28,1574-line_start,2),Color("786648"),Color.TRANSPARENT,0,0)
   row_y+=54+GRID_TOP
  var b=ui.action(cells,Rect2(28+col*sx,row_y,side,side),"Pick"+str(k+5),pick.bind(k))
  decorate(b,k,side)
  b.mouse_filter=Control.MOUSE_FILTER_PASS
  col+=1
  if col==cols:
   col=0
   row_y+=sy
 cells.custom_minimum_size.y=row_y+(sy if col>0 else 0)-sy+side+5
 fit_sheet()
 if scroll_y>0:grid.set_deferred("scroll_vertical",scroll_y)
var grid:ScrollContainer
var scroll_y=0
var grid_pointer=-10
var grid_start=Vector2.ZERO
var grid_origin=0
var grid_moved=false
func card_contains(card,point):
 return card.get_rect().has_point(point) or card.get_node("EraTag").get_rect().has_point(point-card.position)
func grid_input(e):
 if not is_instance_valid(grid) or not sheet or not sheet.has_node("Grid"):return false
 if e.device==InputEvent.DEVICE_ID_EMULATION:return false
 var mouse=e is InputEventMouseButton or e is InputEventMouseMotion
 if not mouse and not (e is InputEventScreenTouch or e is InputEventScreenDrag):return false
 var p=grid.get_global_transform_with_canvas().affine_inverse()*e.position
 var ptr=-1 if mouse else e.index
 var inside=Rect2(Vector2.ZERO,grid.size-Vector2(20,0)).has_point(p)
 if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:
  if not inside or e.button_index not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:return false
  if e.pressed:grid.scroll_vertical+=roundi(130*e.factor)*(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
  return true
 if e is InputEventMouseMotion or e is InputEventScreenDrag:
  if ptr!=grid_pointer:return false
  if p.distance_to(grid_start)>12:grid_moved=true
  if grid_moved:grid.scroll_vertical=grid_origin+roundi(grid_start.y-p.y)
  return true
 if e.pressed:
  if not inside or grid_pointer!=-10:return false
  grid_pointer=ptr
  grid_moved=false
  grid_start=p
  grid_origin=grid.scroll_vertical
  return true
 if ptr!=grid_pointer:return false
 grid_pointer=-10
 if inside and not e.canceled and not grid_moved and p.distance_to(grid_start)<=12:
  var q=p+Vector2(0,grid.scroll_vertical)
  for k in listing:
   var b=grid.get_node("Cards/Pick"+str(k+5))
   if card_contains(b,q) and card_contains(b,grid_start+Vector2(0,grid_origin)):
    b.pressed.emit()
    break
 return true
func pick(k):
 if k<0:
  dismiss()
  ui.choose(-1-k)
  ui.roster_scroll.scroll_vertical=0
 else:show_art(k,true)
func show_art(k,_via_grid=false):
 if sheet:dismiss()
 show_motion(k)
 ui.roster_scroll.scroll_vertical=maxi(0,int(added[k].position.y)-ROSTER_STEP-ROSTER_TOP)

const Still=preload("res://scripts/portrait_fx/still.gd")
const Motion=preload("res://rare289/actor.gd")
var actor
var landscape
var selection
var nation
var grade_badge
var base_name_size
var base_level_color
var founder_level=0
var current=-1
var reset_visible=false
var actor_pointer=-99
var actor_down=Vector2.ZERO

func show_motion(k):
 if current==k:
  trigger_actor()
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
  landscape.material=ShaderMaterial.new()
  landscape.material.shader=preload("res://scripts/portrait_fx/atmosphere.gdshader")
  paper=Decor.new(Decor.Part.RECORD,gold)
  ui.place(ui.growth_panel,paper,Rect2(0,0,363,520))
  ui.growth_panel.move_child(paper,1)
  seal=Decor.new(Decor.Part.SEAL,gold)
  ui.place(ui.status_plate,seal,Rect2(0,0,311,68))
  base_level_color=ui.level_text.get_theme_color("font_color")
  base_name_size=ui.hero_name.get_theme_font_size("font_size")
  nation=text(ui.growth_panel,"",28,86,224,29,20,gold,0)
  grade_badge=preload("res://scripts/portrait_fx/grade_badge.gd").new()
  grade_badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
  ui.place(ui.growth_panel,grade_badge,Rect2(269,25,76,68))
  # A selection cue distinct from the gold rarity rim. Stay inside the left scroll gutter.
  selection=box(rare_layer,Rect2(0,0,ROSTER_SIDE,ROSTER_SIDE),Color.TRANSPARENT,Color("fff4be"),4,11)
  var marker=Polygon2D.new()
  marker.position=Vector2(0,ROSTER_SIDE*.48)
  marker.polygon=PackedVector2Array([Vector2(-11,-15),Vector2(10,0),Vector2(-11,15),Vector2(-7,0)])
  marker.color=Color("39220e")
  selection.add_child(marker)
  var inset=Polygon2D.new()
  inset.polygon=PackedVector2Array([Vector2(-8,-10),Vector2(7,0),Vector2(-8,10),Vector2(-5,0)])
  inset.vertex_colors=PackedColorArray([Color("ffdf76"),Color("ffffed"),Color("db831b"),Color("ffcf51")])
  marker.add_child(inset)
  selection.mouse_filter=Control.MOUSE_FILTER_IGNORE
 if actor:
  ui.world_view.remove_child(actor)
  actor.queue_free()
 actor_pointer=-99
 if current<0:reset_visible=ui.debug_growth_reset.visible
 ui.debug_growth_reset.hide()
 current=k
 founder_level=int(HeroGrowth.read(ui.app.model.state,"dangun").level) if k==0 else 0
 actor=Motion.new() if Motion.PROFILES.has(HISTORICAL[k][1]) else Still.new()
 ui.world_view.add_child(actor)
 if actor is Still:actor.configure(HISTORICAL[k][1],figure(k),ERA[era_for(k)])
 else:actor.configure(HISTORICAL[k][1])
 if actor.active==1:play_touch(k)
 landscape.material.set_shader_parameter("air",AIR[era_for(k)])
 landscape.texture=load(ROOT+"scene%d.res"%HISTORICAL[k][2])
 for c in [nation,grade_badge,selection,landscape,paper,seal]:c.show()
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
 landscape.material.set_shader_parameter("focus_uv",(rect.get_center()-landscape.position)/landscape.size)
 landscape.material.set_shader_parameter("visible_uv",rect.size/landscape.size)

func leave_motion():
 if current<0:return
 ui.touch_voice.stop()
 current=-1
 actor_pointer=-99
 ui.world_view.remove_child(actor)
 actor.queue_free()
 actor=null
 for c in [nation,grade_badge,selection,landscape,paper,seal]:c.hide()
 ui.active_scene.show()
 ui.previous.show()
 ui.forward.show()
 ui.role_art.show()
 ui.role_name.show()
 ui.hero_name.add_theme_font_size_override("font_size",base_name_size)
 ui.level_text.add_theme_color_override("font_color",base_level_color)
 for arrow in ui.growth_arrows:arrow.show()
 for stat in ui.growth_stat_names:stat.position.x=26
 ui.debug_growth_reset.visible=reset_visible
 ui.refresh()
 ui.show_nav_hints()

func sync_motion():
 ui.previous.hide()
 ui.forward.hide()
 ui.role_art.hide()
 var founder_owned=current==0 and bonus_owned()==1
 if founder_owned:
  var level=int(HeroGrowth.read(ui.app.model.state,"dangun").level)
  if level>founder_level:actor.act()
  founder_level=level
 ui.hero_name.text=HISTORICAL[current][0]
 ui.role_name.hide()
 var grade=rank_of(current)
 var change_grade=grade_badge.grade!=grade
 grade_badge.set_grade(grade,tier(current))
 if change_grade and not ui.app.settings.get_value("app","reduce_motion",false):grade_badge.illuminate()
 paper.accent=EDGES[grade]
 paper.queue_redraw()
 seal.accent=EDGES[grade]
 seal.queue_redraw()
 var name_size=base_name_size
 while name_size>28 and ui.bold.get_string_size(ui.hero_name.text,HORIZONTAL_ALIGNMENT_LEFT,-1,name_size).x>232:
  name_size-=1
 ui.hero_name.add_theme_font_size_override("font_size",name_size)
 nation.add_theme_color_override("font_color",LIGHT[grade])
 ui.level_text.add_theme_color_override("font_color",LIGHT[grade])
 nation.text=actor.profile[2]
 ui.level_text.text=("Lv. %d"%founder_level) if founder_owned else "Lv. —"
 ui.xp_text.text="— XP"
 ui.remaining_text.hide()
 ui.xp_fill.hide()
 for i in 3:
  ui.growth_stat_names[i].text=["체력","공격","스킬"][i]
  ui.growth_stat_names[i].position.x=69
  ui.growth_arrows[i].hide()
  ui.before_text[i].text=""
  ui.after_text[i].add_theme_color_override("font_color",Color("cad9df"))
  ui.after_text[i].text="—"
 ui.meat_icon.show()
 ui.meat_text.text="보유 %d"%int(ui.app.model.state.get("meat",0))
 ui.growth_hint.text="인물을 누르면 연출을 볼 수 있어요" if founder_owned else "영입 후에 성장할 수 있어요"
 ui.upgrade.disabled=true
 ui.status_plate.show()
 ui.upgrade.get_node("ApprovedCTA").hide()
 ui.cta_label.text="보유 중" if founder_owned else "미영입"
 ui.upgrade.accessibility_name=ui.cta_label.text
 ui.cta_label.add_theme_color_override("font_color",Color("e3e9e5"))
 ui.chain_lock.hide()
 labels=["일반 스킬","궁극기"]
 for i in 2:
  ui.skill_art[i].texture=null
  var c=cards[i]
  skin(c,i)
  var col=Color("91d5e3" if i==0 else "eeca88")
  ui.place(c,Decor.new(Decor.Part.SOCKET,col,i),Rect2(0,0,132,83))

func trigger_actor():
 if actor.active==0:
  if actor is Still and actor.sound and ui.touch_voice.playing and ui.touch_voice.stream==actor.sound:return
  actor.act()
  play_touch(current)

func motion_pointer(index,point,pressed):
 if pressed:
  if actor_pointer!=-99 or ui.growth_panel.get_global_rect().has_point(point) or not ui.is_swipe_origin(point):return false
  var on_hero=ui.is_hero_action_point(point)
  if actor is Still:
   var pic=actor.get_node("Portrait")
   var local=pic.get_global_transform().affine_inverse()*point
   on_hero=on_hero or pic.get_rect().has_point(local)
  if on_hero and not cards[0].get_global_rect().has_point(point) and not cards[1].get_global_rect().has_point(point):
   actor_pointer=index
   actor_down=point
   return true
 elif actor_pointer==index:
  actor_pointer=-99
  if point.distance_to(actor_down)<ui.SWIPE_SLOP*ui.board.scale.x:trigger_actor()
  return true
 return false
