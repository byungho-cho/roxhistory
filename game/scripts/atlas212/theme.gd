extends Node2D
var regular=FontVariation.new()
var bold=FontVariation.new()
var buttons={}
var pressed=""
var drag=false
var style_cache={}
const BASE=preload("res://assets/fonts/NotoSansKR.ttf")
func _init():
 regular.base_font=BASE
 bold.base_font=BASE
 bold.variation_opentype={2003265652:750.}
const PAPER=Color("ffefd0")
const GOLD=Color("efbf72")
const DIM=Color("adc2cc")
const JADE=Color("88e0c9")
const INK=Color("111e2d")
const LINE=Color("947958")
const SPEAR=preload("res://assets/ui/chapters541/Spearman.png")
const CHIEF=preload("res://scripts/atlas212/chief.png")
const HALL=preload("res://scripts/dawn210/art/training.png")
const BLUE=Color("80d7f7")
const RED=Color("ff9c7a")
const HAN=preload("res://assets/ui/hunt-roster-00110/han_roster.png")
const ICON=[preload("res://assets/ui/village-hud-00126/resource_corn_bundle.png"),preload("res://assets/ui/construction-hud-final-00130/confirm-wood.png"),preload("res://assets/ui/construction-hud-final-00130/confirm-stone.png")]
func tx(s,x,y,sz=22,c=PAPER,f=1,align=0):
 var font=[regular,bold,bold][f]
 var width=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 var p=Vector2(round(x-width*align*.5),round(y))
 if f==2: draw_string(font,p+Vector2(1,3),s,0,-1,sz,Color(0,0,0,.55))
 draw_string(font,p,s,0,-1,sz,c)

func line(x,y,X,Y,col=LINE,w=1.0):
 draw_line(Vector2(x,y),Vector2(X,Y),col,w,true)

func img(a,x,y,r):
 var sz=a.get_size()
 var vec=sz*r/maxf(sz.x,sz.y)
 draw_texture_rect(a,Rect2(Vector2(x,y)-vec*.5,vec),false)
func box(x,y,w,h,c=INK,b=Color.TRANSPARENT,r=10,shade=false):
 var key=[c,b,r,shade]
 if not style_cache.has(key):
  var style=StyleBoxFlat.new()
  style.bg_color=c
  style.set_corner_radius_all(r)
  if b.a>0:
   style.set_border_width_all(1)
   style.border_color=b
  if shade:
   style.shadow_offset=Vector2(0,4)
   style.shadow_size=9
   style.shadow_color=Color(0,0,0,.27)
  style_cache[key]=style
 draw_style_box(style_cache[key],Rect2(x,y,w,h))

const SHIELD=preload("res://scripts/atlas212/shield.png")
const ATLAS=preload("res://scripts/atlas212/atlas.png")
func bevel(x,y,w,h,r,top,bottom,edge,thick=1.):
 var pts=PackedVector2Array([Vector2(x+r,y),Vector2(x+w-r,y),Vector2(x+w,y+r),Vector2(x+w,y+h-r),Vector2(x+w-r,y+h),Vector2(x+r,y+h),Vector2(x,y+h-r),Vector2(x,y+r)])
 var colors=PackedColorArray()
 for p in pts: colors.append(top.lerp(bottom,(p.y-y)/h))
 draw_polygon(pts,colors)
 if edge.a>0:
  pts.append(pts[0])
  draw_polyline(pts,edge,thick,true)
func jewel(x,y,size,col):
 draw_colored_polygon([Vector2(x-size,y),Vector2(x,y-size*1.22),Vector2(x+size,y),Vector2(x,y+size*1.22)],col)
func chrome_strip(x,y,w):
 box(x,y+3,w,58,Color(0,0,0,.25),Color.TRANSPARENT,12,true)
 bevel(x,y,w,58,12,Color("243747fa"),Color("0b1827f7"),Color("c4a46e"),1.3)
 line(x+14,y+3,x+w-14,y+3,Color("ffdfa346"))
 for side in [x+9,x+w-9]: jewel(side,y+29,2.4,Color("caa46d"))
func medallion(cx,cy,tex,dim,down):
 var p=Vector2(cx,cy)
 draw_circle(p+Vector2(0,2),32,Color("281c15"),true,-1,true)
 draw_circle(p,31,Color("c6934e"),true,-1,true)
 draw_arc(p,30,-PI,0,44,Color("ffe4aa"),2,true)
 draw_circle(p,28.7,Color("162332"),true,-1,true)
 draw_arc(p,25,0,TAU,50,Color("705842"),1.2,true)
 img(tex,cx,cy,dim*(.94 if down else 1.))
func button(k,s,x,y,w,h=56,primary=true,sz=21):
 var major=k in ["train_button","zoom_home_button","zoom_out","atlas_far"]
 buttons[k]=Rect2(x-4,y-4,w+8,h+8)
 var down=pressed==k and not drag
 if major:
  x+=13
  w-=13
 var cut=11 if major else 9
 box(x+1,y+6,w,h-1,Color(0,0,0,.34),Color.TRANSPARENT,12,true)
 bevel(x,y+3,w,h,cut,Color("44331b"),Color("231709"),Color("372717"),2)
 if down: y+=2
 var rim=Color("a67a47") if down else Color("f6cb7e")
 bevel(x,y,w,h,cut,Color("d1a35d"),Color("916030"),rim,.95)
 bevel(x+2,y+2,w-4,h-4,cut-1,Color("3f290f"),Color("533211"),Color("4a341c"),1)
 var l=Color("ffe29d") if primary else Color("344e5e")
 var b=Color("d58a38") if primary else Color("101d2d")
 if down:
  l=b.darkened(.08)
  b=l.lightened(.34 if primary else .10)
 bevel(x+3,y+3,w-6,h-6,cut-2,l,b,Color("f1be70") if primary else Color("927546"))
 bevel(x+7,y+7,w-14,h-14,cut-4,Color.TRANSPARENT,Color.TRANSPARENT,Color("8e531e96") if primary else Color("cca56780"))
 if not down: line(x+13,y+4,x+w-13,y+4,Color("fff0cb99"))
 var accent=Color("865020") if primary else Color("eec787")
 var px=x+w*.5
 if major:
  var icon=SHIELD if k=="train_button" else (ATLAS if k in ["zoom_out","atlas_far"] else CHIEF)
  var cx=x+18
  var cy=y+h*.5
  medallion(cx,cy,icon,57 if icon==SHIELD else 49,down)
  px+=16
  jewel(x+w-19,cy,3.8,accent)
  line(x+w-19,cy-14,x+w-19,cy-7,accent)
  line(x+w-19,cy+7,x+w-19,cy+14,accent)
 elif w>=180:
  for xx in [x+19,x+w-19]: jewel(xx,y+h*.5,3.3,accent)
 tx(s,px,y+h*.5+sz*.36+1,sz,Color("ffe7af99") if primary else Color("030b17"),1,1)
 tx(s,px,y+h*.5+sz*.36,sz,Color("39210e") if primary else Color("fff1ce"),1,1)

func row(y,label,val,col=PAPER):
 tx(label,932,y,19,DIM,1)
 tx(val,1219,y,20,col,1,2)
func sheet(title,cat,y,end=588):
 box(900,y,352,end-y,Color("0d1925fc"),Color("c9a26a"),16,true)
 bevel(905,y+5,342,99,11,Color("223b4c"),Color("101d29"),Color.TRANSPARENT)
 line(922,y+5,1230,y+5,Color("ffe8b154"))
 jewel(919,y+36,3.4,GOLD)
 tx(cat,932,y+42,17,GOLD)
 tx(title,932,y+87,29)
 line(931,y+111,1220,y+111,Color("866c46"))
 jewel(1076,y+111,3.1,GOLD)
 if true:
  var a=1243
  var cy=y+12
  buttons["fold"]=Rect2(a-34,cy-34,68,68)
  draw_circle(Vector2(a,cy+2),25,Color("261909"),true,-1,true)
  draw_circle(Vector2(a,cy),24,Color("d9ae68"),true,-1,true)
  draw_circle(Vector2(a,cy),21.5,Color("142434") if pressed!="fold" else Color("815d36"),true,-1,true)
  draw_arc(Vector2(a,cy),18,0,TAU,50,Color("926b3f"),1,true)
  line(a-7,cy-7,a+7,cy+7,PAPER,3)
  line(a-7,cy+7,a+7,cy-7,PAPER,3)
func banner_glyph(n,p,team):
 var main=Color("125b84") if team else Color("a83424")
 var fold=Color("0d3f62") if team else Color("812115")
 var rim=Color("ffda86")
 n.draw_line(p+Vector2(0,91),p,Color("402519"),4,true)
 n.draw_line(p+Vector2(-1,90),p,Color("dfad61"),1,true)
 var path=PackedVector2Array([p,p+Vector2(19,1),p+Vector2(38,-2),p+Vector2(55,0),p+Vector2(43,13),p+Vector2(52,25),p+Vector2(38,23),p+Vector2(19,26),p+Vector2(0,25),p])
 n.draw_colored_polygon(path,main)
 n.draw_colored_polygon([p+Vector2(33,0),p+Vector2(47,1),p+Vector2(37,12),p+Vector2(46,24),p+Vector2(32,23)],fold)
 n.draw_polyline(path,Color("efbf75"),1.1,true)
 n.draw_circle(p+Vector2(0,-1),3.1,rim,true,-1,true)
 var c=p+Vector2(18,13)
 n.draw_circle(c,4,rim,true,-1,true)
 for i in 8:
  var u=Vector2.from_angle(i*PI*.25)
  n.draw_line(c+u*5.4,c+u*8,rim,1.6,true)
