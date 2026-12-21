extends Node2D
const TYPE=preload("res://assets/ui/s40800-relic-codex/ChosunGs.ttf")
const BASE=preload("res://assets/fonts/NotoSansKR.ttf")
const BRUSH=preload("res://assets/fonts/NanumBrushScript-Regular.ttf")
const SKY=preload("res://era_art/citadel.png")
const EUL=preload("res://assets/ui/folio181/hero-eulji.png")
const HOME=preload("res://assets/ui/hero-level-up/background-landscape-reconstructed.png")
const NAMES=["한결","우람","새봄","가희","바우"]
const IDS=["han","uram","saebom","gahui","bau"]
const ROLES=["검을 든 개척자","방패를 든 수호자","금학의 축복","치유의 물결","불을 다루는 주술사"]
const UTTER=["그럼, 길은 내가 열게.","내가 앞을 지키마.","내 힘을 보탤게.","천천히 숨을 골라 봐.","대지의 소리를 들어 봐."]
const INK=Color("332019")
const OCH=Color("704931")
const RED=Color("982f26")
const GOLD=Color("f9d896")
const PALE=Color("fff2d7")
const WINE=Color("542344")
const SEA=Color("15344d")
var host
var section=0
var hero=0
var font=FontVariation.new()
var strong=FontVariation.new()
var dawn
var chars=[]
var tint=WINE
func build():
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 dawn=preload("res://assets/yeol203/dawn.png")
 for key in IDS: chars.append(load("res://assets/ui/hunt-roster-00110/"+key+"_roster.png"))
 font.base_font=BASE
 strong.base_font=BASE
 font.variation_opentype={2003265652:520.}
 strong.variation_opentype={2003265652:720.}
 tint=SEA if section>=4 else WINE
 if section==0:
  go("Upper","상권 열기",Rect2(244,208,526,580),1)
  go("Lower","하권 열기",Rect2(895,208,526,580),4)
 else:
  go("Volumes","권 선택",Rect2(229,120,137,78),0)
  for i in 3:
   var idx=(1 if section<4 else 4)+i
   go("Panel"+str(idx),tab(idx),Rect2(877+i*159,119,155,80),idx)
  if section==1:
   for i in 5:go("Hero"+str(i),NAMES[i],Rect2(255+i*103,612,99,153),1,i)
   host._hit(host.canvas,"OpenFolio","해동의 서 · 영웅 소환",Rect2(956,689,387,82),host.app.open_folio)
  else:
   if section==2 and host.oath_available():
    host._hit(host.canvas,"YeolReplay",oath_caption(),Rect2(324,693,375,82),host.play_yeol.bind(false))
   if section==2 and host.founding_available():
    host._hit(host.canvas,"FoundingReplay","개국서약 맹세 다시 보기",Rect2(883,580,527,91),host.play_yeol.bind(false,true))
   if section==4:
    host._hit(host.canvas,"SejongPreview","세종대왕 미리보기",Rect2(320,722,378,77),host.play_yeol.bind(true))
   var dest=[0,0,3,4,5,6,1][section]
   go("Continue",nextname(),Rect2(957,693,389,78),dest)
func oath_caption():
 if not host.oath_available():return "세 영웅 합류 후 개방"
 return "맹세 다시 보기" if host.app.model.state.get("suhosamgyeol_seen",false) else "맹세 보기"
func nextname():
 return ["","","비전록 펼치기","하권으로","살수대첩 읽기","사료 살펴보기","상권으로"][section]
func go(id,caption,rect,dest,who=-1):
 host._hit(host.canvas,"Yeol"+id,caption,rect,host.browse.bind(dest,who))
func tab(id):
 return ["","인물","인연","비전록","인물","사건","사료"][id]
func txt(s,x,y,sz,c=INK,f=TYPE,align=.5,lim=680.):
 var wid=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 if wid>lim:push_warning("text over "+s+" "+str(wid))
 draw_string(f,Vector2(roundf(x-wid*align),y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)
func rm(x,y,r,c):
 var p=Vector2(x,y)
 draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r*.8,p+Vector2.DOWN*r,p+Vector2.LEFT*r*.8]),c)
func trim(x,y,w,co=Color("ab7741")):
 draw_line(Vector2(x-w/2.,y),Vector2(x-15,y),co,1.6,true)
 draw_line(Vector2(x+15,y),Vector2(x+w/2.,y),co,1.6,true)
 rm(x,y,7,co)
 rm(x-w/2.,y,3.8,co)
 rm(x+w/2.,y,3.8,co)
func shaded(b,c1,c2):
 draw_polygon(PackedVector2Array([b.position,Vector2(b.end.x,b.position.y),b.end,Vector2(b.position.x,b.end.y)]),PackedColorArray([c1,c1,c2,c2]))
func outline(b,c):
 draw_rect(b,c,false,1.6,true)
 for i in [-1,1]:
  for j in [-1,1]:
   var u=b.get_center()+b.size*.5*Vector2(i,j)
   draw_polyline(PackedVector2Array([u-Vector2(i*33,0),u,u-Vector2(0,j*33)]),c,4.,true)
   rm(u.x-7*i,u.y-7*j,4.,c)
func pic(tex,rect,anchor=.5):
 var sz=Vector2(tex.get_size())
 var wh=rect.size/maxf(rect.size.x/sz.x,rect.size.y/sz.y)
 draw_texture_rect_region(tex,rect,Rect2((sz-wh)*Vector2(.5,anchor),wh))
func seal(x,y,word):
 draw_set_transform(Vector2(x,y),-.085)
 var b=Rect2(-27,-34,54,68)
 draw_rect(b,RED)
 draw_rect(b.grow(-3),GOLD,false,1.3)
 txt(word[0],0,-3,23,PALE)
 txt(word[1],0,24,23,PALE)
 draw_set_transform(Vector2.ZERO)
func stamp(x,y,title,c):
 var b=Rect2(x-181,y,362,70)
 draw_rect(Rect2(b.position+Vector2(0,4),b.size),Color("563116",.24))
 shaded(b,c.lightened(.11),c.darkened(.23))
 outline(b.grow(-5),Color("e0b56d"))
 txt(title,x,y+46,27,PALE)
 rm(x-152,y+36,4,GOLD)
 rm(x+152,y+36,4,GOLD)
func cover(i):
 var x=[509,1147][i]
 var c=[WINE,SEA][i]
 var b=Rect2(x-257,218,514,558)
 draw_rect(b.grow(5),Color("b18449"))
 draw_rect(b.grow(3),Color("ecd1a0"))
 shaded(b,c,c.darkened(.49))
 var photo=Rect2(x-257,218,514,344)
 if i==0:pic(dawn,photo)
 else:
  pic(SKY,photo,.09)
  draw_rect(photo,Color("122a45",.46))
  draw_texture_rect(EUL,photo,false)
 shaded(Rect2(x-257,430,514,132),Color(c,0),c)
 shaded(Rect2(x-257,562,514,214),c,c.darkened(.44))
 outline(b.grow(-9),Color("d3ae6d"))
 var xl=x-216
 draw_colored_polygon(PackedVector2Array([Vector2(xl-31,216),Vector2(xl+31,216),Vector2(xl+31,336),Vector2(xl,319),Vector2(xl-31,336)]),c)
 for j in [-1,1]:draw_line(Vector2(xl+j*26,217),Vector2(xl+j*26,325),GOLD,1.3)
 txt(["상","하"][i],xl,261,31,GOLD)
 txt("권",xl,300,31,GOLD)
 txt(["전설의 인물","역사의 인물"][i],x,580,52,PALE)
 trim(x,605,294,Color("e9bc75"))
 txt(["영웅들의 맹세와 합동기","실존 인물과 사료 속 이야기"][i],x,657,25,Color("f2e2d2"),font)
 txt(["상권 펼치기   ›","하권 펼치기   ›"][i],x,730,25,GOLD,strong)
func head():
 if section==0:
  txt("해동열전",239,174,44,INK,TYPE,0)
  txt("인물과 인연을 기록한 책",730,172,22,OCH,font,1)
  txt("전설로 시작해, 역사로 남다.",1143,174,30,OCH)
  return
 txt("‹  권 선택",298,173,24,OCH,strong)
 txt("해동열전",502,177,39,INK)
 txt("상권  ·  전설" if section<4 else "하권  ·  역사",711,171,23,tint,strong)
 for i in 3:
  var ix=(1 if section<4 else 4)+i
  var x=955+i*159
  var selected=ix==section
  txt(tab(ix),x,173,27 if selected else 25,tint if selected else OCH,strong if selected else font)
  if selected:
   draw_rect(Rect2(x-66,195,132,5),tint)
   rm(x,198,7,tint)
func portrait(k,x,y,r,sel=false):
 draw_circle(Vector2(x,y),r+4,RED if sel else Color("875328"),true,-1,true)
 draw_circle(Vector2(x,y),r+2,GOLD,true,-1,true)
 draw_circle(Vector2(x,y),r,Color("43251b"),true,-1,true)
 draw_texture_rect(chars[k],Rect2(x-r,y-r,2*r,2*r),false)
func knot():
 var b=Rect2(246,247,527,295)
 pic(dawn,b)
 outline(b.grow(4),Color("956534"))
 txt("수호삼결",509,629,59)
 trim(509,663,363)
 if section==3:txt("우람  ·  새봄  ·  한결",509,721,29,OCH)
func page_title(k,title):
 txt(k,1149,262,24,tint,strong)
 txt(title,1149,341,53)
 trim(1149,375,478)
func lines(rows,x,y,sz=26,step=48):
 for i in rows.size():txt(rows[i],x,y+step*i,sz,INK,font,0,508.)
func upper():
 if section==1:
  var b=Rect2(248,234,524,331)
  pic(HOME,b)
  draw_rect(b,Color("51202d",.12))
  draw_texture_rect(chars[hero],Rect2(344,236,331,331),false)
  outline(b.grow(4),Color("936139"))
  for i in 5:
   var x=304+i*103
   portrait(i,x,667,39,i==hero)
   txt(NAMES[i],x,756,22,RED if hero==i else OCH,strong if hero==i else font)
   if i==hero:rm(x,598,7,RED)
  page_title("창작 인물   ·   "+ROLES[hero],NAMES[hero])
  txt("“"+UTTER[hero]+"”",1149,471,46,tint,BRUSH)
  var rows=[["세 사람이 주먹을 맞댄 날, 한결은","먼저 길을 열겠다고 약속했다.","세 사람의 힘이 그의 검에 모인다."],["우람이 방패를 세우면, 그 뒤에서","두 동료가 반격을 준비한다.","수호삼결의 첫 수는 그의 패링이다."],["금학의 축복으로 평타를 강화한다.","우람이 받아 낸 힘을 한결의 검으로","이어 주는 것이 새봄의 몫이다."],["물의 힘으로 동료의 상처를 돌본다.","가희가 두 팔을 펼치면 수월이","전장에 모습을 드러낸다."],["토템으로 땅을 울리는 주술사.","불길이 솟은 자리에 토템을 내리쳐","전장의 흐름을 뒤집는다."]]
  lines(rows[hero],912,536,25,44)
  stamp(1149,696,"해동의 서  ·  영웅 소환",WINE)
 elif section==2:
  knot()
  page_title("인연 이야기","수호삼결")
  var words=preload("res://data/yeol203_links.json").data.special[0].script
  for j in 4:
   var y=415+j*43
   if j<3:txt(["우람","새봄","한결"][j],902,y,22,RED,strong,0)
   txt(words[j],992,y,23,INK,TYPE,0)
  if host.founding_available():
   stamp(1149,585,"개국서약 · 맹세 다시 보기",WINE)
  else:
   txt("개국서약  ·  천손가호",1149,615,26,INK,strong)
   txt("6-10에서 단군왕검 합류 후 개방",1149,656,22,OCH,font)
 else:
  knot()
  page_title("특수 합동기","삼혼일격")
  for j in 3:
   var x=966+j*181
   portrait([1,2,0][j],x,461,54)
   txt(["우람","새봄","한결"][j],x,559,25,INK,strong)
   if j<2:txt("›",x+90,472,40,OCH,strong)
  txt("우람이 패링에 성공하면 빛나는 기술 버튼을",1149,615,23,INK,font)
  txt("새봄, 한결 순으로 눌러 주세요.",1149,655,23,INK,font)
func lower():
 var b=Rect2(247,235,524,350)
 pic(SKY,b,.05)
 draw_rect(b,Color("0a294b",.5))
 draw_texture_rect(EUL,b,false)
 outline(b.grow(4),Color("956534"))
 var lift=85 if section==4 else 0
 txt("을지문덕",509,673-lift*.48,50)
 if section!=4:trim(509,702,351)
 txt("고구려  ·  영양왕 때의 장수",509,751-lift,24,SEA,strong)
 txt("게임 속 상상화",509,790-lift,19,OCH,font)
 if section==4:
  stamp(509,725,"세종대왕 미리보기",SEA)
  page_title("실존 인물   ·   고구려","지략으로 맞선 장수")
  lines(["612년, 수나라가 고구려를 침공했다.","을지문덕은 항복을 가장해 적진에","들어가 군량이 부족한 것을 알아냈다."],907,453,25,45)
  lines(["그는 싸울 때마다 거짓으로 물러나","수나라군을 깊숙이 끌어들였다."],907,611,25,46)
 elif section==5:
  page_title("612년   ·   영양왕 23년","살수대첩")
  lines(["평양성까지 다가간 수나라군은","군량이 부족해 물러나기 시작했다."],904,454,25,45)
  lines(["수나라군 절반이 살수를 건넜을 때,","뒤쫓던 고구려군이 후미를 공격했다.","이날의 큰 승리를 살수대첩이라 부른다."],904,576,25,46)
 else:
  page_title("기록의 출처","사료와 해설")
  txt("원전",905,448,24,SEA,strong,0)
  txt("『삼국사기』 열전 · 을지문덕",902,495,27,INK,TYPE,0)
  txt("해설",905,562,24,SEA,strong,0)
  lines(["국사편찬위원회  우리역사넷  〈을지문덕〉","한국민족문화대백과사전  〈살수대첩〉"],906,613,23,45)
func _draw():
 head()
 for x in [510,1148]:draw_line(Vector2(x-272,198),Vector2(x+272,198),Color("ac7d4b",.69),1.7,true)
 if section==0:
  cover(0)
  cover(1)
  return
 if section<4:upper()
 else:lower()
 if section==2:stamp(509,696,oath_caption(),WINE if host.oath_available() else OCH)
 if section!=1:stamp(1149,699,nextname()+"   ›",tint)
