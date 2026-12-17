extends Control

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
	var area:=ViewportLayout.content_rect(size)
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
	var full:=Rect2(-canvas.position/k,size/k)
	var bg:TextureRect=app.picture(canvas,preload("res://assets/ui/d0031/bag.png"),full)
	bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	box(full,Color("121e1bea"))
	box(Rect2(full.position,Vector2(full.size.x,98-full.position.y)),Color("414a4e"))
	var refining:=mode=="refine"
	art(mode,Rect2(42,12,78,76))
	txt("제작",Rect2(129,11,160,25),16,MUTED,false)
	txt("보석 가공" if refining else "유물 분해",Rect2(126,33,300,52),34,INK,false)
	button("×",Rect2(1168,24,64,50),back,true,"button-secondary",31)
	box(Rect2(48,height-135,1184,1),Color("82919677"))
	if refining:draw_refine()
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

func stepper(x:float,y:float,n:int,limit:int):
	button("−",Rect2(x,y,47,46),adjust.bind(n-1),n>1,"number-step-normal",25)
	art("number-value-inset",Rect2(x+54,y,100,46),true)
	txt(str(n),Rect2(x+54,y,100,46),23)
	button("+",Rect2(x+161,y,47,46),adjust.bind(n+1),n<limit,"number-step-normal",25)
	button("최대",Rect2(x+217,y,85,46),adjust.bind(limit),n<limit)

func total(items:Dictionary)->int:return items.values().reduce(func(a,b):return a+b,0)

func draw_grid():
	var colors:=["","blue","orange","gold","silver","red","green","teal","purple"]
	for i in colors.size():
		var id:String=colors[i]
		button("전체" if id=="" else Rules.LABEL[id],Rect2(48+89*i,118,80,43),choose_color.bind(id),true,"filter-chip-selected" if filter==id else "filter-chip-normal",17)
	txt("보유 유물",Rect2(48,170,160,43),22,INK,false)
	txt("보유 중인 유물만 보기  ✓",Rect2(590,170,260,43),17,MUTED)
	var items:=[]
	var all:={}
	var filtered:={}
	for id in Rules.COLORS:
		if stock(id)<=0:continue
		all[id]=stock(id)
		if filter=="" or Rules.COLORS[id]==filter:
			items.append(id)
			filtered[id]=stock(id)
	var rows:=floori((height-342)/115.)
	for i in rows*7:
		var r:=Rect2(48+115*(i%7),219+115*floori(i/7.),106,104)
		if i>=items.size():
			art("inventory-slot-empty",r,true)
			continue
		var id:String=items[i]
		art("inventory-slot-selected" if chosen.has(id) else "inventory-slot-normal",r,true)
		art("relic-"+id,Rect2(r.position+Vector2(21,6),Vector2(64,60)))
		art("check-on" if chosen.has(id) else "check-off",Rect2(r.position+Vector2(6,7),Vector2(21,21)))
		txt("×"+str(stock(id)),Rect2(r.position+Vector2(49,47),Vector2(55,25)),15)
		txt(Rules.LABEL[id],Rect2(r.position+Vector2(0,72),Vector2(106,25)),16)
		hit(id,r,toggle.bind(id))
	art("workbench-inset",Rect2(877,219,350,height-383),true)
	txt("분해할 유물",Rect2(900,229,298,40),22,INK,false)
	if current!="":
		art("relic-"+current,Rect2(895,277,64,67))
		txt(Rules.LABEL[current]+"   ·   %d개 보유"%stock(current),Rect2(962,280,240,56),19)
		stepper(900,357,chosen[current],stock(current))
		var color:String=Rules.COLORS[current]
		art("ore-"+color,Rect2(898,425,85,75))
		txt(Rules.LABEL[color]+" 광석",Rect2(991,427,210,35),22,BLUE,false)
		txt("예상 %d~%d개"%[3*chosen[current],10*chosen[current]],Rect2(991,463,210,29),18,MUTED,false)
		txt("분해해도 도감 기록은 유지됩니다",Rect2(885,506,330,35),16,MUTED)
	else:
		txt("보유 유물이 없어요" if all.is_empty() else "분해할 유물을 선택하세요",Rect2(890,320,325,64),20,MUTED)
	txt("분해 대상 %d개"%total(chosen),Rect2(48,height-116,440,44),24,INK,false)
	txt(message if message!="" else "유물 1개당 같은 색 광석 3~10개",Rect2(48,height-72,470,36),17,GOLD,false)
	button("전체 분해",Rect2(535,height-111,182,61),confirm_bulk.bind(all,"전체"),not all.is_empty(),"action-bulk-confirm")
	button("색상별 일괄 분해",Rect2(730,height-111,208,61),confirm_bulk.bind(filtered,Rules.LABEL.get(filter,"")),filter!="" and not filtered.is_empty())
	button("선택 분해 · %d개"%total(chosen),Rect2(950,height-111,276,61),execute.bind(chosen),not chosen.is_empty(),"button-primary")

func confirm_bulk(items:Dictionary,scope:String):
	pending={"items":items,"scope":scope}
	refresh()

func draw_confirmation():
	box(Rect2(-500,-500,2300,2000),Color("060908b9"))
	hit("Dim",Rect2(-500,-500,2300,2000),cancel_selection)
	var y:=height*.5
	art("popup-panel",Rect2(345,y-125,590,250),true)
	txt("%s 유물 %d개를 분해할까요?"%[pending.scope,total(pending.items)],Rect2(365,y-89,550,60),26)
	txt("분해한 유물은 되돌릴 수 없어요",Rect2(365,y-27,550,40),18,MUTED)
	button("취소",Rect2(394,y+39,230,54),cancel_selection)
	button("분해하기",Rect2(653,y+39,230,54),execute.bind(pending.items),true,"button-primary")

func select_ore(id:String):
	current=id
	qty=1
	refresh()

func draw_refine():
	txt("보유 광석",Rect2(48,108,250,46),24,INK,false)
	var h:=(height-330)/3.
	for i in 9:
		var id:String=Rules.KEYS.ores[i]
		var r:=Rect2(48+145*(i%3),162+h*floori(i/3.),136,h-7)
		art("inventory-slot-selected" if id==current else "inventory-slot-normal",r,true)
		art("ore-"+id,Rect2(r.position+Vector2(15,4),Vector2(106,h-42)))
		txt(Rules.LABEL[id]+"   %d개"%ore(id),Rect2(r.position+Vector2(0,h-40),Vector2(136,29)),17,BLUE if id==current else INK)
		hit(id,r,select_ore.bind(id))
	var n:=ore(current)
	var limit:=floori(n/5.)
	qty=clampi(qty,1,maxi(1,limit))
	art("workbench-inset",Rect2(505,162,722,height-336),true)
	txt("가공 미리보기",Rect2(530,172,300,42),23,INK,false)
	txt("광석 5개 → 보석 1개",Rect2(956,172,252,42),18,BLUE)
	art("preview-inset",Rect2(530,220,673,height-539),true)
	for i in 2:
		var x:=540+325*i
		txt(["사용 재료","가공 결과"][i],Rect2(x,228,320,32),17,MUTED)
		art(["ore-","gem-"][i]+current,Rect2(x+80,260,160,height-625))
		txt(Rules.LABEL[current]+[" 광석 %d개"%(qty*5)," 보석 %d개"%qty][i],Rect2(x,height-377,320,42),22)
	txt("→",Rect2(830,height*.5-80,70,74),40)
	txt("가공할 수량",Rect2(530,height-306,244,36),20,INK,false)
	stepper(530,height-265,qty,limit)
	txt("보유 %d개   ·   "%n+("가공 후 %d개 남음"%(n-5*qty) if limit else "%d개 부족"%(5-n)),Rect2(849,height-265,365,46),18,BLUE)
	txt("같은 색 광석만 사용할 수 있어요",Rect2(532,height-210,600,32),16,MUTED,false)
	txt("보유 %s 보석  %d개"%[Rules.LABEL[current],app.model.state.get("gems",{}).get(current,0)],Rect2(48,height-115,690,40),23,INK,false)
	txt(message if message!="" else "가공한 보석은 가방에 들어갑니다",Rect2(48,height-74,760,32),17,GOLD,false)
	button("보석 %d개 가공하기"%qty,Rect2(921,height-114,305,62),execute.bind({current:qty}),limit>0,"button-primary",22)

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
		sprite.position=Vector2(463,355)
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
	art("popup-panel",Rect2(320,139,640,442),true)
	txt({"forest":"해동실록 2장","video":"해동실록 1장","handaxe":"전장  1-5","chopper":"전장  1-10"}[reward],Rect2(353,154,202,37),18,INK,false)
	art("stage-accent",Rect2(353,193,85,4),true)
	if result.is_empty():
		art("ribbon-new-discovery" if relic else "ribbon-first-reward",Rect2(859,140,70,82))
		txt("신규\n발견" if relic else "최초\n보상",Rect2(860,148,68,57),16,Color("222b36"))
	txt(("구석기 시대 유물" if relic else "첫 완주 보상") if result.is_empty() else "분해 완료",Rect2(370,185,540,75),41)
	art("reward-card",Rect2(352,270,576,182),true)
	art("relic-"+reward if relic else "ore-"+color,Rect2(384,284,155,149))
	txt(Rules.LABEL[reward] if relic else Rules.LABEL[color]+" 광석  ×%d"%result.get(color,20),Rect2(564,293,345,62),30,GOLD if color=="orange" else BLUE,false)
	txt(("돌을 깨뜨려 날을 만든 도구" if relic else "가방에 넣었어요") if message=="" or not result.is_empty() else "저장 실패 · 다시 시도해 주세요",Rect2(564,361,355,47),19,MUTED,false)
	if relic:
		button("도감 보기",Rect2(352,485,186,54),codex)
		button("바로 분해",Rect2(547,485,186,54),execute.bind({reward:1}),true,"quick-dismantle-button")
	else:button("가방 보기",Rect2(352,485,279,54),app.inventory_summary)
	button("계속",Rect2(742 if relic else 646,485,186 if relic else 282,54),back,true,"button-primary")
