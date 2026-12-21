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
static func choice(b,key,data):
	var ty=key.get_slice("-",0)
	var color={"공격":Color("ffac83"),"방어":Color("94d8ff"),"회복":Color("95ecd2")}[data[0]]
	var w=b.size.x
	var h=b.size.y
	if w<80 or h<160:return
	var x=w*.5
	cap(b,color)
	var a=Vector2(x,54.)
	halo(b,a,31.,color)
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
	word(b,data[0],x,105,15,color,w-18)
	word(b,data[1],x,134,22,PAPER,w-22,true)
	edge(b,146,color)
	var pct=str(int(data[3]))+"%"
	var desc={"ATK":"공격력 +","BAS":"평타 피해 +","SKL":"스킬 피해 +","GRD":"받는 피해 −","WRD":"특수 피해 −","WOU":"적 최대 체력 −","REG":"매 웨이브 회복 ","SHD":"보호막 ","RES":"즉시 회복 ","HEL":"즉시 회복 "}[ty]
	word(b,desc+pct,x,182,23,color,w-25)
	var target="생존 아군 전체"
	if ty in ["REG","SHD","HEL"]:target="생존 아군 · 최대 체력 기준"
	if ty=="WOU":target="등장하는 모든 적"
	if ty=="RES":target="체력 50% 이하인 생존 아군"
	word(b,target,x,211,17,PAPER,w-19)
	var lines={"HEL":"초과분은 이번 웨이브 보호막","RES":"한 번만 적용 · 초과분 소멸","SHD":"이번 웨이브만 적용","WOU":"이번 웨이브부터 계속","REG":"이번 웨이브부터 매번 시작 시"}
	word(b,lines.get(ty,"이번 던전이 끝날 때까지 누적"),x,238,15,MUTE,w-26)
	bevel(b,Rect2(x-60,h-48,120,32),Color("2c334a"),Color("161e33"),Color(color,.65),7)
	word(b,"선택  ›",x,h-25,17,GOLD,110)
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
	if not trial:_line(box,"네 방 합산 하루 5회    ·    전용 비기 1권 확정    ·    공용 비기 추가 확률 10%",16,Color("f3e5ca"))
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
		app.show_modal("기존 던전 진행을 초기화할까요?","%s에 입장하면 기존 던전 진행이 초기화됩니다. 이어하기는 한 곳만 저장됩니다."%Run.ROOMS[room].title,[{"text":"취소","action":open.bind(app)},{"text":"초기화하고 입장","action":replace.bind(app,run.id,room),"primary":true}])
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
	var names:=PackedStringArray()
	for hero in run.party:
		if run.units.get(hero,{}).get("hp",0)<=0:continue
		names.append(HERO_NAMES.get(hero,hero))
		for row in preload("res://scripts/hero_presentation_data.gd").DATA:
			if row[1]==hero:roles[row[3]]=true
	var tip:="치유형이 없어요. 회복 카드를 눈여겨보세요."
	if roles.has("ally-healer"):
		tip="방어형이 없어요. 방어 카드로 첫 공격을 버티세요." if not roles.has("ally-tank") else "체력이 충분하면 공격 카드를 노려보세요."
	return " · ".join(names)+"    |    "+tip

static func cards(app)->void:
	var run:Dictionary=app.model.state[Run.SLOT]
	var scroll:ScrollContainer=app.show_modal("%s   ·   %d / 3 웨이브"%[Run.ROOMS[run.room].title,run.wave],"",[{"text":"나중에","action":app.close_modal}],false,false,false,Vector2(980,536))
	_frame(scroll)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.add_child(stack)
	_line(stack,party_tip(run),16,Color("ffe4a7"))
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
		button.custom_minimum_size.y=294
		button.draw.connect(choice.bind(button,key,data))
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
	var msg:="시간이 다 됐습니다." if elapsed>=run.remaining else "다시 준비해 도전하세요."
	if won:
		msg="체험 완료 · 보상 없음" if run.trial else Run.ROOMS[run.room].role+" 비기 1권"+("  ·  공용 비기 1권" if app.model.state.dungeon_receipt.bonus else "")
	msg+="\n\n오늘 남은 성공 횟수   %d / 5"%(Run.LIMIT-Run.used(app.model.state,Run.today()))
	app.show_modal(Run.ROOMS[run.room].title+"   ·   "+("승리" if won else "패배"),msg,[{"text":"마을로","action":app.close_modal,"primary":true}])
