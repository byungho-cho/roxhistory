extends Control

const KINDS:=["hut","farm","wood_store","stone_store","training","hearth","shrine","outpost"]
const FILTERS:=["","open","locked"]
const GOLD:=Color("f6d389")
const IVORY:=Color("fff0cc")
const EDGE:=Color("b5894d")
const INK:=Color("0a2228")
const TITLE:=FigmaArt.TITLE
const BODY:=FigmaArt.BODY
const KEY:=preload("res://assets/ui/v0158/chapter-start-bg.png")
const LOCK:=preload("res://era_art/era-lock.png")
const SCENERY:=preload("res://era_art/pre.png")
const ICONS:={
	"hut":preload("res://assets/ui/construction-side-v006/hut.png"),
	"training":preload("res://assets/ui/construction-side-v006/training.png"),
	"outpost":preload("res://assets/ui/construction-side-v006/outpost.png"),
	"farm":preload("res://assets/ui/construction-side-v006/menu-farm.png"),
	"hearth":preload("res://assets/ui/construction-side-v006/menu-hearth.png"),
	"wood_store":preload("res://assets/ui/construction-side-v006/menu-sawmill.png"),
	"stone_store":preload("res://assets/ui/construction-side-v006/menu-stoneworks.png"),
	"shrine":preload("res://assets/buildings/approved-v001/shrine/shrine-l4.png")
}
const ART_SCALE:=.9
const MENU_ICONS:=ICONS
const CAPTIONS:={"hut":"새 주민이 머물 보금자리","farm":"곡식을 기르는 밭","wood_store":"목재를 모아 두는 곳","stone_store":"석재를 모아 두는 곳","training":"마을을 지킬 힘을 기르는 곳","hearth":"불을 피워 음식을 만드는 곳","shrine":"마을의 평안을 기원하는 곳","outpost":"마을 주변을 살피는 곳"}
const BOOK:=Vector2(888,452)
const TILE_SIZE:=Vector2(127,151)
var app:Node
var selected_filter:=""
var selected:="hut"
var entries:Dictionary={}
var filters:Dictionary={}
var visible_kinds:Array=[]
var hut:DemoButton
var outpost_button:DemoButton
var clip:Control
var shade:ColorRect
var content:Control
var action:Control
var detail:Control
var close_key:Control
var picture:TextureRect
var transition:Tween
var layout_view:=Vector2.ZERO
var pointer:=-2
var press_at:=Vector2.ZERO
var pressed:=""
var needs_refresh:=true
var locks:Dictionary={}
var reasons:Dictionary={}
var prices:Dictionary={}

var clock:=0.
var still:=false
var styles:Dictionary={}
var hint:=""
var hint_until:=0.
var glimmer:TextureRect

func _init(a:Node)->void:app=a
func layer(parent:Control,rect:Rect2)->Control:
	var n:=Control.new()
	parent.add_child(n)
	n.position=rect.position
	n.size=rect.size
	n.mouse_filter=MOUSE_FILTER_IGNORE
	return n

func _ready()->void:
	name="FirstHutBook"
	z_index=47
	mouse_filter=MOUSE_FILTER_IGNORE
	hide()
	shade=ColorRect.new()
	shade.color=Color("031319c2")
	shade.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(shade)
	content=layer(self,Rect2(Vector2.ZERO,BOOK))
	content.draw.connect(paint_book)
	picture=app.picture(content,SCENERY,Rect2(16,16,280,420))
	picture.stretch_mode=TextureRect.STRETCH_SCALE
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://scripts/era_art.gdshader")
	ink.set_shader_parameter("card_size",picture.size)
	picture.material=ink
	detail=layer(content,Rect2(16,16,280,420))
	detail.draw.connect(paint_detail)
	action=layer(detail,Rect2(34,350,212,55))
	action.name="ChooseSite"
	action.pivot_offset=action.size*.5
	glimmer=app.picture(action,KEY,Rect2(Vector2.ZERO,action.size))
	glimmer.stretch_mode=TextureRect.STRETCH_SCALE
	glimmer.material=ShaderMaterial.new()
	glimmer.material.shader=preload("res://scripts/first_guide_glint.gdshader")
	var label:=FigmaArt.text(action,"터 고르기",Rect2(0,0,212,55),22,TITLE,Color("492004"))
	label.mouse_filter=MOUSE_FILTER_IGNORE
	clip=layer(content,Rect2(313,78,558,320))
	close_key=layer(content,Rect2(827,14,46,46))
	for i in FILTERS.size():
		var tab:=layer(content,Rect2(519+i*98,17,94,42))
		filters[FILTERS[i]]=tab
	for k:String in KINDS:
		var card:DemoButton=app.button(clip,"",choose.bind(k))
		card.name=k.capitalize()
		card.set_meta("integrated_art",true)
		card.mouse_filter=MOUSE_FILTER_IGNORE
		card.custom_minimum_size=TILE_SIZE
		card.size=TILE_SIZE
		card.pivot_offset=TILE_SIZE*.5
		for state in ["normal","hover","pressed","disabled","hover_pressed","focus"]:card.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		card.draw.connect(paint_tile.bind(card,k))
		entries[k]=card
	hut=entries.hut
	outpost_button=entries.outpost
	visibility_changed.connect(on_visibility)
	app.model.changed.connect(func(): needs_refresh=true)

func art(k:String)->Texture2D:
	return app.world.site_texture(k)

func fit(c:Control,img:Texture2D,r:Rect2,col:=Color.WHITE)->void:
	var n:=img.get_size()
	n*=minf(r.size.x/n.x,r.size.y/n.y)
	c.draw_texture_rect(img,Rect2(r.get_center()-n*.5,n),false,col)

func panel(c:Control,r:Rect2,fill:Color,edge:Color,rad:int,b:=1,shadow:=0)->void:
	var id:=str([fill,edge,rad,b,shadow])
	if not styles.has(id):
		var box:=StyleBoxFlat.new()
		box.set_corner_radius_all(rad)
		box.set_border_width_all(b)
		box.border_color=edge
		box.bg_color=fill
		box.shadow_color=Color("0005099c")
		box.shadow_size=shadow
		box.shadow_offset=Vector2(0,3)
		styles[id]=box
	c.draw_style_box(styles[id],r)

func line(c:Control,a:Vector2,b:Vector2,col:Color,w:=1.)->void:c.draw_line(a,b,col,w,true)
func diamond(c:Control,p:Vector2,r:float,col:Color)->void:
	c.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)]),col)
func words(c:Control,txt:String,at:Vector2,width:float,sz:int,col:Color,font:Font=BODY)->void:
	while sz>11 and font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width:sz-=1
	c.draw_string(font,at+Vector2(.4,1.5),txt,HORIZONTAL_ALIGNMENT_CENTER,width,sz,Color(0,.035,.05,.66))
	c.draw_string(font,at,txt,HORIZONTAL_ALIGNMENT_CENTER,width,sz,col)
func ornament(c:Control,at:Vector2,dir:Vector2)->void:
	for j in 2:
		var axis:=dir*Vector2(1,0) if j==0 else dir*Vector2(0,1)
		line(c,at+axis*5.,at+axis*34.,GOLD,1.6)
		diamond(c,at+axis*34.,2.3,GOLD)
	diamond(c,at,6.,EDGE)
	diamond(c,at,3.,IVORY)

func paint_book()->void:
	var c:=content
	panel(c,Rect2(Vector2.ZERO,BOOK),Color("102e32"),Color("462716"),19,4,20)
	panel(c,Rect2(Vector2.ZERO,BOOK).grow(-3),Color.TRANSPARENT,GOLD,16,2)
	panel(c,Rect2(Vector2.ZERO,BOOK).grow(-9),Color("071e26"),Color("956f42"),12)
	panel(c,Rect2(13,13,286,426),Color("241913"),GOLD,8,2,5)
	for j in 2:
		var y:=69.+331.*j
		line(c,Vector2(325,y),Vector2(860,y),Color("956e3e"))
		diamond(c,Vector2(322,y),3.,GOLD)
		diamond(c,Vector2(863,y),3.,GOLD)
	var badge:=Vector2(339,38)
	diamond(c,badge,17.,EDGE)
	diamond(c,badge,14.,INK)
	fit(c,ConstructionHudArt.texture(ConstructionHudArt.FINAL+"progress-hammer.png"),Rect2(badge-Vector2(13,13),Vector2(26,26)))
	words(c,"마을 건설",Vector2(357,47),128,27,IVORY,TITLE)
	for i in 3:
		var id:String=FILTERS[i]
		var r:=Rect2(filters[id].position,filters[id].size)
		var sel:=selected_filter==id
		panel(c,r,Color("285051") if sel else Color("0c2a2e"),GOLD if sel else Color("345154"),10)
		words(c,["전체","해금됨","잠김"][i],r.position+Vector2(0,28),r.size.x,17,GOLD if sel else Color("c4d4cd"))
		if sel:diamond(c,r.get_center()+Vector2(0,20),3.,GOLD)
	var x:=close_key.position+Vector2(23,23)
	preload("res://scripts/story_medal.gd").paint(c,x,16.6 if pressed=="close" and not still else 18.6)
	var note:="건물을 선택하면 용도와 필요한 자원을 볼 수 있어요."
	if app.model.state.get("guided_intro",false) and FirstQuests.current(app.model.state)==3:
		note="움집을 한 채 지으면 첫 주민을 맞이할 수 있어요."
	elif FirstQuests.recommended(app.model.state)=="farm":
		note="농장을 짓고 주민을 배정하면 첫 곡식을 거둘 수 있어요."
	if clock<hint_until:note=hint
	if visible_kinds.is_empty():note="표시할 건물이 없어요. 전체를 눌러 보세요."
	words(c,note,Vector2(321,428),544,16,GOLD if clock<hint_until else Color("e5ddbf"))
	for d in [-1.,1.]:diamond(c,Vector2(593.+246.*d,422.),3.,EDGE)

func paint_tile(c:Control,k:String)->void:
	var r:=Rect2(Vector2.ZERO,TILE_SIZE)
	var active:=selected==k
	var locked:bool=locks.get(k,false)
	panel(c,r,Color("604021") if active else Color("173b40"),GOLD if active else Color("45605a"),11,2 if active else 1,3)
	panel(c,r.grow(-5),Color("422c19") if active else Color("113239"),Color("b7823f") if active else Color("25484b"),8)
	if k==guide_kind:panel(c,r.grow(-2),Color.TRANSPARENT,Color("ffdb72"),10,3)
	var ctr:=Vector2(63.5,80.)
	var pulse:=0. if still else sin(clock*2.5)
	for j in 17:
		c.draw_circle(ctr-Vector2(0,19),53-j*2.9,Color(1.,.64,.14,.044+pulse*.013) if active else Color(.51,.8,.72,.014),true,-1,true)
	for d in [-1.,1.]:
		var p0:=Vector2(63.5+d*48,12)
		line(c,p0,p0+Vector2(-d*19,0),Color("d5a35c84") if active else Color("7caaa53a"))
		line(c,p0,p0+Vector2(0,14),Color("d5a35c84") if active else Color("7caaa53a"))
	c.draw_set_transform(ctr+Vector2(0,16),0,Vector2(1,.225))
	for j in 8:c.draw_circle(Vector2.ZERO,47.-j*4.,Color(.03,.044,.012,.146),true,-1,true)
	c.draw_set_transform(Vector2.ZERO)
	var side:float={"hut":108.,"farm":101.,"training":101.,"outpost":94.,"hearth":109.}.get(k,99.)
	fit(c,art(k),Rect2((127-side)*.5,109.-side*.90,side,side*.90),Color("b6c3c2") if locked else Color.WHITE)
	if active:
		var sun:=.5 if still else fposmod(clock*.29,1.)
		for j in 12:
			var a:=sun*1.25-.15-.012*j
			if a>0 and a<1:line(c,Vector2(12+a*100,3),Vector2(15+a*100,3),Color(1.,.96,.73,(1.-j/12.)*sin(a*PI)),2.)
		if not still:
			for i in 8:
				var a:=fposmod(clock*.59+i*.372,1.)
				c.draw_circle(Vector2(18+fposmod(i*41.,89.)+4*sin(i+a*4),97-a*75),1.4,Color(1,.86,.53,.88*sin(PI*a)),true,-1,true)
	if locked:fit(c,LOCK,Rect2(89,8,29,31))
	line(c,Vector2(19,112),Vector2(108,112),EDGE if active else Color("47605b"))
	diamond(c,Vector2(63.5,112),3.6,GOLD if active else Color("739086"))
	words(c,"움집" if k=="hut" else BuildingWorkflow.building_name(k),Vector2(4,137),119,19,GOLD if active else IVORY,TITLE)
	if active:
		for d in [-1.,1.]:diamond(c,Vector2(63.5+d*54.,76),3.,GOLD)

func paint_detail()->void:
	var c:=detail
	var k:=selected
	if not prices.has(k):return
	if k!="hut" or app.world.local_buildings():
		panel(c,Rect2(0,0,280,420),Color("092224"),EDGE,12,1)
		var tint:Color=Color("fcbd68") if k in ["farm","hearth","wood_store"] else Color("84ccbf")
		for j in 16:c.draw_circle(Vector2(140,112),108.-j*5,Color(tint,.038),true,-1,true)
		c.draw_set_transform(Vector2(140,181),0,Vector2(1,.22))
		for j in 10:c.draw_circle(Vector2.ZERO,92.-j*6,Color(0,0,0,.11),true,-1,true)
		c.draw_set_transform(Vector2.ZERO)
		fit(c,art(k),Rect2(38,24,204,176))
	for dx:float in [-1.,1.]:
		for dy:float in [-1.,1.]:
			ornament(c,Vector2(140+dx*133,210+dy*203),Vector2(-dx,-dy))
	var title:="움집" if k=="hut" else BuildingWorkflow.building_name(k)
	words(c,title,Vector2(15,252),250,33,IVORY,TITLE)
	words(c,CAPTIONS[k],Vector2(10,281),260,16,GOLD)
	for i in 2:
		var key:String=["wood","stone"][i]
		var x:=49.+99.*i
		panel(c,Rect2(x,296,84,38),Color("110f0fc4"),Color("795636"),12)
		fit(c,DemoArt.icon(key),Rect2(x+9,301,28,28))
		words(c,str(prices[k].get(key,0)),Vector2(x+38,322),42,18,IVORY if app.model.state.get(key,0)>=prices[k].get(key,0) else Color("ff9b83"))
	var reason:String=reasons[k]
	if not reason.is_empty():
		panel(c,Rect2(14,350,252,54),Color("081a1dde"),Color("99784e"),10)
		if locks[k]:fit(c,LOCK,Rect2(21,363,23,27))
		words(c,reason,Vector2(46 if locks[k] else 20,383),209 if locks[k] else 240,15,IVORY)
	if k==guide_kind and action.visible:
		panel(c,action.get_rect().grow(4),Color.TRANSPARENT,Color(1.,.85,.37,.88 if still else .68+.31*sin(clock*4.)),12,3)
	if not still and k=="hut":
		for j in 10:
			var t:=fposmod(clock*.52+j*.37,1.)
			var pt:=Vector2(140.+sin(4.36*j+clock*.44)*105.,217.-t*(45.+j%4*17.))
			c.draw_circle(pt,1.5+float(j%3)*.43,Color(1.,.85,.43,.95*sin(PI*t)),true,-1,true)
func refresh()->void:
	needs_refresh=false
	layout_view=Vector2(app.w,app.h)
	size=layout_view
	shade.size=size
	var factor:=minf((size.x-2.*app.safe.x-22.)/BOOK.x,(size.y-2.*app.safe.y-18.)/BOOK.y)
	content.scale=Vector2.ONE*factor
	content.position=((size-BOOK*factor)*.5).round()
	visible_kinds=[]
	for k:String in KINDS:
		locks[k]=not app.model.building_availability_requirement(k).is_empty()
		var reason:String=app.building_workflow.build_block_reason(k,false)
		if locks[k] and app.model.chief_level()<int(BuildingRules.REQUIRED_HQ.get(k,0)):
			reason="촌장집 Lv.%d에서 해금"%int(BuildingRules.REQUIRED_HQ[k])
		reasons[k]=reason
		prices[k]=app.model.building_cost(k,1)
		var card:DemoButton=entries[k]
		card.visible=selected_filter=="" or (selected_filter=="locked")==locks[k]
		card.accessibility_name=BuildingWorkflow.building_name(k)+" "+reason
		if card.visible:
			var j:=visible_kinds.size()
			card.position=Vector2(5.+140.*(j%4),5.+160.*floorf(j/4.))
			visible_kinds.append(k)
	if not visible_kinds.is_empty() and selected not in visible_kinds:selected=visible_kinds[0]
	picture.visible=not visible_kinds.is_empty() and selected=="hut" and not app.world.local_buildings()
	action.visible=not visible_kinds.is_empty() and reasons[selected].is_empty()
	action.accessibility_name=BuildingWorkflow.building_name(selected)+" 터 고르기"
	detail.visible=not visible_kinds.is_empty()
	content.queue_redraw()
	detail.queue_redraw()
	for card in entries.values():card.queue_redraw()

var guide_kind:=""
func open_for(kind:String)->void:
	show()
	selected_filter=""
	guide_kind=kind if KINDS.has(kind) else ""
	if guide_kind!="":selected=guide_kind
	refresh()

func on_visibility()->void:
	cancel_pointer()
	if app.screen=="play" and is_visible_in_tree()==visible:
		app.popup_sound_revision+=1
		app.audio.cue("construction_open" if visible else "construction_close")
	if visible:
		guide_kind=""
		still=app.reduced_ui_motion()
		selected="hut"
		selected_filter=""
		clock=0.
		hint_until=0.
		refresh()
		play_open()
	else:finish_open()
func toggle_animated()->void:visible=not visible
func play_open()->void:
	finish_open()
	if still:return
	transition=create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	shade.modulate.a=0.
	content.modulate.a=0.
	var y:=content.position.y
	content.position.y+=18.
	transition.tween_property(shade,"modulate:a",1.,.24)
	transition.tween_property(content,"modulate:a",1.,.26)
	transition.tween_property(content,"position:y",y,.32)
	for j in visible_kinds.size():
		var e:Control=entries[visible_kinds[j]]
		e.modulate.a=0.
		e.scale=Vector2.ONE*.9
		transition.tween_property(e,"modulate:a",1.,.24).set_delay(.065+j*.036)
		transition.tween_property(e,"scale",Vector2.ONE,.32).set_delay(.065+j*.036)
	transition.finished.connect(func():transition=null)
func finish_open()->void:
	if transition:transition.kill()
	transition=null
	shade.modulate.a=1.
	content.modulate.a=1.
	for c in entries.values():
		c.modulate.a=1.
		c.scale=Vector2.ONE
func set_filter(id:String)->void:
	finish_open()
	selected_filter=id
	hint_until=0.
	refresh()
	app.audio.cue("select")
func choose(k:String)->void:
	if k==selected and reasons.get(k,"").is_empty():
		select_kind(k)
		return
	selected=k
	app.audio.cue("select")
	hint_until=0.
	refresh()
func contains_point(at:Vector2)->bool:return is_visible_in_tree() and get_global_rect().has_point(at)
func kind_at(at:Vector2)->String:
	for k in visible_kinds:
		if entries[k].get_global_rect().has_point(at):return k
	return ""
func hit(at:Vector2)->String:
	if close_key.get_global_rect().has_point(at):return "close"
	if action.is_visible_in_tree() and action.get_global_rect().has_point(at):return "place"
	for f:String in FILTERS:
		if filters[f].get_global_rect().has_point(at):return "tab_"+f
	if not content.get_global_rect().has_point(at):return "outside"
	return kind_at(at)
func cancel_pointer()->void:
	if entries.has(pressed):entries[pressed].scale=Vector2.ONE
	if is_instance_valid(action):action.scale=Vector2.ONE
	pointer=-2
	pressed=""
	content.queue_redraw()
func handle_input(event:InputEvent)->bool:
	if not is_visible_in_tree():return false
	var id:=-2
	if event is InputEventScreenDrag or event is InputEventMouseMotion:
		if pointer!=-2 and press_at.distance_to(event.position)>12.:cancel_pointer()
		return true
	if event is InputEventScreenTouch:id=event.index
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:id=-1
	if id==-2:return event is InputEventMouse
	if event.pressed and pointer==-2:
		pointer=id
		press_at=event.position
		pressed=hit(press_at)
		content.queue_redraw()
		if not still:
			if entries.has(pressed):entries[pressed].scale=Vector2.ONE*.955
			if pressed=="place":action.scale=Vector2.ONE*.95
	elif not event.pressed and pointer==id:
		var key:=pressed
		var ok:bool=not event.canceled and press_at.distance_to(event.position)<13. and key==hit(event.position)
		cancel_pointer()
		if not ok:return true
		if key in ["close","outside"]:hide()
		elif key=="place":select_kind(selected)
		elif key.begins_with("tab_"):set_filter(key.trim_prefix("tab_"))
		elif entries.has(key):choose(key)
	return true
func _process(delta:float)->void:
	if not visible:return
	if app.world_map_open or app.modal or not app.application_active:hide();return
	if needs_refresh or layout_view!=Vector2(app.w,app.h):refresh()
	clock+=delta
	if clock>=hint_until and hint_until>0.:
		hint_until=0.
		content.queue_redraw()
	if not still:
		picture.material.set_shader_parameter("clock_s",clock)
		glimmer.material.set_shader_parameter("seconds",clock+.42)
		detail.queue_redraw()
		entries[selected].queue_redraw()
func select_kind(kind:String)->void:
	cancel_pointer()
	var reason:String=app.building_workflow.build_block_reason(kind,false)
	if not reason.is_empty():
		if not visible:app.toast(reason)
		else:
			hint=reason
			hint_until=clock+2.4
			refresh()
		return
	if not app.model.building_requirement(kind).is_empty():
		hint="부족한 재료를 마을에서 먼저 모아 주세요."
		hint_until=clock+2.4
		app.build_warning()
		refresh()
		return
	app.cancel_build_preview()
	app.build_kind=kind
	hide()
	app.choosing_plot=true
	app.world.show_candidates=false
	app.world.queue_redraw()
	if kind=="hut" and app.model.state.get("guided_intro",false) and FirstQuests.current(app.model.state)==3:
		app.tutorial.suggest_home()
	else:app.toast("%s을 지을 위치를 눌러 주세요"%BuildingWorkflow.building_name(kind))
func select_hut()->void:select_kind("hut")
func select_outpost()->void:select_kind("outpost")


# Slots from I10000 1295:229. Clip source atlases without modifying approved images.
static func image_slot(parent:Control,file:String,at:Vector2,dimensions:Vector2,relative:Rect2=Rect2(0,0,1,1))->void:
	var clip:=Control.new();clip.position=at;clip.size=dimensions;clip.clip_contents=true;clip.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(clip)
	var image:=TextureRect.new();image.texture=load("res://assets/ui/construction-side-v006/"+file+".png");image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.position=relative.position*dimensions;image.size=relative.size*dimensions;image.mouse_filter=Control.MOUSE_FILTER_IGNORE;clip.add_child(image)
static func install_side_art(button:DemoButton,kind:String)->void:
	button.set_meta("integrated_art",true) # This composition owns its disabled contrast.
	for state in ["normal","hover","pressed","disabled","focus"]:button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var composition:=Control.new();composition.name="Composition";composition.size=Vector2(180,200);composition.scale=TILE_SIZE/Vector2(180,200);composition.mouse_filter=Control.MOUSE_FILTER_IGNORE;button.add_child(composition)
	var pedestal:=TextureRect.new();pedestal.texture=preload("res://assets/ui/brush/action-stone-base@2x.png");pedestal.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pedestal.position=Vector2(0,82);pedestal.size=Vector2(180,118);pedestal.mouse_filter=Control.MOUSE_FILTER_IGNORE;composition.add_child(pedestal)
	var art:=Control.new();art.name="Artwork";art.mouse_filter=Control.MOUSE_FILTER_IGNORE;composition.add_child(art)
	art.scale=Vector2.ONE*ART_SCALE;art.position=Vector2(9,-23)
	match kind:
		"farm","hearth","wood_store","shrine","stone_store":
			var icon:=TextureRect.new()
			# Opaque bounds measured from the approved menu PNGs.
			const ICON_BOUNDS := {
				"farm": Rect2(67,25,1167,1200), "hearth": Rect2(0,17,1270,1208),
				"wood_store": Rect2(0,15,1284,1210), "shrine": Rect2(0,17,1300,1182),
				"stone_store": Rect2(0,20,1294,1179)
			}
			icon.texture=MENU_ICONS[kind] if kind=="shrine" else IntegratedMenuArt.trimmed(MENU_ICONS[kind],ICON_BOUNDS[kind])
			icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			var native:=icon.texture.get_size()
			var slot_scale:=composition.scale*art.scale
			var fit:=Vector2(156,131)*slot_scale
			icon.size=native*minf(fit.x/native.x,fit.y/native.y)/slot_scale
			icon.position=Vector2((180-icon.size.x)*.5,155-icon.size.y+6.0/slot_scale.y)
			icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
			art.add_child(icon)
		"outpost":image_slot(art,kind,Vector2(15,33),Vector2(150,150))
		"training":image_slot(art,kind,Vector2(30.18,37.5),Vector2(119.64,137.5),Rect2(-.1084,-.3522,5.2337,1.5178))
		"hut":image_slot(art,kind,Vector2(16.13,48.7),Vector2(143.75,124.301),Rect2(-.25,-.966,6.3882,2.4626))
	var label:=Label.new();label.name="MenuLabel";label.text={"hut":"움집","farm":"농장","training":"훈련소","hearth":"화덕","shrine":"신당","outpost":"초소","stone_store":"채석장","wood_store":"제재소"}[kind];label.theme=DemoArt.theme();label.add_theme_font_size_override("font_size",27);label.add_theme_color_override("font_color",Color("fff2cf"));label.position=Vector2(6.666,137);label.size=Vector2(166.667,45);label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;label.mouse_filter=Control.MOUSE_FILTER_IGNORE;composition.add_child(label)
	var locked:=TextureRect.new();locked.name="Locked";locked.texture=IntegratedMenuArt.lock_icon();locked.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;locked.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;locked.position=Vector2(4,137);locked.size=Vector2.ONE*48;locked.modulate.a=.85;locked.mouse_filter=Control.MOUSE_FILTER_IGNORE;composition.add_child(locked)
	button.enable_art_feedback()
