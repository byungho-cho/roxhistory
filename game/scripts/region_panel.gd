class_name RegionPanel
extends Control

var app:Node
var selector:Control
var title_label:Label
var era_label:Label
var intro_label:Label
var symbol:TextureRect
var shadow:TextureRect
var food:TextureRect
var start_button:DemoButton
var resources:Control
var surface:Control
var content:Control
var ghost:Control
var reveal:Tween
var swap:Tween
var shown:=true
var current_key:=""

var return_button:DemoButton
var state:Label
var plate:Panel

func set_shown(value:bool,animate:bool=true) -> void:
	shown=value
	if reveal and reveal.is_valid():reveal.kill()
	mouse_filter=Control.MOUSE_FILTER_STOP if value else Control.MOUSE_FILTER_IGNORE
	start_button.clear();start_button.mouse_filter=mouse_filter
	start_button.disabled=not value or (selector!=null and selector.atlas_map!=null and not is_home(current_key))
	return_button.clear()
	return_button.disabled=not value
	if not value:
		start_button.release_focus()
		return_button.release_focus()
	if not animate:
		visible=value;surface.position=Vector2.ZERO;surface.modulate.a=1;return
	if value and not visible:surface.modulate.a=0;surface.position.y=16
	show()
	reveal=create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	reveal.tween_property(surface,"modulate:a",1.0 if value else 0.0,.22)
	reveal.tween_property(surface,"position:y",0.0 if value else 12.0,.22)
	if not value:reveal.chain().tween_callback(func():hide())

func finish_motion() -> void:
	if reveal and reveal.is_valid():reveal.kill()
	if swap and swap.is_valid():swap.kill()
	if is_instance_valid(ghost):ghost.get_parent().remove_child(ghost);ghost.queue_free();ghost=null
	content.modulate.a=1;content.position=Vector2.ZERO
	set_shown(shown,false)


func _init(owner_app:Node) -> void:app=owner_app;name="RegionDetails"
func frame(parent:Control,area:Rect2,fill:Color,trim:Color,radius:int,border:int=2,shade:int=0) -> Panel:
	var box:=StyleBoxFlat.new()
	box.bg_color=fill;box.border_color=trim
	box.set_border_width_all(border);box.set_corner_radius_all(radius)
	box.shadow_color=Color(.045,.026,.01,.50);box.shadow_size=shade;box.shadow_offset=Vector2(0,shade*.42)
	var plate_node:=Panel.new()
	plate_node.position=area.position;plate_node.size=area.size
	plate_node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	plate_node.add_theme_stylebox_override("panel",box);parent.add_child(plate_node)
	return plate_node

func is_home(key:String)->bool:
	return key==selector.home_key() if selector and selector.atlas_map else RegionCatalog.REGIONS.get(key,{}).get("playable",false)

func _enter_home()->void:
	if not is_home(current_key):
		_return_home()
		return
	if selector and selector.atlas_map:selector.atlas_map.fly_to(selector.home_key())
	else:app.request_first_village()

# Preserve the atlas button's carved texture and edge alpha.
static var silver_finish:ShaderMaterial
static func _silver_face() -> ShaderMaterial:
	if silver_finish==null:
		var metal:=Shader.new()
		metal.code="""
shader_type canvas_item;
varying vec2 face;
varying vec4 tint;
void vertex(){tint=COLOR;face=VERTEX/vec2(420.0,84.0);}
void fragment(){
	vec4 base=texture(TEXTURE,UV);
	float tone=dot(base.rgb,vec3(0.45,0.46,0.09));
	vec3 silver=mix(vec3(0.075,0.12,0.18),vec3(0.43,0.54,0.62),smoothstep(0.14,0.52,tone));
	silver=mix(silver,vec3(0.84,0.915,0.96),smoothstep(0.49,0.81,tone));
	silver=mix(silver,vec3(1.0,1.0,0.98),smoothstep(0.82,0.99,tone));
	float bevel=smoothstep(0.45,0.72,tone);
	float gleam=1.0-smoothstep(0.0,0.22,abs(face.x+face.y*0.115-0.33));
	silver+=bevel*(gleam*0.07+0.05-0.105*face.y);
	COLOR=vec4(silver,base.a)*tint;
}"""
		silver_finish=ShaderMaterial.new()
		silver_finish.shader=metal
	return silver_finish

func _ready() -> void:
	var enter_text:="들어가기" if selector and selector.atlas_map else "시작하기"
	size=Vector2(430,544);mouse_filter=Control.MOUSE_FILTER_STOP
	surface=Control.new();surface.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(surface)
	content=Control.new();content.mouse_filter=Control.MOUSE_FILTER_IGNORE;surface.add_child(content)
	frame(surface,Rect2(2,1,426,543),Color("402311"),Color("462813"),24,3,17)
	frame(surface,Rect2(5,3,420,534),Color("794722"),Color("f4cf86"),21,2)
	FigmaArt.picture(surface,"paper",Rect2(5,4,420,461))
	var engraving:=FigmaArt.picture(surface,"513aa.png",Rect2(21,19,388,191))
	engraving.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;engraving.modulate.a=.52
	shadow=FigmaArt.picture(content,"f88c0.svg",Rect2(64,132,302,36))
	shadow.modulate.a=.48
	symbol=TextureRect.new()
	symbol.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	symbol.mouse_filter=Control.MOUSE_FILTER_IGNORE
	symbol.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	content.add_child(symbol)
	var life:=preload("res://scripts/settlement_ambience.gd").new()
	life.app=app;life.large=true;symbol.add_child(life)
	plate=Panel.new();plate.position=Vector2(140,170);plate.size=Vector2(150,38)
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE;content.add_child(plate)
	state=FigmaArt.text(content,"",Rect2(140,168,150,40),24,FigmaArt.BODY,Color("fff1c9"))
	title_label=FigmaArt.text(content,"",Rect2(20,207,390,58),51,FigmaArt.TITLE,Color("48260e"))
	era_label=FigmaArt.text(content,"",Rect2(20,260,390,34),26,FigmaArt.BODY,Color("884920"))
	intro_label=FigmaArt.text(content,"",Rect2(12,298,406,52),23,FigmaArt.BODY,Color("55381c"))
	for x in [50,299]:
		FigmaArt.picture(surface,"57eed.svg",Rect2(x,272,81,9))
	frame(surface,Rect2(30,355,370,86),Color("96531620"),Color("a06c3250"),13,2)
	FigmaArt.text(surface,"자원",Rect2(30,365,71,65),24,FigmaArt.BODY,Color("6c4526"))
	resources=Control.new();resources.mouse_filter=Control.MOUSE_FILTER_IGNORE
	resources.position=Vector2(100,366);resources.size=Vector2(298,66);content.add_child(resources)
	start_button=FigmaArt.button(surface,"gold",Rect2(5,454,420,84),enter_text,_enter_home,app)
	start_button.name="RegionStart";start_button.enable_art_feedback()
	return_button=FigmaArt.button(surface,"gold",Rect2(5,454,420,84),"둘러보기",_return_home,app)
	return_button.name="ReturnToAmsa"
	return_button.accessibility_name="둘러보기"
	var face:=return_button.get_child(0) as TextureRect
	face.material=_silver_face()
	var caption:=return_button.get_child(1) as Label
	caption.add_theme_color_override("font_color",Color("132b41"))
	caption.add_theme_color_override("font_shadow_color",Color("ffffff99"))
	caption.add_theme_constant_override("shadow_offset_x",0)
	caption.add_theme_constant_override("shadow_offset_y",1)
	return_button.enable_art_feedback()
	if selector and not selector.atlas_map:
		plate.hide()
		state.hide()
		var replay=DemoButton.new()
		replay.name="ReplaySite"
		replay.accessibility_name="다시 시청하기"
		replay.flat=true
		replay.position=Vector2(106,157)
		replay.size=Vector2(218,58)
		surface.add_child(replay)
		frame(replay,Rect2(9,8,200,42),Color("203637"),Color("efbd71"),21)
		FigmaArt.text(replay,"▶  다시 시청하기",Rect2(9,7,200,42),24,FigmaArt.BODY,Color("fff0ce"))
		replay.enable_art_feedback()
		replay.pressed.connect(func():
			if shown and not selector.input_blocked():app.show_era("site",["jeongok","dongsam","amsa"].find(current_key)))
	var close:=DemoButton.new();close.name="CloseRegionDetails";close.text="×";close.position=Vector2(354,-19);close.size=Vector2(80,80);close.set_meta("semantic_text","지역 상세 접기")
	for mode in ["normal","hover","pressed","disabled","focus"]:close.add_theme_stylebox_override(mode,StyleBoxEmpty.new())
	surface.add_child(close)
	close.text="";close.accessibility_name="지역 상세 접기"
	preload("res://scripts/story_medal.gd").attach(close,false)
	close.enable_art_feedback()
	close.pressed.connect(func():selector.collapse_card())

func _return_home() -> void:
	if selector and selector.atlas_map:
		selector.atlas_map.fly_to(current_key)
	else:selector.focus_home()

func show_region(key:String) -> void:
	if key==current_key:return
	if swap and swap.is_valid():swap.kill()
	if is_instance_valid(ghost):ghost.get_parent().remove_child(ghost);ghost.queue_free();ghost=null
	var animate:=current_key!="" and shown and visible
	if animate:
		ghost=content.duplicate(0)
		for visual in ghost.find_children("*","CanvasItem",true,false):
			if visual.material:visual.material=visual.material.duplicate()
		ghost.name="PreviousRegionVisuals"
		# Preserve the visible blend when a new selection interrupts the transition.
		# Resetting this copy to opaque makes the outgoing image flash back in.
		surface.add_child(ghost);surface.move_child(ghost,content.get_index())
	start_button.clear()
	return_button.clear()
	current_key=key
	content.modulate.a=1;content.position=Vector2.ZERO
	var data:Dictionary=RegionCatalog.REGIONS[key]
	title_label.text=data.name;era_label.text=data.era
	intro_label.text={"amsa":"한강 기슭에 나무를 모아\n우리 마을의 첫 움집을 지어 보세요.","jeongok":"강가에서 주운 돌을 다듬어\n사냥에 쓸 도구를 만들던 곳이에요.","dongsam":"바다에서 조개를 캐던 사람들의\n흔적이 조개더미로 남아 있어요."}[key]
	if selector and selector.atlas_map and is_home(key):
		intro_label.text="강나루까지 길이 열렸습니다.\n마을로 돌아가 정착지를 살펴보세요." if selector.atlas_map.known() else "우리 마을입니다.\n마을로 돌아가 정착지를 살펴보세요."
	state.text=("내 마을" if selector and selector.atlas_map else "시작 마을") if is_home(key) else "이웃 마을"
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("6a370e") if is_home(key) else Color("254455")
	style.border_color=Color("d9ab64");style.set_border_width_all(2);style.set_corner_radius_all(16)
	plate.add_theme_stylebox_override("panel",style)
	symbol.set_meta("settlement",key)
	symbol.texture=RegionMarkers.miniature(key)
	var original:=symbol.texture.get_size()
	symbol.size=original*minf(330/original.x,241/original.y)
	symbol.position=Vector2((215 if key=="dongsam" else 196)-symbol.size.x*.5,171-symbol.size.y)
	var stone=key=="jeongok"
	var era_style=StyleBoxFlat.new()
	era_style.bg_color=Color("efc39b" if stone else "d3debe")
	era_style.border_color=Color("b77649" if stone else "84a58e")
	era_style.set_border_width_all(1)
	era_style.set_corner_radius_all(10)
	era_label.position=Vector2(138,259)
	era_label.size=Vector2(154,36)
	era_label.add_theme_font_size_override("font_size",23)
	era_label.add_theme_color_override("font_color",Color("773817" if stone else "145042"))
	era_label.add_theme_stylebox_override("normal",era_style)
	return_button.visible=selector!=null and selector.atlas_map!=null and not is_home(key)
	start_button.visible=not return_button.visible
	start_button.disabled=not shown or return_button.visible
	for child in resources.get_children():resources.remove_child(child);child.queue_free()
	for i in 4:
		var item_key:String=["wood","stone","berries"][i] if i<3 else ("meat.png" if key=="jeongok" else data.food)
		var thumb=Rect2(i*46,10,43,43)
		if i==3:
			frame(resources,Rect2(143,0,150,64),Color("79401c"),Color("f5c36a"),17,2)
			frame(resources,Rect2(147,4,142,56),Color("643315"),Color("ad692e"),14,1)
			var food_name={"jeongok":"고기","dongsam":"조개","amsa":"도토리"}[key]
			FigmaArt.text(resources,"대표",Rect2(202,5,81,21),17,FigmaArt.BODY,Color("ffd987"))
			FigmaArt.text(resources,food_name,Rect2(202,23,81,35),25,FigmaArt.BODY,Color("fff4d5"))
			thumb=Rect2(150,6,52,52)
		else:
			frame(resources,thumb.grow(1),Color("9a5b2335"),Color("ffefc5a0"),23,1)
			thumb=thumb.grow(-2)
		var item:=FigmaArt.picture(resources,item_key,thumb)
		item.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		item.set_meta("resource_kind",item_key)
		if i==3:
			food=item;food.name="RegionalFood";food.set_meta("semantic_text","지역 소개 먹거리, 보유 수량 아님")

	# Keep live semantics and support state atomic; only visual layers crossfade.
	surface.move_child(content,surface.get_child_count()-1)
	surface.move_child(surface.get_node("CloseRegionDetails"),-1)
	if animate:
		content.modulate.a=0;content.position.y=5
		swap=create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		swap.tween_property(content,"modulate:a",1.0,.2);swap.tween_property(content,"position:y",0.0,.2)
		swap.tween_property(ghost,"modulate:a",0.0,.16)
		swap.chain().tween_callback(func():
			if is_instance_valid(ghost):ghost.get_parent().remove_child(ghost);ghost.queue_free();ghost=null)
