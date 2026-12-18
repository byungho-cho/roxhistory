extends RefCounted
const FieldUI=preload("res://scripts/field_skin.gd")
const V=FieldUI.V
const W=FieldUI.W
const NOTES=preload("res://patch_test/patch_notes.gd")
const Auto=preload("res://scripts/hunt_automation.gd")
const LINE=Color("99896770")
const DARK=Color("102323")
const TOPICS=["주민 배정","영웅 성장","자동사냥","역사 이야기"]
const COVERS=[preload("res://assets/ui/d0025/farm-normal-body.png"),preload("res://assets/ui/d0025/hut-normal-body.png")]

static func panel(app:Node,title:String,id:String,h:=518.):
	var ui:=FieldUI.new(app)
	ui.begin(title,h,app.show_game_settings,"ModalClose",id)
	return ui

static func alerts(app:Node):
	var ui:FieldUI=panel(app,"알림 설정","NotificationBack",470.)
	for i in VillageNotifications.EVENTS.size():
		alert(app,ui,i,VillageNotifications.EVENTS[i])
	W.rule(ui.panel,32,387,656)
	ui.label(ui.panel,"알림을 받으려면 기기에서도 알림을 허용해 주세요.",Rect2(35,396,650,48),18,ui.soft,true,500)

static func alert(app:Node,ui:FieldUI,i:int,event:String):
	var title:String=["건설 완료","업그레이드 완료","새 주민 도착"][i]
	var row:=W.pane(ui.panel,Rect2(31,104+94*i,658,84),ui.tile,LINE,11,0)
	var art:Texture2D=[COVERS[1],DemoArt.icon("stone"),VillageHudArt.PORTRAIT][i]
	app.picture(row,art,Rect2(12,10,66,63))
	ui.label(row,title,Rect2(96,6,375,38),22,ui.text)
	ui.label(row,["새 건물을 다 지었을 때","건물의 레벨이 올랐을 때","마을에 새 주민이 찾아왔을 때"][i],Rect2(96,43,393,30),17,ui.soft,false,500)
	var switch:=ui.hit(row,event.capitalize()+"NotificationSwitch",title,Rect2(0,0,658,84),func():pass)
	var enabled:=bool(VillageNotifications.setting(app.model.state,event))
	switch.set_meta("p",float(int(enabled)))
	var refresh:=func(on:bool):
		switch.accessibility_name=title+(" 켜짐" if on else " 꺼짐")
		switch.set_meta("semantic_text",switch.accessibility_name)
		switch.set_meta("enabled_state",on)
		switch.queue_redraw()
	refresh.call(enabled)
	var state:=ui.label(row,"켜짐" if enabled else "꺼짐",Rect2(490,18,54,48),17,ui.bright if enabled else ui.soft,true)
	switch.draw.connect(func():
		var p:=float(switch.get_meta("p"))
		var bg:=Color("112223").lerp(Color("9b692b"),p)
		switch.draw_style_box(V.plate(bg,Color("64817d").lerp(ui.bright,p),18),Rect2(556,23,78,38))
		var pt:=Vector2(576+38*p,42)
		switch.draw_circle(pt+Vector2(0,1),15.,Color("04141499"),true,-1,true)
		switch.draw_circle(pt,14.,Color("9fb4ad").lerp(Color("fff2c9"),p),true,-1,true)
		if p>.5:switch.draw_polyline(PackedVector2Array([pt+Vector2(-6,0),pt+Vector2(-2,4),pt+Vector2(6,-5)]),Color("855121"),2.7,true))
	switch.pressed.connect(func():
		var next:=not bool(VillageNotifications.setting(app.model.state,event))
		if not VillageNotifications.set_enabled(app.model,event,next):
			app.toast("알림 설정을 저장하지 못했어요.")
			return
		app.audio.cue("ui")
		refresh.call(next)
		state.text="켜짐" if next else "꺼짐"
		state.add_theme_color_override("font_color",ui.bright if next else ui.soft)
		if switch.has_meta("motion"):switch.get_meta("motion").kill()
		var tw:=switch.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		switch.set_meta("motion",tw)
		tw.tween_method(func(p:float):switch.set_meta("p",p);switch.queue_redraw(),float(switch.get_meta("p")),float(int(next)),0. if app.reduced_ui_motion() else .18)
		if next and app.village_alerts:app.village_alerts.request_permission())

static func guide(app:Node):
	var ui:FieldUI=panel(app,"게임 안내","AboutBack")
	var page:=Control.new()
	page.size=Vector2(658,330)
	page.position=Vector2(31,166)
	ui.panel.add_child(page)
	var tabs:Array=[]
	for i in 4:
		var b:=ui.hit(ui.panel,"GuideTopic%d"%i,TOPICS[i],Rect2(31+166*i,98,160,55),func():
			if page.get_meta("topic",-1)!=i:
				app.audio.cue("ui")
				show_topic(app,ui,page,tabs,i))
		b.text=TOPICS[i]
		b.add_theme_font_override("font",FieldUI.Ink.typeface(680))
		b.add_theme_font_size_override("font_size",20)
		tabs.append(b)
	show_topic(app,ui,page,tabs,0)

static func show_topic(app:Node,ui:FieldUI,page:Control,tabs:Array,index:int):
	page.set_meta("topic",index)
	app.clear_children(page)
	for i in 4:
		var active:=index==i
		var tab:Button=tabs[i]
		for st in ["normal","hover","pressed","focus"]:
			tab.add_theme_stylebox_override(st,V.plate(Color("434735") if active else ui.tile,ui.edge if active else LINE,9))
			tab.add_theme_color_override("font_color" if st=="normal" else "font_"+st+"_color",ui.bright if active else ui.soft)
	var cover:=W.pane(page,Rect2(0,0,218,320),DARK,LINE,12,0)
	var land:TextureRect=app.picture(cover,preload("res://assets/ui/d0031/bag.png"),Rect2(2,2,214,316))
	land.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	land.modulate=Color("b4bdb5")
	W.wash(cover,Rect2(2,2,214,316),Color("0e211f00"),Color("081715"))
	var icons:Array=[COVERS[0],preload("res://scripts/hero_portrait_art.gd").normal_for(0),VillageHudArt.CORN,COVERS[1]]
	app.picture(cover,icons[index],Rect2(29,48,160,160))
	ui.label(cover,["첫 일터","한결의 성장","사냥 준비","암사동"][index],Rect2(0,230,218,45),24,ui.text,true,780)
	var hist:Dictionary=DemoConfig.get_data().history
	var data:Array=[
		[["일터 선택","마을에서 농장을 누르고 주민 배정을 열어요."],["농부 배정","주민 추가를 눌러 일하지 않는 주민을 골라요."],["주민이 부족하다면","움집으로 수용 인원을 늘려 새 주민을 맞이하세요."]],
		[["고기 모으기","사냥으로 영웅 성장에 쓸 고기를 얻어요."],["경험치 올리기","영웅을 고르고 레벨업을 누르세요.\n길게 누르면 연속으로 사용해요."],["레벨 한도","새로운 장에 진입하면 영웅의 레벨 한도가 높아져요."]],
		[["시작 방법","승리한 사냥터에서 횟수를 설정하고\n전투 중 절전 잠금을 누르세요."],["진행과 반복","진행은 승리 후 다음 단계로 넘어가요.\n반복은 같은 단계에 머물러요."],["입장 비용과 횟수","한 번에 곡식 %d개를 써요.\n사냥터마다 하루 %d회까지 가능해요."%[Auto.ENTRY_GRAIN,Auto.DAILY_LIMIT]]],
		[["역사 속 마을",hist.fact],["게임 속 이야기",str(hist.fiction).replace(". ",".\n")]]][index]
	for i in data.size():
		var y:=6+i*(106 if data.size()==3 else 126)
		if i:W.rule(page,244,y-5,410)
		ui.label(page,data[i][0],Rect2(245,y,407,34),20,ui.bright)
		var copy:=ui.label(page,"",Rect2(245,y+36,408,58 if data.size()==3 else 135),18,ui.text,false,510)
		copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		copy.text=data[i][1]
		copy.size.x=408
		copy.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	if not app.reduced_ui_motion():
		if page.has_meta("in"):page.get_meta("in").kill()
		page.modulate.a=.48
		var t:=page.create_tween()
		page.set_meta("in",t)
		t.tween_property(page,"modulate:a",1.,.16)

static func updates(app:Node,version:String):
	var ui:FieldUI=panel(app,"업데이트 내역","UpdateBack")
	ui.panel.name="UpdateNotesPanel"
	app.overlay.set_meta("update_history_version",version)
	app.overlay.set_meta("update_history_after_update",false)
	ui.label(ui.panel,"현재 버전",Rect2(42,94,112,46),18,ui.soft)
	ui.label(ui.panel,version,Rect2(146,94,340,46),21,ui.bright)
	var sc:=preload("res://patch_test/history_scroll.gd").new()
	sc.name="UpdateHistoryScroll"
	ui.panel.add_child(sc)
	sc.position=Vector2(32,147)
	sc.size=Vector2(656,341)
	sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var bar:=sc.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll",V.plate(DARK,DARK,4))
	for st in ["grabber","grabber_highlight","grabber_pressed"]:bar.add_theme_stylebox_override(st,V.plate(ui.edge,ui.edge,4))
	bar.custom_minimum_size.x=6
	var list:=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	list.add_theme_constant_override("separation",9)
	for v in NOTES.recent_versions(version):
		var block:=PanelContainer.new()
		list.add_child(block)
		block.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var card:=V.plate(ui.tile,ui.edge if v==version else LINE,10)
		card.set_content_margin_all(15)
		block.add_theme_stylebox_override("panel",card)
		var body:=VBoxContainer.new()
		block.add_child(body)
		var lines:Array=["v"+v]
		for message in NOTES.rows(v):lines.append("•  "+message)
		for i in lines.size():
			var t:=Label.new()
			t.text=lines[i]
			if not i:t.name="Version_"+v.replace(".","_")
			t.add_theme_font_override("font",FieldUI.Ink.typeface(720 if not i else 500))
			t.add_theme_font_size_override("font_size",20 if not i else 17)
			t.add_theme_color_override("font_color",ui.bright if not i else ui.text)
			t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			t.mouse_filter=Control.MOUSE_FILTER_IGNORE
			body.add_child(t)

# One cancel route for the button, backdrop, system back and corner cross.
static func confirm(app:Node,title:String,summary:String,detail:String,verb:String,back:Callable,commit:Callable,refund:Dictionary={}):
	var ui:=FieldUI.new(app)
	ui.begin(title,404.,Callable(),"ModalClose")
	var host:Control=app.overlay
	var dispatch:=func(callback:Callable):
		if app.overlay!=host or not app.modal or host.has_meta("chosen") or not app.application_active:return
		host.set_meta("chosen",true)
		callback.call()
	var cancel:=dispatch.bind(back)
	host.set_meta("back_action",cancel)
	host.get_node("ModalBackdrop").dismiss=cancel
	var cross:Button=ui.panel.get_node("ModalClose")
	cross.pressed.disconnect(app.close_modal)
	cross.pressed.connect(cancel)
	var alert:=W.pane(ui.panel,Rect2(34,109,652,91),Color("422624" if not ui.hunt else "392937"),Color("b97554"),11,0)
	alert.draw.connect(func():
		var c:=Vector2(42,45)
		alert.draw_arc(c,21,0,TAU,60,Color("ffba83"),2.,true)
		alert.draw_line(c-Vector2(0,11),c+Vector2(0,3),Color("ffcb94"),3.7,true)
		alert.draw_circle(c+Vector2(0,10),2.2,Color("ffcb94"),true,-1,true))
	var warning:=ui.label(alert,"",Rect2(85,7,552,77),21,Color("ffe1bd"),false,710)
	warning.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	warning.text=summary
	warning.size.x=552
	if refund.is_empty():
		var info:=ui.label(ui.panel,"",Rect2(48,209,624,81),20,ui.soft,true,530)
		info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		info.text=detail
		info.size.x=624
	else:
		var line:=Control.new()
		line.name="DemolitionRefund"
		line.position=Vector2(44,208)
		line.size=Vector2(632,76)
		line.mouse_filter=Control.MOUSE_FILTER_IGNORE
		ui.panel.add_child(line)
		ui.label(line,"돌려받는 자원",Rect2(66,6,185,64),20,ui.soft,true)
		for i in 2:
			var resource:String=["wood","stone"][i]
			app.picture(line,DemoArt.icon(resource),Rect2(274+i*154,16,44,44))
			ui.label(line,"+%d"%int(refund[resource]),Rect2(328+i*154,4,140,68),24,ui.text)
	W.rule(ui.panel,34,294,652)
	for i in 2:
		var caption:=verb if i else "취소"
		var btn:=ui.hit(ui.panel,"RiskConfirm" if i else "RiskCancel",caption,Rect2(36+i*332,315,316,61),dispatch.bind(commit) if i else cancel)
		btn.text=caption
		btn.add_theme_font_override("font",FieldUI.Ink.typeface(710))
		btn.add_theme_font_size_override("font_size",22)
		for st in ["normal","hover","pressed","focus"]:
			var fill:=Color("8b3729") if i else ui.tile
			btn.add_theme_stylebox_override(st,V.plate(fill.darkened(.22) if st=="pressed" else fill.lightened(.07) if st=="hover" else fill,Color("e59773") if i else ui.edge,10))
			btn.add_theme_color_override("font_color" if st=="normal" else "font_"+st+"_color",ui.text)
