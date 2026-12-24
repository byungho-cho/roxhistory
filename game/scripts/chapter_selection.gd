class_name ChapterSelection
extends Control

const CARD := preload("res://scripts/era_card.gd")
const ATLAS := preload("res://assets/figma/3eebe.png")
var app:Node
var cards:Array[Button]=[]
var fireside:AudioStreamPlayer
var age:=0.0
var title_y:float
var heading:Label

func _init(owner_app:Node)->void:
	app=owner_app

func open()->void:
	name="EraGallery"
	size=Vector2(app.w,app.h)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	app.stage.add_child(self)
	var safe:Vector2=app.safe
	var room:=size-safe*2
	var vertical:=room.x<room.y*.95
	var gap:=clampf(room.x*.021,12,24)
	var tile:=Vector2.ZERO
	if vertical:
		tile=Vector2(room.x-12,minf(235,(room.y-102)/3))
	else:
		tile.y=minf(room.y-86,490)
		tile.x=minf((room.x-2*gap-16)/3.0,tile.y*.716)
		tile.y=minf(tile.y,tile.x*1.60)
	tile=tile.floor()
	var spread:=Vector2(0,tile.y+gap) if vertical else Vector2(tile.x+gap,0)
	var start:=((size-tile-2*spread)*.5+Vector2(0,31)).round()
	title_y=roundf((safe.y+start.y)*.5-3)
	heading=FigmaArt.text(self,"역사의 길을 따라",Rect2(0,title_y-22,size.x,48),33,FigmaArt.TITLE,Color("fff1cc"))
	heading.add_theme_color_override("font_shadow_color",Color("0e100efa"))
	heading.add_theme_constant_override("shadow_offset_y",3)
	heading.add_theme_constant_override("outline_size",5)
	heading.add_theme_color_override("font_outline_color",Color("231810ee"))
	for i in 3:
		var card:=CARD.new()
		card.name="Chapter%d"%(i+1)
		card.position=start+i*spread
		card.size=tile
		add_child(card)
		card.setup(app,i,vertical)
		cards.push_back(card)
		if i==0:card.pressed.connect(begin)
		else:card.pressed.connect(inspect_era.bind("",i))
	app.back_button(func():app.show_screen("title"))
	fireside=AudioStreamPlayer.new()
	fireside.stream=app.audio.site_fire.stream
	fireside.bus=&"Environment"
	fireside.volume_db=-55
	add_child(fireside)
	if not is_instance_valid(app.intro_cloud):app.audio.cue("folio_open")

func _process(delta:float)->void:
	age+=delta
	if app.audio.enabled and app.application_active and not is_instance_valid(app.era_view):
		if not fireside.playing:fireside.play()
		fireside.volume_db=lerpf(-55,-28,smoothstep(.05,.9,age))
	elif fireside.playing:fireside.stop()

func _draw()->void:
	var frame:=Rect2(Vector2.ZERO,size)
	var field:=ATLAS.get_size()
	var crop:=size/maxf(size.x/field.x,size.y/field.y)
	draw_texture_rect_region(ATLAS,frame,Rect2((field-crop)*.5,crop))
	draw_rect(frame,Color("071922bb"))
	var quad:=PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)])
	draw_polygon(quad,PackedColorArray([Color("061322a5"),Color("061322a5"),Color("02101805"),Color("02101805")]))
	for sign_x in [-1,1]:
		var edge:=Vector2(size.x*.5+sign_x*142,title_y)
		var d:=Vector2(float(sign_x),0)
		var y:=Vector2(0,1)
		var gold:=Color("efc979")
		draw_colored_polygon(PackedVector2Array([edge-6*d,edge-4*y,edge+6*d,edge+4*y]),gold)
		draw_colored_polygon(PackedVector2Array([edge+10*d,edge+14*d-1.1*y,edge+minf(136,size.x*.5-205)*d,edge+14*d+1.1*y]),gold)
		draw_line(edge+12*d+4*y,edge+41*d+4*y,Color("efc97994"),1,true)

func inspect_era(_reason:String,index:int)->void:
	if app.screen!="chapter":return
	for c in cards:c.reveal(c==cards[index])
	app.audio.cue("folio_shift")
	app.show_era("atlas",index)

func begin()->void:
	if app.screen!="chapter" or app.modal:return
	if not app.settings.get_value("era253","opening",false):
		await app.show_clips(["prelude","humans"])
		app.settings.set_value("era253","opening",true)
		app.settings.save(app.prefs_path)
	var source:Vector2=cards[0].position+cards[0].hearth()
	app.show_screen("region")
	if is_instance_valid(app.region_selection.opening):
		preload("res://scripts/era_ember.gd").new().start(source,app.region_selection)
	app.audio.cue("map_open")
