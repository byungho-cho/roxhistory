class_name RegionMarkers
extends Control

# Anchor the miniature at the surveyed site. Only the label moves with its art.
const BASE_EXTENT:=97.0
const SELECTED_SCALE:=1.1
const UNSELECTED_SCALE:=.9
const ENTER_SECONDS:=.28
const RIPPLE_SECONDS:=.55
const AURORA_SIZE:=Vector2(260,230)
const AURORA_GROUND:=Vector2(130,207)
var owner_map:Control
var images:={}
var auroras:={}
var aurora_time:=0.0
var labels:={}
var shades:={}
var selection_age:=1.0
var observed_selection:=""
var weights:={}
var start_weights:={}
var plates:={}
var ground_shader:Shader
var art_shader:Shader

func _init(map:Control) -> void:owner_map=map;mouse_filter=Control.MOUSE_FILTER_IGNORE
func _ready() -> void:
	ground_shader=Shader.new()
	ground_shader.code="""shader_type canvas_item;
render_mode unshaded;
uniform float light=0.0;
uniform vec3 tint=vec3(1.,.72,.13);
void fragment(){
	vec2 p=(UV-.5)*2.;
	float d=length(p);
	float a=1.-smoothstep(.28,.99,d);
	float center=1.-smoothstep(.36,.78,d);
	float haze=exp(-pow(abs(d-.62)*5.6,2.));
	COLOR=vec4(mix(vec3(.08,.049,.012),tint,haze*light*.86),.52*a+.33*center+light*.21*haze);
}"""
	art_shader=Shader.new()
	art_shader.code="""shader_type canvas_item;
render_mode unshaded;
uniform float focus=0.0;
void fragment(){
	vec4 c=COLOR;
	float sat=dot(c.rgb,vec3(.299,.587,.114));
	float edge=smoothstep(.57,.98,UV.y);
	float f=smoothstep(.015,.85,c.a);
	c.rgb=mix(vec3(sat),c.rgb,.74+.32*focus)*(.89+.18*focus);
	c.a*=mix(1.,.66+.34*f,edge)*(1.-.4*smoothstep(.83,1.,UV.y));
	COLOR=c;
}"""
	observed_selection=owner_map.selected
	for key in RegionCatalog.REGIONS:
		var plate:=ColorRect.new();plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var mat:=ShaderMaterial.new();mat.shader=ground_shader
		mat.set_shader_parameter("tint",Vector3(1,.66,.11) if key=="amsa" else Vector3(.44,.85,1))
		plate.material=mat;add_child(plate);plates[key]=plate
	for key in RegionCatalog.REGIONS:weights[key]=1.0 if key==owner_map.selected else 0.0
	# Independent materials keep selection fades local to each anchored artifact.
	for key in RegionCatalog.REGIONS:
		var veil:=ColorRect.new();veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var material:=ShaderMaterial.new();material.shader=preload("res://shaders/region_aurora.gdshader")
		veil.material=material;add_child(veil);auroras[key]=veil
	for key in RegionCatalog.REGIONS:
		var data:Dictionary=RegionCatalog.REGIONS[key]
		var art:=TextureRect.new()
		art.texture=miniature(key)
		var mat:=ShaderMaterial.new();mat.shader=art_shader;art.material=mat
		art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		add_child(art);images[key]=art
		art.set_meta("settlement",key)
		var life:=preload("res://scripts/settlement_ambience.gd").new()
		life.app=owner_map.app;life.map_owner=owner_map;art.add_child(life)
		var cast:=ArtShadow.new(art,Vector2(1,4)*owner_map.ui_factor,6*owner_map.ui_factor)
		add_child(cast);move_child(cast,art.get_index())
		var plate:=Panel.new()
		plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("482810f5") if data.playable else Color("102836f8")
		style.border_color=Color("ffcd66") if data.playable else Color("e9dbb3")
		style.set_border_width_all(2)
		style.set_corner_radius_all(10)
		style.shadow_size=5;style.shadow_color=Color(0,0,0,.48);style.shadow_offset=Vector2(0,3)
		plate.add_theme_stylebox_override("panel",style);add_child(plate);shades[key]=plate
		var title:String=data.name
		labels[key]=FigmaArt.text(self,title,Rect2(),27,FigmaArt.BODY,Color("ffe292") if data.playable else Color.WHITE)
	refresh()

static var cache:={}
static func miniature(key:String) -> Texture2D:
	if not cache.has(key):
		var path:="res://settlements/"+key+".png"
		if ResourceLoader.exists(path) and FileAccess.file_exists(path+".import"):
			cache[key]=load(path)
		else:
			var image:=Image.load_from_file(path)
			image.generate_mipmaps()
			cache[key]=ImageTexture.create_from_image(image)
	return cache[key]

func trigger_selection() -> void:
	observed_selection=owner_map.selected;selection_age=0;start_weights=weights.duplicate()
func _process(delta:float) -> void:
	if not owner_map.app.application_active or owner_map.app.modal:return
	selection_age+=delta
	aurora_time+=delta
	var t:=1-pow(1-clampf(selection_age/ENTER_SECONDS,0,1),3)
	for key in weights:weights[key]=lerpf(start_weights.get(key,weights[key]),1.0 if key==owner_map.selected else 0.0,t)
	refresh()
func bottom(key:String) -> Vector2:return owner_map.map_point(key)
func base_size(key:String) -> Vector2:
	var box:=Vector2(139,102) if key=="jeongok" else Vector2(187,138)
	var art:Vector2=miniature(key).get_size()
	return art*minf(box.x/art.x,box.y/art.y)

func artifact_rect(key:String) -> Rect2:
	var weight:float=weights.get(key,0.0)
	var k:float=owner_map.ui_factor
	var amount:=lerpf(UNSELECTED_SCALE,SELECTED_SCALE,weight)
	var extent:=base_size(key)*amount*k*lerpf(1,1.2,owner_map.zoom-1)
	if key=="amsa":extent*=1.0+.37*owner_map.approach
	var lift:=0.0
	if key==owner_map.selected and selection_age<ENTER_SECONDS:
		var wave:=sin(PI*selection_age/ENTER_SECONDS)
		lift=wave*5*k
		extent*=1+wave*.065
	return Rect2(bottom(key)+Vector2(-extent.x*.5,-extent.y-lift),extent)

func settle() -> void:
	selection_age=1;observed_selection=owner_map.selected
	for key in RegionCatalog.REGIONS:weights[key]=1.0 if key==owner_map.selected else 0.0
	start_weights=weights.duplicate();refresh()

func name_rect(key:String) -> Rect2:
	var width:=122.0 if key=="amsa" else 115.0
	var k:float=owner_map.ui_factor
	return Rect2(Vector2(bottom(key).x-width*k*.5,bottom(key).y+2*k),Vector2(width,43)*k)

func hit_rect(key:String) -> Rect2:return artifact_rect(key).merge(name_rect(key))
func contains(key:String,at:Vector2) -> bool:
	return hit_rect(key).grow(2*owner_map.ui_factor).has_point(at)

func refresh() -> void:
	if observed_selection!=owner_map.selected:
		observed_selection=owner_map.selected;selection_age=1
		for key in RegionCatalog.REGIONS:weights[key]=1.0 if key==owner_map.selected else 0.0
		start_weights=weights.duplicate()
	var k:float=owner_map.ui_factor
	for key in auroras:
		var veil:ColorRect=auroras[key]
		veil.position=bottom(key)-AURORA_GROUND*k;veil.size=AURORA_SIZE*k
		veil.modulate.a=weights.get(key,0.0)*owner_map.kindle
		veil.modulate.b=1.0 if key=="amsa" else 1.8
		veil.modulate.r=1.0 if key=="amsa" else .29
		veil.visible=veil.modulate.a>.001
		veil.material.set_shader_parameter("phase",aurora_time)
		veil.material.set_shader_parameter("arrival",maxf(0,1-selection_age/RIPPLE_SECONDS) if key==owner_map.selected else 0.0)
	for key in images:
		var rect:=artifact_rect(key);images[key].position=rect.position;images[key].size=rect.size
		var nr:=name_rect(key);labels[key].position=nr.position;labels[key].size=nr.size/k;labels[key].scale=Vector2.ONE*k
		labels[key].modulate.a=1-owner_map.approach;shades[key].modulate.a=1-owner_map.approach
		shades[key].position=nr.position;shades[key].size=nr.size/k;shades[key].scale=Vector2.ONE*k
		var w:float=weights[key]*owner_map.kindle
		images[key].material.set_shader_parameter("focus",w)
		var pl:ColorRect=plates[key]
		pl.size=rect.size*Vector2(1.6,.65)
		pl.position=Vector2(rect.get_center().x,rect.end.y-rect.size.y*.16)-pl.size*.5
		pl.material.set_shader_parameter("light",w)
		var edge:StyleBoxFlat=shades[key].get_theme_stylebox("panel")
		var active:=Color("ffda70") if key=="amsa" else Color("abf4ff")
		edge.border_color=(Color("dbaf6c") if key=="amsa" else Color("9ea49e")).lerp(active,w)
		edge.bg_color=(Color("482810f5") if key=="amsa" else Color("162630ea")).lerp(Color("75370e") if key=="amsa" else Color("123d4c"),w)
	queue_redraw()

func _draw() -> void:
	var k:float=owner_map.ui_factor
	for key in images:
		var rect:=artifact_rect(key)
		var center:=Vector2(rect.get_center().x,bottom(key).y-rect.size.y*.12)
		var w:float=weights[key]*owner_map.kindle
		draw_set_transform(center,0,Vector2(1,.29))
		if w>0:
			var glow:=Color("ffcf57") if key=="amsa" else Color("b0f6ff")
			for i in 6:
				draw_arc(Vector2.ZERO,rect.size.x*(.54+i*.012),0,TAU,64,Color(glow,(.145-i*.023)*w),4*k,true)
			draw_arc(Vector2.ZERO,rect.size.x*.55,0,TAU,72,Color(glow,w*.78),2.7*k,true)
			if selection_age<RIPPLE_SECONDS:
				var t:=selection_age/RIPPLE_SECONDS
				draw_arc(Vector2.ZERO,rect.size.x*(.56+t*.16),0,TAU,72,Color(glow,w*(1-t)*.78),3*k,true)
		draw_set_transform(Vector2.ZERO)
