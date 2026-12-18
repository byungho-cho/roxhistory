extends Control
## One shared bag for the village, hero growth and battle preparation.
const V=preload("res://scripts/village_ui.gd")
const Craft=preload("res://scripts/craft_rules.gd")
const Forge=preload("res://scripts/forge_rules.gd")
const ART="res://assets/ui/craft173/"
const LAND=preload("res://assets/ui/d0031/bag.png")
const SATCHEL=preload("res://assets/ui/hunt-prep-02e/bag.png")
const ITEMS=[["wood","목재"],["stone","석재"],["grain","곡식"],["meat","고기"]]
const CATS=["전체","자원","유물","광석","보석"]
const COLORS=["b9d6b8","b9d6b8","dab37b","81cdd9","c8b8fb"]
const HEROES={"han":"한결","uram":"우람","saebom":"새봄","gahui":"가희","bau":"바우"}
const DESIGN=Vector2(1240,668)
const STEP=153.
const PAD=12
const DEFAULT_CAPACITY=64
var app:Node
var layout:Panel
var close_button:DemoButton
var grid:Control
var viewport:Control
var rail:Panel
var thumb:Panel
var count:Label
var meter:Panel
var tabs:Array=[]
var info:Control
var item_info:Control
var items:Array=[]
var showing:Array=[]
var category:=0
var chosen:=""
var offset:=0.
var max_offset:=0.
var pointer:=-2
var origin:=Vector2.ZERO
var initial_y:=0.
var dragging:=false
var scrolling_rail:=false
var capacity:=64
var entry:=0.
var slot_by_id:Dictionary={}
var labels:Dictionary={}
var art_cache:Dictionary={}
var appear:Tween
var tracker:Control
var tab_motion:Tween
var grid_motion:Tween
var guide_areas:Dictionary={}

class Deck extends Node2D:
	var t:=0.
	var tint:Color
	func _draw():
		var rim:=Color("f4d499")
		for i in 8:
			draw_circle(Vector2.ZERO,103.+i*3.,Color(tint,.024),true,-1,true)
		draw_circle(Vector2.ZERO,105,Color("101e22c5"),true,-1,true)
		draw_arc(Vector2.ZERO,106,0.,TAU,144,Color("f3ce84cf"),1.9,true)
		draw_arc(Vector2.ZERO,99,0.,TAU,144,Color("ebc38169"),1.0,true)
		for n in 12:
			draw_circle(Vector2.ZERO,95.-7.*n,Color(tint,.018),true,-1,true)
		for n in 4:
			var dir:=Vector2.RIGHT.rotated(n*PI*.5)
			var pt:=dir*106.
			var side:=Vector2(-dir.y,dir.x)
			draw_colored_polygon(PackedVector2Array([pt+dir*6,pt+side*4,pt-dir*6,pt-side*4]),rim)
		for n in 10:
			var k:=fposmod(.077*t+n*.716,1.)
			var pt:=Vector2(cos(n*7.3)*124.+sin(n+t*.68)*8.,99.-205.*k)
			var a:=sin(PI*k)*(.65+.3*sin(t*2.+n))
			draw_circle(pt,6.,Color(1.,.80,.42,.10*a),true,-1,true)
			draw_circle(pt,1.7,Color(1.,.93,.67,a),true,-1,true)
	func _process(delta):
		t+=delta
		queue_redraw()

class Accent extends Node2D:
	var r:=4.
	func _draw():
		draw_colored_polygon(PackedVector2Array([Vector2(0,-r),Vector2(r,0),Vector2(0,r),Vector2(-r,0)]),Color("ffdc92"))

func _init(owner_app:Node):
	app=owner_app

func put(parent:Control,node:Control,rect:Rect2)->void:
	node.mouse_filter=MOUSE_FILTER_IGNORE
	node.position=rect.position
	node.size=rect.size
	parent.add_child(node)

func box(parent:Control,rect:Rect2,fill:Color,border:=Color.TRANSPARENT,r:=10)->Panel:
	var p:=Panel.new()
	p.add_theme_stylebox_override("panel",V.plate(fill,border,r))
	put(parent,p,rect)
	return p

func label(parent:Control,t:String,r:Rect2,px:int,c:Color,align:=HORIZONTAL_ALIGNMENT_LEFT)->Label:
	var l:=V.label_on(parent,t,r,px,c)
	l.horizontal_alignment=align
	return l

func line(parent:Control,rect:Rect2,color:=Color("d4b16b65")):
	QuestRewards.rule(parent,rect).color=color

func jewel(parent:Control,at:Vector2,r:=4.):
	var dot:=Accent.new()
	dot.position=at
	dot.r=r
	parent.add_child(dot)

func _ready():
	name="BagPanel"
	mouse_filter=MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var scenery:TextureRect=app.picture(self,LAND,Rect2())
	scenery.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scenery.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade:=ColorRect.new()
	shade.color=Color("060f13a4")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shade.gui_input.connect(outside)
	layout=Panel.new()
	layout.size=DESIGN
	layout.mouse_filter=MOUSE_FILTER_STOP
	layout.pivot_offset=DESIGN*.5
	add_child(layout)
	V.frame(layout,0,true)
	app.picture(layout,SATCHEL,Rect2(33,12,68,72))
	label(layout,"가방",Rect2(114,13,165,68),38,V.IVORY)
	label(layout,"사용한 칸",Rect2(721,24,109,46),21,V.MUTED)
	box(layout,Rect2(832,42,182,11),Color("0c1a1b"),Color("455751"),6)
	meter=box(layout,Rect2(834,44,0,7),V.GOLD,Color.TRANSPARENT,4)
	count=label(layout,"",Rect2(1043,23,144,46),25,V.IVORY,HORIZONTAL_ALIGNMENT_LEFT)
	line(layout,Rect2(32,93,1176,1.5))
	viewport=Control.new()
	put(layout,viewport,Rect2(35,181,748,STEP*3-PAD))
	viewport.clip_contents=true
	grid=Control.new()
	put(viewport,grid,Rect2(0,0,748,448))
	rail=box(layout,Rect2(794,184,6,441),Color("091719"),Color.TRANSPARENT,3)
	thumb=box(layout,Rect2(794,184,6,128),Color("c4a774"),Color.TRANSPARENT,3)
	for i in CATS.size():
		var b:=QuestRewards.art_button(app,layout,"BagTab%d"%i,Rect2(35+150*i,99,144,65),select_tab.bind(i))
		b.accessibility_name=CATS[i]
		b.text=CATS[i]
		b.add_theme_font_override("font",VillageHudArt.font())
		b.add_theme_font_size_override("font_size",24)
		tabs.append(b)
	line(layout,Rect2(35,161,745,1),Color("809a8a55"))
	tracker=Control.new()
	put(layout,tracker,Rect2(35,160,144,3))
	line(tracker,Rect2(4,0,136,2),Color("f5cd80"))
	jewel(tracker,Vector2(72,1),5.)
	info=Control.new()
	put(layout,info,Rect2(819,116,386,512))
	close_button=QuestRewards.art_button(app,layout,"BagClose",Rect2(0,0,64,64),app.close_modal)
	fit()
	V.corner(layout,close_button)
	resized.connect(fit)
	app.model.changed.connect(update_amounts)
	update_amounts()
	if not app.reduced_ui_motion():
		layout.modulate.a=.0
		var tween:=create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_method(slide,20.,0.,.26)
		tween.tween_property(layout,"modulate:a",1.,.2)

func slide(y:float):
	entry=y
	fit()

func fit():
	var free:=size-Vector2(app.safe)*2.-Vector2(54,54)
	var k:=maxf(.1,minf(free.x/DESIGN.x,free.y/DESIGN.y)*.965)
	layout.scale=Vector2.ONE*k
	layout.position=(size-DESIGN)*.5+Vector2(0,entry*k)
	if is_instance_valid(close_button) and close_button.get_parent() is Node2D:
		var target:=maxf(64.,48./k)
		close_button.custom_minimum_size=Vector2.ONE*target
		close_button.size=Vector2.ONE*target
		close_button.position=-close_button.size*.5
		close_button.pivot_offset=close_button.size*.5

func outside(e:InputEvent):
	if not app.modal or not is_instance_valid(app.overlay) or not app.overlay.is_ancestor_of(self):return
	if (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)) and e.pressed and pointer==-2:
		app.close_modal()

# Use the original item art first. These small engravings cover only missing relics.
const MOTIFS={
	"relic-pottery":'<path fill="url(#clay)" d="M17 20Q16 67 41 90Q50 98 59 90Q84 67 83 20Z"/><path fill="#6c2813" d="M19 26Q50 39 81 26L80 38Q50 52 20 38ZM26 57Q50 68 74 57L70 65Q50 76 30 65Z"/><path fill="none" stroke="#ffe398" stroke-width="1.8" d="M20 30l5 7 5-5 6 9 7-6 7 8 7-8 7 6 6-9 5 5 5-7M26 44l4 12 6-7 6 11 8-9 8 9 6-11 6 7 4-12M38 70l12 14 12-14"/><ellipse cx="50" cy="20" rx="34" ry="11" fill="#eaae67"/><ellipse cx="50" cy="19" rx="28" ry="7" fill="#411e1a"/><path stroke="#ffdaa1" d="M22 25Q41 34 66 29M22 40L26 51M30 65L36 75" fill="none"/>',
	"relic-spindle":'<g transform="rotate(30 50 50)"><rect x="46" y="4" width="8" height="92" rx="4" fill="url(#clay)"/><path d="M34 55L42 23L58 23L66 55Z" fill="url(#ivory)"/><path d="M40 30l20 4-21 3 23 6-26 3 28 5" fill="none" stroke="#955937" stroke-width="2"/><path d="M16 59V68Q18 87 50 87T84 68V59Z" fill="url(#slate)"/><ellipse cx="50" cy="59" rx="34" ry="17" fill="url(#clay)"/><ellipse cx="50" cy="59" rx="27" ry="12" fill="none" stroke="#ffd699"/><ellipse cx="50" cy="58" rx="14" ry="7" fill="#733015"/><path d="M35 53L35 58Q50 66 65 58L65 53" fill="url(#ivory)" stroke="none"/></g>',
	"relic-needle":'<path d="M13 37C6 14 42 10 40 37S65 77 78 64S65 42 50 72Q38 94 21 89" stroke="#51240f" stroke-width="6" fill="none"/><path d="M13 37C6 14 42 10 40 37S65 77 78 64S65 42 50 72Q38 94 21 89" stroke="#e69445" stroke-width="4" fill="none"/><path d="M10 91L69 14Q81 1 90 11Q98 20 84 31Z" fill="url(#ivory)"/><path d="M21 79L74 17" fill="none" stroke="#fff4c9" stroke-width="2"/><path stroke="#522514" stroke-width="6" d="M74 27L83 17"/><path d="M80 19Q67 3 56 16T30 20" stroke="#f3a656" stroke-width="4" fill="none"/>',
	"relic-mill":'<path d="M6 61L15 44 70 28 94 51 91 67 38 89 9 77Z" fill="url(#slate)"/><path d="M6 61L13 46 66 27 81 32 94 51 85 58 33 76 16 71Z" fill="url(#sand)"/><path d="M33 76L38 89 91 67 94 51 85 58Z" fill="url(#granite)"/><ellipse transform="rotate(-17 50 51)" cx="50" cy="51" rx="34" ry="13" fill="url(#granite)"/><path d="M30 26L36 16 48 14 72 47 71 55 58 60 51 57Z" fill="url(#slate)"/><path fill="#aec4cf" d="M34 26L39 20 59 49 54 52Z"/><ellipse cx="62" cy="53" rx="10" ry="7" fill="#6e777d"/>',
	"relic-burin":'<path d="M13 73L20 53 42 37 48 28 69 25 88 6 82 31 73 38 71 53 52 76 27 92 15 86Z" fill="url(#slate)"/><path d="M21 55L48 29 68 25 88 6 62 39 41 47 13 74Z" fill="#c2dfed"/><path d="M27 91L54 54 62 39 81 30 72 39 70 52 49 77Z" fill="url(#flint)"/><path d="M15 79L42 48 59 43 35 62 27 82Z" fill="url(#flint)"/><path d="M27 81L36 61 56 43M50 75L60 54 69 47M17 69L40 48M44 38L64 30" stroke="#afd6e6" stroke-width="2" fill="none"/>',
}
const DYES={
	"flint":["#adcfef","#6689a7","#283654"],
	"granite":["#a79179","#775744","#4a362d"],
	"clay":["#f5b765","#cb692e","#71311d"],
	"slate":["#e3ebed","#7a90a5","#303b54"],
	"ivory":["#ffffdc","#f7d696","#ae7742"],
	"sand":["#f9dfaf","#ceb291","#986445"],
}
func engraving(key:String)->Texture2D:
	if MOTIFS.has(key):
		var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 100 100"><defs>'
		for dye in DYES:
			var colors:Array=DYES[dye]
			svg+='<linearGradient id="%s" x1="0" y1="0" x2="90%%" y2="65%%"><stop stop-color="%s"/><stop offset=".47" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>'%[dye,colors[0],colors[1],colors[2]]
		svg+='</defs><g stroke="#352334" stroke-width="1.25" stroke-linejoin="round" stroke-linecap="round">'+str(MOTIFS[key])+'</g></svg>'
		var image:=Image.new()
		if image.load_svg_from_string(svg)==OK:
			image.fix_alpha_edges()
			image.generate_mipmaps()
			return ImageTexture.create_from_image(image)
	return preload("res://assets/ui/s40800-relic-codex/book.png")

func sprite(key:String)->Texture2D:
	if art_cache.has(key):return art_cache[key]
	var tex:Texture2D
	if key in ["wood","stone","meat"]:tex=DemoArt.icon(key)
	elif key=="grain":tex=PlayChrome.CORN_ICON
	else:
		var path:=ART+key+".png"
		if key=="relic-scraper":path="res://assets/ui/s40800-relic-codex/scraper.png"
		tex=load(path) if ResourceLoader.exists(path) else engraving(key)
	art_cache[key]=tex
	return tex

func number(n:int)->String:
	var s:=str(n)
	var p:=s.length()-3
	while p>0:
		s=s.insert(p,",")
		p-=3
	return s

func update_amounts():
	var next:=[]
	var state:Dictionary=app.model.state
	for row in ITEMS:
		next.append([row[0],row[1],int(state.get(row[0],state.get("tokens",0) if row[0]=="grain" else 0)),1])
	var extra:=Craft.inventory(state)
	for g in ["relic","ore","gem"]:
		var ids:Array=Craft.KEYS.relics if g=="relic" else Forge.GEMS
		for id in ids:
			for row in extra:
				if row[0]==g+"-"+id:next.append([row[0],row[1],row[2],["","","relic","ore","gem"].find(g)])
	if items==next:return
	var same:=items.size()==next.size()
	if same:
		for i in next.size():
			if next[i][0]!=items[i][0]:same=false;break
	items=next
	capacity=maxi(items.size(),int(ProjectSettings.get_setting("roxhistory/inventory/capacity",DEFAULT_CAPACITY)))
	count.text="%d / %d"%[items.size(),capacity]
	meter.size.x=minf(178.,178.*items.size()/capacity)
	if not same:
		rebuild()
	else:
		for item in items:
			if labels.has(item[0]):update_qty(item)
			if item[0]==chosen:detail_qty(item)

func select_tab(i:int):
	if i==category:return
	category=i
	chosen=""
	offset=0
	rebuild()

func rebuild():
	pointer=-2
	app.clear_children(grid)
	showing.clear()
	slot_by_id.clear()
	guide_areas.clear()
	labels.clear()
	for item in items:
		if category==0 or category==item[3]:showing.append(item)
	for i in tabs.size():
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
			tabs[i].add_theme_color_override(state,V.GOLD if category==i else V.MUTED)
		tabs[i].set_meta("active",category==i)
	var goal:=35.+150.*category
	if is_instance_valid(tab_motion):tab_motion.kill()
	if not app.reduced_ui_motion() and tracker.position.x!=goal:
		tab_motion=tracker.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tab_motion.tween_property(tracker,"position:x",goal,.19)
	else:tracker.position.x=goal
	var compact:=showing.size()<=5
	var spread:=not compact and showing.size()<=10
	var cols:=maxi(4,showing.size()) if compact else (ceili(showing.size()/2.) if spread else 5)
	var width:=float(748-PAD*(cols-1))/cols
	var height:=186. if compact else (floorf((viewport.size.y-PAD)/2.) if spread else STEP-PAD)
	var row_count:=ceili(showing.size()/float(cols))
	grid.size.y=maxf(viewport.size.y,row_count*(height+PAD)-PAD)
	max_offset=maxf(0.,grid.size.y-viewport.size.y)
	thumb.visible=max_offset>0.
	rail.visible=thumb.visible
	thumb.size.y=rail.size.y*viewport.size.y/grid.size.y
	var match_id:=false
	for idx in showing.size():
		var item:Array=showing[idx]
		var slot:=box(grid,Rect2((idx%cols)*(width+PAD),floori(idx/float(cols))*(height+PAD),width,height),V.TILE)
		slot.name="BagSlot%d"%(items.find(item)+1)
		slot_by_id[item[0]]=slot
		if item[0]==chosen:match_id=true
		var px:=20 if width>150 else 17
		if str(item[1]).length()>=7:px-=2
		label(slot,item[1],Rect2(3,5,width-6,32),px,Color("eee8d2"),HORIZONTAL_ALIGNMENT_CENTER)
		var side:=108. if compact else (122. if spread else 78.)
		var icon:TextureRect=app.picture(slot,sprite(item[0]),Rect2((width-side)*.5,(height-side)*.5-1,side,side))
		icon.name="Art"
		labels[item[0]]=label(slot,"",Rect2(4,height-38,width-8,34),22,V.IVORY,HORIZONTAL_ALIGNMENT_CENTER)
		update_qty(item)
	if not match_id:chosen=showing.front()[0] if not showing.is_empty() else ""
	for key in slot_by_id:paint(key)
	if compact:guide()
	scroll_to(offset)
	detail()
	if not app.reduced_ui_motion():
		if is_instance_valid(grid_motion):grid_motion.kill()
		grid.modulate.a=.38
		grid_motion=grid.create_tween()
		grid_motion.tween_property(grid,"modulate:a",1.,.16)

func update_qty(item:Array):
	var id:String=item[0]
	var l:Label=labels[id]
	var n:int=item[2]
	var value:=number(n)
	l.text=value
	l.add_theme_font_size_override("font_size",22 if value.length()<=9 else 17 if value.length()<=13 else 13)
	l.add_theme_color_override("font_color",V.IVORY if n>0 else Color("a5b6ad"))
	var slot:Panel=slot_by_id[id]
	slot.accessibility_name="%s %s개"%[item[1],value]
	slot.get_node("Art").modulate.a=1. if n>0 else .52

func paint(key:String):
	var selected:=key==chosen
	var plate:=V.plate(Color("38443a") if selected else Color("203635"),Color("f4c779") if selected else Color("415954"),11)
	if selected:plate.set_border_width_all(2)
	slot_by_id[key].add_theme_stylebox_override("panel",plate)

func guide():
	var none:=showing.is_empty()
	var y:=182 if none else 218
	if none:
		label(grid,["","","아직 모은 유물이 없어요","아직 모은 광석이 없어요","아직 모은 보석이 없어요"][category],Rect2(0,30,748,45),27,V.IVORY,HORIZONTAL_ALIGNMENT_CENTER)
		label(grid,["","","사냥터에서 첫 승리 보상을 확인해 보세요.","유물 분해로 광석을 얻을 수 있어요.","광석을 모아 공방에서 보석으로 가공하세요."][category],Rect2(0,87,748,40),21,V.MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	line(grid,Rect2(3,y+17,268,1))
	line(grid,Rect2(477,y+17,268,1))
	for x in [272,476]:jewel(grid,Vector2(x,y+17))
	label(grid,"공방의 재료",Rect2(276,y-5,196,43),22,V.GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	for j in 3:
		var x:=134.+j*240.
		guide_areas[j+2]=Rect2(x-100,y+42,200,160)
		var picture_key:String=["relic-handaxe","ore-blue","gem-blue"][j]
		app.picture(grid,sprite(picture_key),Rect2(x-46,y+53,92,92))
		label(grid,["유물 분해","보석 가공","장비 강화"][j],Rect2(x-112,y+153,224,40),21,V.IVORY,HORIZONTAL_ALIGNMENT_CENTER)
		if j<2:
			line(grid,Rect2(x+74,y+99,87,1))
			jewel(grid,Vector2(x+119,y+99),4.)

func detail_qty(item:Array):
	if not is_instance_valid(item_info):return
	var qty:Label=item_info.get_node("Qty")
	var n:=number(item[2])
	qty.text=n
	qty.add_theme_font_size_override("font_size",24 if n.length()<13 else 18)

func detail():
	if is_instance_valid(appear):appear.kill()
	app.clear_children(info)
	item_info=box(info,Rect2(0,0,386,512),Color("0f201f"),Color("9c865e"),14)
	var card:=item_info
	var image:=box(card,Rect2(2,2,382,505),Color("0f201f"),Color.TRANSPARENT,12)
	image.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
	var art:TextureRect=app.picture(image,LAND,Rect2(-278,0,660,371))
	art.stretch_mode=TextureRect.STRETCH_SCALE
	var grad:=Gradient.new()
	grad.offsets=PackedFloat32Array([0.,.42,.79,.95])
	grad.colors=PackedColorArray([Color("1125275e"),Color("10212166"),Color("0f201ff8"),Color("0f201f")])
	var tex:=GradientTexture2D.new()
	tex.gradient=grad
	tex.fill_to=Vector2(0,1)
	var fade:TextureRect=app.picture(image,tex,Rect2(0,0,382,380))
	fade.stretch_mode=TextureRect.STRETCH_SCALE
	var r:Array=[]
	for row in showing:
		if row[0]==chosen:r=row;break
	var empty:=r.is_empty()
	var key:=chosen
	var section:int=category if empty else r[3]
	var stage:=Deck.new()
	stage.position=Vector2(193,132)
	stage.tint=Color(COLORS[section])
	card.add_child(stage)
	stage.set_process(not app.reduced_ui_motion())
	var shape:Texture2D=SATCHEL if empty else sprite(key)
	var icon:TextureRect=app.picture(card,shape,Rect2(111,50,164,164))
	if not app.reduced_ui_motion():
		icon.pivot_offset=icon.size*.5
		appear=icon.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		icon.scale=Vector2.ONE*.89
		appear.tween_property(icon,"scale",Vector2.ONE,.21)
		icon.modulate.a=.38
		appear.tween_property(icon,"modulate:a",1.,.15)
	label(card,CATS[section],Rect2(0,243,386,37),20,V.GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	label(card,"보유 수량  0" if empty else r[1],Rect2(0,279,386,51),33,V.IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	line(card,Rect2(25,345,336,1))
	jewel(card,Vector2(193,345),4.)
	if empty:
		label(card,"획득하면 여기에 표시돼요.",Rect2(10,378,366,54),20,V.MUTED,HORIZONTAL_ALIGNMENT_CENTER)
		return
	label(card,"보유 수량",Rect2(26,360,124,40),21,V.MUTED)
	var qty:=label(card,"",Rect2(139,359,221,42),24,V.IVORY,HORIZONTAL_ALIGNMENT_RIGHT)
	qty.name="Qty"
	detail_qty(r)
	var lines:=description(key)
	var desc:=label(card,lines,Rect2(25,415,342,77),21,Color("d3dfd8"))
	desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_constant_override("line_spacing",3)

func description(key:String)->String:
	match key:
		"wood":return "나무를 베어 얻어요.\n건설과 업그레이드에 써요."
		"stone":return "바위를 캐서 얻어요.\n건설과 업그레이드에 써요."
		"grain":return "농장에서 생산해요.\n자동사냥을 시작할 때 써요."
		"meat":return "사냥으로 얻어요.\n영웅의 레벨을 올릴 때 써요."
	var id:=key.get_slice("-",1)
	if key.begins_with("ore-"):
		return "같은 광석 5개를 가공하면\n%s 보석 1개를 얻어요."%Craft.LABEL[id]
	if key.begins_with("gem-"):
		for hero in Forge.COLORS:
			if Forge.COLORS[hero]==id:return "%s의 장비를 강화할 때\n한 번에 %d개씩 사용해요."%[HEROES[hero],Forge.COST]
		return "광석을 가공해 얻은 보석이에요."
	if Craft.COLORS.has(id):return "공방에서 분해하면\n%s 광석을 얻을 수 있어요."%Craft.LABEL[Craft.COLORS[id]]
	return "사냥터에서 발견한 유물이에요."

func scroll_to(y:float):
	offset=clampf(y,0.,max_offset)
	grid.position.y=-offset
	if max_offset>0:thumb.position.y=rail.position.y+(rail.size.y-thumb.size.y)*offset/max_offset

func _input(e:InputEvent):
	if not is_visible_in_tree() or not app.modal or not is_instance_valid(app.overlay) or not app.overlay.is_ancestor_of(self):return
	var touch:=e is InputEventScreenTouch
	var mouse:=e is InputEventMouseButton
	var move:=e is InputEventScreenDrag or e is InputEventMouseMotion
	if not touch and not mouse and not move:return
	var at:Vector2=e.position
	if mouse and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if e.pressed and viewport.get_global_rect().has_point(at):
			scroll_to(offset+(STEP if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -STEP))
			get_viewport().set_input_as_handled()
		return
	if mouse and e.button_index!=MOUSE_BUTTON_LEFT:return
	var id:int=e.index if touch or e is InputEventScreenDrag else -1
	if move:
		if pointer!=id:return
		dragging=dragging or absf(at.y-origin.y)>6.
		if dragging:
			var dist:float=(at.y-origin.y)/layout.scale.y
			if scrolling_rail:scroll_to(initial_y+dist*max_offset/maxf(1.,rail.size.y-thumb.size.y))
			else:scroll_to(initial_y-dist)
	elif e.pressed:
		if pointer!=-2:return
		scrolling_rail=rail.visible and rail.get_global_rect().grow(9.*layout.scale.x).has_point(at)
		if not scrolling_rail and not viewport.get_global_rect().has_point(at):return
		pointer=id
		origin=at
		initial_y=offset
		dragging=false
	elif pointer==id:
		pointer=-2
		if not scrolling_rail and not dragging and at.distance_to(origin)<=6. and (not touch or not e.canceled):
			pick(at)
	else:return
	get_viewport().set_input_as_handled()

func pick(at:Vector2):
	if not viewport.get_global_rect().has_point(at):return
	for i in guide_areas:
		var region:Rect2=guide_areas[i]
		var inverse:=grid.get_global_transform().affine_inverse()
		if region.has_point(inverse*at) and region.has_point(inverse*origin):
			if category!=i:
				select_tab(i)
				app.audio.cue("ui")
			return
	for key in slot_by_id:
		var rect:Rect2=slot_by_id[key].get_global_rect()
		if not rect.has_point(at) or not rect.has_point(origin):continue
		if app.model.debug_resource_refill and key in ["wood","stone","grain","meat"]:
			app.model.debug_fill_resource(key)
		if chosen!=key:
			chosen=key
			for other in slot_by_id:paint(other)
			detail()
			app.audio.cue("ui")
		return