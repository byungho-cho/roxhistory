extends RefCounted
const M=preload("res://scripts/auto_mastery158.gd")
const Catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
const Ink=preload("res://scripts/hunt_guide_ink.gd")
static func stars(data:Dictionary,n:int)->int:
 if n<1 or n>Catalog.ALL_KEYS.size():return 0
 var key=Catalog.ALL_KEYS[n-1]
 if not data.get(Catalog.CLEARS_KEY,{}).get(key,false):return 0
 return clampi(int(data.get(Catalog.BEST_STARS_KEY,{}).get(key,0)),0,3)
static func star(c,at,r,fill):
 var pts=PackedVector2Array()
 for i in 10:
  pts.append(at+Vector2.UP.rotated(PI*i/5.)*r*(1. if i%2==0 else .52))
 c.draw_colored_polygon(pts,fill)
static var badges={}
static func badge(lv:int)->StyleBoxFlat:
 if not badges.has(lv):
  var style=StyleBoxFlat.new()
  style.bg_color=Color(M.TIER_IDLE[lv],.84)
  style.border_color=Color(M.TIER_INK[lv],.75)
  style.set_corner_radius_all(9)
  style.set_border_width_all(1)
  badges[lv]=style
 return badges[lv]
static func paint(c,at,data,n):
 if n<1 or n>Catalog.ALL_KEYS.size():return
 var count=stars(data,n)
 if count<=0 and (n not in M.BOSSES or not data.get(Catalog.CLEARS_KEY,{}).get(Catalog.ALL_KEYS[n-1],false)):return
 var origin=at.round()
 var boss=n in M.BOSSES
 var a=origin+Vector2(0,10)
 for j in count:
  var loc=a+Vector2((j-(count-1)*.5)*15,0)
  star(c,loc+Vector2(0,1.2),7.8,Color("34230b65"))
  star(c,loc,7.25,Color("71462099"))
  star(c,loc,5.95,Color("ffcf69ef") if count==3 else Color("ffe19cd9"))
 if boss:
  var font=Ink.typeface(850)
  var lv=M.effective(data,n)
  var color=M.TIER_INK[lv]
  var style=badge(lv)
  var center=origin+Vector2(0,31)
  c.draw_style_box(style,Rect2(center-Vector2(37,9),Vector2(74,18)))
  c.draw_string(font,center+Vector2(-37,5),"AUTO Lv.%d"%lv,HORIZONTAL_ALIGNMENT_CENTER,74,12,color)
static func scope(c,centers:Array,data:Dictionary,chapter:int):
 if centers.size()!=10 or chapter<1 or (chapter-1)*10+5>Catalog.ALL_KEYS.size():return
 var base=(chapter-1)*10
 var mid=M.effective(data,base+5)
 var last=M.effective(data,base+10)
 if mid==0 and last==0:return
 if not Catalog.is_unlocked(6,data.get(Catalog.CLEARS_KEY,{})) and int(data.get("hunt_cleared",0))<5:return
 if not data.get(Catalog.CLEARS_KEY,{}).get(Catalog.ALL_KEYS[base+4],false):return
 var y=roundf(centers[0].y)+31.
 if base+10>Catalog.ALL_KEYS.size() or not data.get(Catalog.CLEARS_KEY,{}).get(Catalog.ALL_KEYS[base+9],false):last=0
 var joined=last>0 and last==mid
 for section in 2:
  var rank=mid if section==0 else last
  if rank==0:continue
  var shade=M.TIER_INK[rank]
  var x1=roundf(centers[section*5].x)
  if section==1 and joined:x1=roundf(centers[4].x)+37.
  var x2=roundf(centers[section*5+4].x)-37.
  var l=Vector2(x1,y)
  var r=Vector2(x2,y)
  c.draw_line(l,r,Color("101b277c"),2.55,true)
  c.draw_line(l,r,Color(shade,.66),1.05,true)
  for j in range(section*5,section*5+4):
   var loc=Vector2(centers[j].x,y)
   c.draw_circle(loc,2.9,Color("13202ca6"),true,-1.,true)
   c.draw_circle(loc,1.75,Color(shade,.82),true,-1.,true)
  if joined and section==0:continue
  var p0=r-Vector2(9,0)
  c.draw_polyline(PackedVector2Array([p0+Vector2(4,-3),p0,p0+Vector2(4,3)]),Color("1c222b9c"),2.8,true)
  c.draw_polyline(PackedVector2Array([p0+Vector2(4,-3),p0,p0+Vector2(4,3)]),Color(shade,.82),1.25,true)
