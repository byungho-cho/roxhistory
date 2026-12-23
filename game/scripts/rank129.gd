extends Node2D
# Independent visual, never writes to the building or its shared textures.
var app:Node
var kind:String
var level:int
var key:String
var badge:Node2D
var gleam:Sprite2D
var reduced:bool
var central:bool
var age:=0.
var life:=2.2
var span:=100.
var high:=140.
var lower:=false
var caption:String
var roof:=105.
static var halo:GradientTexture2D

func _init(game:Node,at:Vector2,type:String,tier:int,id:String)->void:
	app=game
	position=at
	key=id
	kind=BuildingRules.canonical(type)
	level=tier
	central=kind=="chief"
	reduced=app.reduced_ui_motion()
	life=1.78 if reduced else 2.38 if central else 2.19
	visibility_layer=2
	z_index=7
	name="LevelRise129"
	add_to_group(&"local_finish116")
	span=VillageLayout.lot_span(kind)*32.

func benefit()->String:
	if central:
		return "마을 경계 확장" if level<5 else "건물 성장 한도 상승"
	if kind=="hut" and level<=4:
		var total:int=app.model.resident_capacity()
		var homes:Array=app.model.homes().duplicate(true)
		var info:Dictionary=app.model.lookup_building(key)
		if info.is_empty():return "업그레이드 완료"
		homes[info.index].level=level-1
		var delta:int=total-app.model.housing_capacity(homes)
		if delta>0:return "주민 수용  +%d명"%delta
	if kind in ["farm","wood_store","stone_store"]:
		var delta:=BuildingRules.storage(kind,level)-BuildingRules.storage(kind,level-1)
		if delta>0:return "저장 한도  +%d"%delta
	return "업그레이드 완료"

func _ready()->void:
	caption=benefit()
	if not halo:
		halo=GradientTexture2D.new()
		halo.gradient=Gradient.new()
		halo.gradient.offsets=PackedFloat32Array([0.,.15,.38,.68,1.])
		halo.gradient.colors=PackedColorArray([Color("fffbc5"),Color("ffd887de"),Color("ffb13973"),Color("ea812519"),Color("f9821400")])
		halo.width=128
		halo.height=128
		halo.fill=GradientTexture2D.FILL_RADIAL
		halo.fill_from=Vector2(.5,.5)
		halo.fill_to=Vector2(1.,.5)
	badge=Node2D.new()
	badge.visibility_layer=2
	badge.z_index=1
	add_child(badge)
	badge.hide()
	badge.draw.connect(paint_badge)

func setup()->void:
	var s:Sprite2D=app.world.building_sprite(key)
	if is_instance_valid(s) and s.texture:
		var b:=s.get_rect()
		var tr:=global_transform.affine_inverse()*s.global_transform
		var area:Rect2=tr*BuildingVisuals.visible_rect(s)
		roof=maxf(52.,-area.position.y)
		high=roof+(31. if central else 8.)
		if not reduced:
			gleam=Sprite2D.new()
			gleam.visibility_layer=2
			gleam.texture=s.texture
			gleam.centered=s.centered
			gleam.offset=s.offset
			gleam.region_enabled=s.region_enabled
			gleam.region_rect=s.region_rect
			gleam.transform=tr
			gleam.flip_h=s.flip_h
			gleam.flip_v=s.flip_v
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://shaders/lustre128.gdshader")
			mat.set_shader_parameter("box",Vector4(b.position.x,b.position.y,b.size.x,b.size.y))
			gleam.material=mat
			add_child(gleam)
	var xf:=get_global_transform_with_canvas()
	var pt:=xf*Vector2(0,-high)-Vector2(0,50)
	lower=ConstructionHudArt.resident_above128(app,Rect2(pt-Vector2(113,35),Vector2(226,70)))
	badge.show()

func _process(dt:float)->void:
	age+=dt
	if age>=life or not is_instance_valid(app) or app.screen!="play" or app.world_map_open or not app.application_active or not is_instance_valid(app.world):
		queue_free()
		return
	if age<.02:return
	if not badge.visible:setup()
	if is_instance_valid(gleam):
		if age>.86:gleam.queue_free()
		else:gleam.material.set_shader_parameter("age",clampf(age-.135,0.,.72))
	var xf:=get_global_transform_with_canvas()
	var zoom:=maxf(.05,xf.x.length())
	var rise:=1. if reduced else smoothstep(.09,.37,age)
	var out:=smoothstep(life-.32,life,age)
	var target:=xf*Vector2(0,-high)-Vector2(0,49.)
	var below:=xf*Vector2(0,span*.52)+Vector2(0,49.)
	var blocked:bool=target.y<app.safe.y+43.
	if is_instance_valid(app.resident_panel):
		for rect in app.resident_panel.fixed_hud_rects():
			if rect.intersects(Rect2(target-Vector2(120,38),Vector2(240,76))):blocked=true
	if (blocked or lower) and below.y<app.h-123.:target=below
	var half:=Vector2(130,42)
	target=ConstructionHudArt.place_group(app,target-half,half*2.)+half
	badge.position=xf.affine_inverse()*(target+Vector2(0,10.*(1.-rise)))
	badge.scale=Vector2.ONE/zoom*(1. if reduced else .9+.10*rise+.028*sin(PI*smoothstep(.22,.51,age)))
	badge.modulate.a=rise*(1.-out)
	if age<1.06:badge.queue_redraw()
	if not reduced and age<1.73:queue_redraw()

func star(c:Node2D,p:Vector2,r:float,a:float)->void:
	if a<.01 or r<.02:return
	c.draw_texture_rect(halo,Rect2(p-Vector2.ONE*2.3*r,Vector2.ONE*4.6*r),false,Color(1.,1.,.95,.78*a))
	var pts:=PackedVector2Array()
	for n in 8:pts.append(p+Vector2.from_angle(n*PI/4.)*Vector2(.85,1.35)*r*(1. if n%2==0 else .20))
	c.draw_colored_polygon(pts,Color(1.,.99,.79,a))

func label(text:String,x:float,y:float,px:int,col:Color)->void:
	var font:=VillageHudArt.font()
	var half:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	var p:=Vector2(roundf(x-half),y)
	badge.draw_string(font,p+Vector2(0,2),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("071011da"))
	badge.draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func paint_badge()->void:
	var b:=badge
	var base:=Vector2(-70,0)
	var amber:=Color("efbd65")
	var gold:=Color("ffe39f")
	var rim:=PackedVector2Array([Vector2(-71,-29),Vector2(86,-29),Vector2(97,-18),Vector2(97,18),Vector2(86,29),Vector2(-71,29),Vector2(-71,-29)])
	b.draw_set_transform(Vector2(0,3))
	b.draw_colored_polygon(rim,Color("42260db8"))
	b.draw_set_transform(Vector2.ZERO)
	b.draw_polygon(rim,PackedColorArray([Color("1c4546"),Color("234547"),Color("18363a"),Color("0e232b"),Color("0b2028"),Color("0c232b"),Color("1c4546")]))
	b.draw_polyline(rim,Color("593919"),3.5,true)
	b.draw_polyline(rim,amber,1.65,true)
	for s in [-1.,1.]:
		var edge:=PackedVector2Array([Vector2(-47,25*s),Vector2(84,25*s),Vector2(93,16*s),Vector2(93,10*s)])
		b.draw_polyline(edge,Color("bf985d97"),1.,true)
		b.draw_line(Vector2(99*s,0),Vector2(125*s,0),Color("9d59239d"),3.,true)
		b.draw_line(Vector2(99*s,0),Vector2(125*s,0),gold,1.,true)
		star(b,Vector2(112*s,0),4.,1.)
	b.draw_circle(base,38.,Color("442719"),true,-1,true)
	b.draw_circle(base,36.6,gold,true,-1,true)
	b.draw_circle(base,34.6,Color("14262b"),true,-1,true)
	b.draw_circle(base,32.,amber,false,1.,true)
	for i in 32:
		var dir:=Vector2.from_angle(TAU*i/32.)
		b.draw_line(base+dir*29.,base+dir*31.,Color("d8ac598f"),1.,true)
	b.draw_texture_rect(halo,Rect2(base-Vector2(32.,33.),Vector2(64,66)),false,Color(1.,.78,.42,.23))
	label("Lv.",-70,-9,13,gold)
	label(str(level),-70,19,32,Color("fff1c1"))
	label(BuildingWorkflow.building_name(kind),29,-3,18,Color("fff4db"))
	label(caption,29,18,14,Color("ffda88"))
	if reduced:return
	var f:=smoothstep(.23,.89,age)
	star(b,base+Vector2.from_angle(-2.66+f*2.29)*36.,10.,sin(f*PI))
	star(b,Vector2(-30.+116.*f,-29),6.,sin(f*PI))

func _draw()->void:
	if reduced or age>=1.65:return
	var p:=Vector2(0,span*.19)
	var start:=smoothstep(.0,.24,age)
	var sweep:=smoothstep(.20,.92,age)
	var a:=start*(1.-smoothstep(.34,1.18,age))
	var r:=span*(.36+.74*sweep)
	var peak:=sin(PI*smoothstep(.12,.61,age))
	# An asymmetric upward fan, leaving the upper face of the building readable.
	for j in 9:
		var t:=clampf((age-.11-.032*(j%4))/.96,0.,1.)
		if t<=0. or t>=1.:continue
		var height:=roof*(.72+.47*absf(sin(7.*j)))*smoothstep(.0,.44,t)
		var x:=span*.19*(j-4)
		var b:=Vector2(x,span*.27-absf(x)*.33)
		var thick:=5.+float(j%3)*3.
		var top:=b+Vector2(x*.17,-height)
		var light:=Color(1.,.85,.40,.36*sin(PI*t))
		draw_polygon(PackedVector2Array([b-Vector2(thick,0),top-Vector2(thick*.45,0),top+Vector2(thick*.45,0),b+Vector2(thick,0)]),PackedColorArray([light,Color(1,1,.8,0),Color(1,1,.8,0),light]))
	if a>.005:
		draw_texture_rect(halo,Rect2(p-Vector2(r,r*.50),Vector2(2*r,r)),false,Color(1.,.93,.69,peak*.56))
		for side in [-1.,1.]:
			for i in 2:
				var rad:=r*(1.-.107*i)
				var first:=Vector2(side*rad,0)
				var end:=Vector2(0,rad*.50)
				draw_line(first,end,Color(1.,.57,.09,.32*a),5.,true)
				draw_line(first,end,Color(1.,.96,.70,a*(1.-i*.6)),1.85-i*.6,true)
			star(self,Vector2(side*r*sweep,r*.50*(1.-sweep)),8.*a,a)
	for j in (25 if central else 15):
		var f:=(age-.11-fmod(.17*j,.40))/(.62+.50*absf(sin(2.9*j)))
		if f<=.001 or f>=.999:continue
		var x:=sin(j*2.39+.24)*span*(.54+.4*f)
		var y:float=span*.34-absf(x)*.42-(roof+span*.18)*(.48+.72*fmod(.33*j,.99))*(1.-pow(1.-f,2.))
		var pt:=Vector2(x,y)
		var k:=sin(f*PI)
		if j%3==0:star(self,pt,(4.+j%5)*k,k)
		else:draw_line(pt,pt+Vector2(-.022*x,6.*(1.-f)),Color(1,.91,.56,k),2.*k,true)
