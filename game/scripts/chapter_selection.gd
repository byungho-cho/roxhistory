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
	var reel=preload("res://scripts/reel161.gd").new()
	add_child(reel)
	reel.build(app,size,0,0,func(i):
		if i==0:begin()
		else:inspect_era("",i))
	cards=reel.cards
	title_y=reel.header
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
	cards[index].reveal(true)
	app.audio.cue("folio_shift")
	app.show_era("atlas",index)

func begin()->void:
	if app.screen!="chapter" or app.modal:return
	if not app.settings.get_value("era253","opening",false):
		var intro=preload("res://scripts/era253.gd").new()
		intro.sequence=["first_home"]
		intro.open(app,"sequence",-1)
		await intro.returned
		if intro.failed:
			app.toast("시대 소개를 재생하지 못했어요.")
			return
		app.settings.set_value("era253","opening",true)
		app.settings.save(app.prefs_path)
	var source:Vector2=cards[0].get_global_transform()*cards[0].hearth()
	app.show_screen("region")
	if is_instance_valid(app.region_selection.opening):
		preload("res://scripts/era_ember.gd").new().start(source,app.region_selection)
	app.audio.cue("map_open")
