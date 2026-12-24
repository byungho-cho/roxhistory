extends Control

const KING=preload("res://assets/links211/Oath/king.png")
const OATH=preload("res://assets/links211/Oath/oath.png")
const CUT=preload("res://scripts/yeol203/Oath/portrait_cutin.gd")
const INK=preload("res://scripts/yeol203/Oath/ink.gd")
const SEAL=preload("res://assets/links211/Trinity/seal.png")
const GOLD=Color("f1ca80")
const PAPER=Color("fff4d9")
const ROWS=[
 ["고조선","아사달","단군왕검","우람  →  새봄  →  단군왕검","개국서약","천손가호","아군 전체에 보호막을 펼칩니다.",Vector2(549,305),Vector2(548,218),"dangun"],
 ["고구려","졸본","주몽","한결  →  새봄  →  주몽","천궁지약","천궁일섬","원거리에서 한 적을 집중 공격합니다.",Vector2(587,225),Vector2(576,142),"jumong"],
 ["백제","위례성","온조","우람  →  한결  →  온조","백제지맹","철벽수호","아군의 피해를 줄이고 반격합니다.",Vector2(653,448),Vector2(490,463),"onjo"],
 ["신라","서라벌","박혁거세","가희  →  바우  →  박혁거세","육촌결의","서광강림","아군의 힘을 북돋고 체력을 회복합니다.",Vector2(766,530),Vector2(778,431),"hyeokgeose"]]
var host
var chosen=-1
var clock=0.
var phase="map"
var ink
var cut
var sparks
static func box(p,area,color,border,r=14):
 var node=Panel.new()
 var s=StyleBoxFlat.new()
 s.set_corner_radius_all(r)
 s.set_border_width_all(2)
 s.bg_color=Color(color)
 s.border_color=Color(border)
 s.shadow_color=Color("01101980")
 s.shadow_size=11
 s.shadow_offset=Vector2(0,5)
 node.add_theme_stylebox_override("panel",s)
 node.position=area.position
 node.size=area.size
 node.mouse_filter=Control.MOUSE_FILTER_IGNORE
 p.add_child(node)
 return node
static func pic(p,asset,area,crop=false):
 var t=TextureRect.new()
 t.texture=asset
 t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED if crop else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 t.position=area.position
 t.size=area.size
 t.mouse_filter=Control.MOUSE_FILTER_IGNORE
 p.add_child(t)
 return t
static func field(a):
 var m=load("res://scripts/founders162.gd").new()
 m.host=a
 m.size=a.page.size
 m.mouse_filter=Control.MOUSE_FILTER_IGNORE
 a.page.add_child(m)
 m.populate()
func label(v,x,y,w,h,px,color=PAPER,brush=false):
 return host.text_at(self,v,Rect2(x,y,w,h),px,color,brush)
const Royal=preload("res://scripts/royal_map.gd")
const BASE=["1b201f","28191d","0d2134","291e16"]
const ACCENT=["e4ba68","ff7349","70baff","f7b841"]
const MEMBERS=[["uram","saebom"],["han","saebom"],["uram","han"],["gahui","bau"]]
const ROLE=["건국 영웅","원거리 공격","회복","근거리 공격"]
const FACES=[Vector2(.49,.15),Vector2(.423,.151),Vector2(.449,.187),Vector2(.404,.168)]
const VISTA=preload("res://scripts/founder165.gdshader")
var court
var sheet
var standard_flag
var showtime=0.
func person_tex():
 if chosen==0:return KING
 if not host.founder_cache.has(chosen):
  var tex=preload("res://scripts/ink161.gd").art("founder%d.png"%chosen)
  host.founder_cache[chosen]=tex
 return host.founder_cache[chosen]
func title165(s,area,px,color=PAPER,brush=false,left=false):
 return host.text_at(sheet,s,area,px,color,brush,left)
func decorate():
 var col=Color(ACCENT[chosen])
 for y in [273,448]:
  for side in [-1,1]:
   var p=Vector2(194,y)
   sheet.draw_line(p+Vector2(side*9,0),p+Vector2(side*168,0),Color(GOLD,.51),1.2,true)
  sheet.draw_colored_polygon(PackedVector2Array([Vector2(188,y),Vector2(194,y-4),Vector2(200,y),Vector2(194,y+4)]),GOLD)
 for i in 3:
  var center=Vector2(84+i*110,380)
  sheet.draw_circle(center,33,Color("161621"),true,-1,true)
  sheet.draw_circle(center,32,GOLD if i==2 else Color("ad8860"),false,2.,true)
  sheet.draw_circle(center,35,Color(col,.6 if i==2 else .15),false,1.,true)
  if i<2:
   var p=center+Vector2(53,0)
   sheet.draw_polyline(PackedVector2Array([p+Vector2(-3,-6),p+Vector2(4,0),p+Vector2(-3,6)]),GOLD,2.4,true)
func populate():
 var alt=host.country_pick
 chosen=(host.country_index+1 if host.country_index>=0 else -1) if alt else (0 if host.focused162 else -1)
 name="Court165"
 Royal.back(host,self)
 court=Royal.put(host,self,2 if alt else 1,chosen-1 if alt else chosen,true)
 if chosen<0:
  set_process(false)
  return
 var r=ROWS[chosen]
 sheet=box(self,Rect2(863,37,388,646),BASE[chosen],"dfbd7a",19)
 sheet.name="HeroSheet"
 sheet.clip_contents=true
 sheet.draw.connect(decorate)
 var cover=pic(sheet,preload("res://assets/era253/citadel.webp") if alt else OATH,Rect2(4,4,380,274))
 cover.stretch_mode=TextureRect.STRETCH_SCALE
 var shader=ShaderMaterial.new()
 shader.shader=VISTA
 shader.set_shader_parameter("person",person_tex())
 shader.set_shader_parameter("head",FACES[chosen])
 shader.set_shader_parameter("tall",[521.,685.,905.,494.][chosen])
 shader.set_shader_parameter("card_anchor",[Vector2(249.,89.),Vector2(258.,105.),Vector2(249.,99.),Vector2(249.,89.)][chosen])
 shader.set_shader_parameter("face_span",[.208,0.188,0.153,.208][chosen])
 shader.set_shader_parameter("base",Color(BASE[chosen]))
 shader.set_shader_parameter("accent",Color(ACCENT[chosen]))
 cover.material=shader
 if alt:
  var bounds=[Rect2(300,156,85,79),Rect2(299,146,88,79),Rect2(300,140,90,79)][chosen-1]
  var banner=AtlasTexture.new()
  banner.atlas=BuildingVisuals.texture("chief",7,false,["goguryeo","baekje","silla"][chosen-1]).atlas
  banner.region=bounds
  banner.filter_clip=true
  standard_flag=pic(sheet,banner,Rect2(Vector2(22,17),bounds.size))
  standard_flag.material=Royal.standard(chosen,true,not court.low)
 else:
  pic(sheet,SEAL,Rect2(31,27,53,53))
 title165(r[0]+"  ·  "+r[1],Rect2(26,90,210,32),20,GOLD,false,true)
 title165(r[2],Rect2(19,123,248,71),53 if chosen in [0,3] else 65,PAPER,true,true)
 title165("레어",Rect2(27,205,44,32),20,GOLD,false,true)
 if alt:
  var role_tex=preload("res://scripts/hunt_readiness_art.gd").role_texture(["ally-ranged","ally-healer","ally-melee"][chosen-1])
  pic(sheet,role_tex,Rect2(73,209,23,23))
 title165(ROLE[chosen],Rect2(101 if alt else 78,205,143,32),20,PAPER,false,true)
 title165("특수 연계",Rect2(34,292,110,37),20,GOLD)
 title165(r[4]+"   ·   "+r[5],Rect2(129,290,235,39),24)
 var names=r[3].split("  →  ")
 for j in 3:
  var x=84+j*110
  var area=Rect2(x-29,351,58,58)
  if j==2:
   var cameo=pic(sheet,cover.texture,area)
   cameo.stretch_mode=TextureRect.STRETCH_SCALE
   cameo.material=shader.duplicate()
   cameo.material.set_shader_parameter("small",true)
  else:
   var face=pic(sheet,load("res://assets/ui/hunt-roster-00110/"+MEMBERS[chosen][j]+"_roster.png"),area)
   face.material=preload("res://scripts/hunt_readiness_art.gd").role_material()
  title165(names[j],Rect2(x-55,413,110,29),19,GOLD if j==2 else PAPER)
 title165(r[6],Rect2(10,459,368,42),20)
 var preview=Royal.blank(host.button(sheet,"Preview162","",Rect2(68,500,252,54),host.preview162))
 preview.accessibility_name="연계 미리보기"
 host.text_at(preview,"▷   연계 미리보기",Rect2(0,0,252,54),21,GOLD)
 var enter=Royal.blank(host.button(sheet,"Choose162","",Rect2(21,553,346,73),host.confirm162))
 enter.accessibility_name=r[1]+"에 터를 잡다"
 pic(enter,preload("res://assets/ui/v0158/chapter-start-bg.png"),Rect2(0,0,346,73)).stretch_mode=TextureRect.STRETCH_SCALE
 FigmaArt.text(enter,enter.accessibility_name,Rect2(0,0,346,73),26,FigmaArt.BODY,Color("4c2206"))
 enter.enable_art_feedback()
 if not court.low:
  sheet.modulate.a=0
  create_tween().tween_property(sheet,"modulate:a",1.,.18)
 set_process(alt and not court.low)


static func overlay(a,view,id):
 var m=load("res://scripts/founders162.gd").new()
 m.host=a
 m.size=a.page.size
 m.name="Reveal162"
 m.phase=view
 m.chosen=id
 m.mouse_filter=Control.MOUSE_FILTER_STOP
 a.page.add_child(m)
 m.ink=INK.new()
 m.present()
 if a.app.reduced_ui_motion():
  if view=="cut":
   m.cut.sample(145.)
   m.clock=1.9
  m.set_process(false)
func trio():
 var r=ROWS[chosen]
 var crew=MEMBERS[chosen]
 var circle=Royal.back(host,self)
 circle.name="Exit162"
 label("특수 연계   ·   "+r[4],240,50,800,52,28,GOLD)
 var eyes={"han":Vector2(.63,.470),"uram":Vector2(.626,.377),"saebom":Vector2(.635,.492),"gahui":Vector2(.627,.47),"bau":Vector2(.608,.36)}
 for i in 3:
  var art=person_tex() if i==2 else load("res://assets/ui/hunt-integrated-00117/"+crew[i]+"_normal_v3_chest.png")
  var cell=ColorRect.new()
  cell.size=Vector2(427,322)
  cell.position=Vector2(94+333*i,135)
  cell.mouse_filter=Control.MOUSE_FILTER_IGNORE
  cell.material=ShaderMaterial.new()
  cell.material.shader=preload("res://scripts/tri165.gdshader")
  cell.material.set_shader_parameter("figure",art)
  cell.material.set_shader_parameter("eyes",FACES[chosen]+Vector2(0.,.012) if i==2 else eyes[crew[i]])
  cell.material.set_shader_parameter("hue",[Color("df6335"),Color("ddac50"),Color(ACCENT[chosen])][i])
  cell.material.set_shader_parameter("index_id",float(i))
  if i==2:
   cell.material.set_shader_parameter("portrait_scale",[1.,1.23,1.68,1.][chosen])
   cell.material.set_shader_parameter("portrait_offset",[Vector2.ZERO,Vector2(-0.009,.019),Vector2(-0.006,.031),Vector2.ZERO][chosen])
  cell.material.set_shader_parameter("enter",1.)
  cell.material.set_shader_parameter("phase",.61)
  add_child(cell)
 for i in 3:
  label(r[3].split("  →  ")[i],145+333*i,393,268,49,28,GOLD if i==2 else PAPER)
 label(r[5],178,468,924,108,79,GOLD,true)
 label(r[6],189,583,902,45,28)
 label("조합 미리보기",178,642,924,37,18,Color("dbcca9"))


func present():
 if phase=="trio":
  trio()
  set_process(false)
  return
 var r=ROWS[chosen]
 if phase=="cut":
  cut=CUT.new()
  cut.scale=Vector2.ONE*1.22
  cut.position=Vector2(65,9)
  add_child(cut)
  var callout=Node2D.new()
  add_child(callout)
  callout.draw.connect(func():ink.paint(callout,1,Vector2(640,423),.79,clock-.53,.14,1.))
  sparks=callout
  label("개국서약    ·    특수 연계",0,42,1280,65,33,GOLD)
  label("우람   →   새봄   →   단군왕검     /     각 3SP",0,536,1280,46,24)
  label("천손가호로 아군 전체에 보호막을 펼칩니다.",0,579,1280,36,20,Color("bddddc"))
  var back=preload("res://scripts/royal_map.gd").back(host,self);back.name="Exit162"
 else:
  var animated=Control.new()
  animated.size=size
  animated.mouse_filter=Control.MOUSE_FILTER_IGNORE
  add_child(animated)
  pic(animated,person_tex(),Rect2(160,50,497,615))
  host.text_at(animated,"건국 영웅 합류" if chosen==0 else r[0]+"   ·   "+r[1]+"    /    합류 미리보기",Rect2(602,152,490,57),24,GOLD)
  host.text_at(animated,r[2],Rect2(598,219,498,125),86,PAPER,true)
  host.rect(animated,Rect2(662,366,370,1),GOLD)
  host.text_at(animated,r[4]+"   ·   "+r[5],Rect2(594,383,506,60),32,GOLD)
  host.text_at(animated,r[3],Rect2(587,448,520,47),23)
  var go=preload("res://scripts/royal_map.gd").blank(host.button(self,"Continue162","",Rect2(694,531,306,65),host.proceed162))
  go.accessibility_name="고조선 개막" if chosen==0 else "선택으로 돌아가기"
  pic(go,preload("res://assets/ui/v0158/chapter-start-bg.png"),Rect2(0,0,306,65)).stretch_mode=TextureRect.STRETCH_SCALE
  FigmaArt.text(go,go.accessibility_name,Rect2(0,0,306,65),25,FigmaArt.BODY,Color("4c2206"))
  go.enable_art_feedback()
  if host.app.reduced_ui_motion():return
  animated.modulate.a=0
  create_tween().tween_property(animated,"modulate:a",1.,.36)
func _process(dt):
 if not is_visible_in_tree():return
 if phase=="map":
  showtime+=dt
  if showtime>=.032 and is_instance_valid(standard_flag):
   clock+=showtime
   showtime=0.
   standard_flag.material.set_shader_parameter("phase",clock)
  return
 clock+=dt
 if phase=="cut":
  cut.sample(72.+minf(76.,clock*57.))
  sparks.queue_redraw()
 queue_redraw()
func _draw():
 if phase=="map":return
 draw_rect(Rect2(-3000,-3000,7280,6720),Color("05151e"))
 var p=Vector2(640,323) if phase in ["cut","trio"] else Vector2(418,344)
 ink.light(self,p,Vector2(491,460),Color(Color(ACCENT[chosen]),.42))
 for i in [0,1,2]:
  draw_arc(p,247.+i*10.,0.,TAU,150,Color(1.,.77,.37,.19),1.,true)
 for j in 48:
  var a=j*7.12+clock*.05
  var at=p+Vector2(cos(a),sin(a))*(211.+94.*sin(17.*j+clock*.32))
  ink.tile(self,at,2.+sin(j+clock),Color(1.,.86,.52,.83))
