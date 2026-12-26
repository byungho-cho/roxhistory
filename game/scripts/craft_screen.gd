extends Control
const Trim=preload("res://scripts/popup_trim.gd")
const W=preload("res://scripts/workshop_skin.gd")
const V=preload("res://scripts/village_ui.gd")

const ViewportLayout := preload("res://scripts/runtime_viewport_layout.gd")
const Rules=preload("res://scripts/craft_rules.gd")
const ART="res://assets/ui/craft173/"
const INK=Color("f2f5f6")
const MUTED=Color("bacaD4")
const BLUE=Color("b7dffe")
const GOLD=Color("ffda92")
var app
var mode:=""
var reward:=""
var canvas:Control
var filter:=""
var chosen:={}
var current:=""
var qty:=1
var pending:={}
var result:={}
var revision:=0
var locked_until:=0
var generation:=0
var detail:Control
var height:=720.
var last_art:=""
var message:=""

func _ready():
	name="CraftScreen"
	mouse_filter=MOUSE_FILTER_STOP
	if mode=="refine":
		current="blue"
		for id in Rules.KEYS.ores:
			if ore(id)>=5:
				current=id
				break
	resized.connect(refresh)
	refresh()

func ore(id:String)->int:return int(app.model.state.get("ores",{}).get(id,0))
func stock(id:String)->int:return int(app.model.state.get("relics",{}).get(id,0))

func box(r:Rect2,c:Color):
	var p:=ColorRect.new()
	p.position=r.position
	p.size=r.size
	p.color=c
	p.mouse_filter=MOUSE_FILTER_IGNORE
	canvas.add_child(p)

func art(key:String,r:Rect2,stretch:=false)->TextureRect:
	var image:TextureRect=app.picture(canvas,load(ART+key+".png"),r)
	if stretch:image.stretch_mode=TextureRect.STRETCH_SCALE
	return image

func txt(value:String,r:Rect2,px:=21,c:=INK,center:=true):
	FigmaArt.text(canvas,value,r,px,FigmaArt.TITLE if px>=28 else FigmaArt.NOTO,c,center)

func hit(title:String,r:Rect2,action:Callable,on:=true):
	var b:=DemoButton.new()
	b.name=title
	b.accessibility_name=title
	b.position=r.position
	b.size=r.size
	b.flat=true
	b.disabled=not on
	b.focus_mode=FOCUS_NONE
	canvas.add_child(b)
	b.pressed.connect(dispatch.bind(generation,action))

func dispatch(gen:int,action:Callable):
	if gen!=generation or Time.get_ticks_msec()<locked_until or not is_visible_in_tree():return
	message=""
	action.call()

func button(title:String,r:Rect2,action:Callable,on:=true,design:="button-secondary",px:=20):
	art(design if on else "button-disabled",r,true)
	txt(title,r,px,Color("382713") if on and design=="button-primary" else INK if on else MUTED)
	hit(title,r,action,on)

func refresh():
	if size.x<1 or size.y<1:return
	generation+=1
	if is_instance_valid(canvas):
		canvas.hide()
		canvas.queue_free()
	revision=int(app.model.state.get("craft_revision",0))
	canvas=Control.new()
	add_child(canvas)
	var area:=ViewportLayout.startup_controls_rect(size) if mode!="reward" else ViewportLayout.content_rect(size)
	if mode!="reward":
		var safe:Vector2=app.safe
		area=area.intersection(Rect2(safe,size-safe*2.))
	var k:=minf(area.size.x/1280.,area.size.y/720.)
	height=clampf(area.size.y/k,720.,990.)
	canvas.size=Vector2(1280,height)
	canvas.scale=Vector2.ONE*k
	canvas.position=area.get_center()-canvas.size*k*.5
	if mode=="reward":
		canvas.position=area.get_center()-Vector2(640,360)*k
		draw_reward()
		if is_instance_valid(detail):detail.move_to_front()
		return
	canvas.size=Vector2(1280,720)
	canvas.position=area.get_center()-canvas.size*k*.5
	var full:=Rect2(-canvas.position/k,size/k)
	var bg:TextureRect=app.picture(canvas,preload("res://assets/ui/forge526/forge-2-han.webp"),full)
	bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.material=ShaderMaterial.new()
	bg.material.shader=preload("res://scripts/workbench.gdshader")
	box(full,Color("121b1d27"))
	W.wash(canvas,Rect2(full.position,Vector2(full.size.x,182-full.position.y)),Color("08171ce5"),Color("13141200"))
	W.wash(canvas,Rect2(full.position.x,450,full.size.x,full.end.y-450),Color("111b1e00"),Color("091418ad"))
	var heading:=Control.new()
	canvas.add_child(heading)
	heading.position=Vector2(36,30)
	W.header(heading,"보석 가공" if mode=="refine" else "유물 분해")
	hit("뒤로가기",Rect2(34,26,70,70),back)
	if mode=="refine":draw_refine()
	else:draw_grid()
	if not pending.is_empty():draw_confirmation()

func back():
	if is_instance_valid(detail):
		detail.queue_free()
		detail=null
	elif mode=="reward":app.close_modal()
	else:app.go_back()

func cancel_selection()->bool:
	if pending.is_empty():return false
	pending={}
	refresh()
	return true

func choose_color(id:String):
	filter=id
	chosen={}
	current=""
	refresh()

func toggle(id:String):
	current=id
	if chosen.has(id):chosen.erase(id)
	else:chosen[id]=stock(id)
	if not chosen.has(id):current="" if chosen.is_empty() else chosen.keys().back()
	refresh()

func adjust(value:int):
	if mode=="refine":qty=value
	else:chosen[current]=value
	refresh()

func key(s:String,r:Rect2,action:Callable,on:=true,primary:=false,px:=19):
	W.action(canvas,r,s,on,primary,px)
	hit(s,r,action,on)

func stepper(x:float,y:float,n:int,limit:int):
	key("−",Rect2(x,y,56,52),adjust.bind(n-1),n>1,false,25)
	W.pane(canvas,Rect2(x+62,y,78,52),Color("0c191c"),W.LINE,9,0)
	W.label(canvas,str(n),Rect2(x+62,y,78,52),23)
	key("+",Rect2(x+146,y,56,52),adjust.bind(n+1),n<limit,false,25)
	key("최대",Rect2(x+211,y,79,52),adjust.bind(limit),n<limit,false,18)

func total(items:Dictionary)->int:return items.values().reduce(func(a,b):return a+b,0)

func center_art(keyname:String,title:String,detail_text:String,tone:Color):
	W.disc(canvas,Vector2(640,410),tone,not app.reduced_ui_motion())
	var img:=art(keyname,Rect2(536,166,208,216))
	img.pivot_offset=img.size*.5
	if not app.reduced_ui_motion():
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://scripts/workshop_glint.gdshader")
		img.material=mat
		if keyname!=last_art or (message!="" and not result.is_empty()):
			img.create_tween().tween_method(func(f:float):mat.set_shader_parameter("progress",f),0.,1.,.86)
		last_art=keyname
		img.scale=Vector2(.95,.95)
		img.create_tween().tween_property(img,"scale",Vector2.ONE,.23).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		var t:=img.create_tween().set_loops()
		t.tween_property(img,"position:y",160.,1.8).set_trans(Tween.TRANS_SINE)
		t.tween_property(img,"position:y",166.,1.8).set_trans(Tween.TRANS_SINE)
		if message!="" and not result.is_empty():W.burst(canvas,Vector2(640,278))
	W.pane(canvas,Rect2(476,544,328,101),Color("101e20ef"),Color("cca460af"),15)
	W.label(canvas,title,Rect2(480,553,320,41),25,W.HONEY)
	W.label(canvas,detail_text,Rect2(480,596,320,35),16 if detail_text.length()>20 else 18,W.DIM)

func draw_grid():
	var all:={}
	var filtered:={}
	for id in Rules.COLORS:
		if stock(id)<=0:continue
		all[id]=stock(id)
		if filter=="" or Rules.COLORS[id]==filter:filtered[id]=stock(id)
	W.frame(canvas,Rect2(35,133,366,515))
	W.label(canvas,"보유 유물",Rect2(62,150,180,44),24,W.TEXT,false)
	W.label(canvas,"%d개"%total(all),Rect2(295,152,80,40),18,W.HONEY)
	W.rule(canvas,60,205,315)
	var colors:=[""]
	for id in Rules.COLORS:
		if Rules.COLORS[id] not in colors:colors.append(Rules.COLORS[id])
	for i in colors.size():
		var id:String=colors[i]
		var r:=Rect2(60+i*107,222,101,46)
		W.tile(canvas,r,id==filter)
		W.label(canvas,"전체" if id=="" else Rules.LABEL[id]+"색",r,17,W.HONEY if id==filter else W.DIM)
		hit("전체" if id=="" else Rules.LABEL[id],r,choose_color.bind(id))
	var j:=0
	for id in filtered:
		var y:=287+j*103
		var r:=Rect2(60,y,315,92)
		var yes:=chosen.has(id)
		W.tile(canvas,r,yes)
		art("relic-"+id,Rect2(73,y+7,78,78))
		W.label(canvas,Rules.LABEL[id],Rect2(165,y+10,154,35),21,W.HONEY if yes else W.TEXT,false)
		W.label(canvas,"보유  %d개"%stock(id),Rect2(165,y+45,148,32),17,W.DIM,false)
		var tick:=W.pane(canvas,Rect2(326,y+33,26,26),W.HONEY if yes else W.INK,Color("d5bb83") if yes else W.LINE,8,0)
		if yes:
			tick.draw.connect(func():tick.draw_polyline(PackedVector2Array([Vector2(6,13),Vector2(11,18),Vector2(20,8)]),Color("513014"),3,true))
		hit(id,r,toggle.bind(id))
		j+=1
	if filtered.is_empty():W.label(canvas,"보유한 유물이 없어요",Rect2(52,318,332,84),19,W.DIM)
	W.rule(canvas,60,511,314)
	W.label(canvas,"여러 유물을 한 번에 분해",Rect2(57,522,320,34),16,W.DIM)
	key("전체 분해",Rect2(60,565,133,54),confirm_bulk.bind(all,"전체"),not all.is_empty(),false,17)
	key("색상별 일괄 분해",Rect2(202,565,173,54),confirm_bulk.bind(filtered,Rules.LABEL.get(filter,"")),filter!="" and not filtered.is_empty(),false,17)
	var preview:String=current if current!="" else "" if filtered.is_empty() else filtered.keys()[0]
	if message!="" and not result.is_empty():
		var first:String=result.keys()[0]
		center_art("ore-"+first,"분해 완료",message,W.HONEY)
	elif preview!="":center_art("relic-"+preview,Rules.LABEL[preview],"유물 1개당 같은 색 광석 3~10개",W.HONEY)
	else:center_art("dismantle","유물 분해","사냥터에서 유물을 찾아보세요",W.HONEY)
	W.frame(canvas,Rect2(899,133,346,515))
	W.label(canvas,"분해할 유물",Rect2(926,150,285,44),24,W.TEXT,false)
	W.rule(canvas,926,205,290)
	if current!="":
		W.label(canvas,Rules.LABEL[current]+"   ·   %d개 보유"%stock(current),Rect2(924,229,296,36),20)
		stepper(927,282,chosen[current],stock(current))
		W.rule(canvas,926,364,290)
		if chosen.size()==1:
			var tone:String=Rules.COLORS[current]
			art("ore-"+tone,Rect2(944,389,86,86))
			W.label(canvas,Rules.LABEL[tone]+" 광석",Rect2(1046,395,172,35),19,W.TEXT,false)
			W.label(canvas,"예상 %d~%d개"%[3*chosen[current],10*chosen[current]],Rect2(1046,432,172,32),18,W.HONEY,false)
		else:
			var j2:=0
			for id in chosen:
				var y:=384+j2*51
				art("ore-"+Rules.COLORS[id],Rect2(940,y,45,45))
				W.label(canvas,Rules.LABEL[Rules.COLORS[id]]+" 광석  %d~%d개"%[3*chosen[id],10*chosen[id]],Rect2(990,y,219,45),17,W.HONEY)
				j2+=1
	else:
		art("dismantle",Rect2(1018,246,108,108))
		W.label(canvas,"분해할 유물을 선택하세요" if not filtered.is_empty() else "분해할 유물이 없어요",Rect2(912,374,320,45),19,W.DIM)
	W.label(canvas,message if message!="" and result.is_empty() else "분해해도 도감 기록은 유지돼요",Rect2(905,504,334,39),15,W.DIM)
	key("선택 분해 · %d개"%total(chosen),Rect2(927,559,290,61),execute.bind(chosen),not chosen.is_empty(),true,21)

func confirm_bulk(items:Dictionary,scope:String):
	pending={"items":items,"scope":scope}
	refresh()

func draw_confirmation():
	var full:=Rect2(-canvas.position/canvas.scale.x,size/canvas.scale.x)
	box(full,Color("061316be"))
	hit("Dim",full,cancel_selection)
	var panel=Trim.layer(canvas,Rect2(333,214,614,292),"frame","plain")
	panel.mouse_filter=MOUSE_FILTER_STOP
	art("dismantle",Rect2(600,226,80,80))
	W.label(canvas,"%s 유물 %d개를 분해할까요?"%[pending.scope,total(pending.items)],Rect2(360,306,560,48),26)
	W.label(canvas,"분해한 유물은 되돌릴 수 없어요",Rect2(360,358,560,38),18,W.DIM)
	prize_key("취소",Rect2(373,418,257,58),cancel_selection)
	hit("분해하기",Rect2(650,418,257,58),execute.bind(pending.items))
	var commit:=canvas.get_child(-1) as Button
	commit.text="분해하기"
	Trim.paint_button(commit,"red",22)
	hit("닫기",Rect2(904,192,64,64),cancel_selection)
	V.close(canvas.get_node("닫기"),26.)

func select_ore(id:String):
	current=id
	qty=1
	refresh()

func draw_refine():
	var tones:=["65c8ff","ff9847","ffdd79","c4efff","ff7166","94e6a5","c494ff","53e5d7","ffe4af"]
	var n:=ore(current)
	var limit:=floori(n/5.)
	qty=clampi(qty,1,maxi(1,limit))
	var held:int=app.model.state.get("gems",{}).get(current,0)
	W.frame(canvas,Rect2(35,133,366,515))
	W.label(canvas,"보유 광석",Rect2(60,150,218,44),24,W.TEXT,false)
	W.label(canvas,"%d종"%Rules.KEYS.ores.filter(func(id):return ore(id)>0).size(),Rect2(295,152,80,40),18,W.HONEY)
	W.rule(canvas,60,205,315)
	for i in 9:
		var id:String=Rules.KEYS.ores[i]
		var x:=58+109*(i%3)
		var y:=226+134*floori(i/3.)
		var r:=Rect2(x,y,102,125)
		W.tile(canvas,r,id==current)
		var img=art("ore-"+id,Rect2(x+10,y+7,82,76))
		if not ore(id):img.modulate=Color("999999")
		W.label(canvas,"%d개"%ore(id),Rect2(x,y+84,102,32),18,W.HONEY if id==current else W.TEXT)
		hit(id,r,select_ore.bind(id))
	center_art("gem-"+current,Rules.LABEL[current]+" 보석",message if message!="" else "보유  %d개"%held,Color(tones[Rules.KEYS.ores.find(current)]))
	W.frame(canvas,Rect2(899,133,346,515))
	W.label(canvas,"가공 미리보기",Rect2(926,150,290,44),24,W.TEXT,false)
	W.rule(canvas,926,205,290)
	art("ore-"+current,Rect2(943,226,96,90))
	art("gem-"+current,Rect2(1106,226,96,90))
	W.label(canvas,"→",Rect2(1043,245,58,46),32,W.HONEY)
	W.label(canvas,"광석 %d개"%(qty*5),Rect2(919,317,142,36),18)
	W.label(canvas,"보석 %d개"%qty,Rect2(1085,317,142,36),18,W.HONEY)
	W.rule(canvas,926,374,290)
	W.label(canvas,"가공할 수량",Rect2(927,388,280,34),17,W.DIM,false)
	stepper(927,432,qty if limit>0 else 0,limit)
	W.label(canvas,"가공 후 광석 %d개 남음"%(n-5*qty) if limit else "광석 %d개 부족"%(5-n),Rect2(913,499,318,39),17,W.DIM if limit else Color("ffb199"))
	key("보석 %d개 가공하기"%qty if limit else "광석 5개 필요",Rect2(927,559,290,61),execute.bind({current:qty}),limit>0,true,21)

func execute(items:Dictionary):
	if Time.get_ticks_msec()<locked_until:return
	locked_until=Time.get_ticks_msec()+500
	result=Rules.exchange(app.model,mode=="refine",items,revision)
	chosen={}
	pending={}
	qty=1
	if mode=="dismantle":current=""
	message="저장에 실패했어요. 재료를 확인해 주세요."
	if not result.is_empty():
		var parts:PackedStringArray=[]
		for id in result:parts.append(Rules.LABEL[id]+(" 보석" if mode=="refine" else " 광석")+" +"+str(result[id]))
		message="   ".join(parts)
		app.audio.cue("craft_refine" if mode=="refine" else "craft_dismantle")
	refresh()
	if mode=="reward" and not result.is_empty():shards()

func shards():
	if app.reduced_ui_motion():return
	for i in 16:
		var sprite:=Sprite2D.new()
		sprite.texture=preload("res://assets/ui/craft173/dismantle-particle-atlas.png")
		sprite.hframes=4
		sprite.frame=i%4
		sprite.scale=Vector2.ONE*.35
		sprite.position=Vector2(640,313)
		sprite.modulate=BLUE if reward=="handaxe" else GOLD
		canvas.add_child(sprite)
		var t:=sprite.create_tween().set_parallel()
		t.tween_property(sprite,"position",sprite.position+Vector2.RIGHT.rotated(i*TAU/16)*randf_range(65,110),.43).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(sprite,"modulate:a",0.,.32).set_delay(.11)
		t.chain().tween_callback(sprite.queue_free)

func codex():
	detail=preload("res://scripts/relic_codex.gd").new()
	detail.app=app
	detail.set_meta("popup_detail",true)
	add_child(detail)
	detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail.book_chapters[1]=0
	detail.bogam_selected=0 if reward=="handaxe" else 1
	detail._open_study_book(1)

func draw_reward():
	var relic:=reward not in ["video","forest"] and result.is_empty()
	var color:String=Rules.COLORS.get(reward,"universal")
	var origin:String={"forest":"해동실록 2장","video":"해동실록 1장","handaxe":"전장 1-5","chopper":"전장 1-10"}.get(reward,"해동도감")
	var first:=result.is_empty()
	var heading:="유물 발견" if relic else "첫 완주 보상" if first else "분해 완료"
	var tone:=Trim.GOLD if not relic or reward=="chopper" else Trim.SKY
	var style:="relic" if relic else "video"
	var frame=Trim.layer(canvas,Rect2(297,79,686,562),"frame",style)
	frame.mouse_filter=MOUSE_FILTER_STOP
	Trim.label(canvas,origin+("   ·   구석기 시대" if relic else ""),Rect2(350,99,580,33),19,Trim.GOLD)
	Trim.label(canvas,heading,Rect2(350,126,580,53),36,Trim.IVORY,890)
	var halo=Trim.layer(canvas,Rect2(414,188,452,250),"halo","chopper" if relic and reward=="chopper" else style)
	var img:=art("relic-"+reward if relic else "ore-"+color,Rect2(559,232,162,162))
	img.pivot_offset=img.size*.5
	if not app.reduced_ui_motion():
		halo.sparkle()
		var pop=img.create_tween()
		pop.tween_property(img,"scale",Vector2.ONE*1.055,.22).from(Vector2.ONE*.76).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		pop.tween_property(img,"scale",Vector2.ONE,.14)
	var item:String=Rules.LABEL[reward] if relic else Rules.LABEL[color]+" 광석  ×%d"%result.get(color,20)
	Trim.label(canvas,item,Rect2(332,414,616,53),31,tone,850)
	var failed:=message!="" and first
	var desc:="가방에 넣었어요"
	if relic:desc="자르고 찍는 데 쓰던 도구" if reward=="handaxe" else "날을 만들어 찍는 데 쓰던 도구"
	if failed:desc="저장 실패 · 다시 시도해 주세요"
	Trim.label(canvas,desc,Rect2(332,469,616,40),21,Color("ffaf94") if failed else Trim.MUTE,600)
	if relic and app.menu_stage()>=6:
		prize_key("도감 보기",Rect2(333,534,194,72),codex)
		prize_key("바로 분해",Rect2(543,534,194,72),execute.bind({reward:1}))
		prize_key("계속",Rect2(753,534,194,72),back,true)
	else:
		prize_key("도감 보기" if relic else "가방 보기",Rect2(333,534,298,72),codex if relic else app.inventory_summary)
		prize_key("계속",Rect2(649,534,298,72),back,true)

func prize_key(title:String,r:Rect2,action:Callable,primary:=false):
	hit(title,r,action)
	var b:=canvas.get_child(-1) as Button
	b.text=title
	Trim.paint_button(b,"gold" if primary else "teal",23)
