extends Control

const Rules=preload("res://scripts/forge_rules.gd")
const ART="res://assets/ui/forge526/"
const NAMES={"han":"한결","uram":"우람","saebom":"새봄","gahui":"가희","bau":"바우"}
const LIGHT={
	"han":[Vector2(446,421),Vector2(777,349),"3593ff"],
	"uram":[Vector2(697,366),Vector2(646,359),"ff780f"],
	"saebom":[Vector2(538,419),Vector2(806,326),"ffca39"],
	"gahui":[Vector2(887,348),Vector2(808,317),"d5e5ff"],
	"bau":[Vector2(760,358),Vector2(550,416),"ff2821"]
}
const CREAM=Color("fff0d3")
const GOLD=Color("ffda85")
var app
var selected:="han"
var age:=0.
var locked:=false
var back:TextureRect
var glow:TextureRect
var left:Control
var right:Control
var owner_tag:Control
var heading:Control
var confirm:Button
var message:Label
var bold:=FontVariation.new()

func box(parent:Control,r:Rect2,fill:Color,radius:=10,edge:=Color("ffffff33"))->Panel:
	var panel:=Panel.new()
	var skin:=StyleBoxFlat.new()
	skin.bg_color=fill
	skin.border_color=edge
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(radius)
	panel.add_theme_stylebox_override("panel",skin)
	panel.mouse_filter=MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	panel.position=r.position
	panel.size=r.size
	return panel

func art(parent:Control,key:String,r:Rect2)->TextureRect:
	var obj:=TextureRect.new()
	obj.texture=load(ART+key)
	obj.mouse_filter=MOUSE_FILTER_IGNORE
	obj.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	obj.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	obj.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	parent.add_child(obj)
	obj.position=r.position
	obj.size=r.size
	return obj

func txt(parent:Control,value:String,r:Rect2,px:int,ink:=CREAM,center:=true)->Label:
	return FigmaArt.text(parent,value,r,px,bold,ink,center)

func hit(parent:Control,r:Rect2,caption:String,action:Callable)->Button:
	var b:=DemoButton.new()
	b.flat=true
	b.accessibility_name=caption
	b.focus_mode=FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)
	b.position=r.position
	b.size=r.size
	return b

func highlight(parent:Control,r:Rect2,color:Color):
	var t:=GradientTexture2D.new()
	t.fill=GradientTexture2D.FILL_RADIAL
	t.fill_from=Vector2(.5,.5)
	t.fill_to=Vector2(1.,.5)
	t.gradient=Gradient.new()
	t.gradient.colors=PackedColorArray([color,Color(color,0.)])
	var obj:=TextureRect.new()
	obj.texture=t
	obj.mouse_filter=MOUSE_FILTER_IGNORE
	obj.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	obj.position=r.position
	obj.size=r.size
	parent.add_child(obj)

func _ready():
	name="EquipmentForge"
	bold.base_font=FigmaArt.NOTO
	bold.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):700}
	back=art(self,"forge-2-han.webp",Rect2())
	glow=TextureRect.new()
	glow.mouse_filter=MOUSE_FILTER_IGNORE
	glow.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	glow.material=ShaderMaterial.new()
	glow.material.shader=preload("res://shaders/forge_gleam.gdshader")
	glow.hide()
	add_child(glow)
	heading=Control.new()
	add_child(heading)
	art(heading,"back-stone.svg",Rect2(0,0,54,54))
	var title:=txt(heading,"장비 강화",Rect2(59,0,190,54),29,CREAM,false)
	title.add_theme_color_override("font_shadow_color",Color("301500ac"))
	title.add_theme_constant_override("shadow_offset_y",2)
	hit(heading,Rect2(-6,-6,66,66),"뒤로가기",app.go_back)
	resized.connect(fit)
	set_process(false)
	refresh()

func fit():
	if not is_instance_valid(left) or size.x<=0 or size.y<=0:return
	var f:=maxf(size.x/back.texture.get_width(),size.y/back.texture.get_height())
	back.size=back.texture.get_size()*f
	back.position=(size-back.size)*.5
	glow.size=back.size
	glow.position=back.position
	var safe:Vector2=app.safe
	var space:=size-2.*safe
	var k:=minf(space.x/1280.,space.y/720.)
	# Keep the far end of the staff clear of the right column on narrow displays.
	k=minf(k,(space.x*.5-back.size.x*.235)/254.)
	k=maxf(.01,k)
	for part in [left,right,heading,owner_tag]:part.scale=Vector2.ONE*k
	left.position=Vector2(safe.x+37.*k,(size.y-400.*k)*.5)
	right.position=Vector2(size.x-safe.x-275.*k,left.position.y)
	heading.position=safe+Vector2(36,39)*k
	owner_tag.position=Vector2(size.x*.5-63.*k,size.y-safe.y-110.*k)

func choose(id:String):
	if locked or id==selected:return
	selected=id
	refresh()

func refresh(error:=""):
	for part in [left,right,owner_tag]:
		if is_instance_valid(part):
			remove_child(part)
			part.queue_free()
	back.texture=load(ART+"forge-2-"+selected+".webp")
	var state:Dictionary=app.model.state
	var offer:=Rules.quote(state,selected)
	var rank:int=offer.rank
	var cap:int=offer.cap
	var colour:String=Rules.COLORS[selected]
	left=box(self,Rect2(0,0,286,400),Color("150f0bd9"),17)
	right=box(self,Rect2(0,0,239,400),Color("150f0bd9"),17)
	txt(left,"%s  Lv.%d"%[NAMES[selected],offer.level],Rect2(20,20,180,43),24,CREAM,false)
	highlight(left,Rect2(191,2,90,90),Color(Color(LIGHT[selected][2]),.56))
	art(left,"gem-"+colour+".png",Rect2(200,11,70,62))
	box(left,Rect2(201,58,69,20),Color("f6e5c8"),6)
	txt(left,"강화 보석",Rect2(201,57,69,21),12,Color("3e291a"))
	box(left,Rect2(20,84,106,27),Color("293949"),8)
	txt(left,"+%d → +%d"%[rank,rank+1] if rank<cap else "+%d"%rank,Rect2(20,83,106,28),15,GOLD)
	txt(left,"강화 한도  +%d"%cap,Rect2(134,82,133,30),14)
	txt(left,"피해 변화",Rect2(20,139,160,29),14,Color("ddc4a2"),false)
	var stats:=HeroGrowth.stats_at(selected,offer.level)
	var values:=[stats.attack,roundi(stats.skill*.5) if selected=="uram" else stats.skill,stats.get("chain",stats.skill)]
	if selected=="saebom":
		var cloud=preload("res://scripts/saebom_rally_cloud.gd")
		values[2]=int(cloud.accrue_grown(0.,cloud.SQUAD_BASE,HeroGrowth.secondary_effect_multiplier(offer.level)).x) if offer.level>1 else cloud.accrue(0,cloud.SQUAD_BASE).x
	for i in 3:
		var y:=167+34*i
		txt(left,["평타","공격 스킬","궁극기 첫 피해" if selected=="saebom" else "궁극기 총합"][i],Rect2(20,y,123,32),16,CREAM,false)
		var damage:bool=i!=2 or selected!="gahui"
		if damage:
			var n:int=values[i]+mini(rank,cap)
			txt(left,str(n),Rect2(132,y,50,32),16)
			txt(left,"→",Rect2(180,y,30,32),16,Color("d4bfa6"))
			txt(left,str(n+1) if rank<cap else "—",Rect2(211,y,56,32),16,Color("bcf3cb"))
		else:txt(left,"변화 없음",Rect2(140,y,125,32),14,Color("d4bfa6"))
		box(left,Rect2(20,y+33,246,1),Color("ffffff17"),0,Color.TRANSPARENT)
	txt(left,"보유 %d  /  필요 %d (검수용 임시)"%[offer.count,offer.cost],Rect2(20,274,246,26),14,GOLD)
	message=txt(left,error if error!="" else offer.reason,Rect2(12,299,262,22),13,Color("ffbb99"))
	var enabled:bool=offer.reason=="" and not locked
	var rect:=Rect2(20,326,246,52)
	var plate:=box(left,rect,Color("ac784a") if enabled else Color("525054"),10)
	if enabled:
		var ramp:=GradientTexture2D.new()
		ramp.gradient=Gradient.new()
		ramp.gradient.colors=PackedColorArray([Color("ffe0a9"),Color("c38c54")])
		ramp.fill_to=Vector2.DOWN
		var skin:=StyleBoxTexture.new()
		skin.texture=ramp
		var band:=Panel.new()
		plate.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
		plate.add_child(band)
		band.mouse_filter=MOUSE_FILTER_IGNORE
		band.position=Vector2(1,1)
		band.size=rect.size-Vector2(2,2)
		band.add_theme_stylebox_override("panel",skin)
	txt(left,"강화하기",rect,21,Color("362115") if enabled else Color("d5ccbd"))
	confirm=hit(left,rect,"강화하기",enhance.bind(selected,rank))
	confirm.disabled=not enabled
	txt(right,"장비 선택",Rect2(17,6,180,34),20,CREAM,false)
	var slot:=0
	for id in NAMES:
		var pos:=Vector2(17+107*(slot%2),50+112*floori(slot*.5))
		var active:bool=id==selected
		var card:=box(right,Rect2(pos,Vector2(97,102)),Color("25548e") if active else Color("304253e6"),10,Color("96d7ff") if active else Color("ffffff24"))
		if active:highlight(card,Rect2(1,1,95,85),Color("67baff77"))
		art(card,"equipment-"+id+".png",Rect2(8,5,81,75))
		var n:=int(state.get("gear_ranks",{}).get(id,0))
		box(card,Rect2(7,6,24,17),Color("ffd35e") if n>0 else Color("d7e9f6"),5)
		txt(card,"+%d"%n,Rect2(7,4,24,21),12,Color("162a39"))
		txt(card,NAMES[id],Rect2(0,76,97,23),14)
		hit(right,Rect2(pos,card.size),NAMES[id],choose.bind(id))
		slot+=1
	owner_tag=box(self,Rect2(0,0,126,76),Color("24160ec5"),14)
	art(owner_tag,"portrait-"+selected+".png",Rect2(17,-34,92,84))
	txt(owner_tag,NAMES[selected],Rect2(0,48,126,24),15)
	fit()

func enhance(id:String,rank:int):
	if locked or id!=selected or not is_inside_tree():return
	locked=true
	confirm.disabled=true
	if not Rules.enhance(app.model,id,rank):
		locked=false
		refresh("강화 상태를 다시 확인해 주세요")
		return
	app.audio.cue("craft_enhance")
	refresh()
	message.text="강화 성공  +%d"%(rank+1)
	message.add_theme_color_override("font_color",GOLD)
	var data:Array=LIGHT[id]
	glow.texture=load(ART+"finish-mask-"+("han" if id=="saebom" else id)+".png")
	glow.material.set_shader_parameter("surface",back.texture)
	glow.material.set_shader_parameter("origin",data[0])
	glow.material.set_shader_parameter("finish",data[1])
	glow.material.set_shader_parameter("tint",Color(data[2]))
	glow.material.set_shader_parameter("dagger",id=="saebom")
	glow.material.set_shader_parameter("warm_material",id in ["uram","gahui","bau"])
	glow.material.set_shader_parameter("age",0.)
	glow.show()
	age=0.
	set_process(true)

func _process(delta:float):
	age+=delta
	glow.material.set_shader_parameter("age",age)
	if age>=1.4:
		glow.hide()
		locked=false
		set_process(false)
		refresh()
