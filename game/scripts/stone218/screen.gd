extends RefCounted
const Run = preload("res://scripts/stone218/run.gd")
const HERO_NAMES := {"han":"한결","uram":"우람","saebom":"새봄","gahui":"가희","bau":"바우"}

const INK=Color("101522")
const PAPER=Color("fef0cf")
const GOLD=Color("edca85")
const MUTE=Color("b9bdca")
const BODY=preload("res://assets/fonts/NotoSansKR.ttf")
const CAVE=preload("res://scripts/stone218/arena.png")
const BOOKS=preload("res://scripts/stone218/books.png")
const BOSSES={
	"bangudae_water":preload("res://assets/ui/hunt-stage-information/final/boss_boar.png"),
	"bangudae_echo":preload("res://assets/ui/wildlife198/Wolf.png"),
	"bangudae_shade":preload("res://assets/ui/wildlife198/Tiger.png"),
	"bangudae_deep":preload("res://assets/ui/wildlife198/BrownBear.png")}
# Touch support follows the game's DemoButton. A scroll or an interrupted
# touch must never commit an irreversible card selection.
class StoneButton extends DemoButton:
	var origin:Vector2
	# Don't let a second finger capture a button the first release may remove.
	func _input(event:InputEvent)->void:
		if finger>=0 and event is InputEventScreenTouch and event.pressed and event.index!=finger:
			get_viewport().set_input_as_handled()

	func _gui_input(event:InputEvent)->void:
		if event is InputEventScreenTouch:
			if event.pressed and finger<0:
				origin=event.position
			elif event.index==finger and (event.canceled or origin.distance_to(event.position)>14.0):
				clear()
				return
		elif event is InputEventScreenDrag and finger==event.index and origin.distance_to(event.position)>14.0:
			clear()
			return
		super._gui_input(event)
	func _notification(what:int)->void:
		if what==NOTIFICATION_SCROLL_BEGIN or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
			clear()

static func weight(b,amount:int)->Font:
	var face_set:Dictionary=b.get_meta('weights',{})
	if not b.has_meta('weights'):b.set_meta('weights',face_set)
	if not face_set.has(amount):
		var font=FontVariation.new()
		font.base_font=BODY
		font.variation_opentype={2003265652:float(amount)}
		face_set[amount]=font
	return face_set[amount]
static func close_mark(x):
	var c=x.size*Vector2(.65,.35)
	var r=15. if not x.is_pressed() else 13.
	x.draw_circle(c,r+1.,Color("0d101e"),true,-1,true)
	x.draw_circle(c,r,Color("372c30"),true,-1,true)
	x.draw_arc(c,r,0,TAU,46,GOLD,1.35,true)
	for a in [Vector2(5.6,5.6),Vector2(-5.6,5.6)]:x.draw_line(c-a,c+a,PAPER,2.4,true)

static func word(b,s,x,y,sz,col,limit,heading=false):
	var ft=weight(b,760 if heading else (710 if sz>=17 else 570))
	var width=ft.get_string_size(s,0,-1,sz).x
	while width>limit and sz>11:
		sz-=1
		width=ft.get_string_size(s,0,-1,sz).x
	var pos=Vector2(round(x-width*.5),round(y))
	b.draw_string(ft,pos+Vector2.DOWN*1.4,s,0,-1,sz,Color("0309149c"))
	b.draw_string(ft,pos,s,0,-1,sz,col)
static func kite(b,p,r,c):
	b.draw_colored_polygon([p+Vector2(-r,0),p+Vector2(0,-r*1.22),p+Vector2(r,0),p+Vector2(0,r*1.22)],c)
static func bevel(b,rect,g1,g2,border,cut=10.):
	var x=rect.position.x
	var y=rect.position.y
	var X=rect.end.x
	var Y=rect.end.y
	var pts=PackedVector2Array([Vector2(x+cut,y),Vector2(X-cut,y),Vector2(X,y+cut),Vector2(X,Y-cut),Vector2(X-cut,Y),Vector2(x+cut,Y),Vector2(x,Y-cut),Vector2(x,y+cut)])
	b.draw_polygon(pts,[g1,g1,g1,g2,g2,g2,g2,g1])
	pts.append(pts[0])
	b.draw_polyline(pts,border,1.2,true)
static func shell(p):
	var w=p.size.x
	var h=p.size.y
	p.draw_texture_rect(CAVE,Rect2(7,8,w-14,h-16),false,Color(1.,.91,1.,.19))
	bevel(p,Rect2(6,6,w-12,h-12),Color("11193138"),Color("090d1ed1"),Color("baa07575"),13)
	for sign_i in [-1,1]:
		for side in [-1,1]:
			var at=Vector2(16 if sign_i>0 else w-16,16 if side>0 else h-16)
			p.draw_polyline([at+Vector2(0,side*27),at,at+Vector2(53*sign_i,0)],Color("d9b477ba"),1.4,true)
			kite(p,at+Vector2(sign_i*6,side*6),2.9,GOLD)
	var y=67
	p.draw_line(Vector2(32,y),Vector2(w-32,y),Color("d6b47772"),1.,true)
	kite(p,Vector2(w*.5,y),3.8,GOLD)
static func cap(b,tint):
	var r=Rect2(3,3,b.size.x-6,b.size.y-6)
	var shade=Color("13182b").lerp(tint,.115 if not b.is_hovered() else .22)
	if b.disabled:shade=Color("22232f")
	bevel(b,r,shade,Color("0c1221"),tint.lerp(GOLD,.35) if b.is_hovered() or b.has_focus() else Color("89785e"),12)
	var w=b.size.x
	var h=b.size.y
	if b.is_pressed():b.draw_rect(r.grow(-6),Color("fff3c921"))
	b.draw_line(Vector2(20,8),Vector2(w-20,8),Color(tint,.42),1.,true)
	for j in [15,w-15]:kite(b,Vector2(j,15),2.4,tint)
	for j in [12,w-12]:kite(b,Vector2(j,h-16),2.3,Color("a89270"))
static func edge(b,y,c):
	var x=b.size.x*.5
	for k in [-1.,1.]:
		b.draw_line(Vector2(x+k*9,y),Vector2(x+k*(x-20),y),Color(c,.44),1,true)
	kite(b,Vector2(x,y),3,c)
static func halo(b,at,r,tint):
	for i in range(8,0,-1):
		b.draw_circle(at,r*(1.+i*.046),Color(tint,.012),true,-1,true)
	b.draw_circle(at,r,Color("111625"),true,-1,true)
	b.draw_arc(at,r,0,TAU,80,Color(tint,.6),1.2,true)
	for i in 32:
		var q=Vector2.from_angle(TAU*i/32.)
		b.draw_line(at+q*(r-3),at+q*(r-(8 if i%4==0 else 5.)),Color(tint,.56),1.,true)
static func scene_room(b,k,info,resume,active,locked,allowed):
	var t=Color(info.tint)
	var w=b.size.x
	var h=b.size.y
	if w<64 or h<150:return
	var x=w*.5
	cap(b,t)
	var r=minf((h-139.)*.43,w*.307)
	var center=Vector2(x,41.+(h-141.)*.47)
	halo(b,center,r,t)
	var art=BOSSES[k]
	b.draw_texture_rect(art,Rect2(center-Vector2.ONE*r*.93,Vector2.ONE*r*1.86),false,Color("a4a1a7") if locked else Color.WHITE)
	word(b,info.title,x,34,22,PAPER,w-25,true)
	var y=h-106.
	bevel(b,Rect2(x-58,y-17,116,24),Color("2b2e45"),Color("131b2b"),Color(t,.7),6)
	word(b,info.boss,x,y+1,15,PAPER,105)
	var bx=x-65.
	var book=Rect2(roundi(info.book*BOOKS.get_width()/5.),108,floori(BOOKS.get_width()/5.),507)
	b.draw_texture_rect_region(BOOKS,Rect2(bx,y+13,30,34),book)
	word(b,info.role+" 비기",x+15,y+36,17,t,w-68)
	var label="입장"
	if resume:label="%d / 3   이어하기"%active.wave
	if locked:label="잠김" if not allowed else "횟수 소진"
	var gold=GOLD if not locked else MUTE
	bevel(b,Rect2(18,h-46,w-36,33),Color("55432e") if resume else Color("293045"),Color("282032" if resume else "161f31"),Color(gold,.58),7)
	word(b,label+("  ›" if not locked else ""),x,h-23,16,gold,w-39)
static func clock_text(seconds)->String:
	var sec:=maxi(0,ceili(seconds))
	return "%02d:%02d"%[floori(sec/60.),sec%60]

static func offer_note(run,key)->String:
	var ty=key.get_slice("-",0)
	var clone=run.duplicate(true)
	Run.apply_card(clone,key)
	if ty in ["HEL","RES","SHD","REG"]:
		var heal:=0
		var shield:=0
		var baseline=run.duplicate(true)
		for hero in run.party:
			var old:Dictionary=baseline.units[hero]
			var unit:Dictionary=clone.units[hero]
			Run.heal(old,run.effects.get("REG",0))
			heal+=unit.hp-old.hp
			shield+=unit.shield-old.shield
		if shield and heal:return "회복 +%d   ·   보호막 +%d"%[heal,shield]
		if shield:return "아군 보호막 합계 +%d"%shield
		if heal:return "이번 회복 합계 +%d"%heal
		if ty=="RES":return "지금은 회복 대상 없음"
		if ty=="REG" and run.wave<3:return "다음 웨이브에도 회복"
		return "지금은 추가 회복 없음"
	if ty=="GRD" or ty=="WRD":
		var total=mini(50,clone.effects.get("GRD",0)+clone.effects.get("WRD",0))
		return "평타 −%d%%   ·   특수 −%d%%"%[mini(50,clone.effects.get("GRD",0)),total]
	if ty=="WOU":return "적 최대 체력 감소 합계 %d%%"%clone.effects.WOU
	var atk=clone.effects.get("ATK",0)
	var basic=atk+clone.effects.get("BAS",0)
	var skill=atk+clone.effects.get("SKL",0)
	if basic==0 or skill==0:return "이번 판 스킬 피해 합계 +%d%%"%skill if basic==0 else "이번 판 평타 피해 합계 +%d%%"%basic
	return "평타 +%d%%   ·   스킬 +%d%%"%[basic,skill]

static func choice(b,key,data,note):
	var ty=key.get_slice("-",0)
	var color={"공격":Color("ffac83"),"방어":Color("94d8ff"),"회복":Color("95ecd2")}[data[0]]
	var w=b.size.x
	var h=b.size.y
	if w<80 or h<160:return
	var x=w*.5
	cap(b,color)
	var a=Vector2(x,45.)
	halo(b,a,26.,color)
	if data[0]=="공격":
		for angle in [-.72,.72]:
			b.draw_set_transform(a,angle)
			b.draw_colored_polygon([Vector2(0,-20),Vector2(3,-13),Vector2(2,9),Vector2(-2,9),Vector2(-3,-13)],color)
			b.draw_line(Vector2(-7,9),Vector2(7,9),GOLD,2.5,true)
			b.draw_line(Vector2(0,10),Vector2(0,17),GOLD,3.,true)
		b.draw_set_transform(Vector2.ZERO)
	elif data[0]=="방어":
		var path=PackedVector2Array([a+Vector2(-14,-10),a+Vector2(0,-16),a+Vector2(14,-10),a+Vector2(12,5),a+Vector2(0,18),a+Vector2(-12,5),a+Vector2(-14,-10)])
		b.draw_polyline(path,color,2.7,true)
		kite(b,a,6,GOLD)
	else:
		for j in 6:
			var u=Vector2.from_angle(j*TAU/6.)
			b.draw_colored_polygon([a+u*3,a+u*11+u.orthogonal()*4,a+u*19,a+u*11-u.orthogonal()*4],color)
		kite(b,a,4,GOLD)
	word(b,data[0],x,88,14,color,w-18)
	word(b,data[1],x,115,21,PAPER,w-22,true)
	edge(b,127,color)
	var pct=str(int(data[3]))+"%"
	var desc={"ATK":"공격력 +","BAS":"평타 피해 +","SKL":"스킬 피해 +","GRD":"받는 피해 −","WRD":"특수 피해 −","WOU":"적 최대 체력 −","REG":"매 웨이브 회복 ","SHD":"보호막 ","RES":"즉시 회복 ","HEL":"즉시 회복 "}[ty]
	word(b,desc+pct,x,158,22,color,w-25)
	var target="생존 아군 전체"
	if ty in ["REG","SHD","HEL"]:target="생존 아군 · 최대 체력 기준"
	if ty=="WOU":target="등장하는 모든 적"
	if ty=="RES":target="체력 50% 이하인 생존 아군"
	word(b,target,x,183,16,PAPER,w-19)
	var lines={"HEL":"초과분은 이번 웨이브 보호막","RES":"한 번만 적용 · 초과분 소멸","SHD":"이번 웨이브만 적용","WOU":"이번 웨이브부터 계속","REG":"이번 웨이브부터 매번 시작 시"}
	word(b,lines.get(ty,"이번 던전이 끝날 때까지 누적"),x,205,15,MUTE,w-26)
	word(b,note,x,226,15,color,w-18,true)
	bevel(b,Rect2(x-60,h-46,120,31),Color("2c334a"),Color("161e33"),Color(color,.65),7)
	word(b,"선택  ›",x,h-24,17,GOLD,110)
static func ink_button(btn):
	for state in ["normal","hover","pressed","focus","disabled"]:
		btn.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	btn.resized.connect(btn.queue_redraw)
	btn.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func _frame(scroll:ScrollContainer)->void:
	var p=scroll.get_parent().get_parent()
	p.paper=null
	p.shared_shell=null
	var frame=StyleBoxFlat.new()
	frame.bg_color=INK
	frame.set_content_margin_all(SharedPopupArt.INSET)
	frame.border_color=Color("b29a6f")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(15)
	frame.shadow_size=14
	p.add_theme_stylebox_override("panel",frame)
	var title=p.find_child("ModalTitle",true,false)
	title.add_theme_color_override("font_color",PAPER)
	title.add_theme_font_override("font",weight(title,795))
	var x=p.find_child("ModalClose",true,false)
	if x:
		var old=x.find_child("Icon",true,false)
		if old:old.hide()
		x.draw.connect(close_mark.bind(x))
	title.add_theme_font_size_override("font_size",26)
	p.draw.connect(shell.bind(p))
	p.queue_redraw()

static func open(app)->void:
	var state:Dictionary=app.model.state
	var active:Dictionary=state.get(Run.SLOT,{})
	var count:=maxi(0,Run.LIMIT-Run.used(state,Run.today()))
	var trial:=not GameState.gate_ready(state)
	var note:="적 Lv.20   ·   3웨이브   ·   오늘 남은 보상  %d / 5"%count
	if trial:note="개발 체험  ·  보상과 횟수는 기록하지 않습니다" if Run.allowed(state) else "4-10 승리와 신당 완공이 필요합니다."
	var scroll:ScrollContainer=app.show_modal("반구대 암각화","",[],false,false,false,Vector2(1100,550))
	_frame(scroll)
	var header=scroll.get_parent().get_parent()
	var library:=StoneButton.new()
	library.name="BookShelf"
	var top=header.find_child("ModalClose",true,false).get_parent()
	top.add_child(library)
	top.move_child(library,top.get_child_count()-2)
	library.custom_minimum_size=Vector2(114,34)
	library.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	ink_button(library)
	library.draw.connect(draw_link.bind(library))
	library.set_meta("semantic_text","보유 비기")
	library.add_theme_font_size_override("font_size",16)
	library.add_theme_color_override("font_color",GOLD)
	library.add_theme_color_override("font_hover_color",PAPER)
	library.pressed.connect(shelf.bind(app))
	var box:=VBoxContainer.new()
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	box.add_theme_constant_override("separation",9)
	_line(box,note,19,Color("ffe4a7"))
	var row:=HBoxContainer.new()
	row.size_flags_vertical=Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation",10)
	box.add_child(row)

	for key in Run.ROOMS:
		var info:Dictionary=Run.ROOMS[key]
		var resume:bool=active.get("room")==key
		var locked:=not Run.can_resume(state,active) if resume else not Run.allowed(state) or (not trial and count<=0)
		var btn:=StoneButton.new()
		btn.name=key
		btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size.y=274
		btn.disabled=locked
		row.add_child(btn)
		ink_button(btn)
		btn.draw.connect(scene_room.bind(btn,key,info,resume,active,locked,Run.allowed(state)))
		btn.set_meta("semantic_text",info.title+" "+info.role+" 해동비기")
		btn.pressed.connect(enter.bind(app,key))
	if not trial:
		var legend:="네 방 합산 하루 5회    ·    전용 비기 1권 확정    ·    공용 비기 추가 확률 10%"
		if not active.is_empty() and not active.trial:
			legend="%s    ·    %d / 3    ·    %s    ·    남은 시간 %s"%[Run.ROOMS[active.room].title,active.wave,"카드 선택" if active.phase=="cards" else "전투 재개",clock_text(active.remaining)]
		_line(box,legend,16,Color("f3e5ca"))
	elif Run.allowed(state):_line(box,"연습에서는 비기를 획득할 수 없습니다.",16,MUTE)

static func _line(parent:Control,text:String,px:int,color:Color)->void:
	var label:=Label.new()
	label.text=text
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.theme=DemoArt.theme()
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",color)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)

static func enter(app,room:String=Run.ROOM)->void:
	var run:Dictionary=app.model.state.get(Run.SLOT,{})
	if not Run.ROOMS.has(room) or app.has_meta("stone_run"):return
	if not run.is_empty() and run.room!=room:
		var msg:="%s  ·  %d / 3 웨이브  ·  %s 남음\n\n%s에 새로 입장하면 기존 카드와 진행 기록이 사라집니다.\n오늘 남은 보상 횟수는 줄어들지 않습니다."%[Run.ROOMS[run.room].title,run.wave,clock_text(run.remaining),Run.ROOMS[room].title]
		var confirm=app.show_modal("진행 중인 방을 바꿀까요?","",[{"text":"취소","action":open.bind(app)},{"text":"바꾸고 입장","action":replace.bind(app,run.id,room),"primary":true}],false,false,false,Vector2(680,352))
		_frame(confirm)
		var box:=VBoxContainer.new()
		confirm.add_child(box)
		box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		box.size_flags_vertical=Control.SIZE_EXPAND_FILL
		box.alignment=BoxContainer.ALIGNMENT_CENTER
		_line(box,msg,18,PAPER)
		return
	if run.is_empty():
		replace(app,"",room)
	elif Run.can_resume(app.model.state,run):
		if run.phase=="cards":cards(app)
		else:fight(app)

static func replace(app,id:String,room:String)->void:
	if Run.begin(app.model,id,room):cards(app)
	else:app.toast("입장 기록을 저장하지 못했습니다.")

static func party_tip(run:Dictionary)->String:
	var roles:Dictionary={}
	var lowest:=1.0
	for hero in run.party:
		if run.units.get(hero,{}).get("hp",0)<=0:continue
		if run.units[hero].get("max_hp",0)>0:lowest=minf(lowest,float(run.units[hero].hp)/run.units[hero].max_hp)
		for row in preload("res://scripts/hero_presentation_data.gd").DATA:
			if row[1]==hero:roles[row[3]]=true
	var tip:="치유형이 없어요. 회복 카드를 살펴보세요."
	if roles.has("ally-healer"):
		tip="방어형이 없어요. 방어 카드로 첫 공격을 버티세요." if not roles.has("ally-tank") else "체력이 충분하면 공격 카드를 노려보세요."
	if run.get("offers",[]).is_empty():return tip
	var heal_kind=""
	for key in run.offers:
		if Run.CARDS.data[key][0]=="회복":heal_kind=key.get_slice("-",0)
	if lowest<=.5:return "체력이 절반 이하예요. 회복을 살펴보세요."
	if heal_kind=="RES":return "지금은 집중 회복 대상이 없어요."
	if run.get("wave",1)==3 and lowest>.8:return "마지막 전투예요. 공격을 강화해 보세요."
	if lowest>=1.0 and heal_kind=="HEL":return "넘치는 회복량은 보호막으로 바뀌어요."
	if lowest>=1.0:return "체력이 충분해요. 공격을 강화해 보세요."
	return tip

static func draw_party(b,run):
	var w=b.size.x
	var col=(w-143.)/maxi(1,run.party.size())
	for i in run.party.size():
		var id=run.party[i]
		var u=run.units[id]
		var x=col*i
		word(b,HERO_NAMES[id],x+26,19,16,PAPER,48)
		var ratio=clampf(float(u.hp)/maxi(1,u.max_hp),0.,1.)
		var tint=Color("79dfc1") if ratio>.5 else Color("ffb081")
		if col>132:
			b.draw_rect(Rect2(x+55,11,col-122,6),Color("080d17"))
			b.draw_rect(Rect2(x+55,11,(col-122)*ratio,6),tint)
		word(b,"%d%%"%clampi(floori(ratio*100),1,100) if u.hp else "전투 불능",x+col-33,19,14,tint,61)
	word(b,"남은 시간  "+clock_text(run.remaining),w-68,19,16,GOLD,134)

static func cards(app)->void:
	var run:Dictionary=app.model.state[Run.SLOT]
	var scroll:ScrollContainer=app.show_modal("%s   ·   %d / 3 웨이브"%[Run.ROOMS[run.room].title,run.wave],"",[{"text":"나중에","action":app.close_modal}],false,false,false,Vector2(980,536))
	_frame(scroll)
	var top=scroll.get_parent().get_parent().find_child("ModalClose",true,false).get_parent()
	var tip=party_tip(run)
	_line(top,tip,14,GOLD)
	var advice=top.get_child(top.get_child_count()-1)
	advice.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	advice.custom_minimum_size.y=34
	advice.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	top.move_child(advice,top.get_child_count()-2)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.add_child(stack)
	var vitals:=Control.new()
	vitals.custom_minimum_size.y=24
	vitals.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stack.add_child(vitals)
	vitals.draw.connect(draw_party.bind(vitals,run))
	vitals.resized.connect(vitals.queue_redraw)
	var row:=HBoxContainer.new()
	stack.add_child(row)
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.size_flags_vertical=Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation",12)
	for key in run.offers:
		var data:Array=Run.CARDS.data[key]

		var button:=StoneButton.new()
		row.add_child(button)
		button.name=key
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		ink_button(button)
		button.custom_minimum_size.y=285
		button.draw.connect(choice.bind(button,key,data,offer_note(run,key)))
		button.set_meta("semantic_text",data[1]+"  ·  "+data[2]+" "+str(int(data[3]))+"%")
		button.pressed.connect(pick.bind(app,run.id,int(run.wave),key))

static func pick(app,id:String,wave:int,key:String)->void:
	if Run.choose(app.model,id,wave,key):fight(app)
	else:app.toast("카드를 저장하지 못했습니다. 진행 기록을 확인해 주세요.")

static func fight(app)->void:
	if app.has_meta("stone_run"):return
	var run:Dictionary=app.model.state[Run.SLOT]
	if run.phase!="fight" or not Run.can_resume(app.model.state,run):return
	app.close_modal()
	app.set_meta("stone_run",run.duplicate(true))
	app.set_meta("before_stone",app.hunt_stage)
	app.hunt_stage=HuntChapterOneCatalog.route_id(Run.ROOMS[run.room].stage if run.wave==3 else Run.STAGES[int(run.wave)-1])
	app.show_screen("hunt")

static func leave(app)->void:
	app.hunt_stage=app.get_meta("before_stone")
	app.show_screen("play")
	app.remove_meta("stone_run")
	app.remove_meta("before_stone")

static func result(app,battle,won:bool)->void:
	var run:Dictionary=app.get_meta("stone_run")
	var hp:={}
	for i in battle.ally_slots:
		var hero:String=HeroGrowth.HEROES[i]
		if hero in run.units:hp[hero]=battle.units[i].hp
	var elapsed:float=battle.battle_elapsed()
	won=won and elapsed<run.remaining
	var saved:=Run.finish(app.model,run.id,run.wave,won,hp,elapsed)
	leave(app)
	if not saved:
		app.toast("저장하지 못했습니다. 신당에서 이어가세요.")
		return
	if won and run.wave<3:
		cards(app)
		return
	summary(app,run,won,elapsed)

static func shelf(app)->void:
	var books:Dictionary=app.model.state.get("dungeon_books",{})
	var scroll=app.show_modal("해동비기","",[{"text":"방 목록","action":open.bind(app),"primary":true}],false,false,false,Vector2(900,430))
	_frame(scroll)
	var deck:=Control.new()
	scroll.add_child(deck)
	deck.custom_minimum_size.y=202
	deck.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	deck.size_flags_vertical=Control.SIZE_EXPAND_FILL
	deck.draw.connect(draw_shelf.bind(deck,books))
	deck.resized.connect(deck.queue_redraw)

static func draw_book(b,idx,x,y,size):
	if size>35:
		bevel(b,Rect2(x-size*.5,y-size*.54,size,size*1.08),Color("0b1220"),Color("151824"),Color("866d4777"),6)
	var book=Rect2(roundi(idx*BOOKS.get_width()/5.),108,floori(BOOKS.get_width()/5.),507)
	b.draw_texture_rect_region(BOOKS,Rect2(x-size*.46,y-size*.5,size*.92,size),book)

static func draw_shelf(b,books):
	var w=b.size.x/5.
	var info=Run.ROOMS.values()+[{"role":"공용","title":"모든 방 · 10%","book":0,"tint":"f5cd84"}]
	for i in 5:
		var row=info[i]
		var c=Color(row.tint)
		var x=w*(i+.5)
		var y=b.size.y*.5
		bevel(b,Rect2(i*w+4,5,w-8,b.size.y-10),Color("151c32").lerp(c,.11),INK,Color(c,.48),10)
		word(b,row.role+" 비기",x,y-63,18,c,w-15,true)
		draw_book(b,row.book,x,y-12,81)
		word(b,"%d권"%books.get(row.role,0),x,y+52,23,PAPER,w-14,true)
		word(b,row.title,x,y+79,14,MUTE,w-10)

static func summary(app,run,won,elapsed):
	var state:Dictionary=app.model.state
	var left=maxi(0,Run.LIMIT-Run.used(state,Run.today()))
	var trial:bool=run.trial
	var receipt:Dictionary=state.get("dungeon_receipt",{})
	var reward=won and not trial and receipt.get("id")==run.id and receipt.get("room")==run.room
	var actions=[{"text":"마을로","action":app.close_modal},{"text":"방 목록","action":open.bind(app)}]
	if (left>0 or trial) and not state.has(Run.SLOT) and Run.allowed(state) and trial==(not GameState.gate_ready(state)):
		actions.append({"text":"한 번 더" if won else "재도전","action":retry.bind(app,run.room,trial),"primary":true})
	else:actions[1].primary=true
	var title:String=Run.ROOMS[run.room].title+"    ·    "+("돌파" if won else ("시간 종료" if elapsed>=run.remaining else "도전 종료"))
	var scroll=app.show_modal(title,"",actions,false,false,false,Vector2(815,466))
	_frame(scroll)
	var canvas:=Control.new()
	canvas.name="StoneResult"
	scroll.add_child(canvas)
	canvas.custom_minimum_size.y=257
	canvas.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	canvas.size_flags_vertical=Control.SIZE_EXPAND_FILL
	canvas.draw.connect(draw_end.bind(canvas,run,won,elapsed,state.get("dungeon_books",{}),reward,reward and receipt.get("bonus",false),left))
	canvas.resized.connect(canvas.queue_redraw)
	if won and not app.reduced_ui_motion():
		canvas.modulate.a=.25
		canvas.create_tween().tween_property(canvas,"modulate:a",1.,.26)

static func retry(app,room,trial):
	var state:Dictionary=app.model.state
	if state.has(Run.SLOT) or app.has_meta("stone_run") or trial==GameState.gate_ready(state):
		return
	replace(app,"",room)

static func draw_end(b,run,won,elapsed,books,reward,bonus,left):
	var w=b.size.x
	var h=b.size.y
	var c=GOLD if won else Color("b5d9ec")
	var x=w*.32
	var y=h*.5
	var info=Run.ROOMS[run.room]
	var t=Color(info.tint)
	var p=Vector2(w*.155,y-16)
	halo(b,p,63.,t)
	b.draw_texture_rect(BOSSES[run.room],Rect2(p-Vector2.ONE*60.,Vector2.ONE*120.),false)
	word(b,info.boss,p.x,y+74,17,t,x-12,true)
	b.draw_line(Vector2(x,21),Vector2(x,h-16),Color(GOLD,.26),1.,true)
	kite(b,Vector2(x,y),3.3,GOLD)
	var center=(x+w)*.5
	var width=w-x-32
	var sec=clock_text(maxf(0,Run.CLOCK-maxf(0,run.remaining-elapsed)))
	word(b,"%d / 3 웨이브    ·    %s 경과"%[run.wave,sec],center,y-95,16,MUTE,width)
	if reward:
		var entries=[info]
		if bonus:entries.append({"role":"공용","book":0,"tint":"eac279"})
		var step=width/entries.size()
		for j in entries.size():
			var row=entries[j]
			var pos=center+(j-(entries.size()-1)*.5)*step
			var dx=minf(106,step*.32)
			draw_book(b,row.book,pos-dx,y-13,87 if bonus else 106)
			word(b,row.role+" 비기",pos+dx*.61,y-39,19,Color(row.tint),step*.56,true)
			word(b,"+1권",pos+dx*.61,y-1,30,c,step*.56,true)
			word(b,"보유 %d권"%books.get(row.role,0),pos+dx*.61,y+29,16,PAPER,step*.56)
	else:
		var headline="체험 완료" if won and run.trial else ("보상 기록 확인" if won else ("시간이 다 됐습니다" if elapsed>=run.remaining else "다시 도전할 수 있어요"))
		word(b,headline,center,y-18,26,c,width,true)
		var note="체험은 보상과 횟수를 기록하지 않습니다" if run.trial else ("보유 비기에서 확인하세요" if won else "보상 횟수는 줄어들지 않았어요")
		word(b,note,center,y+22,17,PAPER,width)
	b.draw_line(Vector2(x+26,y+58),Vector2(w-26,y+58),Color(c,.33),1,true)
	var line="오늘 남은 보상    %d / 5"%left if left else "오늘 받을 수 있는 보상을 모두 받았어요"
	word(b,"개발 체험" if run.trial else line,center,y+94,18,c,width,true)

static func draw_link(b):
	bevel(b,Rect2(1,2,b.size.x-2,b.size.y-4),Color("3a3540"),Color("201f2c"),Color("ab8c61"),7)
	draw_book(b,0,20,b.size.y*.5,23)
	word(b,"보유 비기",69,b.size.y*.5+5,15,GOLD,76)

static func status(b,run,battle):
	if not is_instance_valid(battle):return
	var w=b.size.x
	var info=Run.ROOMS[run.room]
	var c=Color(info.tint)
	var values=[]
	for kind in ["ATK","BAS","SKL","GRD","WRD","WOU"]:
		var amount=int(run.effects.get(kind,0))
		if amount>0:
			var desc={"ATK":"공격력 +","BAS":"평타 +","SKL":"스킬 +","GRD":"받는 피해 −","WRD":"특수 피해 −","WOU":"적 체력 −"}
			values.append(desc[kind]+str(amount)+"%")
	var h=42+20*run.party.size()+18*values.size()
	bevel(b,Rect2(0,0,w,h),Color("0e162ae0"),Color("0a1324b9"),Color("c7a472aa"),9)
	word(b,info.title,53,22,15,PAPER,94,true)
	for j in 3:
		var p=Vector2(w-48+j*16,16)
		if j>0:b.draw_line(p-Vector2(16,0),p,Color("a48a5a"),1)
		kite(b,p,5.2 if j==run.wave-1 else 3.3,GOLD if j<run.wave else Color("6c7284"))
	b.draw_line(Vector2(9,31),Vector2(w-9,31),Color("ddbd8555"),1.)
	var y=48
	for hero in run.party:
		var i=HeroGrowth.HEROES.find(hero)
		if i<0 or i>=battle.ally_slots:continue
		var u=battle.units[i]
		var ratio=clampf(float(u.hp)/maxi(1,u.max_hp),0,1)
		var shield=int(u.get("stone_shield",0))
		word(b,HERO_NAMES[hero],25,y,13,PAPER if u.hp else MUTE,40)
		b.draw_rect(Rect2(48,y-9,62,6),Color("050b16"))
		b.draw_rect(Rect2(48,y-9,62*ratio,6),Color("78dfc1") if ratio>.5 else Color("f09a69"))
		if shield>0 and u.hp>0:
			b.draw_rect(Rect2(48,y-2,62*minf(1.,float(shield)/maxi(1,u.max_hp)),2),Color("8edfff"))
		word(b,str(u.hp) if u.hp else "탈진",w-27,y,13,Color("b3e9ff") if shield and u.hp else PAPER,46)
		y+=20
	for value in values:
		word(b,value,w*.5,y+1,13,c,w-10)
		y+=18
