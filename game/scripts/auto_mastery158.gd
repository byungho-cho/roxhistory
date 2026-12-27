extends Control

const Ink = preload("res://scripts/hunt_guide_ink.gd")
const KEY := "boss_manual_wins_158"
# One stage key per boss. Keep 45 and 50 compatible with existing saves.
const BOSSES := [5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60]
var rank := 1
var counts := [0,0,0]
var hold := 0.
var opened := false
var active := false
var stage := 0
var inherited_from := 0
var btn: Button
var hint_time := 0.

static func level(wins:Array) -> int:
	for i in [2,1]:
		if wins[i]>=3:return i+1
	return 1

static func read(data:Dictionary, n:int) -> Array:
	return data.get(KEY,{}).get(str(n),[0,0,0]).duplicate()

static func source(data:Dictionary,n:int)->int:
	if n<=0:return 0
	var base=floori((n-1)/10.)*10
	var best=0
	var rank=1
	for boss in [base+5,base+10]:
		if n>boss or boss not in BOSSES:continue
		var candidate=level(read(data,boss))
		if candidate>rank:
			rank=candidate
			best=boss
	return best
static func effective(data:Dictionary,n:int)->int:
	var boss=source(data,n)
	return level(read(data,boss)) if boss>0 else (1 if n>=1 and n<=60 else 0)
# Preserve historical bests without inferring past direct clears.
const MANUAL_STARS := "hunt_manual_best_153"
const PAYOUT_TEXT := ["", "×1", "×1.5", "×2"]
static func mark(data:Dictionary,key:String,stars:int,assisted:bool)->bool:
	if assisted or stars<1 or stars>3:return false
	var k:=MANUAL_STARS
	var scores:Dictionary=data.get(k,{})
	if int(scores.get(key,0))>=stars:return false
	scores[key]=stars
	data[k]=scores
	return true

static func earn(data:Dictionary, n:int, stars:int, assisted:bool) -> bool:
	if n not in BOSSES or assisted or stars<1 or stars>3:return false
	var wins:=read(data,n)
	var changed:=false
	for i in range(1,stars):
		if wins[i]<3:
			wins[i]+=1
			changed=true
	if changed:
		if not data.has(KEY):data[KEY]={}
		data[KEY][str(n)]=wins
	return changed

# The timed roll is only for an admitted automatic entry, never a live assist toggle.
static func odds(n:int, tier:int)->int:
	if n<1 or n>60 or tier not in [1,2,3]:return 0
	return [0,50,80,100][tier] if n in BOSSES else [0,80,90,100][tier]

static func duration(n:int, tier:int)->int:
	if odds(n,tier)==0:return 0
	var catalog=preload("res://scripts/hunt_chapter_one_catalog.gd")
	var limit:int=catalog.encounter(n).seconds
	# Reaching the time limit itself is a defeat in a live battle.
	return limit-1 if tier==1 else int(catalog.star_threshold(limit,tier))

static func resolve(n:int,tier:int,roll:int)->int:
	return tier if roll>=0 and roll<odds(n,tier) else 0

static func is_assisted(combat)->bool:
	return combat.assist_used or combat.auto_skills or combat.assist_count>0

func bind(button:Button, n:int, data:Dictionary) -> void:
	btn=button
	name="AutoMastery"
	mouse_filter=MOUSE_FILTER_IGNORE
	z_index=30
	stage=n
	rank=effective(data,n)
	var origin:=source(data,n)
	counts=read(data,origin if origin>0 else n)
	inherited_from=origin if origin>n else 0
	btn.get_parent().add_child(self)
	position=btn.position+Vector2(btn.size.x*.5,btn.size.y+1)
	queue_redraw()

func _process(delta:float) -> void:
	position=btn.position+Vector2(btn.size.x*.5,btn.size.y+1)
	visible=btn.visible
	var was:=opened
	var before:=active
	active=bool(btn.get_meta("active",false))
	if not btn.is_visible_in_tree() or btn.disabled:
		hold=0.
		opened=false
		hint_time=0.
	elif btn.button_pressed or btn.get("finger")>=0:
		hold+=delta
		if hold>=.40:
			opened=true
			hint_time=1.8
	else:
		hold=0.
		hint_time=maxf(0.,hint_time-delta)
		opened=hint_time>0.
	if was!=opened or active!=before:queue_redraw()

func consumed() -> bool:
	return hold>=.40

func box(rect:Rect2,r:int,fill:Color,edge:Color)->void:
	var skin:=StyleBoxFlat.new()
	skin.bg_color=fill
	skin.set_corner_radius_all(r)
	skin.set_border_width_all(1)
	skin.border_color=edge
	skin.shadow_size=3
	skin.shadow_offset=Vector2(0,2)
	skin.shadow_color=Color(0,0,0,.35)
	draw_style_box(skin,rect)

func txt(value:String,x:float,y:float,sz:int,ink:Color,weight:=750,center:=false) -> void:
	var font:=Ink.typeface(weight)
	var w:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	draw_string(font,Vector2(roundf(x-w*.5 if center else x),y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,ink)

# Keep the tier identifiable with AUTO off. Lit fill means assistance is active.
const TIER_INK := [Color("c0cbd7"), Color("47ffbe"), Color("63caff"), Color("ffdb55")]
const TIER_IDLE := [Color("1a2532"), Color("0a302c"), Color("0c254a"), Color("39230d")]
const TIER_ON := [Color("32475c"), Color("006049"), Color("104da5"), Color("8a4305")]

func _draw() -> void:
	var accent:Color=TIER_INK[rank]
	var pale:=Color("fff6dd")
	var fill:Color=TIER_ON[rank] if active else TIER_IDLE[rank]
	box(Rect2(-27,0,54,19),9,fill,accent)
	txt("Lv.%d"%rank,-11.,13.,11,Color.WHITE if active else accent,850,true)
	for k in 3:
		var pos:=Vector2(4.+k*6.,9.5)
		draw_colored_polygon(PackedVector2Array([pos+Vector2.UP*3.5,pos+Vector2.RIGHT*2.5,pos+Vector2.DOWN*3.5,pos+Vector2.LEFT*2.5]),accent if k<rank else Color("ffffff38"))
	if not opened:return
	var at:=Vector2(-148.,30.)
	draw_set_transform(at)
	box(Rect2(0,0,244,129),10,Color("101e2dfc"),accent.darkened(.22))
	draw_colored_polygon(PackedVector2Array([Vector2(141,1),Vector2(148,-6),Vector2(155,1)]),accent.darkened(.22))
	txt("자동 전투 숙련도",15,24,15,pale,850)
	txt("Lv.%d"%rank if rank<3 else "Lv.3  최고",200,24,14,accent,850,true)
	draw_line(Vector2(15,35),Vector2(229,35),Color("425063"),1.)
	var line:="직접 %d성 이상 승리"%(rank+1) if rank<2 else "직접 3성 승리"
	var done:int=counts[rank] if rank<3 else 3
	txt(("보스  ·  " if stage not in BOSSES else "이 전장  ·  ")+line if rank<3 else "최고 단계 달성",15,56,12,pale)
	txt("%d / 3회"%done if rank<3 else "",202,56,13,accent,800,true)
	for i in 3:
		draw_rect(Rect2(15+73*i,64,68,4),accent if i<done else Color("394856"))
	var label:="같은 장의 앞 전장에도 적용"
	if inherited_from>0:
		label="%d-%d 보스의 Lv.%d 적용 중"%[ceili(inherited_from/10.),(inherited_from-1)%10+1,rank]
	txt(label,15,90,12,Color("b4cde0"),600)
	txt("직접 승리만 누적 · 패링은 수동",15,112,13,Color("86e0e2"))
