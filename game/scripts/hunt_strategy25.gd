extends Control
## Reads the encounter and the same damage table as combat. Never writes save data.
const Rules=preload("res://scripts/matchup24.gd")
const Heroes=preload("res://scripts/hero_presentation_data.gd").DATA
const Faces=preload("res://scripts/hero_portrait_art.gd")
const FontBody=preload("res://assets/fonts/NotoSansKR.ttf")
const Title=preload("res://assets/ui/hunt-party-02f/NotoSerifKR-Black.ttf")
const GOLD=Color("f1ce89")
const PAPER=Color("fff3d7")
const MUTE=Color("aec5cb")
const AQUA=Color("84e8d9")
const PEACH=Color("ffb28d")
const SHIELD=preload("res://assets/ui/chapters541/Shield.png")
const BOW=preload("res://assets/ui/chapters541/Spearman.png")
var host
var selected=[]
var enemy=[]
var shade
var card
var bold=FontVariation.new()

static func available(row):
 var kinds=row.get("forest_species",[])
 return kinds.count("Archer")==1 and kinds.has("Shield")

func _init():
 mouse_filter=MOUSE_FILTER_IGNORE
 bold.base_font=FontBody
 bold.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):700.0}

func box(parent,r,fill,edge,width=1,radius=8,shadow=false):
 var p=Panel.new()
 p.position=r.position;p.size=r.size
 p.mouse_filter=MOUSE_FILTER_IGNORE
 var style=StyleBoxFlat.new()
 style.bg_color=Color(fill)
 style.set_corner_radius_all(radius)
 style.border_color=Color(edge)
 style.set_border_width_all(width)
 if shadow:
  style.shadow_color=Color("00081378")
  style.shadow_size=10
  style.shadow_offset=Vector2(0,4)
 p.add_theme_stylebox_override("panel",style)
 parent.add_child(p)
 return p

func txt(parent,t,r,pixels,ink=PAPER,align=0,face=null):
 var a=Label.new()
 a.add_theme_font_override("font",bold if face==null else face)
 a.add_theme_font_size_override("font_size",pixels)
 a.add_theme_color_override("font_color",ink)
 a.position=r.position;a.size=r.size
 a.text=t
 a.horizontal_alignment=align
 a.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 a.mouse_filter=MOUSE_FILTER_IGNORE
 parent.add_child(a)
 return a

func art(parent,tex,x,y,d):
 var frame=box(parent,Rect2(x,y,d,d),"273e48","b59157",1,d/2)
 frame.clip_contents=true
 var a=TextureRect.new()
 a.texture=tex
 a.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 a.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 a.size=Vector2(d-2,d-2)
 a.position=Vector2(1,2)
 a.mouse_filter=MOUSE_FILTER_IGNORE
 frame.add_child(a)
 return frame

func action(parent,r,key,caption,callback):
 var b=host.app.button(parent,"",callback,false,"","ui")
 b.custom_minimum_size=Vector2.ZERO
 b.name=key;b.accessibility_name=caption
 b.position=r.position;b.size=r.size
 b.flat=true;b.focus_mode=FOCUS_NONE
 b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
 for state in ["normal","hover","pressed","focus"]:
  b.add_theme_stylebox_override(state,StyleBoxEmpty.new())

 b.button_down.connect(func():b.modulate=Color("d2b37c"))
 b.button_up.connect(func():b.modulate=Color.WHITE)
 return b

func framed(parent,r):
 var p=box(parent,r,"0b202d","d4ad69",1,11,true)
 box(p,Rect2(4,4,r.size.x-8,r.size.y-8),"00000000","5372778a",1,8)
 var size_x=r.size.x
 for side in [1,-1]:
  var x=11. if side==1 else size_x-23.
  box(p,Rect2(x,4,12,1),"eac786","00000000",0,0)
  var bead=box(p,Rect2(x+6,2,4,4),"f9d691","00000000",0,0)
  bead.pivot_offset=Vector2(2,2)
  bead.rotation=PI/4
 return p

func build(h):
 host=h
 enemy=h.chapter_story_encounter.forest_species
 for i in h.prep_ally_indices:selected.append(Heroes[i][1])
 name="TacticsGuide"
 z_index=1201;z_as_relative=false
 var b=action(self,Rect2(0,0,222,113),"OpenTactics","전장 공략 상세 보기",open)
 var p=framed(b,Rect2(0,0,222,113))
 txt(p,"전장 공략",Rect2(15,6,116,26),16,GOLD,0,bold)
 txt(p,"상세  〉",Rect2(140,7,72,25),12,MUTE,2)
 box(p,Rect2(14,35,194,1),"ae955a99","00000000",0,0)
 art(p,SHIELD,14,42,30)
 art(p,BOW,116,42,30)
 txt(p,"방패병 %d"%enemy.count("Shield"),Rect2(49,40,66,32),14)
 txt(p,"궁병 %d"%enemy.count("Archer"),Rect2(152,40,60,32),14)
 var party=[]
 for data in Heroes:
  if data[1] in selected:party.append(Rules.profile({"focus_role":data[3]}))
 var tip=Rules.advice(party)
 txt(p,tip,Rect2(8,75,206,27),13,AQUA,1)
 hide()

func update_state():
 visible=host.arrival_finished and not host.running and host.transition_elapsed<0. and host.preparation.visible and not host.result_shown and not host.app.modal and not host.exit_popup and not host.start_pending
 position=host.header_left.position+Vector2(22,71)

func open():
 if is_instance_valid(shade) or not visible or host.app.modal:return
 host.clear_formation_drag()
 host.touch_points.clear()
 host.pan_pointer=-2

 host.app.modal=true
 hide()
 shade=ColorRect.new()
 shade.color=Color("030e1dbb")
 shade.name="TacticsOverlay"
 shade.z_as_relative=false;shade.z_index=1700
 host.add_child(shade)
 shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var outside=action(shade,Rect2(Vector2.ZERO,shade.size),"DismissTactics","닫기",close)
 outside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 card=framed(shade,Rect2(0,0,676,420))
 card.mouse_filter=MOUSE_FILTER_STOP
 shade.resized.connect(fit)
 fit()
 txt(card,"전장 공략",Rect2(24,9,206,44),24,GOLD,0,bold)
 txt(card,host.ChapterOneCatalog.Expansion.caption(host.chapter_story_number),Rect2(277,12,369,41),15,GOLD,2)
 var x=action(card,Rect2(650,-19,48,48),"CloseTactics","닫기",close)
 box(x,Rect2(4,4,40,40),"152b36","e6c47c",2,20,true)
 txt(x,"×",Rect2(0,-4,48,49),28,PAPER,1)
 box(card,Rect2(20,57,636,1),"bc9456","00000000",0,0)
 for k in 2:
  var base=20+321*k
  box(card,Rect2(base,69,315,66),"142f3e","345463",1,6)
  art(card,SHIELD if k==0 else BOW,base+9,77,48)
  txt(card,"전열   방패병 %d명"%enemy.count("Shield") if k==0 else "후열   궁병 %d명"%enemy.count("Archer"),Rect2(base+67,73,245,26),16,GOLD)
  txt(card,"기절하면 3초간 방어 효과 해제" if k==0 else "전열을 모두 쓰러뜨리면 전진",Rect2(base+67,100,245,22),14,PAPER)
 for pair in [["영웅",36,115],["역할",158,92],["방패병 공격 시",252,116],["기절 중 피해",376,108],["궁병 지정 시",492,151]]:
  txt(card,pair[0],Rect2(pair[1],140,pair[2],26),13,MUTE,0 if pair[1]==36 else 1)
 for i in Heroes.size():
  var data=Heroes[i]
  var pick=data[1] in selected
  var row_y=169+i*36
  var src={"focus_role":data[3]}
  var guard={"line_kind":"shield","uram_splash_stun_until":1.}
  var v=roundi(100*Rules.factor(src,guard,"attack",2.))
  var stunned=roundi(100*Rules.factor(src,guard,"attack",0.))
  var info=Rules.profile(src)
  var reach=info.get("reach",false)
  box(card,Rect2(20,row_y,636,34),"204453" if pick else "102936","00000000",0,4)
  if pick:box(card,Rect2(20,row_y+6,3,22),"f1ce89","00000000",0,1)
  art(card,Faces.roster_for(i),31,row_y+2,30)
  txt(card,data[0],Rect2(69,row_y,57,32),16,PAPER)
  if pick:txt(card,"출전",Rect2(114,row_y,40,32),12,GOLD)
  txt(card,data[2],Rect2(158,row_y,92,32),14,PAPER,1)
  txt(card,"%d%%"%v,Rect2(252,row_y,116,32),16,AQUA if v>100 else (PEACH if v<100 else PAPER),1)
  txt(card,"%d%%"%stunned,Rect2(376,row_y,108,32),16,AQUA if stunned>100 else PAPER,1)
  txt(card,focus_text(info),Rect2(492,row_y,151,32),15,AQUA if reach else MUTE,1)
 txt(card,"적을 다시 누르면 지정 해제 · 치유 대상은 항상 아군입니다.",Rect2(23,352,462,25),14,MUTE)
 txt(card,"AUTO는 지정 후 한 번, 준비된 공격형 스킬을 우선합니다.",Rect2(23,377,462,23),14,AQUA)
 var change=action(card,Rect2(494,355,157,46),"ChangeParty","편성 변경",change_party)
 box(change,Rect2(0,1,157,42),"e9c17a","fff0bb",1,7)
 txt(change,"편성 변경",Rect2(0,0,157,43),17,Color("382311"),1)
 card.modulate.a=0.
 card.create_tween().tween_property(card,"modulate:a",1.,.14)

func fit():
 card.scale=Vector2.ONE*minf(shade.size.x/740.,shade.size.y/476.)
 card.position=(shade.size-card.size*card.scale)*.5

func close():
 if not is_instance_valid(shade):return false
 shade.hide()
 shade.queue_free()
 shade=null
 host.app.modal=false
 return true

func change_party():
 if close():host._open_party_picker()

func focus_text(info):
 if info.get("anchor",false):return "전열 유지"
 if not info.get("reach",false):return "전열 돌파 후"
 if info.get("role","")=="healer":return "공격만 집중"
 return "바로 공격"

func preview(parent,index):
 if is_instance_valid(card):card.free()
 var data=Heroes[index]
 var src={"focus_role":data[3]}
 var amount=roundi(Rules.factor(src,{"line_kind":"shield"},"attack",1.)*100)
 var info=Rules.profile(src)
 var reach=info.get("reach",false)
 card=framed(parent,Rect2(91,146,274,174))
 txt(card,data[0]+"의 상성",Rect2(19,10,150,38),23,GOLD,0,bold)
 txt(card,data[2],Rect2(171,10,83,38),18,MUTE,2)
 box(card,Rect2(19,56,236,1),"90764c","00000000",0,0)
 txt(card,"방패병 공격",Rect2(20,66,140,39),19)
 txt(card,"%d%%"%amount,Rect2(147,66,105,39),22,AQUA if amount>100 else (PEACH if amount<100 else PAPER),2)
 txt(card,"궁병 지정",Rect2(20,113,127,38),19)
 txt(card,focus_text(info),Rect2(128,113,124,38),19,AQUA if reach else MUTE,2)
