extends Node2D
# Transient world-space finish. No changes to job clocks, sprites or collisions.
const DUST:=preload("res://assets/ui/d0019/ground-dust-soft.png")
static var light:GradientTexture2D
var age:=0.
var tier:=0
var sheen:Sprite2D
var find_site:=true
var assess_site:=true
var below_site:=false
var radius:=115.
var rise:=150.
var app:Node
var reduced:=false
var award:Label
var plate:Panel
var root:Node2D

func _init(game:Node,at:Vector2,kind:String,target:int)->void:
	app=game
	position=at
	tier=target
	radius=clampf(VillageLayout.lot_span(kind)*26.,97.,190.)
	rise=210. if kind=="chief" else 102. if kind=="farm" else 175. if kind=="outpost" else 104. if kind=="hut" else 144.
	visibility_layer=2
	z_index=6
	reduced=app.reduced_ui_motion()
	name="Settlement116"
	add_to_group(&"local_finish116")
func _ready()->void:
	if light==null:
		light=GradientTexture2D.new()
		light.gradient=Gradient.new()
		light.gradient.offsets=PackedFloat32Array([0.,.15,.42,.72,1.])
		light.gradient.colors=PackedColorArray([Color("fff9d8"),Color("ffde8bb0"),Color("ffba4e60"),Color("ffa43a1b"),Color("ff9e3100")])
		light.width=128
		light.height=128
		light.fill=GradientTexture2D.FILL_RADIAL
		light.fill_from=Vector2(.5,.5)
		light.fill_to=Vector2(1.,.5)
	root=Node2D.new()
	root.visibility_layer=2
	add_child(root)
	plate=Panel.new()
	plate.visibility_layer=2
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	plate.size=Vector2(150.,40.) if tier>1 else Vector2(122.,38.)
	plate.position=-plate.size*.5
	var panel:=StyleBoxFlat.new()
	panel.set_corner_radius_all(19)
	panel.set_border_width_all(2)
	panel.border_color=Color("edc478")
	panel.bg_color=Color("122d30f4")
	panel.shadow_color=Color("39210d68")
	panel.shadow_size=5
	panel.shadow_offset=Vector2(0,3)
	plate.add_theme_stylebox_override("panel",panel)
	root.add_child(plate)
	award=Label.new()
	award.mouse_filter=Control.MOUSE_FILTER_IGNORE
	award.visibility_layer=2
	award.text="Lv. %d  달성"%tier if tier>1 else "건설 완료"
	award.add_theme_font_override("font",VillageHudArt.font())
	award.add_theme_font_size_override("font_size",22 if tier>1 else 19)
	award.add_theme_color_override("font_color",Color("ffde94") if tier>1 else Color("fff5da"))
	award.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	award.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	award.size=plate.size
	plate.add_child(award)
	root.modulate.a=0.
	root.draw.connect(trim)

func trim()->void:
	for side in [-1,1]:
		var x:=plate.size.x*.5+9.
		var t:=clampf((age-.16)*3.,0.,1.) if not reduced else 1.
		var p:=Vector2(side*x,0)
		root.draw_line(p,p+Vector2(side*28.*t,0),Color("ffdc8e"),1.6,true)
		root.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*5,p+Vector2.RIGHT*4,p+Vector2.DOWN*5,p+Vector2.LEFT*4]),Color("ffdc8e"))

func begin_sheen()->void:
	find_site=false
	for key in OwnedBuildingUpgrades.keys(app.model):
		if app.model.building_position(key).distance_to(position)>1.:continue
		var s:Sprite2D=app.world.building_sprite(key)
		if not is_instance_valid(s) or not s.texture or not s.is_visible_in_tree():continue
		sheen=Sprite2D.new()
		sheen.visibility_layer=2
		sheen.centered=s.centered
		sheen.offset=s.offset
		sheen.texture=s.texture
		sheen.region_enabled=s.region_enabled
		sheen.region_rect=s.region_rect
		sheen.flip_h=s.flip_h
		sheen.flip_v=s.flip_v
		sheen.transform=global_transform.affine_inverse()*s.global_transform
		var b:=s.get_rect()
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shaders/lustre128.gdshader")
		mat.set_shader_parameter("box",Vector4(b.position.x,b.position.y,b.size.x,b.size.y))
		sheen.material=mat
		add_child(sheen)
		return

func _process(dt:float)->void:
	age+=dt
	var life:=1.96 if tier>1 else 1.48
	if age>=life or not is_instance_valid(app) or app.screen!="play" or app.world_map_open or not app.application_active:
		queue_free()
		return
	if tier==1 and not reduced:
		if find_site and age>.18:begin_sheen()
		if is_instance_valid(sheen):
			if age>=.87:sheen.queue_free()
			else:sheen.material.set_shader_parameter("age",age-.15)
	var k:=smoothstep(.16,.40,age)
	var out:=smoothstep(life-.36,life,age)
	var xf:=get_global_transform_with_canvas()
	var zoom:=maxf(.05,xf.x.length())
	var h:=rise+26.
	var home:=Vector2(0,-h-(k*14. if not reduced else 12.))
	var top:=xf*home
	if assess_site:
		below_site=tier==1 and ConstructionHudArt.resident_above128(app,Rect2(top-Vector2(72,25),Vector2(144,50)))
		assess_site=false
	var foot:=Vector2(0,radius*.63+32./zoom)
	if top.y<94. or (below_site and (xf*foot).y<app.h-110.):home=foot
	var screen:=xf*home
	screen=ConstructionHudArt.place_group(app,screen-Vector2(114,29),Vector2(228,58))+Vector2(114,29)
	home=xf.affine_inverse()*screen
	root.position=home
	root.scale=Vector2.ONE*clampf(zoom,.84,1.12)/zoom*(1. if reduced else .94+.06*k)
	root.modulate.a=k*(1.-out)
	if age<.55:root.queue_redraw()
	if not reduced:queue_redraw()

func glint(p:Vector2,r:float,power:float)->void:
	# A subpixel star can collapse into coincident vertices near the ends of the fade.
	if r < .25 or power <= 0.:return
	draw_texture_rect(light,Rect2(p-Vector2.ONE*r*2.5,Vector2.ONE*r*5.),false,Color(1,1,.9,power*.7))
	var star:=PackedVector2Array()
	for i in 8:
		star.append(p+Vector2.from_angle(PI*.25*i)*Vector2(.77,1.26)*r*(.24 if i%2 else 1.))
	draw_colored_polygon(star,Color(1.,.98,.76,power))

func _draw()->void:
	if reduced:return
	var peak:=.27 if tier>1 else .12
	var t:=clampf((age-peak)/.81,0.,1.)
	var a:=smoothstep(.0,peak,age)*(1.-smoothstep(.08,.96,t))
	var sweep:float=1.-pow(1.-t,3.)
	if tier>1 and age<.79:
		for i in 9:
			var x:=sin(3.82*i)*radius*.9
			var h:=rise*(.84+.28*sin(i*.92)) * smoothstep(.025*i,.31+.025*i,age)
			draw_texture_rect(light,Rect2(x-14.-i%3*10.,-h,28.+i%3*20.,h+36.),false,Color(1,.92,.63,a*.48))
	if age<.94:
		for i in 8:
			var life:=clampf((age-i*.012)/.79,0.,1.)
			var unit:=Vector2.from_angle(.18+i*.39)
			var p:=unit*Vector2(radius,radius*.39)*(.62+life*.65)-Vector2(0,life*life*18.)
			var sz:=Vector2(73.,38.)*(.46+life*1.17)
			draw_texture_rect(DUST,Rect2(p-sz*.5,sz),false,Color(1,.9,.71,sin(life*PI)*(.37 if tier>1 else .58)))
	if tier==1 and a>.001:
		for side in [-1.,1.]:
			var spread:=radius*(.69+.5*sweep)
			var tail:=Vector2(side*spread*sweep,spread*.50*(1.-sweep))
			var foot:=Vector2(0,spread*.50)
			draw_line(foot,tail,Color(1.,.62,.17,.23*a),6.,true)
			draw_line(foot,tail,Color(1.,.91,.58,.90*a),1.65,true)
			glint(tail,5.*a,a)
	if tier>1 and a>.001:
		var r:=radius*(.6+.76*sweep)
		draw_texture_rect(light,Rect2(-r,-r*.56,r*2.,r),false,Color(1,.91,.67,a*.62))
		draw_set_transform(Vector2.ZERO,0,Vector2(1,.41))
		for side in 2:
			var start:=.12+PI*side+t*.48
			draw_arc(Vector2.ZERO,r,start,start+2.65,48,Color(1,.73,.19,.33*a),7.,true)
			draw_arc(Vector2.ZERO,r,start,start+2.65,48,Color(1,.96,.68,.96*a),2.,true)
		draw_set_transform(Vector2.ZERO)
	for i in (21 if tier>1 else 10):
		var f:=(age-peak+.1-fmod(i*.143,.34))/(.67+fmod(i*.37,.51))
		if f<=.001 or f>=.999:continue
		var x:=sin(i*2.38)*radius*(.79+f*.52)
		var y:float=-rise*(.55+fmod(i*.39,.65))*(1.-pow(1.-f,2.))
		if tier==1:y*=.94
		var k:=sin(f*PI)
		var p:=Vector2(x,y)
		if i%3==0:glint(p,k*(6.+i%5),k)
		else:draw_line(p,p+Vector2(-x*.036,5.+7.*(1.-f)),Color(1,.89,.48,k),2.,true)
