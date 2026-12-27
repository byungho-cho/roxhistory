extends RefCounted
const Trim=preload("res://scripts/popup_trim.gd")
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
	b.draw_string(ft,pos+Vector2.DOWN*1.4,s,0,-1,sz,Color("030914",.61*col.a))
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
	word(b,info.title,x,29,21,PAPER,w-25,true)
	word(b,Run.TEMPO63[k][0],x,48,14,t,w-25,true)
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
		return "평타 −%d%%   ·   특수 −%d%%"%[Run.reduction_for(clone.effects,true),Run.reduction_for(clone.effects,false)]
	if ty=="WOU":return "적 최대 체력 감소 합계 %d%%"%clone.effects.WOU
	var atk=clone.effects.get("ATK",0)
	var basic=atk+clone.effects.get("BAS",0)
	var skill=atk+clone.effects.get("SKL",0)
	if basic==0 or skill==0:return "이번 판 스킬 피해 합계 +%d%%"%skill if basic==0 else "이번 판 평타 피해 합계 +%d%%"%basic
	return "평타 +%d%%   ·   스킬 +%d%%"%[basic,skill]

const PAINT63=preload("res://scripts/stone218/paint63.res")
const CUES63=[preload("res://scripts/stone218/fire63.res"),preload("res://scripts/stone218/wave63.res"),preload("res://scripts/stone218/lotus63.res")]
const TYPES63=["ATK","BAS","SKL","WOU","GRD","WRD","SHD","REG","HEL","RES"]
const PALETTE63=[Color("ff9561"),Color("8cd6ff"),Color("74efbc")]
const EDGE63=[Color("e06a3f"),Color("559cdb"),Color("2eb691")]
const MAT63=[Color("512128"),Color("162f59"),Color("103c36")]

static func group63(key)->int:
	var ix=TYPES63.find(key.left(3))
	return 0 if ix<4 else (1 if ix<7 else 2)

# Three centered portrait cards. Layout is bounded in both directions so the
# button hit rectangle stays on the printed card, including on a wide viewport.
class CardRow631 extends Container:
	func _notification(what:int)->void:
		if what!=NOTIFICATION_SORT_CHILDREN or get_child_count()!=3:return
		var gap:=clampf(roundf(size.x*.037),22.,34.)
		var span:=floorf((size.x-2.*gap-48.)/3.)
		var height:=minf(374.,minf(size.y-18.,floorf(span*1.4)))
		height=floorf(height/7.)*7.
		var width:=roundf(height*5./7.)
		var start:=floorf((size.x-3.*width-2.*gap)*.5)
		var top:=floorf((size.y-height)*.5)
		for i in 3:
			var b=get_child(i)
			var home=Vector2(start+i*(width+gap),top)
			b.set_meta("home665",home)
			fit_child_in_rect(b,Rect2(home,Vector2(width,height)))

static func plate631(b,rect,bg,stroke,radius,width=1,depth=0):
	var st=StyleBoxFlat.new()
	st.bg_color=bg
	st.set_corner_radius_all(radius)
	st.border_color=stroke
	st.set_border_width_all(width)
	st.shadow_size=depth
	st.shadow_color=Color("020511a8")
	st.shadow_offset=Vector2(0,depth*.42)
	st.anti_aliasing=true
	b.draw_style_box(st,rect)

static func image_rect631(b):
	var pad=roundf(b.size.x*.068)
	var width=b.size.x-2*pad
	return Rect2(pad,roundf(b.size.y*.132),width,roundf(width/2.54))

static func choice(b,key,data,note):
	var ty=key.left(3)
	var idx=TYPES63.find(ty)
	var rank=int(key.get_slice("-",1))
	var group=group63(key)
	var tint=PALETTE63[group]
	var trim=EDGE63[group]
	var w=b.size.x
	var h=b.size.y
	if w<90 or h<160:return
	var x=w*.5
	var card=Rect2(1,1,w-2,h-2)
	var focus=b.has_meta("picked63")
	var rim=Color("ffdfa0") if focus else Color("c29c5d")
	if focus and rank>=4:rim=Color("ffd675") if rank==5 else Color("bde7ff")
	var art=image_rect631(b)
	var left=art.position.x
	var top=art.position.y
	plate631(b,card,Color("251d22"),rim,13,2,8)
	plate631(b,card.grow(-3),Color("0a1120"),Color("624831"),10)
	plate631(b,card.grow(-6),Color("0d1322"),Color(trim,.6),8)
	var fill=MAT63[group].lerp(Color("0b1220"),.32)
	b.draw_polygon([Vector2(8,8),Vector2(w-8,8),Vector2(w-8,top+5),Vector2(8,top+5)],[Color(fill,0),Color(fill,0),Color(fill,.95),Color(fill,.95)])
	b.draw_polygon([Vector2(8,top+5),Vector2(w-8,top+5),Vector2(w-8,h-8),Vector2(8,h-8)],[Color(fill,.95),Color(fill,.95),Color(fill,.31),Color(fill,.31)])
	var badge_y=roundf((top+6)*.5)
	kite(b,Vector2(left+5,badge_y),4,tint)
	kite(b,Vector2(left+5,badge_y),1.8,Color("ffefc6"))
	word(b,data[0],left+30,badge_y+5,14,tint,40,true)
	for i in 5:
		var c=Vector2(w-left-53+12*i,badge_y)
		kite(b,c,4.3,Color("ffcb69") if i<rank else Color("817664"))
		if i>=rank:kite(b,c,3.,Color("141829"))
		else:kite(b,c-Vector2(0,1),2.15,Color("fff4cd"))
	plate631(b,art.grow(2),Color("13101b"),rim,3)
	var src=Rect2(3+627*(idx%2),3+floori(idx/2.)*250.8,620,244)
	b.draw_texture_rect_region(PAINT63,art,src,Color.WHITE,false,true)
	for sx in [-1,1]:
		for sy in [-1,1]:
			var p=Vector2(left if sx==1 else w-left,top if sy==1 else art.end.y)
			b.draw_colored_polygon([p,p+Vector2(sx*8,0),p+Vector2(0,sy*8)],Color("eed396"))
			var k=Vector2(8 if sx==1 else w-8,8 if sy==1 else h-8)
			b.draw_polyline([k+Vector2(0,20*sy),k+Vector2(0,6*sy),k+Vector2(6*sx,0),k+Vector2(22*sx,0)],rim,1.2,true)
			kite(b,k+Vector2(3*sx,3*sy),1.6,Color("ffdf99"))
	var z=art.end.y
	var yy=roundf(h*.882)
	var room=yy-z
	var text_limit=w-2*left
	word(b,data[1],x,z+room*.174,21,Color("fff0ce"),text_limit,true)
	var cut=z+room*.245
	for d in [-1,1]:
		b.draw_line(Vector2(x+7*d,cut),Vector2(x+d*(x-left-6),cut),Color(rim,.57),1.,true)
	kite(b,Vector2(x,cut),3.1,rim)
	var pct=str(int(data[3]))+"%"
	var desc={"ATK":"공격력 +","BAS":"평타 피해 +","SKL":"스킬 피해 +","GRD":"받는 피해 −","WRD":"특수 피해 −","WOU":"적 최대 체력 −","REG":"매 웨이브 회복 ","SHD":"보호막 ","RES":"집중 회복 ","HEL":"즉시 회복 "}[ty]
	if ty=="REG" and data[2]=="마지막 웨이브 회복":desc="마지막 회복 "
	word(b,desc+pct,x,z+room*.411,21,tint,text_limit,true)
	var target="생존 아군 전체"
	if ty in ["REG","SHD","HEL"]:target="생존 아군 · 최대 체력 기준"
	if ty=="WOU":target="등장하는 모든 적"
	if ty=="RES":target="체력 50% 이하인 생존 아군"
	if ty=="WRD":target=data[4]
	word(b,target,x,z+room*.55,15,Color("f5e8cd"),text_limit)
	var lines={"HEL":"초과분은 이번 웨이브 보호막","RES":"한 번만 적용 · 초과분 소멸","SHD":"이번 웨이브만 적용","WOU":"이번 웨이브부터 계속","REG":("시작 시 1회 · 1.5배 반영" if data[2]=="마지막 웨이브 회복" else "이번 웨이브부터 매번 시작 시"),"WRD":"피해 감소와 합산 · 최대 50%"}
	word(b,lines.get(ty,"이번 던전이 끝날 때까지 누적"),x,z+room*.668,14,Color("c4cad8"),text_limit)
	if not b.has_meta("picked63"):
		var cy=h*.854
		for d in [-1,1]:
			kite(b,Vector2(x+d*41,cy),2.4,Color("c7ad7f"))
			b.draw_line(Vector2(x+d*48,cy),Vector2(x+d*(x-left-6),cy),Color("c7ad7f7a"),1.,true)
		word(b,"미선택",x,cy+5,15,MUTE,72)
		return
	word(b,note,x,z+room*.81,15,tint,text_limit,true)
	bevel(b,Rect2(x-65,yy-15,130,31),MAT63[group].lerp(trim,.59) if b.has_meta("picked63") else Color("192035"),MAT63[group] if b.has_meta("picked63") else INK,rim if b.has_meta("picked63") else MUTE,7)
	b.draw_line(Vector2(x-57,yy-13),Vector2(x+57,yy-13),Color(tint,.55),1,true)
	for d in [-1,1]:
		kite(b,Vector2(x+d*50,yy),2.6,Color("ffe6ae"))
		b.draw_line(Vector2(x+d*72,yy),Vector2(x+d*(x-left-2),yy),Color(rim,.44),1,true)
	word(b,"선택 완료" if b.has_meta("picked63") else "미선택",x,yy+6,16,Color("fff1d0") if b.has_meta("picked63") else MUTE,100,true)

# The save commits before the effect. Resume after interruption enters the same fight.
static func accept63(app,id,wave,key,b):
	var panel=app.overlay
	if not is_instance_valid(panel) or panel.has_meta("claim63"):return
	panel.set_meta("claim63",true)
	var prior=app.model.state[Run.SLOT].units.duplicate(true)
	if not Run.choose(app.model,id,wave,key):
		panel.remove_meta("claim63")
		app.toast("카드를 저장하지 못했습니다. 진행 기록을 확인해 주세요.")
		return
	var family=group63(key)
	b.set_meta("picked63",true)
	var row=b.get_parent()
	var arena=row.get_parent()
	var reduced=app.reduced_ui_motion()
	arena.get_node("ModalActions").hide()
	arena.set_meta("tip665","")
	arena.queue_redraw()
	for tw in row.get_meta("timers665",[]):
		if tw.is_valid():tw.kill()
	b.z_index=4
	for child in b.get_parent().get_children():
		if child is StoneButton:
			child.disabled=true
			child.set_meta("prompt_still",true)
			child.set_pressed_no_signal(false)
	b.pivot_offset=b.size*.5
	b.queue_redraw()
	var glass=Control.new()
	glass.name="SealedCard"
	glass.mouse_filter=Control.MOUSE_FILTER_STOP
	panel.add_child(glass)
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glass.z_index=20
	var fx=Control.new()
	fx.mouse_filter=Control.MOUSE_FILTER_IGNORE
	glass.add_child(fx)
	var add=CanvasItemMaterial.new()
	add.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	fx.material=add
	fx.draw.connect(shine665.bind(fx,b,key,reduced))
	var tween=glass.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	tween.tween_method(animate665.bind(row,b,fx,arena,reduced),0.,4.16,4.16)
	tween.tween_callback(finish63.bind(app,panel,id,wave,prior,key))
	cue665(glass,SLIP665,-6.,.88)
	var audio=glass.create_tween()
	audio.tween_interval(.55)
	audio.tween_callback(cue665.bind(glass,TURN665,-5.,.91))
	audio.tween_interval(.49)
	audio.tween_callback(cue665.bind(glass,CUES63[family],-5.,.985+.009*int(key.get_slice("-",1))))
	var grade=int(key.get_slice("-",1))
	if grade>=4:
		var high=glass.create_tween()
		high.tween_interval(1.43)
		high.tween_callback(cue665.bind(glass,CUES63[2],-14. if grade==5 else -17.,1.27 if grade==5 else 1.16))
	audio.tween_interval(.93)
	audio.tween_callback(cue665.bind(glass,SLIP665,-10.,1.02))
	audio.tween_interval(.095)
	audio.tween_callback(cue665.bind(glass,SLIP665,-12.,1.09))

static func finish63(app,panel,id,wave,prior,key):
	if not is_instance_valid(panel) or app.overlay!=panel:return
	var run=app.model.state.get(Run.SLOT,{})
	if run.get("id")==id and run.wave==wave and run.phase=="fight":
		fight(app)
		if group63(key)==2 and is_instance_valid(app.hunt) and app.screen=="hunt":
			var recipients=[]
			for hero in prior:
				if run.units[hero].hp>prior[hero].hp or run.units[hero].shield>prior[hero].shield:recipients.append(hero)
			app.hunt.set_meta("recipients66",recipients)

static func flare63(fx,b,key):
	if not is_instance_valid(b):return
	var t=fx.get_meta("age63",0.)
	var group=group63(key)
	var tint=PALETTE63[group]
	var w=b.size.x
	var h=b.size.y
	var origin=fx.get_global_transform().affine_inverse()*b.get_global_transform()
	fx.draw_set_transform_matrix(origin)
	var center=image_rect631(b).get_center()
	var drive=clampf((t-.07)*1.09,0,1)
	var out=1.-pow(1.-drive,3)
	var pulse=sin(PI*drive)
	var flash=exp(-pow((t-.165)/.088,2))
	var squeeze=Transform2D(Vector2(.84,0),Vector2(0,.352),Vector2(center.x*.16,center.y*.648))
	fx.draw_set_transform_matrix(origin*squeeze)
	for i in range(10,0,-1):
		var f=i*.1
		fx.draw_circle(center,(42.+114.*f)*(.45+.55*out),Color(tint,(1.1-f)*(.115*flash+.03*pulse)),true,-1,true)
	fx.draw_set_transform_matrix(origin)
	for i in 5:
		var r=Rect2(1,1,w-2,h-2).grow(i*1.8)
		var c=Color(tint,(.4*flash+.22*pulse)/(1.+i*.7))
		plate631(fx,r,Color(tint,.006*flash),c,13+i*2,2)
	var x=lerpf(-135.,w+130.,smoothstep(.0,.68,t))
	for step in range(-36,37,4):
		var y1=maxf(10.,(x+step-w+10)/.39+h*.5)
		var y2=minf(h-10.,(x+step-10)/.39+h*.5)
		if y2>y1:
			var c=Color(PAPER,.21*(1.-absf(step)/37.)*pulse)
			fx.draw_line(Vector2(x+step+(h*.5-y1)*.39,y1),Vector2(x+step+(h*.5-y2)*.39,y2),c,4.25,true)
	fx.draw_set_transform_matrix(origin*squeeze)
	if group==0:
		var slashes=3 if key.left(3)=="BAS" else 2
		for k in slashes:
			var u=clampf((t-.035-k*.07)*3.4,0.,1.)
			if u<=0. or u>=1.:continue
			var vec=Vector2.from_angle(-.36-.11*k)
			var mid=center+Vector2(0,(k-.5)*17)
			var p=mid+vec*lerpf(-w*.39,w*.53,u)
			for j in [18.,7.,2.]:
				fx.draw_line(p-vec*69,p+vec*15,Color(tint,sin(u*PI)*1.1/sqrt(j)),j,true)
	elif group==1:
		for j in 3:
			var f=clampf((t-.06*j)*1.42,0.,1.)
			if f<=0. or f>=1.:continue
			var r=16+115*(1.-pow(1.-f,2))
			for d in [9.,2.]:
				fx.draw_arc(center,r,0,TAU,80,Color(tint,sin(PI*f)*.65/d),d,true)
			for k in 8:kite(fx,center+Vector2.from_angle(k*TAU/8.+f*.64)*r,3.,Color(PAPER,sin(PI*f)*.72))
	else:
		for k in 12:
			var axis=Vector2.from_angle(k*TAU/12+t*.59)
			var side=axis.orthogonal()*(6.+9*out)
			var tip=center+axis*(22.+76.*out)
			fx.draw_polygon([center,center.lerp(tip,.5)+side,tip,center.lerp(tip,.5)-side],[Color(tint,0.),Color(tint,.09*pulse),Color(GOLD,pulse*.49),Color(tint,.13*pulse)])
	fx.draw_set_transform_matrix(origin)
	for k in 48:
		var v=Vector2.from_angle(k*2.39996)
		var u=clampf((drive-fmod(k*.097,.19))*1.23,0.,1.)
		if u<=0 or u>=1:continue
		var m=1-pow(1-u,3)
		var pos=center+v*(7.+m*(46.+fmod(k*43.,131.)))
		pos=center+(pos-center)*Vector2(.85,.33)
		if group==2:pos.y-=u*16
		if group==0:pos+=Vector2(24,-6)*u
		var a=(1.-u)*smoothstep(.0,.1,u)*(1.-smoothstep(30.,44.,absf(pos.y-center.y)))
		var col=Color(GOLD if k%3==0 else tint,a*.87)
		var sz=1.1+fmod(k*.43,2.25)
		kite(fx,pos,sz,col)
		if k%4==0:
			for dir in [Vector2.RIGHT,Vector2.DOWN]:
				fx.draw_line(pos-dir*sz*2,pos+dir*sz*2,Color(PAPER,a*.65),1.,true)
		elif group!=2:fx.draw_line(pos,pos-v*(14.*(1.-m)+2.),col,1.45,true)
	fx.draw_set_transform_matrix(Transform2D.IDENTITY)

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
		Trim.cross(x,21.)
	title.add_theme_font_size_override("font_size",26)
	p.draw.connect(shell.bind(p))
	Trim.rim(p,"small")
	var row=p.find_child("ModalActions",true,false)
	if row:
		for action in row.get_children():
			if action is Button:
				Trim.face(action,"blue" if action.text=="취소" else "red" if action.text=="바꾸고 입장" else "gold")
				action.add_theme_font_size_override("font_size",18)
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

static func hp_percent(hp:int,maximum:int)->int:
	if hp<=0:return 0
	var value:=clampi(floori(float(hp)*100/maxi(1,maximum)),1,100)
	# Do not display 50% before the focus-heal threshold.
	return 51 if value==50 and hp*2>maximum else value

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
	var heal_key:=""
	var heal_kind=""
	for key in run.offers:
		if Run.CARDS.data[key][0]=="회복":
			heal_key=key
			heal_kind=key.get_slice("-",0)
	if heal_kind in ["RES","HEL"] and lowest<1.0 and (heal_kind=="HEL" or lowest<=.5):
		var targets:=[]
		for hero in run.party:
			var u:Dictionary=run.units[hero]
			if u.hp<=0 or u.get("max_hp",0)<=0 or u.hp>=u.max_hp:continue
			if heal_kind=="RES" and u.hp*2>u.max_hp:continue
			targets.append(hero)
		if targets.size()==1:
			var hero=targets[0]
			var unit:Dictionary=run.units[hero]
			var after=unit.duplicate()
			Run.heal(after,Run.card_for_wave(run,heal_key)[3])
			Run.heal(after,run.get("effects",{}).get("REG",0))
			return "회복 선택 시   %s 체력   %d%% → %d%%"%[HERO_NAMES[hero],hp_percent(unit.hp,unit.max_hp),hp_percent(after.hp,unit.max_hp)]
	if heal_kind=="RES":
		return "체력이 절반 이하인 동료에게 집중 회복이 적용돼요." if lowest<=.5 else "지금은 집중 회복 대상이 없어요."
	if lowest<=.5:return "체력이 절반 이하인 동료가 있어요. 회복량을 확인하세요."
	if lowest>=1.0 and heal_kind=="HEL":return "생존 아군의 체력이 가득 차서 회복량이 모두 보호막으로 바뀌어요."
	if heal_kind=="REG" and run.get("wave",1)<3:
		return "지금 고르면 다음 두 전투를 시작할 때도 회복해요." if run.get("wave",1)==1 else "지금 고르면 보스전 시작 때도 회복해요."
	if run.get("wave",1)==3:
		var boss=Run.ROOMS.get(run.get("room",""),{}).get("boss","보스")
		return "%s 전투예요. 이번에 고른 효과는 이 전투에서만 적용돼요."%boss
	return tip

static func defer631(b):
	var tint=Color("fff2c8") if b.is_hovered() or b.is_pressed() else Color("f0d49d")
	var x=b.size.x*.5
	plate631(b,Rect2(2,4,b.size.x-4,b.size.y-8),Color("0c1325c0"),Color(tint,.55),17)
	word(b,"나중에",x-10,28,15,tint,56,true)
	var c=Vector2(x+26,22)
	for d in [-1,1]:
		var q=Vector2(4.5,4.5*d)
		b.draw_line(c-q,c+q,tint,1.65,true)

static func arena631(b,run,safe):
	var w=b.size.x
	var h=b.size.y
	var x=w*.5
	var header=roundf(maxf(14,safe.y)+25.)
	var room_pad=clampf((h-540.)*.32,0.,64.)
	var foot=h-maxf(15,safe.y)-15-room_pad
	var accent=Color("eac27b")
	# Keep the scene behind the dim. No portrait frame around the three cards.
	cave66(b)
	b.draw_rect(Rect2(Vector2.ZERO,b.size),Color("080e21c4"))
	var shade=Color("030814b0")
	var clear=Color("0b193119")
	b.draw_polygon([Vector2.ZERO,Vector2(w,0),Vector2(w,h*.44),Vector2(0,h*.44)],[shade,shade,clear,clear])
	b.draw_polygon([Vector2(0,h*.44),Vector2(w,h*.44),Vector2(w,h),Vector2(0,h)],[clear,clear,shade,shade])
	for i in 84:
		var p=Vector2(fmod(i*.61803+.017,1.)*w,fmod(i*i*.03711+.11,1.)*h)
		b.draw_circle(p,.45+fmod(i*1.361,.73),Color(accent,.11+fmod(i*.015,.34)),true,-1,true)
		if i%9==4:kite(b,p,2.25,Color(accent,.53))
	var mx=maxf(safe.x+7,32)
	var cx=mx+9
	b.draw_arc(Vector2(cx,header),8,0,TAU,28,accent,1.45,true)
	b.draw_polyline([Vector2(cx,header-5),Vector2(cx,header),Vector2(cx+3,header+2)],accent,1.6,true)
	word(b,"남은 시간",cx+48,header+5,14,Color("e4dfd4"),65)
	word(b,clock_text(run.remaining),cx+114,header+6,18,PAPER,66,true)
	var title=Run.ROOMS[run.room].title
	var tw=weight(b,760).get_string_size(title,0,-1,25).x
	var start=x-(tw+126)*.5
	word(b,title,start+tw*.5,header+8,25,PAPER,tw+4,true)
	kite(b,Vector2(start+tw+17,header),3.4,GOLD)
	word(b,"%d / 3 웨이브"%run.wave,start+tw+79,header+6,18,accent,98,true)
	for s in [-1,1]:
		var q=Vector2(x+s*(x-start+14),header)
		kite(b,q,2.8,accent)
		for i in 22:
			b.draw_line(q+Vector2(s*(5+4*i),0),q+Vector2(s*(9+4*i),0),Color(GOLD,.78*(1.-i/22.)),1.1,true)
	var unit_width=clampf(w*.227,184.,235.)
	var first=x-unit_width*(run.party.size()-1)*.5
	var y=header+41+room_pad
	for i in run.party.size():
		var id=run.party[i]
		var u=run.units[id]
		var mid=first+unit_width*i
		var frac=clampf(float(u.hp)/maxi(1,u.max_hp),0.,1.)
		var tint=Color("8cedc9") if frac>.5 else Color("ffb37b")
		var width=unit_width-122.
		word(b,HERO_NAMES[id],mid-unit_width*.5+32,y+5,15,PAPER,46,true)
		plate631(b,Rect2(mid-width*.5-5,y-3,width,6),Color("263348"),Color("0b111e"),3)
		if u.hp>0:plate631(b,Rect2(mid-width*.5-5,y-3,width*frac,6),tint,Color.TRANSPARENT,3,0)
		word(b,"%d%%"%hp_percent(u.hp,u.max_hp) if u.hp else "전투 불능",mid+unit_width*.5-36,y+5,14,tint,62)
	var tip=b.get_meta("tip665","카드 한 장을 골라 뒤집으세요")
	if tip=="":return
	word(b,tip,x,foot+5,16,Color("f5ddb0"),w-140)
	var edge_x=minf(weight(b,570).get_string_size(tip,0,-1,16).x,w-140)*.5+16.
	for s in [-1,1]:
		kite(b,Vector2(x+s*edge_x,foot),3.,GOLD)
		b.draw_line(Vector2(x+s*(edge_x+6),foot),Vector2(x+s*(edge_x+42),foot),Color(GOLD,.46),1,true)

static func cards(app)->void:
	var run:Dictionary=app.model.state[Run.SLOT]
	# Reuse the existing pause, fade and back-button lifecycle, with no panel.
	var scroll=app.show_modal("카드 선택","",[],false,false,false,Vector2.ZERO,false,true)
	app.show_modal_immediately()
	var modal=app.overlay
	var empty=scroll.get_parent().get_parent()
	empty.hide()
	empty.queue_free()
	var safe=app.safe
	var arena:=Control.new()
	arena.name="CardSelection"
	arena.mouse_filter=Control.MOUSE_FILTER_STOP
	modal.add_child(arena)
	arena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arena.draw.connect(arena631.bind(arena,run,safe))
	arena.resized.connect(arena.queue_redraw)
	var actions:=Control.new()
	actions.name="ModalActions"
	arena.add_child(actions)
	actions.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	actions.size=Vector2(106,44)
	actions.offset_left=-maxf(32,safe.x+7)-106
	actions.offset_right=-maxf(32,safe.x+7)
	actions.offset_top=maxf(14,safe.y)+3
	actions.offset_bottom=actions.offset_top+44
	var later:=StoneButton.new()
	later.name="Later"
	actions.add_child(later)
	later.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ink_button(later)
	later.set_meta("semantic_text","나중에")
	later.draw.connect(defer631.bind(later))
	later.pressed.connect(app.close_modal)
	var row:=CardRow631.new()
	row.name="PortraitDeck"
	arena.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_top=maxf(14,safe.y)+83
	row.offset_bottom=-maxf(15,safe.y)-39
	row.offset_left=maxf(16,safe.x)
	row.offset_right=-row.offset_left
	var shader=Shader.new()
	shader.code=FOIL665
	var reduced=app.reduced_ui_motion()
	for key in order665(run):
		var data:Array=Run.card_for_wave(run,key)
		if key.begins_with("WRD-"):
			var effect_view:Dictionary=run.effects.duplicate()
			effect_view.WRD=int(effect_view.get("WRD",0))+int(data[3])
			data[4]="적용 후 평타 피해 −%d%%"%Run.reduction_for(effect_view,true)
		var button=StoneButton.new()
		button.name="Seal"+str(row.get_child_count()+1)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.disabled=true
		button.set_meta("prompt_still",true)
		button.modulate.a=0.
		var material=ShaderMaterial.new()
		material.shader=shader
		button.material=material
		row.add_child(button)
		ink_button(button)
		button.custom_minimum_size=Vector2.ZERO
		button.draw.connect(face665.bind(button,key,data,offer_note(run,key)))
		button.accessibility_name="뒤집힌 카드 %d번"%(button.get_index()+1)
		button.set_meta("semantic_text",button.accessibility_name)
		button.set_meta("revealed665",data[1]+"  ·  "+data[2]+" "+str(int(data[3]))+"%")
		button.pressed.connect(accept63.bind(app,run.id,int(run.wave),key,button))
	var deal=row.create_tween()
	deal.tween_method(start665.bind(row,reduced),0.,.60,.6 if not reduced else .08)
	var times=[deal]
	if not reduced:
		var breath=row.create_tween().set_loops()
		breath.tween_interval(.61)
		breath.tween_method(drift665.bind(row),0.,1.,5.8)
		times.append(breath)
	row.set_meta("timers665",times)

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
	if is_instance_valid(app.hunt) and app.screen=="hunt":app.hunt.ink66=intro66(app.hunt)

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
	var end_hp=-1
	if not won and int(run.wave)==3 and battle.units.size()>battle.ally_slots:
		var boss=battle.units[battle.ally_slots]
		end_hp=clampi(ceili(100.*boss.hp/maxi(1,boss.max_hp)),0,100)
	var saved:=Run.finish(app.model,run.id,run.wave,won,hp,elapsed)
	leave(app)
	if not saved:
		app.toast("저장하지 못했습니다. 신당에서 이어가세요.")
		return
	if won and run.wave<3:
		cards(app)
		return
	summary(app,run,won,elapsed,end_hp,hp.values().filter(func(v):return v>0).size())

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

# The result reads the committed receipt. Animation and navigation never award anything.
const OBTAIN70=preload("res://assets/audio/d0004-approved/reward-obtain.wav")
const FALL70=preload("res://assets/audio/d0004-approved/hunt-failure.wav")
const TURN70=preload("res://assets/audio/town171/folio_open.wav")
static func summary(app,run,won,elapsed,end_hp=-1,living=-1):
	var state=app.model.state
	var left=maxi(0,Run.LIMIT-Run.used(state,Run.today()))
	var receipt=state.get("dungeon_receipt",{})
	var paid=won and not run.trial and receipt.get("id")==run.id and receipt.get("room")==run.room
	var timed=not won and elapsed>=run.remaining
	var can_retry=(left>0 or run.trial) and not state.has(Run.SLOT) and Run.allowed(state) and run.trial!=GameState.gate_ready(state)
	var info=Run.ROOMS[run.room]
	var headline=info.title+" 돌파" if won else ("시간 종료" if timed else "도전 실패")
	var data={"run":run,"won":won,"timed":timed,"heading":headline,"paid":paid,"bonus":paid and receipt.get("bonus",false),"books":state.get("dungeon_books",{}).duplicate(),"left":left,"end_hp":end_hp,"living":living,"can_retry":can_retry,"time":clock_text(clampf(Run.CLOCK-run.remaining+elapsed,0.,Run.CLOCK))}
	var scroll=app.show_modal(headline,"",[],false,false,false,Vector2.ZERO,false,true,"")
	app.show_modal_immediately()
	var modal=app.overlay
	var empty=scroll.get_parent().get_parent()
	empty.hide()
	empty.queue_free()
	var scene=Control.new()
	scene.name="StoneResult"
	scene.mouse_filter=Control.MOUSE_FILTER_STOP
	modal.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.set_meta("report",data)
	scene.set_meta("age",2.4 if app.reduced_ui_motion() else 0.)
	scene.draw.connect(back70.bind(scene,won))
	var page=Control.new()
	page.name="Recap"
	scene.add_child(page)
	page.size=Vector2(760,520)
	page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.draw.connect(end70.bind(page,scene,data))
	scene.resized.connect(place70.bind(scene,page,app))
	place70(scene,page,app)
	var actions=[["Village","마을로"],["Rooms","방 목록"]]
	if can_retry:actions.append(["Retry","한 번 더" if won else "재도전"])
	elif paid:actions.append(["Shelf","보유 비기"])
	for i in actions.size():
		var b=StoneButton.new()
		b.name=actions[i][0]
		b.accessibility_name=actions[i][1]
		b.set_meta("semantic_text",b.accessibility_name)
		ink_button(b)
		page.add_child(b)
		var primary=i==actions.size()-1
		b.size=Vector2(222 if primary else 150,58)
		b.position=Vector2((103 if actions.size()==3 else 187)+i*166,442)
		b.text=b.accessibility_name
		b.add_theme_font_override("font",weight(b,795))
		b.add_theme_font_size_override("font_size",21 if primary else 19)
		Trim.face(b,"gold" if primary else "blue",primary)
		b.pressed.connect(route71.bind(app,scene,b.name,run))
		b.disabled=true
		b.modulate.a=0.
		if not app.reduced_ui_motion():
			var appear=b.create_tween()
			appear.tween_interval(.16)
			appear.tween_property(b,"modulate:a",1.,.18)
	var t=scene.create_tween()
	t.tween_interval(.14 if app.reduced_ui_motion() else .35)
	t.tween_callback(activate71.bind(scene,page))
	if not app.reduced_ui_motion():
		scene.create_tween().tween_method(time70.bind(scene,page),0.,2.4,2.4)
	var music=scene.create_tween()
	music.tween_interval(.08)
	music.tween_callback(sound70.bind(app,scene,TURN70 if paid else (TURN665 if won else FALL70),-9. if paid else -8.,1. if won else .94))
	if paid:
		music.tween_interval(.36)
		music.tween_callback(sound70.bind(app,scene,OBTAIN70,-6.,1.))
		if data.bonus:
			music.tween_interval(.37)
			music.tween_callback(sound70.bind(app,scene,CUES63[2],-10.,1.18))

static func place70(scene,page,app):
	var a=scene.size-app.safe*2.
	var factor=minf(a.x/760.,a.y/520.)
	page.scale=Vector2.ONE*factor
	page.position=(scene.size-page.size*factor)*.5
	scene.queue_redraw()

static func activate71(scene,page):
	for b in page.get_children():
		b.disabled=false
		b.modulate.a=1.
		b.queue_redraw()

static func sound70(app,scene,res,gain,pitch):
	if app.overlay!=scene.get_parent() or not app.application_active or not app.audio.enabled:return
	cue665(scene,res,gain,pitch)

static func time70(t,scene,page):
	scene.set_meta("age",t)
	page.queue_redraw()

static func route71(app,scene,action,run):
	if not is_instance_valid(scene) or app.overlay!=scene.get_parent() or scene.has_meta("routing"):return
	scene.set_meta("routing",true)
	app.audio.cue("select")
	match str(action):
		"Village":app.close_modal()
		"Rooms":open(app)
		"Shelf":shelf(app)
		"Retry":
			var state=app.model.state
			if state.has(Run.SLOT) or app.has_meta("stone_run") or not Run.allowed(state) or run.trial==GameState.gate_ready(state) or (not run.trial and Run.used(state,Run.today())>=Run.LIMIT):
				open(app)
			elif Run.begin(app.model,"",run.room):
				cards(app)
			else:
				scene.remove_meta("routing")
				app.toast("저장하지 못했어요. 다시 시도해 주세요.")

static func button70(b,main):
	var pressed=b.is_pressed()
	var high=b.is_hovered() or b.has_focus()
	var r=Rect2(2,2+(3 if pressed else 0),b.size.x-4,b.size.y-6)
	var top=Color("ffe5a0") if main else Color("25334c")
	var base=Color("ce8539") if main else Color("0f182b")
	if high:top=top.lightened(.15)
	if pressed:top=top.darkened(.18)
	var edge=Color("fff4c9") if main else Color("ad956e")
	bevel(b,r,top,base,edge,10.)
	if main:
		bevel(b,r.grow(-4),Color.TRANSPARENT,Color.TRANSPARENT,Color("995921bb"),7.)
		for d in [-1,1]:
			kite(b,r.get_center()+Vector2(d*82,0),4.,Color("8c5425"))
	var pos=r.get_center()+Vector2(0,7)
	if main:
		var f=weight(b,830)
		b.draw_string(f,pos-Vector2(70,0),b.accessibility_name,HORIZONTAL_ALIGNMENT_CENTER,140,21,Color("3c2112"))
	else:word(b,b.accessibility_name,pos.x,pos.y,18,PAPER,120,true)

static func back70(b,win):
	cave66(b)
	var x=b.size.x
	var y=b.size.y
	var mid=Color("0f182ecb") if win else Color("101b33e0")
	var dark=Color("040a18fa")
	for k in [0.,y]:
		b.draw_polygon([Vector2(0,k),Vector2(x,k),Vector2(x,y*.43),Vector2(0,y*.43)],[dark,dark,mid,mid])
	var tint=GOLD if win else Color("90bee3")
	for i in 95:
		var p=Vector2(x*fposmod(i*.618034+.02,1.),y*fposmod(i*.35761+.125,1.))
		if absf(p.x-x*.5)<x*.18:continue
		if i%8==0:kite(b,p,2.1,Color(tint,.47))
		else:b.draw_circle(p,.6+i%3*.25,Color(tint,.26),true,-1,true)
	for d in [-1,1]:
		var at=Vector2(0 if d==1 else x,y*.45)
		for i in 3:
			b.draw_arc(at,92+i*15,0,TAU,100,Color(tint,.105),1.,true)

static func rail70(b,y,c,span):
	var center=Vector2(380,y)
	for d in [-1,1]:
		var e=center+Vector2(span*d,0)
		b.draw_polygon([center-Vector2(0,.72),center+Vector2(0,.72),e],[Color(c,.68),Color(c,.68),Color(c,0.)])
	kite(b,center,3.1,c)

static func medal70(b,p,t,c,book):
	if t<=0:return
	orbit78(b,p,t,c)
	var f=smoothstep(.04,.52,t)
	var pop=sin(PI*smoothstep(.29,.77,t))
	var at=p+Vector2(0,(1.-f)*16.-3.*pop)
	bloom66(b,p,c,121.,.21+.27*pop)
	for j in 44:
		var d=Vector2.from_angle(TAU*j/44+t*.07)
		var l=78.+(j%5)*5.+pop*20.
		var perpendicular=d.orthogonal()*(2.+j%4)
		b.draw_polygon([p+d*26+perpendicular,p+d*26-perpendicular,p+d*l],[Color(c,.16*f),Color(c,.16*f),Color(c,0.)])
	for d in [-1,1]:
		var a=0. if d==1 else PI
		b.draw_arc(p,70.,a-1.34,a+1.34,50,Color(c,.76*f),1.25,true)
		b.draw_arc(p,74.,a-1.,a+1.,50,Color(GOLD,.4*f),1.,true)
		kite(b,p+Vector2(d*74,0),3.,Color(GOLD,f))
	for i in 28:
		var k=clampf((t-.25-i%6*.04)*.67,0.,1.)
		var dir=Vector2.from_angle(i*2.4)
		var v=at+dir*Vector2(54.+k*78.,40.+k*46.)-Vector2(0,22*k)
		if k>0 and k<1:kite(b,v,1.1+i%3*.55,Color(c,sin(k*PI)))
	if f<=0.:return
	# Contours in atlas-cell coordinates let the existing illustrated books sit over light.
	var shape=[Vector2(4,161),Vector2(21,46),Vector2(28,39),Vector2(111,34),Vector2(121,42),Vector2(109,168),Vector2(103,174),Vector2(14,170)]
	if book==4:shape=[Vector2(3,159),Vector2(17,43),Vector2(24,37),Vector2(116,34),Vector2(121,42),Vector2(115,164),Vector2(108,173),Vector2(10,171)]
	if book==1:shape=[Vector2(3,157),Vector2(17,44),Vector2(25,36),Vector2(111,34),Vector2(122,44),Vector2(111,173),Vector2(11,169)]
	var uv=PackedVector2Array()
	var pts=PackedVector2Array()
	for point in shape:
		uv.append((point+Vector2(book*124,0))/Vector2(620,206.667))
		pts.append(at+(point-Vector2(62,104))*(.68+.19*f+.04*pop))
	b.draw_polygon(pts,PackedColorArray([Color(1.,1.,1.,f)]),uv,BOOKS)
	spark66(b,at+Vector2(37,-55),6.+pop*13.,GOLD,f*(.56+.44*pop))

static func end70(b,scene,d):
	var r=d.run
	var room=Run.ROOMS[r.room]
	var t=scene.get_meta("age")
	var c=GOLD if d.won else Color("a7d6ef")
	var x=380.
	var f=smoothstep(0.,.25,t)
	var cap="반구대  ·  "+("비기 획득" if d.paid else ("체험" if r.trial else room.title))
	plaque66(b,Vector2(x,33),94.,c)
	word(b,cap,x,38,16,c,184,true)
	word(b,d.heading,x,91+7*(1.-f),42,Color(PAPER if d.won else Color("e4eef7"),f),620,true)
	var meta="%d / 3 웨이브   ·   %s 경과"%[r.wave,d.time]
	if d.living>=0 and d.won:meta+="   ·   %d명 생존"%d.living
	word(b,meta,x,122,16,Color("d8dcea"),500)
	var p=Vector2(x,215.)
	if d.paid:
		var entries=[room]
		if d.bonus:entries.append({"role":"공용","tint":"ffd987","book":0})
		for i in entries.size():
			var row=entries[i]
			var mid=x+((i-.5)*294. if d.bonus else 0.)
			var age=t-.35*i
			var tint=Color(row.tint)
			medal70(b,Vector2(mid,p.y),age,tint,row.book)
			var a=smoothstep(.27,.58,age)
			word(b,row.role+" 비기  +1권",mid,321,24,Color(PAPER,a),256,true)
			var count=d.books.get(row.role,0)
			stock78(b,mid,age,tint,count,i==1)
	else:
		var portrait=BOSSES[r.room] if r.wave==3 else HUNT68.get(Run.wave_data(r)[0][0],BOSSES[r.room])
		seal68(b,t,p,58.,f,c,portrait)
		var reason="연습을 마쳤습니다" if r.trial and d.won else ("보상 기록을 확인해 주세요" if d.won else "아군이 모두 쓰러졌습니다")
		if d.timed:reason="제한 시간 5분이 지났습니다"
		if d.end_hp>0:reason=room.boss+"   ·   남은 체력 %d%%"%d.end_hp
		elif d.end_hp==0 and not d.timed:reason="남은 적을 모두 쓰러뜨리지 못했습니다"
		word(b,reason,x,319,23,PAPER,614,true)
		var hint="재도전하면 첫 웨이브부터 다시 시작합니다"
		if not d.can_retry:hint="방 목록에서 입장 조건을 확인하세요"
		if d.won:hint="연습에서는 보상을 받지 않습니다" if r.trial else "방 목록에서 보유 비기를 확인하세요"
		word(b,hint,x,348,16,c,656)
	rail70(b,369,c,342.)
	var status="오늘 남은 보상   %d / %d"%[d.left,Run.LIMIT]
	if not d.won:status="횟수 차감 없음     ·     "+status
	if d.left==0:status="오늘 받을 수 있는 비기를 모두 받았습니다"
	if r.trial:status="개발 체험   ·   보상 횟수 차감 없음"
	if d.paid:
		word(b,status,x,396,16,c,640,true)
		for j in Run.LIMIT:
			var q=Vector2(x+23.*(j-2),414.)
			var live=j<d.left
			if j>0:b.draw_line(q-Vector2(17,0),q-Vector2(6,0),Color(GOLD,.38),1.)
			kite(b,q,4.6,GOLD if live else Color("736655"))
			kite(b,q,2.35,Color("ffefc7") if live else Color("0c1628"))
	else:word(b,status,x,405,18,c,650,true)

static func draw_link(b):
	bevel(b,Rect2(1,2,b.size.x-2,b.size.y-4),Color("3a3540"),Color("201f2c"),Color("ab8c61"),7)
	draw_book(b,0,20,b.size.y*.5,23)
	word(b,"보유 비기",69,b.size.y*.5+5,15,GOLD,76)

# All changes below are visual. The battle snapshot remains owned by Run.
static func cave66(b):
	var scale=maxf(b.size.x/CAVE.get_width(),b.size.y/CAVE.get_height())
	var dim=CAVE.get_size()*scale
	b.draw_texture_rect(CAVE,Rect2((b.size-dim)*.5,dim),false,Color("92a4c8"))

static func plaque66(b,p,w,tint):
	for i in [-1,1]:
		var start=p+Vector2(i*w,0)
		kite(b,start,3.6,tint)
		for j in 18:
			b.draw_line(start+Vector2(i*(j*3+6),0),start+Vector2(i*(j*3+9),0),Color(tint,tint.a*(.86-j*.047)),1.2,true)

static func thumb66(b,key,r,alpha=1.):
	var idx=TYPES63.find(key.left(3))
	var src=Rect2(3+627*(idx%2),3+floori(idx/2.)*250.8,620,244)
	var d=(src.size.x-src.size.y*r.size.x/r.size.y)*.5
	src.position.x+=d
	src.size.x-=d*2.
	b.draw_rect(r.grow(1.3),Color(GOLD,.85*alpha))
	b.draw_texture_rect_region(PAINT63,r,src,Color(1.,1.,1.,alpha),false,true)

static func bloom66(b,c,tint,r,f):
	for j in range(9,0,-1):
		b.draw_circle(c,r*j/9.,Color(tint,f*(10-j)*.019),true,-1,true)

static func spark66(b,c,r,tint,f):
	bloom66(b,c,tint,r*2.3,f)
	for d in [-1,1]:
		b.draw_colored_polygon([c+Vector2(0,-1),c+Vector2(d*r,0),c+Vector2(0,1),c+Vector2(0,d*1.28*r)],Color(tint,.76*f))
	kite(b,c,1.8,Color(PAPER,f))

static func intro66(hunt):
	var sheet=Control.new()
	sheet.name="StoneImprint"
	hunt.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.z_as_relative=false
	sheet.z_index=2200 if Run.profiled(hunt.stone_run) else 1001
	sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sheet.draw.connect(imprint66.bind(sheet,hunt))
	return sheet

static func imprint66(b,h):
	if not is_instance_valid(h):return
	var run=h.stone_run
	if run.history.is_empty():return
	var key=run.history[-1]
	var g=group63(key)
	var c=PALETTE63[g]
	var data=Run.card_for_wave(run,key)
	var age=h.stone_opening.age if is_instance_valid(h.stone_opening) else (2.12 if h.running else -1.+minf(1.,h.arrival_elapsed/maxf(.1,h.arrival_duration)))
	var center=b.size*.5
	var fade=1.-smoothstep(.34,1.22,age)
	var focus=1.-smoothstep(.70,1.15,age)
	if age<1.22:
		cave66layer(b,fade)
	var o=center+Vector2(0,-19.-smoothstep(-1.,.4,age)*14)
	if Run.profiled(run):
		arrival68(b,h,key,age,center)
		o=center+Vector2(-121 if run.wave==3 else -148,56)
	elif focus>0:
		var intro=smoothstep(-1.,-.62,age)
		var z=intro*focus
		bloom66(b,o,c,126,z*.43)
		for i in [0,1,2]:
			var radius=53.+i*5.+age*2.
			b.draw_arc(o,radius,0,TAU,80,Color(GOLD,z*[.85,.4,.23][i]),1.,true)
		for j in 36:
			var dir=Vector2.from_angle(TAU*j/36.+age*.23)
			b.draw_line(o+dir*58.,o+dir*(61 if j%3 else 68),Color(GOLD,.72*z),1.2,true)
		var vertices=PackedVector2Array()
		var uv=PackedVector2Array()
		var idx=TYPES63.find(key.left(3))
		var src=Vector2(313+627*(idx%2),125+floori(idx/2.)*250.8)
		for i in 72:
			var dir=Vector2.from_angle(i*TAU/72.)
			vertices.append(o+dir*49.)
			uv.append((src+dir*119.)/PAINT63.get_size())
		b.draw_polygon(vertices,PackedColorArray([Color(1.,1.,1.,z)]),uv,PAINT63)
		b.draw_arc(o,49,0,TAU,72,Color(GOLD,z),1.6,true)
		spark66(b,o+Vector2.from_angle(age*1.95-1.3)*58.,7.,GOLD,z)
		var title=Run.ROOMS[run.room].title+"   ·   %d / 3 웨이브"%run.wave
		plaque66(b,o+Vector2(0,-106),116,Color(GOLD,z))
		word(b,title,o.x,o.y-100,18,Color(PAPER,z),222,true)
		word(b,data[1],o.x,o.y+109,28,Color(PAPER,z),320,true)
		var ty=key.left(3)
		var effect={"WOU":"적 최대 체력 −","SKL":"스킬 피해 +","BAS":"평타 피해 +","ATK":"공격력 +","GRD":"받는 피해 −","WRD":"특수 피해 −","REG":"시작 시 회복 ","SHD":"보호막 ","HEL":"즉시 회복 ","RES":"집중 회복 "}[ty]
		word(b,effect+str(int(data[3]))+"%",o.x,o.y+141,18,Color(c,z),320,true)
	if age<1. or not is_instance_valid(h.chapter_story_battle):return
	bloom66(b,o,c,42.,.8*(1.-smoothstep(1.,1.31,age)))
	var battle=h.chapter_story_battle
	var inverse=b.get_global_transform_with_canvas().affine_inverse()
	var j=0
	for i in battle.units.size():
		var u=battle.units[i]
		if (i>=battle.ally_slots)!=(key.left(3)=="WOU") or u.hp<=0 or u.get("story_dormant",false):continue
		if i<battle.ally_slots:
			var hero=HeroGrowth.HEROES[i]
			if hero not in run.party:continue
			if h.has_meta("recipients66") and hero not in h.get_meta("recipients66"):continue
		var view=u.actor.preview
		if not is_instance_valid(view):continue
		var dest=(inverse*view.get_global_transform_with_canvas()).origin
		var height=clampf(absf(battle.get_global_transform().get_scale().x)*58.,32.,76.)
		var body=dest-Vector2(0,height*.78)
		var hit=body+Vector2(17,4) if g==0 else body
		var t=age-1.-j*.05
		j+=1
		if t<0:continue
		var bend=o.lerp(hit,.46)+Vector2(-18.,-66.+j*16.)
		var a=clampf(t/.42,0.,1.)
		var weight=1.-smoothstep(.39,.57,t)
		for k in 19:
			var m=maxf(0.,a-.023*k)
			var m2=maxf(0.,m-.023)
			var q=o.bezier_interpolate(bend,bend,hit,m)
			var q2=o.bezier_interpolate(bend,bend,hit,m2)
			var f=(1.-float(k)/19.)*weight
			b.draw_line(q,q2,Color(c,f*.3),8.*f+.1,true)
			b.draw_line(q,q2,Color(c.lerp(PAPER,.7),f),2.6*f+.1,true)
			if k==0:spark66(b,q,10.,c,f)
		if t<.35:continue
		var p=clampf((t-.35)/.64,0.,1.)
		var shine=sin(pow(p,.62)*PI)
		bloom66(b,hit,c,40.,shine*.8)
		if g==1:
			draw_shield66(b,body,c,shine,p)
		if g==0:
			for k in 2:
				var path=PackedVector2Array()
				for r in 21:
					var rad=-2.95+p*3.8+r*.116+k*PI
					path.append(hit+Vector2(cos(rad)*32,sin(rad)*12).rotated(-.75))
				b.draw_polyline(path,Color(c,shine*.9),2.,true)
		for k in 12:
			var d=Vector2.from_angle(TAU*k/12.+.61)
			var spot=hit+d*(9+p*(23+k%4*6.))-Vector2(0,12*p)
			if g==2:spot=body+Vector2(sin(k*3.91+p)*24,36-76*p-(k%3)*7)
			if g==2 and k%4==0:
				b.draw_line(spot-Vector2(4,0),spot+Vector2(4,0),Color(c,shine),2,true)
				b.draw_line(spot-Vector2(0,4),spot+Vector2(0,4),Color(c,shine),2,true)
			else:kite(b,spot,1.+k%3*.63,Color(c,shine))

static func draw_shield66(b,mid,c,f,p):
	var shape=PackedVector2Array()
	for vertex in [Vector2(0,-18),Vector2(16,-11),Vector2(14,6),Vector2(9,13),Vector2(0,19),Vector2(-9,13),Vector2(-14,6),Vector2(-16,-11)]:
		shape.append(mid+vertex*(.80+.28*p))
	b.draw_colored_polygon(shape,Color(c,.145*f))
	shape.append(shape[0])
	b.draw_polyline(shape,Color(c,f),1.55,true)
	spark66(b,mid,8.,c,f)

static func cave66layer(b,fade):
	var sz=CAVE.get_size()*maxf(b.size.x/CAVE.get_width(),b.size.y/CAVE.get_height())
	b.draw_texture_rect(CAVE,Rect2((b.size-sz)*.5,sz),false,Color(Color("92a4c8"),fade))
	b.draw_rect(Rect2(Vector2.ZERO,b.size),Color("080d20",.8*fade))

static func status(b,run,battle):
	if not is_instance_valid(battle):return
	var info=Run.ROOMS[run.room]
	if Run.profiled(run) and run.wave==3:mark69(b,battle,info,run.room)
	var c=Color(info.tint)
	var x=15.
	var top=79.
	var w=167.
	var y=top+49.
	var rows=active66(run,battle)
	var height=40.+20.*run.party.size()+24.*rows.size()
	var rect=Rect2(x,top,w,height)
	plate631(b,rect,Color("091227df"),Color("b89d73be"),9,1,3)
	word(b,info.title,x+50,top+22,15,PAPER,91,true)
	word(b,str(run.wave)+"/3",x+145,top+21,13,GOLD,32,true)
	for j in 3:
		var q=Vector2(x+98+12*j,top+16)
		if j>0:b.draw_line(q-Vector2(18,0),q,Color("a88c58"),1)
		kite(b,q,5.5 if j==run.wave-1 else 3.3,GOLD if j<run.wave else Color("758193"))
		if j==run.wave-1:kite(b,q,2.7,PAPER)
	b.draw_line(Vector2(x+10,top+31),Vector2(x+w-10,top+31),Color("ddbd8555"),1.,true)
	for hero in run.party:
		var i=HeroGrowth.HEROES.find(hero)
		if i<0 or i>=battle.ally_slots:continue
		var u=battle.units[i]
		var ratio=clampf(float(u.hp)/maxi(1,u.max_hp),0,1)
		var shield=int(u.get("stone_shield",0))
		word(b,HERO_NAMES[hero],x+25,y,13,PAPER if u.hp else MUTE,40)
		b.draw_rect(Rect2(x+48,y-9,62,6),Color("050b16"))
		b.draw_rect(Rect2(x+48,y-9,62*ratio,6),Color("78dfc1") if ratio>.5 else Color("f09a69"))
		if shield>0 and u.hp>0:
			b.draw_rect(Rect2(x+48,y-2,62*minf(1.,float(shield)/maxi(1,u.max_hp)),2),Color("8edfff"),true)
		word(b,str(u.hp) if u.hp else "탈진",x+w-28,y,13,Color("b3e9ff") if shield and u.hp else PAPER,46)
		y+=20
	b.draw_line(Vector2(x+10,y-11),Vector2(x+w-10,y-11),Color("ddbd8555"),1.,true)

	y+=8
	for row in rows:
		thumb66(b,row[0],Rect2(x+11,y-12,26,15),row[2])
		word(b,row[1],x+100,y+1,13,Color(PALETTE63[group63(row[0])],row[2]) if row[2]>.85 else MUTE,116,true)
		y+=24
	if battle.victory_age>=0 and battle.story_outcome=="win":
		var a=battle.victory_age
		var f=smoothstep(0.,.17,a)
		var center=Vector2(b.size.x*.5,138+9*(1.-f))
		b.draw_rect(Rect2(Vector2.ZERO,b.size),Color("05091b",.18*f+.68*smoothstep(.71,.96,a)))
		plate631(b,Rect2(center-Vector2(155,36),Vector2(310,72)),Color("091328",.92*f),Color(GOLD,.9*f),12)
		var title=("%d 웨이브 돌파"%run.wave if run.wave<3 else info.title+" 돌파")
		word(b,title,center.x,center.y-3,22,Color(PAPER,f),238,true)
		plaque66(b,center+Vector2(0,-11),91,GOLD)
		var total=0
		for hero in run.party:
			total+=int(battle.units[HeroGrowth.HEROES.find(hero)].hp>0)
		word(b,("생존 %d명   ·   남은 시간 %s"%[total,clock_text(maxf(0.,run.remaining-battle.battle_elapsed()))]),center.x,center.y+21,14,Color(c,f),266)
		spark66(b,center+Vector2(-136+272*smoothstep(.09,.84,a),-36),7,GOLD,sin(PI*minf(1.,a/.96)))

static func active66(run,battle):
	var rows=[]
	var ids=[]
	var ix={}
	for i in run.history.size():
		var key=run.history[i]
		var kind=key.left(3)
		var name=Run.LABELS[kind]
		var current=i==run.history.size()-1
		var pct=int(run.effects.get(kind,0))
		var sign="+" if kind in ["ATK","BAS","SKL"] else ("−" if kind=="WOU" else "")
		if kind=="GRD":name="피해 감소"
		if kind=="WRD":
			name="특수 감소"
			pct=mini(pct,50-int(run.effects.get("GRD",0)))
		if kind=="REG":name="시작 회복" if run.wave<3 else "회복 완료"
		var note=name+" "+sign+str(pct)+"%"
		if kind=="WRD":note="평타%d%%·특수%d%%↓"%[Run.reduction_for(run.effects,true),Run.reduction_for(run.effects,false)]
		var alpha=1.
		if kind=="REG" and run.wave==3:alpha=.7
		if kind in ["SHD","RES","HEL"]:
			alpha=.62
			note=name+(" 완료" if current else " 종료")
			if current and kind!="RES":
				var shield=0
				for hero in run.party:
					var u=battle.units[HeroGrowth.HEROES.find(hero)]
					if u.hp>0:shield+=u.get("stone_shield",0)
				if shield>0:
					note="보호막 "+str(shield)
					alpha=1.
				elif kind=="SHD":note="보호막 소진"
		elif kind in ids:
			var idx=ix[kind]
			rows[idx][1]=note if kind=="WRD" else note+" ×"+str(ids.count(kind)+1)
			ids.append(kind)
			continue
		ids.append(kind)
		ix[kind]=rows.size()
		rows.append([key,note,alpha])
	return rows

const BACK665=preload("res://scripts/stone218/hae_cave.res")
const SLIP665=preload("res://scripts/stone218/paper665.res")
const TURN665=preload("res://scripts/stone218/turn665.res")
const FOIL665="""
shader_type canvas_item;
uniform vec2 span;
uniform float tilt=0.0;
uniform float sweep=-1.0;
uniform float warmth=0.0;
uniform float back=1.0;
varying vec2 point;
void vertex(){
 point=VERTEX/span;
 vec2 p=VERTEX-span*.5;
 float z=p.x*sin(tilt);
 float d=span.x*5.6;
 VERTEX=span*.5+vec2(p.x*max(.013,cos(tilt)),p.y)*((d-abs(sin(tilt))*span.x*.49)/(d-z));
}
void fragment(){
 vec4 base=COLOR;
 float glint=point.x+point.y*.36-sweep;
 float light=exp(-glint*glint*64.0);
 float amber=smoothstep(.35,.85,base.r)*smoothstep(.08,.44,base.r-base.b);
 float edge=abs(sin(tilt));
 vec3 c=base.rgb*(1.0-.32*edge+.035*warmth);
 c+=vec3(1.,.88,.61)*(light*(.046+.42*amber)*back+.045*warmth+.10*edge);
 c+=vec3(1.,.81,.43)*smoothstep(.93,1.,edge)*.66;
 COLOR=vec4(c,base.a);
}
"""

# A local permutation of the saved offer. Never consume the RNG used for the battle or rewards.
static func order665(run):
	var keys=run.offers.duplicate()
	var roller=RandomNumberGenerator.new()
	roller.seed=hash(str(run.id,"/",int(run.wave),"/665"))
	for i in range(keys.size()-1,0,-1):
		var j=roller.randi_range(0,i)
		var tmp=keys[j]
		keys[j]=keys[i]
		keys[i]=tmp
	return keys

static func cue665(host,res,gain,pitch):
	var v=AudioStreamPlayer.new()
	v.bus=&"SFX"
	v.stream=res
	v.volume_db=gain
	v.pitch_scale=pitch
	host.add_child(v)
	v.finished.connect(v.queue_free)
	v.play()

static func face665(b,key,data,note):
	if b.get_meta("open665",false):
		choice(b,key,data,note)
		return
	var rect=Rect2(Vector2.ONE,b.size-Vector2.ONE*2)
	plate631(b,rect,Color("1a141a"),Color("a07b46"),14,2,9)
	plate631(b,rect.grow(-2.),Color("091229"),Color("ffdc90") if b.is_hovered() or b.is_pressed() else Color("c69e61"),12,1)
	var face=rect.grow(-6.)
	# Split the printed surface into strips to keep the engraved curves intact under perspective.
	for i in 16:
		var w=face.size.x/16.
		var src=Rect2(BACK665.get_width()*i/16.,0,BACK665.get_width()/16.,BACK665.get_height())
		b.draw_texture_rect_region(BACK665,Rect2(face.position+Vector2(i*w,0),Vector2(w,face.size.y)),src,Color.WHITE,false,false)
	if b.has_focus():plate631(b,rect.grow(1.),Color.TRANSPARENT,PAPER,14,2)

static func pose665(b,angle,swipe,lit):
	var mat=b.material
	mat.set_shader_parameter("span",b.size.max(Vector2.ONE))
	mat.set_shader_parameter("tilt",angle)
	mat.set_shader_parameter("sweep",swipe)
	mat.set_shader_parameter("warmth",lit)
	b.pivot_offset=b.size*.5

static func start665(t,row,reduced):
	var deal_time=0. if reduced else .095
	for b in row.get_children():
		var index=b.get_index()
		var age=t-index*deal_time
		var p=1. if reduced else smoothstep(0.,.38,age)
		if not reduced and age>=0. and not b.has_meta("slip665"):
			b.set_meta("slip665",true)
			cue665(row.get_parent(),SLIP665,-11.,.94+index*.083)
		b.modulate.a=smoothstep(0.,.72,p)
		b.scale=Vector2.ONE*lerpf(.89,1.,p)
		b.rotation=(index-1)*.067*(1.-p)
		var rest=b.get_meta("home665",b.position)
		b.position=rest+Vector2((1-index)*b.size.x*.45,35.)*(1.-p)
		pose665(b,(1.-p)*.41,-.65+2.5*p,0.)
	if t>=.575:
		for b in row.get_children():b.disabled=false

static func drift665(t,row):
	for b in row.get_children():
		var down=b.is_pressed() or b.finger>=0
		var hover=b.is_hovered()
		var phase=t*TAU+.22*b.get_index()
		b.position=b.get_meta("home665")+Vector2(0.,sin(phase*2)*1.6+(-3 if hover else 0))
		b.scale=Vector2.ONE*(.982 if down else (1.009 if hover else 1.))
		pose665(b,0.,-1.+4.9*t-.127*b.get_index(),1. if hover else 0.)

static func on_flip665(b,turn):
	var show=turn>=.5
	if show and not b.get_meta("open665",false):
		b.set_meta("open665",true)
		b.material.set_shader_parameter("back",0.)
		b.accessibility_name=b.get_meta("revealed665")
		b.set_meta("semantic_text",b.accessibility_name)
		b.queue_redraw()
	return PI*(turn-1. if show else turn)

static func animate665(t,row,pick,fx,arena,reduce):
	if not is_instance_valid(pick):return
	var idx=pick.get_index()
	var shift=smoothstep(.035,.495,t) if not reduce else 1.
	var exit=smoothstep(3.82,4.16,t)
	var center=row.get_child(1).get_meta("home665")

	var sign_move=-1 if idx==2 else 1
	var side=0
	for b in row.get_children():
		var hot=b==pick
		var i=b.get_index()
		var home=b.get_meta("home665")
		var dest=center
		if not hot:
			dest=row.get_child(side*2).get_meta("home665")
			side+=1
		var turn=smoothstep(.61,1.17,t) if hot else smoothstep(1.91+side*.088,2.34+side*.088,t)
		var angle=on_flip665(b,turn)
		var lift=sin(shift*PI)
		var z=shift
		var pos=home.lerp(dest,z)
		var mag=1.
		if hot:
			pos.y-=shift*1.+lift*3.
			mag=1.+.043*z+.016*lift+.012*exp(-pow((t-1.16)/.093,2))
			b.modulate=Color(1.,1.,1.,1.-exit)
			b.rotation=0. if reduce else -.038*lift*sign_move
		else:
			pos.y+=shift*6.+lift*12.
			mag=1.-.124*z-.094*lift
			b.modulate=Color.WHITE.lerp(Color(.53,.58,.68,.81),smoothstep(.0,.37,t)).lerp(Color(.82,.84,.9,.94),turn)
			b.modulate.a*=1.-exit
			b.rotation=0. if reduce else .025*lift*sign_move
		b.position=pos
		b.scale=Vector2.ONE*mag
		pose665(b,0. if reduce else angle*sign_move,(-.55+2.44*smoothstep(.15,.93,t)) if hot else -1.,0.)
		if reduce:b.modulate.a*=1.-.85*sin(PI*turn)
	if t>=1.02 and not fx.has_meta("note665"):
		fx.set_meta("note665",true)
		arena.set_meta("tip665","선택한 카드의 힘이 깨어납니다")
		arena.queue_redraw()
	if t>=2.15 and not fx.has_meta("end665"):
		fx.set_meta("end665",true)
		arena.set_meta("tip665","선택한 카드 한 장만 적용됩니다")
		arena.queue_redraw()
	fx.set_meta("time665",t)
	fx.set_meta("age63",clampf((t-1.085)/1.05,0.,1.))
	fx.queue_redraw()

static func shine665(fx,b,key,reduced):
	if not is_instance_valid(b):return
	var t=fx.get_meta("time665",0.)
	if reduced or t<.09:return
	var tm=fx.get_global_transform().affine_inverse()*b.get_global_transform()
	fx.draw_set_transform_matrix(tm)
	var mid=b.size*.5
	var a=sin(smoothstep(.1,1.03,t)*PI)
	var tint=PALETTE63[group63(key)] if t>.92 else GOLD
	var lvl=int(key.get_slice("-",1))
	foil77(fx,b,t,lvl,tint)
	if a>0.:
		bloom66(fx,mid,GOLD,135.,a*.45)
		for k in 26:
			var unit=Vector2.from_angle(k*2.39996)
			var d=124.*(1.-smoothstep(.22,.89,t))+12.
			kite(fx,mid+unit*d,1.+k%3*.45,Color(GOLD,.71*a))
	if t>1.04:
		var f=smoothstep(1.04,1.23,t)*(1.-smoothstep(3.62,4.1,t))
		for k in 5:
			plate631(fx,Rect2(Vector2.ZERO,b.size).grow(k*2.),Color.TRANSPARENT,Color(tint,f*.24/(1.+k)),12+k*2,2)
		var burst=clampf((t-1.045)/.92,0.,1.)
		for i in range(8+lvl*4):
			var d=Vector2.from_angle(i*2.39996+.25*burst)
			var p=mid+d*Vector2(mid.x+6,mid.y+5)/maxf(absf(d.x),absf(d.y))
			p+=d*(6.+burst*(14.+i%4*6.))
			var power=sin(PI*burst)
			if i%4==0:spark66(fx,p,3.+i%3,Color("fff0c5"),power*.8)
			else:kite(fx,p,1.3,Color(tint,power*.9))
	if t>1.088 and t<2.13:flare63(fx,b,key)
	fx.draw_set_transform_matrix(Transform2D.IDENTITY)


# Dungeon-only art, using the same creature portraits as the field guide.
const HUNT68={
	"forest":preload("res://assets/ui/hunt-stage-information/final/flower_deer.png"),
	"juvenile":preload("res://assets/ui/hunt-stage-information/final/young_boar.png"),
	"adult":preload("res://assets/ui/hunt-stage-information/final/boss_boar.png"),
	"BlackBear":preload("res://assets/ui/wildlife198/BlackBear.png"),
	"ForestFox":preload("res://assets/ui/wildlife198/ForestFox.png"),
	"Wolf":preload("res://assets/ui/wildlife198/Wolf.png"),
	"Boar":preload("res://assets/ui/hunt-stage-information/final/young_boar.png")}
const NAME68={"forest":"꽃사슴","juvenile":"어린 수퇘지","BlackBear":"반달가슴곰","ForestFox":"숲여우","Wolf":"회색 늑대","Boar":"어린 수퇘지"}
static func seal68(b,t,p,r,z,accent,art):
	bloom66(b,p,accent,r*1.58,.38*z)
	b.draw_circle(p,r+4.,Color("090f20",z),true,-1,true)
	var pts=PackedVector2Array()
	var uv=PackedVector2Array()
	var size=art.get_size()
	for j in 72:
		var d=Vector2.from_angle(TAU*j/72.)
		pts.append(p+d*r)
		uv.append(Vector2(.5,.5)+d*.50*minf(size.x,size.y)/size)
	b.draw_polygon(pts,PackedColorArray([Color(1.,1.,1.,z)]),uv,art)
	b.draw_arc(p,r+.5,0,TAU,76,Color(GOLD,z),1.4,true)
	b.draw_arc(p,r+4.,0,TAU,76,Color(accent,z*.68),1.,true)
	for j in 4:
		var a=j*PI*.5+t*.16
		b.draw_arc(p,r+8.,a+.05,a+1.02,24,Color(accent,z*.65),1.,true)
		kite(b,p+Vector2.from_angle(a)*(r+8.),3.,Color(PAPER,z))

static func arrival68(b,h,key,age,center):
	var run=h.stone_run
	var w=int(run.wave)
	var boss=w==3
	var room=Run.ROOMS[run.room]
	var enemy=Run.wave_data(run)
	var tone=[Color("89d7ea"),Color("efbb77"),Color("ff9e61")][w-1]
	if boss:tone=Color(HALL76[run.room][0])
	var reduced=h.app.reduced_ui_motion()
	var t=0. if reduced else age
	var z=(1.-smoothstep(.53,1.07,age))*smoothstep(-1.01,-.74,age)
	if z<=.001:return
	var anchor=center-Vector2(0,18.)
	var dx=121. if boss else 148.
	var pic=anchor+Vector2(144. if boss else 162.,-1)
	var title=anchor-Vector2(dx,0)
	var power=0. if reduced else sin(PI*smoothstep(.37,.74,age))
	var x=b.size.x
	# Warm mineral glow and tapered, cut-gold rails over the cave.
	for k in [-1,1]:
		var y=anchor.y+126*k
		var a=Color("071124",.67*z)
		var c=Color("0b1125",.02*z)
		b.draw_polygon([Vector2(0,y),Vector2(x,y),Vector2(x,anchor.y),Vector2(0,anchor.y)],[c,c,a,a])
		for sign_ in [-1,1]:
			var start=Vector2(center.x,y)
			var end=start+Vector2(sign_*minf(x*.49,428.),0)
			b.draw_polygon([start+Vector2(0,-.85),end,start+Vector2(0,.85)],[Color(GOLD,z*.9),Color(GOLD,0),Color(GOLD,z*.9)])
		kite(b,Vector2(center.x,y),3.,Color(PAPER,z))
	for i in 42:
		var pos=Vector2(fposmod(117.13*i,x),fposmod(i*213.77-t*(11+i%7*3),b.size.y))
		if absf(pos.x-center.x)<282 and absf(pos.y-anchor.y)<125:continue
		var m=sin(i*4.31+t*3.)*.3+.48
		if i%7==0:spark66(b,pos,3.3,tone,z*m)
		else:b.draw_circle(pos,.65+i%3*.35,Color(tone,z*m),true,-1,true)
	var l=title.x
	var y=title.y
	var cap=room.title+"   ·   "+["첫 전투","두 번째 전투","최종 전투"][w-1]
	plaque66(b,Vector2(l,y-76),90.,Color(tone,z))
	word(b,cap,l,y-70,16,Color(tone,z),172,true)
	var heading=room.boss if boss else ["첫 조우","협공"][w-1]
	word(b,heading,l,y-9,48 if boss else 42,Color(PAPER,z),234,true)
	var foename=NAME68.get(enemy[0][0],"야수")
	var cue=HALL76[run.room][2]
	if not run.units.has("uram") or run.units.uram.hp<=0:
		if run.room in ["bangudae_echo","bangudae_deep"]:cue="강한 돌진에 주의하세요"
	var lines=[foename+" 두 마리",foename+" · "+NAME68.get(enemy[-1][0],"야수")+"  총 3마리",cue]
	word(b,lines[w-1],l,y+24,18,Color(tone.lerp(PAPER,.48),z),262)
	# The effect token points to the actual recipients in the next phase.
	var data=Run.card_for_wave(run,key)
	var ty=key.left(3)
	var short={"WOU":"적 최대 체력 −","SKL":"스킬 피해 +","BAS":"평타 피해 +","ATK":"공격력 +","GRD":"받는 피해 −","WRD":"특수 피해 −","REG":"시작 시 회복 ","SHD":"보호막 ","HEL":"즉시 회복 ","RES":"집중 회복 "}[ty]+str(int(data[3]))+"%"
	if ty=="HEL":
		var full=true
		for hero in run.units.values():
			if hero.hp>0 and hero.hp<hero.max_hp:full=false
		if full:short="회복 초과분 보호막"
	var accent=PALETTE63[group63(key)]
	plate631(b,Rect2(l-110,y+54,220,41),Color("061023",.82*z),Color(accent,.47*z),20)
	thumb66(b,key,Rect2(l-93,y+62,49,24),z)
	word(b,short,l+29,y+81,16,Color(accent,z),143,true)
	if boss:
		var rad=86.+power*3.+(1.-smoothstep(-1.,-.48,t))*8.
		b.draw_arc(pic,107.,0,TAU,100,Color(tone,.46*z),1.,true)
		for i in 48:
			var d=Vector2.from_angle(i*TAU/48.-t*.09)
			b.draw_line(pic+d*101.,pic+d*(108. if i%3==0 else 104.),Color(GOLD,.69*z),1.,true)
		seal68(b,t,pic,rad,z,tone,BOSSES[run.room])
		track76(b,pic,HALL76.keys().find(run.room),108.,tone,z)
		spark66(b,pic+Vector2.from_angle(-1.+.24*t)*(rad+4.),9.+power*4.,GOLD,z)
		if power>0.:
			b.draw_arc(pic,116.+46.*smoothstep(.37,.74,age),0,TAU,100,Color(tone,z*power*.58),1.25,true)
	else:
		for j in enemy.size():
			var dir=j-(enemy.size()-1)*.5
			var off=Vector2(dir*(102 if w==2 else 131),absf(dir)*38.-7)
			var fac=1. if reduced else smoothstep(-1.+j*.091,-.64+j*.091,age)
			var art=HUNT68.get(enemy[j][0],BOSSES[run.room])
			if fac>.001:seal68(b,t,pic+off+Vector2(29.*(1.-fac),0),40. if w==2 else 51.,z*fac,tone,art)
	var route=anchor+Vector2(0,162)
	for j in 3:
		var node=route+Vector2((j-1)*45,0)
		if j>0:b.draw_line(node-Vector2(35,0),node-Vector2(10,0),Color(GOLD,z*(.9 if j<w else .32)),1.4,true)
		kite(b,node,6. if j==w-1 else 4.,Color(tone if j<w else Color("697181"),z))
		if j==w-1:kite(b,node,2.9,Color(PAPER,z))

# 76 · Keep the beast's tell on its own plate. No input or clock changes.
const HALL76={
	"bangudae_water":["65d6f1","엄니 돌진","큰 멧돼지를 먼저 노리세요"],
	"bangudae_echo":["ffc275","늑대의 도약","강한 돌진을 받아치세요"],
	"bangudae_shade":["89e0b2","범의 기습","초반 맹공을 버티세요"],
	"bangudae_deep":["c0a2ff","불곰의 강타","불곰의 돌진을 받아치세요"]
}

static func track76(b,p,idx,r,c,f):
	for i in range(2+idx):
		var q=(i-(1+idx)*.5)*.18
		var d=Vector2.from_angle(q-PI*.5)
		var m=p+d*r
		var side=d.orthogonal()
		b.draw_polygon([m-side*3.,m+d*(7. if i in [0,idx+1] else 11.),m+side*3.,m-d*3.],[Color(c,.65*f),Color(PAPER,f),Color(c,.65*f),Color(c,.24*f)])

static func mark69(b,battle,room,id):
	var u=battle.units[battle.ally_slots]
	if u.hp<=0 or battle.ended:return
	var ratio=clampf(float(u.hp)/maxi(1,u.max_hp),0.,1.)
	var style=HALL76[id]
	var mid=Vector2(b.size.x-110,129.)
	var danger=u.move=="skill" and u.contact>u.age and u.get("uram_splash_stun_until",0.)<=battle.elapsed
	var tone=Color(style[0])
	var edge=Color("ff9867") if danger else tone
	var left=mid+Vector2(-95,-22)
	if danger:
		var progress=clampf(float(u.age)/maxf(.001,float(u.contact)),0.,1.)
		var y=mid.y+23.
		plate631(b,Rect2(mid.x-69,y-9,163,39),Color("2e1419f8"),Color("e28751"),8,1)
		word(b,style[1],mid.x+13,y+16,14,Color("ffe4af"),130,true)
		for sign_ in [-1,1]:
			var a=Vector2(mid.x+13+sign_*72,y+23)
			b.draw_line(a,a-Vector2(sign_*70,0),Color("784339"),3.)
			b.draw_line(a,a-Vector2(sign_*70*progress,0),Color("ffc37e"),3.)
			kite(b,a-Vector2(sign_*70*progress,0),2.7,PAPER)
	plate631(b,Rect2(left,Vector2(190,44)),Color("0b1225f2"),Color(edge,.83),10,1,3)
	var pic=mid+Vector2(-73,-1)
	seal68(b,0.,pic,18.,1.,edge,BOSSES[id])
	word(b,room.boss,mid.x-3,mid.y,15,PAPER,90,true)
	word(b,"%d%%"%ceili(ratio*100.),mid.x+60,mid.y,14,edge,49,true)
	var start=mid+Vector2(-44,7)
	b.draw_rect(Rect2(start-Vector2.ONE,Vector2(128,7)),Color("040913"))
	var wid=126.*ratio
	var fill=Color("ff9161") if ratio<=.35 else Color("ec6f63")
	b.draw_rect(Rect2(start,Vector2(wid,5)),fill)
	b.draw_line(start,start+Vector2(wid,0),Color("ffbc90"),1.)
	for j in [1,2,3]:
		var q=start+Vector2(31.5*j,0)
		b.draw_line(q,q+Vector2.DOWN*5,Color("372329"),1.5)
	kite(b,start+Vector2(wid,2.5),2.5,Color("ffe1a4"))


# 77 · No grade-dependent cue until the chosen face has turned.
static func foil77(fx,b,t,rank,ink):
	if rank<4 or t<1.05 or t>3.65:return
	var p=smoothstep(1.05,1.92,t)
	var alpha=smoothstep(1.05,1.26,t)*(1.-smoothstep(3.25,3.65,t))
	var g=Color("ffbf5c") if rank==5 else Color("c4e6ff")
	var center=b.size*.5
	for sign_ in [-1.,1.]:
		var x=center.x*(1.+sign_)+sign_*3.
		var top=Vector2(x,center.y-(center.y-14.)*p)
		var bottom=Vector2(x,b.size.y-top.y)
		fx.draw_line(top,bottom,Color(g,alpha*.8),1.55,true)
		for dir in [-1.,1.]:
			var a=top if dir<0 else bottom
			var u=smoothstep(1.55,2.08,t)
			var q=a-Vector2(sign_*(center.x-14.)*u,0)
			if u>0.:
				var pivot=Vector2(x-sign_*14.,a.y)
				var ang=0. if sign_==1 else PI
				fx.draw_arc(pivot,14.,ang,ang+sign_*dir*PI*.5*minf(1.,4.*u),12,Color(g,alpha*.82),1.5,true)
				a=pivot+Vector2(0,dir*14.)
				q=a-Vector2(sign_*(center.x-11.)*smoothstep(.18,1.,u),0)
			else:q=a
			if u>.18:fx.draw_line(a,q,Color(g,alpha*.76),1.5,true)
			if t<2.1:spark66(fx,q,7.,g,alpha*.87)
			for j in 3:
				var k=Vector2(x,center.y+dir*(43+j*11))
				kite(fx,k+Vector2(sign_*5,0),2.+j*.37,Color(g,alpha*.84))
	var art=image_rect631(b)
	var v=smoothstep(1.26,1.98,t)
	if v>0 and v<1:
		var o=Vector2(lerpf(art.position.x,art.end.x,v),art.position.y)
		fx.draw_line(o,o+Vector2(0,art.size.y),Color(g,.08*sin(PI*v)),9.,true)
		spark66(fx,o,11.,PAPER,sin(PI*v))
	if rank==5:
		var y=roundf((art.position.y+6.)*.5)
		for j in 5:
			var point=Vector2(b.size.x-art.position.x-53+12*j,y)
			var glint=exp(-pow((t-1.54-j*.075)/.063,2))
			if glint>.02:spark66(fx,point,6.6,g,glint)
		for j in 20:
			var k=fposmod(j*.618+t*.46,1.)
			var origin=Vector2((-11. if j%2 else b.size.x+11.),b.size.y*(1.-k))
			origin.x+=sin(j*3.14+k*5.)*6.
			kite(fx,origin,1.+(j%3)*.39,Color(ink.lerp(g,k),sin(k*PI)*alpha))

# 78 · Book insignia, restricted to confirmed payouts.
static func orbit78(b,p,t,c):
	if t<.01:return
	var a=smoothstep(.0,.48,t)
	var u=smoothstep(.26,.94,t)
	var m=sin(PI*u)
	bloom66(b,p,c,111.,.14*a)
	for i in 16:
		var q=Vector2.from_angle(i*TAU/16.+.15*(1.-a))
		var h=q.orthogonal()
		var s=p+q*71.
		var k=p+q*(78.+(5. if i%2==0 else 0.)+5.*m)
		b.draw_colored_polygon([s-h*4.,k,s+h*4.,s+q*2.],Color(c,(.21+.3*m)*a))
	for d in [-1,1]:
		var angle=PI if d<0 else 0.
		b.draw_arc(p,81.,angle-1.07*a,angle+1.07*a,44,Color(c,.39*a),.9,true)
		for j in range(3):
			var pos=p+Vector2(d*(84.+j*11.),0)
			kite(b,pos,4.2-j,Color(GOLD,a*(1.-.21*j)))
			if j==0:kite(b,pos,2.1,Color("131729",a))
		if m>.01:spark66(b,p+Vector2.from_angle(angle-1.+u*2.)*80.,8.,PAPER,m*.75)

static func stock78(b,x,age,c,count,bonus):
	var f=smoothstep(.28,.65,age)
	var glint=sin(PI*smoothstep(.45,1.28,age))
	var start=x-90.
	plate631(b,Rect2(start,331.,180.,26.),Color("081224",.86*f),Color(c,(.44+.35*glint)*f),12,1)
	word(b,"추가 보상" if bonus else "보유 수량",x-46,349,14,Color(c,f),74,true)
	b.draw_line(Vector2(x-7,337),Vector2(x-7,351),Color(c,.37*f))
	word(b,str(maxi(count-1,0)),x+12,349,14,Color("bdc8db",f),31)
	var mid=Vector2(x+33,344)
	b.draw_line(mid-Vector2(6,0),mid+Vector2(6,0),Color(c,f),1.3,true)
	b.draw_colored_polygon([mid+Vector2(6,0),mid+Vector2(1,-3),mid+Vector2(1,3)],Color(c,f))
	word(b,str(count)+"권",x+62,349,16,Color(PAPER,f),46,true)
	if glint>.01:spark66(b,Vector2(x+80,334),6.,GOLD,glint*.9)
