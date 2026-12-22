extends Control
const W=preload("res://scripts/workshop_skin.gd")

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
var shade:=Control.new()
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
	obj.texture=load(("res://assets/ui/craft173/" if key.begins_with("gem-") else ART)+key)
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
	shade.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(shade)
	move_child(shade,1)
	W.header(heading,"장비 강화")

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
	k=maxf(k,.01)
	for part in [left,right,heading,owner_tag]:part.scale=Vector2.ONE*k
	var edge:=minf(safe.x+35.*k,maxf(safe.x+6*k,size.x*.5-.226*back.size.x-328*k))
	# Balance the long staff between the asymmetrical columns in 4:3.
	var spare:=maxf(0.,(back.size.x-size.x)*.5)
	var offset:=clampf(size.x*.5-edge-266*k-.238*back.size.x,-spare,0.)
	offset=maxf(offset, minf(0.,edge+334*k+.166*back.size.x-size.x*.5))
	back.position.x+=offset
	glow.position=back.position
	var rk:=minf(k,maxf(.86*k,(size.x*.5-edge-offset-.232*back.size.x)/258.))
	right.scale=Vector2.ONE*rk
	left.position=Vector2(edge,(size.y-515.*k)*.5+30*k)
	right.position=Vector2(size.x-edge-256.*rk,left.position.y+257.5*(k-rk))
	heading.position=safe+Vector2(36,30)*k
	owner_tag.position=Vector2(size.x*.5-110.*k,size.y-safe.y-120.*k)
	for child in shade.get_children():child.queue_free()
	W.wash(shade,Rect2(0,0,size.x,180.*k+safe.y),Color("08171ce5"),Color("13141200"))
	W.wash(shade,Rect2(0,size.y-220*k,size.x,220*k),Color("111b1e00"),Color("09141895"))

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
	left=W.frame(self,Rect2(0,0,324,515))
	right=W.frame(self,Rect2(0,0,256,515))
	W.label(left,NAMES[selected]+"   Lv.%d"%offer.level,Rect2(26,17,262,45),24,W.TEXT,false)
	W.rule(left,26,72,272)
	W.label(left,"+%d   →   +%d"%[rank,rank+1] if rank<cap else "+%d"%rank,Rect2(26,85,162,56),27,W.HONEY,false)
	W.label(left,"강화 한도  +%d"%cap,Rect2(194,94,109,40),17,W.DIM)
	W.rule(left,26,151,272)

	var stats:=HeroGrowth.stats_at(selected,offer.level,HeroGrowth.has_breakthrough(app.model.state,selected))
	var values:=[stats.attack,roundi(stats.skill*.5) if selected=="uram" else stats.skill,stats.get("chain",stats.skill)]
	if selected=="saebom":
		var cloud=preload("res://scripts/saebom_rally_cloud.gd")
		values[2]=int(cloud.accrue_grown(0.,cloud.SQUAD_BASE,HeroGrowth.secondary_effect_multiplier(offer.level)).x) if offer.level>1 else cloud.accrue(0,cloud.SQUAD_BASE).x
	for i in 3:
		var y:=167+40*i
		W.label(left,["평타","공격 스킬","궁극기 첫 피해" if selected=="saebom" else "궁극기 총합"][i],Rect2(26,y,138,34),17,W.DIM,false)
		if i!=2 or selected!="gahui":
			var n:int=values[i]+mini(rank,cap)
			W.label(left,str(n),Rect2(158 if rank<cap else 244,y,53,34),17)
			if rank<cap:W.label(left,"→",Rect2(210,y,28,34),17,W.DIM)
			if rank<cap:W.label(left,str(n+1),Rect2(238,y,65,34),18,W.HONEY)
		else:W.label(left,"변화 없음",Rect2(159,y,134,34),16,W.DIM)
	W.rule(left,26,303,272)
	highlight(left,Rect2(23,310,90,90),Color(Color(LIGHT[selected][2]),.44))
	art(left,"gem-"+colour+".png",Rect2(33,325,70,63))
	W.label(left,"강화 보석",Rect2(119,320,176,34),19,W.TEXT,false)
	W.label(left,"보유 %d개  /  필요 %d개"%[offer.count,offer.cost],Rect2(119,353,190,31),16,W.DIM,false)
	message=W.label(left,error if error!="" else offer.reason,Rect2(10,393,304,30),16,Color("ffc8a1"))
	var enabled:bool=offer.reason=="" and not locked
	var rect:=Rect2(26,426,272,61)
	W.action(left,rect,"강화하기",enabled)
	confirm=hit(left,rect,"강화하기",enhance.bind(selected,rank))
	confirm.disabled=not enabled
	W.label(right,"장비 선택",Rect2(26,17,200,44),24,W.TEXT,false)
	W.rule(right,25,72,206)
	var slot:=0
	for id in NAMES:
		var y:=88+81*slot
		var r:=Rect2(18,y,220,73)
		var active:bool=id==selected
		var card:=W.tile(right,r,active)
		art(card,"equipment-"+id+".png",Rect2(9,4,68,65))
		var n:=int(state.get("gear_ranks",{}).get(id,0))
		W.label(card,NAMES[id],Rect2(86,15,79,43),19,W.HONEY if active else W.TEXT,false)
		W.label(card,"+%d"%n,Rect2(159,15,51,43),17,W.HONEY if active else W.DIM)
		hit(right,r,NAMES[id],choose.bind(id))
		slot+=1
	owner_tag=W.pane(self,Rect2(0,0,220,74),Color("101e20ef"),Color("cca460af"),15)
	art(owner_tag,"portrait-"+selected+".png",Rect2(8,-13,86,83))
	W.label(owner_tag,NAMES[selected]+"  +%d"%rank,Rect2(87,13,120,47),21,W.HONEY)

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
