class_name ConstructionHudArt
extends RefCounted
## Figma5967:128–130 at1025×579. Screen-space pixels never inherit world zoom.
const UNIT := 1280.0/1025.0
const ROOT := "res://assets/ui/construction-hud-00127/"
static var cache:Dictionary={}
const DIMS := {"icon-dim.png":[Vector2(22,16.5),7.,.29],"amount-dim.png":[Vector2(9.5,4.5),2.5,.58],"progress-dim.png":[Vector2(71,24.5),5.5,.39],"upgrade-dim.png":[Vector2(53.28,40.32),6.5,.32],"demolish-dim.png":[Vector2(51.84,41.76),6.5,.32],"action-label-dim.png":[Vector2(26,7.5),3.,.56]}
static func texture(file:String)->Texture2D:
	if not cache.has(file):cache[file]=load(ROOT+file)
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
	var dim_rect:=Rect2(-31.28,-17.32,132.56,106.64) if key=="upgrade" else Rect2(-29.84,-13.76,129.68,109.52)
	blur(control,dim_rect);picture(control,key+"-dim.png",dim_rect,"LocalDim")
	var plate:=Control.new();plate.name="ObsidianLayers";plate.mouse_filter=Control.MOUSE_FILTER_IGNORE;control.add_child(plate)
	picture(plate,"obsidian-ground-shadow.png",Rect2(0,43,72,38),"GroundShadow")
	picture(plate,"obsidian-base.png",Rect2(5,39.5,60,29),"ObsidianPlate")
	picture(plate,"obsidian-contact-shadow.png",Rect2(8,39,60,28),"ContactShadow")
	picture(control,key+".png",Rect2(16,-.025,38,52) if key=="upgrade" else Rect2(14.75,5.505,40.5,46.5),"ActionIcon")
	control.get_node("ActionIcon").z_index=1
	var group:=Control.new();group.name="LabelLayers";group.mouse_filter=Control.MOUSE_FILTER_IGNORE;control.add_child(group)
	group.z_index=2
	picture(group,"action-label-dim.png",Rect2(3,52.5,64,27),"LabelDim")
	var label:=caption(group,"업그레이드" if key=="upgrade" else "철거",Rect2(4,57.5,62,17),10.3 if key=="upgrade" else 11.1);label.name="ActionName"
	control.enable_art_feedback()
static func refresh_action(control:DemoButton)->void:
	control.art_feedback.get_node("ActionIcon").modulate=Color(.55,.55,.55) if control.disabled else Color.WHITE
	control.art_feedback.get_node("LabelLayers").modulate=Color(.65,.65,.65) if control.disabled else Color.WHITE
static func place_group(app:Node,desired:Vector2,extent:Vector2)->Vector2:
	var lower:float=app.h-app.safe.y
	if is_instance_valid(app.action_row) and app.action_row.is_visible_in_tree():lower=minf(lower,app.action_row.global_position.y-6)
	return desired.clamp(app.safe,Vector2(maxf(app.safe.x,app.w-app.safe.x-extent.x),maxf(app.safe.y,lower-extent.y)))
