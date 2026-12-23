class_name ConstructionHudArt
extends RefCounted
## Figma5967:128–130 at1025×579. Screen-space pixels never inherit world zoom.
const UNIT := 1280.0/1025.0
const ROOT := "res://assets/ui/construction-hud-00127/"
const FINAL := "res://assets/ui/construction-hud-final-00130/"
static var cache:Dictionary={}
const DIMS := {"icon-dim.png":[Vector2(22,16.5),7.,.29],"amount-dim.png":[Vector2(9.5,4.5),2.5,.58],"progress-dim.png":[Vector2(71,24.5),5.5,.39],"upgrade-dim.png":[Vector2(53.28,40.32),6.5,.32],"demolish-dim.png":[Vector2(51.84,41.76),6.5,.32],"action-label-dim.png":[Vector2(26,7.5),3.,.56]}
static func texture(file:String)->Texture2D:
	if not cache.has(file):cache[file]=load(file if file.begins_with("res://") else ROOT+file)
	return cache[file]
static func picture(parent:Node,file:String,rect:Rect2,id:String="")->TextureRect:
	var image:=TextureRect.new();image.name=id if not id.is_empty() else file.get_basename()
	if DIMS.has(file):
		# Godot SVG import omits Gaussian filters; Figma PNG exports bake the
		# backdrop. Keep the approved ellipse/radius/opacity in a soft mask.
		image.texture=GradientTexture2D.new()
		var spec:Array=DIMS[file];var dim:=ShaderMaterial.new();dim.shader=preload("res://shaders/construction_soft_dim.gdshader")
		dim.set_shader_parameter("dimensions",rect.size);dim.set_shader_parameter("radius",spec[0]);dim.set_shader_parameter("sigma",spec[1]);dim.set_shader_parameter("opacity",spec[2]);image.material=dim
	else:image.texture=texture(file)
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.position=rect.position*UNIT;image.size=rect.size*UNIT;image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if file.ends_with("dim.png"):image.z_index=-2
	parent.add_child(image);return image
static func caption(parent:Node,text:String,rect:Rect2,point:float)->Label:
	var label:=Label.new();label.text=text;label.position=rect.position*UNIT;label.size=rect.size*UNIT
	label.add_theme_font_override("font",VillageHudArt.font());label.add_theme_font_size_override("font_size",roundi(point*UNIT))
	label.add_theme_color_override("font_color",Color("fff9ea"));label.add_theme_color_override("font_shadow_color",Color("0d120ae6"))
	label.add_theme_constant_override("shadow_offset_y",1);label.add_theme_constant_override("shadow_outline_size",2)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(label);return label
static func blur(parent:Node,rect:Rect2)->void:
	var patch:=ColorRect.new();patch.name="LocalBackgroundBlur";patch.position=rect.position*UNIT;patch.size=rect.size*UNIT
	patch.z_index=-3
	var material:=ShaderMaterial.new();material.shader=preload("res://shaders/construction_local_blur.gdshader");patch.material=material
	patch.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(patch)
static func button(parent:Node,file:String,rect:Rect2,id:String)->DemoButton:
	var control:=DemoButton.new();control.name=id;control.focus_mode=Control.FOCUS_NONE
	var pixels:=rect.size*UNIT
	control.size=pixels.max(Vector2(44,44));control.custom_minimum_size=control.size
	control.position=rect.position*UNIT-(control.size-pixels)*.5
	for state in ["normal","hover","pressed","disabled","focus"]:control.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	parent.add_child(control);picture(control,file,Rect2((control.size-pixels)*.5/UNIT,rect.size),"Icon");control.enable_art_feedback();return control
static func install_action(control:DemoButton,key:String)->void:
	control.text="";control.custom_minimum_size=Vector2(72,82)*UNIT;control.size=control.custom_minimum_size;control.set_meta("integrated_art",true)
	for state in ["normal","hover","pressed","disabled","focus"]:control.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	control.set_meta("action_kind",key)
	var dim_rect:=Rect2(0,10,72,61)
	blur(control,dim_rect);picture(control,"icon-dim.png",dim_rect,"LocalDim")
	# Final PNG contains the front-facing icon and its own gold/ruby/obsidian
	# nameplate. Never add the superseded shared stone plate behind it.
	var icon:=picture(control,FINAL+key+"-on.png",Rect2(1,0,70,65),"ActionIcon")
	icon.z_index=2
	var group:=Control.new();group.name="LabelLayers";group.z_index=3;group.mouse_filter=Control.MOUSE_FILTER_IGNORE;control.add_child(group)
	var label:=caption(group,"업그레이드" if key=="upgrade" else "철거",Rect2(3.5,46.5,65,17),10);label.name="ActionName"
	label.add_theme_color_override("font_color",Color("f1ead9"))
	control.enable_art_feedback()
static func refresh_action(control:DemoButton)->void:
	var key:String=control.get_meta("action_kind")
	control.art_feedback.get_node("ActionIcon").texture=texture(FINAL+key+("-off.png" if control.disabled else "-on.png"))
	var icon:TextureRect=control.art_feedback.get_node("ActionIcon")
	if key=="upgrade" and not control.disabled:
		if icon.material==null:
			var ink:=ShaderMaterial.new();ink.shader=preload("res://shaders/construction_upgrade_yellow.gdshader");icon.material=ink
	else:icon.material=null
	var label:Label=control.art_feedback.get_node("LabelLayers/ActionName")
	label.add_theme_color_override("font_color",Color("d4d4d6") if control.disabled else Color("fff5eb"))
	control.modulate.a=.8 if control.disabled else 1.
static func place_group(app:Node,desired:Vector2,extent:Vector2)->Vector2:
	var lower:float=app.h-app.safe.y
	if is_instance_valid(app.action_row) and app.action_row.is_visible_in_tree():lower=minf(lower,app.action_row.global_position.y-6)
	return desired.clamp(app.safe,Vector2(maxf(app.safe.x,app.w-app.safe.x-extent.x),maxf(app.safe.y,lower-extent.y)))

# Check only once per presentation so passing villagers never move the cancel target.
static func resident_above128(app:Node,box:Rect2)->bool:
	for actor in app.world.residents:
		if not is_instance_valid(actor) or not actor.is_visible_in_tree():continue
		var xf:Transform2D=actor.get_global_transform_with_canvas()
		if box.intersects(xf*Rect2(-31,-114,62,115)):return true
	return false
