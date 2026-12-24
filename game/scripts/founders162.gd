extends Control

const KING=preload("res://assets/links211/Oath/king.png")
const OATH=preload("res://assets/links211/Oath/oath.png")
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
const Royal=preload("res://scripts/royal_map.gd")
const BASE=["1b201f","28191d","0d2134","291e16"]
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
 var y=273
 for side in [-1,1]:
  sheet.draw_line(Vector2(194+side*9,y),Vector2(194+side*168,y),Color(GOLD,.51),1.2,true)
 sheet.draw_colored_polygon(PackedVector2Array([Vector2(188,y),Vector2(194,y-4),Vector2(200,y),Vector2(194,y+4)]),GOLD)
func populate():
 var alt=host.country_pick
 chosen=(host.country_index+1 if host.country_index>=0 else -1) if alt else (0 if host.focused162 else -1)
 name="Court165"
 court=host.page.get_node("AtlasBase")
 if chosen<0:
  set_process(false)
  return
 var r=ROWS[chosen]
 sheet=box(self,Rect2(863,142,388,436),BASE[chosen],"dfbd7a",19)
 sheet.name="HeroSheet"
 if court.panel_x<0:sheet.position.x=32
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
 shader.set_shader_parameter("accent",Color(["e4ba68","ff7349","70baff","f7b841"][chosen]))
 cover.material=shader
 if alt:
  var bounds=[Rect2(300,156,85,79),Rect2(299,146,88,79),Rect2(300,140,90,79)][chosen-1]
  var banner=AtlasTexture.new()
  banner.atlas=BuildingVisuals.texture("chief",7,false,["goguryeo","baekje","silla"][chosen-1]).atlas
  banner.region=bounds
  banner.filter_clip=true
  standard_flag=pic(sheet,banner,Rect2(Vector2(22,17),bounds.size))
  standard_flag.material=Royal.standard(chosen,true,not court.reduced_motion)
 else:
  pic(sheet,SEAL,Rect2(31,27,53,53))
 title165(r[0]+"  ·  "+r[1],Rect2(26,90,210,32),20,GOLD,false,true)
 title165(r[2],Rect2(19,123,248,71),53 if chosen in [0,3] else 65,PAPER,true,true)
 title165("레어",Rect2(27,205,44,32),20,GOLD,false,true)
 var condition="획득 전장 미정" if alt else ("보유 중" if HeroGrowth.owns(host.app.model.state,"dangun") else "6-10 첫 승리 시 무료 획득")
 title165(condition,Rect2(18,287,352,37),23,GOLD)
 var enter=Royal.blank(host.button(sheet,"Choose162","",Rect2(21,341,346,73),host.confirm162))
 enter.accessibility_name=(r[1]+" 둘러보기") if alt else "아사달에 터를 잡다"
 pic(enter,preload("res://assets/ui/v0158/chapter-start-bg.png"),Rect2(0,0,346,73)).stretch_mode=TextureRect.STRETCH_SCALE
 FigmaArt.text(enter,enter.accessibility_name,Rect2(0,0,346,73),26,FigmaArt.BODY,Color("4c2206"))
 enter.enable_art_feedback()
 if not court.reduced_motion:
  sheet.modulate.a=0
  create_tween().tween_property(sheet,"modulate:a",1.,.18)
 set_process(alt and not court.reduced_motion)


func _process(dt):
 if not is_visible_in_tree() or not is_instance_valid(standard_flag):return
 showtime+=dt
 if showtime>=.032:
  clock+=showtime
  showtime=0.
  standard_flag.material.set_shader_parameter("phase",clock)
