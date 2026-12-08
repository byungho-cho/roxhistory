extends Control
## Shared visuals only: each encounter still owns skill mapping, SP and costs.
signal requested(action:String)
const Art=preload("res://scripts/hunt_match_art.gd")
const FIGMA_FINAL := "res://assets/ui/d0097/figma-final/"
const PORTRAIT_SIZE:=118.0
const RIGHT_HUD_SCALE := .75 # 1.5 times the previously published panel.
const RIGHT_BADGE_POSITION := Vector2(52.6, -4.0)
const RIGHT_ROW_HEIGHT := 183.515 * RIGHT_HUD_SCALE
const RIGHT_ROW_PITCH := 204.0 * RIGHT_HUD_SCALE
const SKILL_BOX_LIGHT_ALPHA:=.50
const FACTOR:=.66
const PORTRAITS={"hangyeol":preload(FIGMA_FINAL+"portrait-han.png"),"uram":preload(FIGMA_FINAL+"portrait-uram.png"),"saebom":preload(FIGMA_FINAL+"portrait-saebom.png"),"gahui":preload("res://assets/ui/hero-level-up/gahui-portrait-original.png"),"bau":preload("res://assets/ui/hero-level-up/bau-portrait-original.png")}
const HUNT_HAN_IDLE := preload(FIGMA_FINAL+"portrait-han.png")
const HUNT_HAN_HIT := preload("res://assets/ui/hunt-combat-portraits/han-hit.png")
const HUNT_HAN_DEFEATED := preload("res://assets/ui/hunt-combat-portraits/han-defeated.png")
const ORDINARY={"hangyeol":preload(FIGMA_FINAL+"han-2sp.png"),"uram":preload(FIGMA_FINAL+"uram-2sp.png"),"saebom":preload(FIGMA_FINAL+"saebom-2sp.png"),"gahui":preload("res://assets/ui/hero-level-up/gahui-preview-2sp.svg"),"bau":preload("res://assets/ui/hero-level-up/bau-preview-2sp.svg")}
const LINKED={"hangyeol":preload(FIGMA_FINAL+"han-3sp.png"),"uram":preload(FIGMA_FINAL+"uram-3sp.png"),"saebom":preload(FIGMA_FINAL+"saebom-3sp.png"),"gahui":preload("res://assets/ui/hero-level-up/gahui-preview-3sp.svg"),"bau":preload("res://assets/ui/hero-level-up/bau-preview-3sp.svg")}
const ORB_FULL=preload(FIGMA_FINAL+"orb-full.png")
const ORB_EMPTY=preload(FIGMA_FINAL+"orb-empty.svg")
var badge_button:Button
var portrait_button:Button
var chain_button:Button
var background:Panel
var frame:Panel
var portrait:TextureRect
var badge:Panel
var badge_art:TextureRect
var badge_glow:TextureRect
var chain_art:TextureRect
var near_mode:=false
var warm_glow:TextureRect
var chain_glow:TextureRect
var orbs:Array[TextureRect]=[]
var orb_lights:Array[TextureRect]=[]
var orb_light_progress:Array[float]=[1.0,0.0,0.0]
var names:Label
var name_strip:Panel
var chain_frame:Panel
var duel_ready_feedback:=false
var normal_flash:TextureRect
var badge_flash:TextureRect
var linked_flash:TextureRect
var right_combat_layout := false
var normal_border_arc:Control
var badge_border_arc:Control
var linked_outer_glow:Control
var hp:TextureProgressBar # Hidden compatibility state; HP is displayed overhead.
var sp_label:Label # Hidden: no separate SP text is drawn.
var normal_ready:=false
var chain_ready:=false
var chain_allowed:=true
var normal_age:=0.0
var chain_age:=0.0
var phase:=0.0
var charge_transfer:Control
var normal_entries:=0
var chain_entries:=0
var character:="hangyeol"
var chain_foreground:Control
var normal_threshold:=2.0
var chain_threshold:=3.0

func place_local_combat_hud(center_x:float)->void:
	# A shared test-only layout inside the existing responsive arena safe area.
	const HUD_SCALE:=1.5
	scale=Vector2.ONE*HUD_SCALE
	position=Vector2(center_x-PORTRAIT_SIZE*HUD_SCALE*.5,406.)

func place_right_combat_hud(right_top: Vector2) -> void:
	right_combat_layout = true
	scale = Vector2.ONE * RIGHT_HUD_SCALE
	position = right_top + Vector2(-138.6,64.025) * RIGHT_HUD_SCALE

func _apply_right_combat_layout() -> void:
	pass # The shared circular layout is built once for every encounter.

func _ready()->void:
	mouse_filter=MOUSE_FILTER_IGNORE;size=Vector2(138.6,144.31)
	portrait_button=_button(self,Rect2(20.6,0,118,118),"skill")
	(portrait_button as SkillInputButton).circle_center=Vector2(59,59)
	(portrait_button as SkillInputButton).circle_radius=46.5
	background=_panel(portrait_button,Rect2(0,0,118,118),Color("334550"),Color("201916"),59,5)
	background.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var mask=_panel(portrait_button,Rect2(4.5,4.5,109,109),Color.WHITE,Color.TRANSPARENT,54.5,0)
	mask.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
	warm_glow=Art.picture(mask,_glow([Color("526874"),Color("334550"),Color("24333c")],.64),Rect2(-4.5,-4.5,118,118))
	portrait=Art.picture(mask,PORTRAITS.hangyeol,Rect2(-7.5,11.5,124,104));portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	Art.picture(mask,preload(FIGMA_FINAL+"portrait-inner-rim.svg"),Rect2(-.8,-.8,110.6,110.6)).name="PortraitInnerRim"
	frame=_panel(portrait_button,Rect2(0,0,118,118),Color.TRANSPARENT,Color("201916"),59,5)
	frame.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var portrait_rim:=Control.new();portrait_rim.mouse_filter=MOUSE_FILTER_IGNORE;frame.add_child(portrait_rim)
	portrait_rim.draw.connect(func():portrait_rim.draw_arc(Vector2(59,59),56.75,0,TAU,128,Color("201916"),4.5,true))
	name_strip=_panel(self,Rect2(53.6,-10.5,52,21),Color("251b13"),Color(184./255.,143./255.,87./255.,.94),8,1)
	names=_label(name_strip,"한결",Rect2(0,0,52,21),13)
	badge_button=_button(self,Rect2(-60.25,41.75,70.5,70.5),"skill")
	(badge_button as SkillInputButton).circle_center=Vector2.ONE*35.25
	(badge_button as SkillInputButton).circle_radius=35.25
	badge=_panel(badge_button,Rect2(0,0,70.5,70.5),Color("0d2a22"),Color("c6a45c"),35.25,2)
	badge.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	badge_glow=Art.picture(badge,_glow([Color("32694f"),Color("1d4838"),Color("0d2a22")],.60),Rect2(0,0,70.5,70.5))
	_surface(badge_glow,70.5,Color("c6a45c"),2.3)
	badge_art=Art.picture(badge,ORDINARY.hangyeol,Rect2(6,6,58.5,58.5));badge_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mask_icon(badge_art,31.8)
	chain_button=_button(self,Rect2(-68.025,-70.025,106.05,106.05),"chain")
	(chain_button as SkillInputButton).circle_center=Vector2.ONE*53.025
	(chain_button as SkillInputButton).circle_radius=53.025
	chain_frame=_panel(chain_button,Rect2(6,6,94.05,94.05),Color("122038"),Color("76b4ce"),47.025,2)
	chain_frame.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	chain_glow=Art.picture(chain_frame,_glow([Color("285473"),Color("1b394f"),Color("122038")],.59),Rect2(0,0,94.05,94.05))
	_surface(chain_glow,94.05,Color("76b4ce"),2.3)
	chain_foreground=Control.new();chain_foreground.mouse_filter=MOUSE_FILTER_IGNORE;chain_foreground.position=Vector2(6,6);chain_frame.add_child(chain_foreground)
	chain_art=Art.picture(chain_foreground,LINKED.hangyeol,Rect2(0,0,82.05,82.05));chain_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mask_icon(chain_art,43.575)
	for i in 3:
		var orb=Art.picture(self,ORB_EMPTY,Rect2(11.97,96.49,23,23));orb.visible=i==0;orbs.append(orb)
	hp=TextureProgressBar.new();hp.hide();add_child(hp);sp_label=Label.new();sp_label.hide();add_child(sp_label)
	normal_rim_halo=Art.picture(self,preload(FIGMA_FINAL+"normal-ready-rim.svg"),Rect2(-60.25,41.75,70.5,70.5))
	ultimate_rim_halo=Art.picture(self,preload(FIGMA_FINAL+"ultimate-ready-rim.svg"),Rect2(-62.025,-64.025,94.05,94.05))
	normal_border_arc=_electric(portrait_button,Vector2(59,59),56.75,false)
	badge_border_arc=_electric(badge,Vector2.ONE*35.25,34.1,false)
	linked_outer_glow=_electric(chain_frame,Vector2.ONE*47.025,45.875,true)
	reset("hangyeol")

class SkillInputButton extends Button:
	var finger:=-1
	var hit_extension:=Rect2()
	var circle_center:=Vector2.ZERO
	var circle_radius:=0.0
	func _has_point(at:Vector2)->bool:
		return at.distance_squared_to(circle_center)<=circle_radius*circle_radius if circle_radius>0.0 else Rect2(Vector2.ZERO,size).has_point(at) or hit_extension.has_point(at)
	func _gui_input(event:InputEvent)->void:
		if event is InputEventScreenTouch:
			if event.pressed and finger<0 and not disabled and _has_point(event.position):
				finger=event.index
				set_pressed_no_signal(true)
			elif not event.pressed and event.index==finger:
				finger=-1
				set_pressed_no_signal(false)
				if not disabled and not event.is_canceled() and _has_point(event.position):pressed.emit()
			accept_event()
		elif event is InputEventScreenDrag and event.index==finger:
			accept_event()

func _button(parent:Node,rect:Rect2,action:String)->Button:
	var b:=SkillInputButton.new()
	b.position=rect.position;b.size=rect.size;b.focus_mode=Control.FOCUS_NONE;b.mouse_filter=MOUSE_FILTER_STOP;b.action_mode=BaseButton.ACTION_MODE_BUTTON_RELEASE
	for state in ["normal","hover","pressed","disabled","focus"]:b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	b.pressed.connect(func():requested.emit(action));parent.add_child(b);return b

func cancel_touch() -> void:
	for button: SkillInputButton in [portrait_button, badge_button, chain_button]:
		button.finger = -1
		button.set_pressed_no_signal(false)

func _panel(parent:Node,rect:Rect2,bg:Color,border:Color,radius:float,width:int)->Panel:
	var p:=Panel.new();p.position=rect.position;p.size=rect.size;p.mouse_filter=MOUSE_FILTER_IGNORE
	var style:=StyleBoxFlat.new();style.bg_color=bg;style.border_color=border;style.set_border_width_all(width);style.set_corner_radius_all(roundi(radius));p.add_theme_stylebox_override("panel",style);parent.add_child(p);return p
func _label(parent:Node,value:String,rect:Rect2,px:int)->Label:
	var l:=Label.new();l.position=rect.position;l.size=rect.size;l.text=value;l.mouse_filter=MOUSE_FILTER_IGNORE;var font:=FontVariation.new();font.base_font=preload("res://assets/fonts/NotoSansKR.ttf");font.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):700.0};l.add_theme_font_override("font",font);l.add_theme_font_size_override("font_size",px);l.add_theme_color_override("font_color",Color("f7f0d9"));l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;parent.add_child(l);return l
func _rounded_glow(parent:Node,rect:Rect2,colors:Array,radius:float)->TextureRect:
	var mask:=_panel(parent,rect,Color.WHITE,Color.TRANSPARENT,radius,0)
	mask.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
	return Art.picture(mask,_glow(colors),Rect2(Vector2.ZERO,rect.size))
func _glow(colors:Array,middle:=.58)->GradientTexture2D:
	var texture:=GradientTexture2D.new();texture.width=96;texture.height=96;texture.fill=GradientTexture2D.FILL_RADIAL;texture.fill_from=Vector2(.5,.5);texture.fill_to=Vector2(1,.5);texture.gradient=Gradient.new();texture.gradient.offsets=PackedFloat32Array([0,middle,1]);texture.gradient.colors=PackedColorArray(colors);return texture
var portrait_feedback_enabled:=false
var hunt_han_portraits := false
var portrait_feedback_last_hp:=-1
var portrait_feedback_age:=0.0
var portrait_feedback_dead:=false
var portrait_feedback_material:ShaderMaterial
var portrait_hurt_textures:Dictionary={}
const PORTRAIT_WOUND_SECONDS:=1.20

func enable_portrait_damage_feedback()->void:
	if portrait_feedback_enabled:return
	portrait_feedback_enabled=true
	var shader:=Shader.new()
	shader.code="""shader_type canvas_item;
	uniform float wound = 0.0;
	uniform bool defeated = false;
	uniform bool has_hurt_art = false;
	uniform sampler2D hurt_art : source_color, filter_linear;
	uniform bool has_defeated_art = false;
	uniform sampler2D defeated_art : source_color, filter_linear;
	void fragment(){
		vec4 original=COLOR;
		if(defeated && has_defeated_art){
			original=texture(defeated_art,UV);
		}else if(!defeated && has_hurt_art && wound>0.0){
			vec4 hurt=texture(hurt_art,UV);
			float blended_alpha=mix(original.a,hurt.a,wound);
			original=vec4(mix(original.rgb*original.a,hurt.rgb*hurt.a,wound)/max(.001,blended_alpha),blended_alpha);
		}
		vec3 rgb=original.rgb;
		float luma=dot(rgb, vec3(.2126,.7152,.0722));
		if(defeated && !has_defeated_art){ rgb=mix(rgb, vec3(luma),.94)*.57; }
		COLOR=vec4(rgb,original.a);
	}"""
	portrait_feedback_material=ShaderMaterial.new()
	portrait_feedback_material.shader=shader
	portrait.material=portrait_feedback_material
	_load_portrait_hurt_art(character)

func clear_portrait_damage_feedback()->void:
	portrait_feedback_last_hp=-1
	portrait_feedback_age=0.
	portrait_feedback_dead=false
	if portrait_feedback_enabled:
		portrait_feedback_material.set_shader_parameter("wound",0.0)
		portrait_feedback_material.set_shader_parameter("defeated",false)

func _sync_portrait_damage_feedback(health:int,living:bool,delta:float)->void:
	if not portrait_feedback_enabled:return
	portrait_feedback_age=maxf(0.,portrait_feedback_age-maxf(0.,delta))
	portrait_feedback_dead=not living or health<=0
	if portrait_feedback_dead:portrait_feedback_age=0.
	elif portrait_feedback_last_hp>health:portrait_feedback_age=PORTRAIT_WOUND_SECONDS
	portrait_feedback_last_hp=health
	var wound:=smoothstep(0.,.47,portrait_feedback_age)
	portrait_feedback_material.set_shader_parameter("wound",wound)
	portrait_feedback_material.set_shader_parameter("defeated",portrait_feedback_dead)


func _load_portrait_hurt_art(id:String)->void:
	if not portrait_feedback_enabled:return
	var authored_han := hunt_han_portraits and id == "hangyeol"
	portrait_feedback_material.set_shader_parameter("has_defeated_art",authored_han)
	if authored_han:
		portrait_feedback_material.set_shader_parameter("defeated_art",HUNT_HAN_DEFEATED)
		portrait_feedback_material.set_shader_parameter("has_hurt_art",true)
		portrait_feedback_material.set_shader_parameter("hurt_art",HUNT_HAN_HIT)
		return
	if not portrait_hurt_textures.has(id):
		var path:="res://assets/ui/test55-portraits/"+id+"-hurt.png"
		if ResourceLoader.exists(path,"Texture2D"):
			portrait_hurt_textures[id]=ResourceLoader.load(path,"Texture2D")
		elif FileAccess.file_exists(path):
			var input_image:=Image.load_from_file(path)
			if not input_image.is_empty():portrait_hurt_textures[id]=ImageTexture.create_from_image(input_image)
	var hurt:Texture2D=portrait_hurt_textures.get(id)
	portrait_feedback_material.set_shader_parameter("has_hurt_art",hurt!=null)
	if hurt!=null:portrait_feedback_material.set_shader_parameter("hurt_art",hurt)

func reset(id:String)->void:
	character=id;normal_ready=false;chain_ready=false;normal_age=0;chain_age=0;phase=0;normal_entries=0;chain_entries=0
	near_mode=false
	orb_light_progress.assign([1.0,0.0,0.0])
	_load_portrait_hurt_art(id)
	portrait.texture = HUNT_HAN_IDLE if hunt_han_portraits and id == "hangyeol" else PORTRAITS[id]
	badge_art.texture=ORDINARY[id];chain_art.texture=LINKED[id];names.text={"hangyeol":"한결","uram":"우람","saebom":"새봄","gahui":"가희","bau":"바우"}[id]
	portrait_button.accessibility_name=names.text+" 일반 스킬"
	chain_button.accessibility_name=names.text+" 궁극기"
	portrait.size=Vector2(108,96) if id=="uram" else Vector2(124,104)
	portrait.position=Vector2(.5,12.5) if id=="uram" else Vector2(-7.5,11.5)
	chain_glow.texture=_glow([Color("285473"),Color("1b394f"),Color("122038")],.59)
	badge_glow.texture=_glow([Color("32694f"),Color("1d4838"),Color("0d2a22")],.60)
	sync(1,100,100,true,true,0)
	clear_portrait_damage_feedback()
var chain_border_speed:=1.0
var chain_border_age:=0.0

func sync(sp:float,health:int,max_health:int,living:bool,input_available:bool,delta:float,chain_input_available:Variant=null)->void:
	var ordinary:=living and sp+.000001>=normal_threshold
	var linked:=chain_allowed and living and sp+.000001>=chain_threshold
	# Figma keeps the colored surfaces and rims unchanged; only the artwork dims.
	if ordinary and not normal_ready:normal_entries+=1
	if linked and not chain_ready:chain_entries+=1
	normal_ready=ordinary;chain_ready=linked
	portrait_button.disabled=not ordinary or not input_available
	badge_button.disabled=portrait_button.disabled
	chain_button.disabled=not linked or not (input_available if chain_input_available==null else bool(chain_input_available))
	badge.show();chain_button.visible=chain_allowed
	_sync_icon_mask_size(badge_art)
	_sync_icon_mask_size(chain_art)
	badge_art.modulate.a=1.0 if ordinary else .3
	chain_art.modulate.a=1.0 if linked else .3
	portrait.modulate=Color.WHITE if living else Color(.5,.5,.5,1)
	hp.max_value=max_health;hp.value=health
	_sync_portrait_damage_feedback(health,living,delta)
	orbs[0].texture=ORB_FULL if living and sp>=1.0 else ORB_EMPTY
	for i in range(1,3):orbs[i].hide()
	normal_age=normal_age+maxf(0.,delta) if ordinary else 0.
	chain_age=chain_age+maxf(0.,delta) if linked else 0.
	normal_rim_halo.visible=ordinary
	ultimate_rim_halo.visible=linked and chain_allowed
	normal_rim_halo.modulate.a=_ready_rim_alpha(normal_age,false)
	ultimate_rim_halo.modulate.a=_ready_rim_alpha(chain_age,true)
	normal_border_arc.update_ready(not portrait_button.disabled,normal_age)
	badge_border_arc.update_ready(not badge_button.disabled,normal_age)
	linked_outer_glow.update_ready(not chain_button.disabled,chain_age)

func set_saebom_distance_icon(close_mode:bool,skill:Texture2D)->void:
	if character!="saebom":return
	if near_mode!=close_mode:
		near_mode=close_mode
		badge_art.texture=skill if close_mode else ORDINARY.saebom

func enable_duel_ready_feedback()->void:
	duel_ready_feedback=true # Readiness is shown only on stationary circular rims.

const CIRCLE_SURFACE_SHADER := """
shader_type canvas_item;
uniform vec4 rim_color : source_color = vec4(.46,.71,.81,1.);
uniform float diameter = 62.7;
uniform float rim_width = 2.3;
uniform float rim_opacity = .93;
void fragment(){
 vec2 p=(UV-vec2(.5))*diameter;
 float radius=diameter*.5;
 float distance=length(p);
 float shape=1.-smoothstep(radius-.6,radius+.15,distance);
 float edge=smoothstep(radius-rim_width-.45,radius-rim_width+.3,distance);
 vec4 base=COLOR;
 COLOR=vec4(mix(base.rgb,rim_color.rgb,edge*rim_opacity),base.a*shape);
}
"""
const CIRCLE_ART_SHADER := """
shader_type canvas_item;
uniform vec2 art_size = vec2(39.);
uniform float radius = 21.0;
void fragment(){
 float d=length((UV-vec2(.5))*art_size);
 COLOR.a*=1.-smoothstep(radius-.4,radius+.4,d);
}
"""
var normal_rim_halo:TextureRect
var ultimate_rim_halo:TextureRect
const READY_RIM_NORMAL_TIMES := [0.,.06,.185,.305,.5,1.]
const READY_RIM_ULTIMATE_TIMES := [0.,.135,.26,.38,.5,1.]
const READY_RIM_VALUES := [.46,1.,.74,.9,.74,.74]
func _ready_rim_alpha(age:float,ultimate:bool)->float:
	# Figma 5371:2 / 5371:22 share the authored two-second opacity timeline.
	var times:Array=READY_RIM_ULTIMATE_TIMES if ultimate else READY_RIM_NORMAL_TIMES
	var phase:=fposmod(age,2.)/2.
	for i in range(1,times.size()):
		if phase<=times[i]:return lerpf(READY_RIM_VALUES[i-1],READY_RIM_VALUES[i],(phase-times[i-1])/(times[i]-times[i-1]))
	return .74
func _circle_material(code:String)->ShaderMaterial:
	var shader:=Shader.new();shader.code=code
	var material:=ShaderMaterial.new();material.shader=shader
	return material
func _surface(target:TextureRect,diameter:float,color:Color,width:float)->void:
	target.material=_circle_material(CIRCLE_SURFACE_SHADER)
	target.material.set_shader_parameter("diameter",diameter)
	target.material.set_shader_parameter("rim_color",color)
	target.material.set_shader_parameter("rim_width",width)
func _mask_icon(target:TextureRect,radius:float)->void:
	target.material=_circle_material(CIRCLE_ART_SHADER)
	_sync_icon_mask_size(target)
	target.material.set_shader_parameter("radius",radius)
func _sync_icon_mask_size(target:TextureRect)->void:
	if target.texture==null or target.material==null:return
	var texture_id:=target.texture.get_instance_id()
	if target.get_meta("circle_mask_texture",0)==texture_id:return
	target.set_meta("circle_mask_texture",texture_id)
	var texture_size:=target.texture.get_size()
	var drawn_size:=texture_size*minf(target.size.x/texture_size.x,target.size.y/texture_size.y)
	target.material.set_shader_parameter("art_size",drawn_size)

func _electric(parent:Control,center:Vector2,radius:float,ultimate:bool)->Control:
	var ring=preload("res://scripts/ready_circle_electricity.gd").new()
	ring.position=center;ring.radius=radius
	if ultimate:ring.tint=Color("67cfff")
	parent.add_child(ring)
	ring.hide()
	return ring
