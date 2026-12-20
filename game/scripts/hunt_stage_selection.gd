extends Control
const Field=preload("res://scripts/field_skin.gd")

const HUNT_CHAPTER_ONE := preload("res://scripts/hunt_chapter_one_catalog.gd")
const FINAL_ART := "res://assets/ui/hunt-selection-01-final/"
const DESIGN := Vector2(1672,941)
const PREPARE_ORIGINAL_Y := 769.0
const PREPARE_VISIBLE_HEIGHT := 92.0
const MEADOW := Vector2(2000,720)
const FINAL_FIELD := preload("res://assets/ui/ch01-hill/selection.png")
const BOAR := preload("res://assets/ui/ch01-hill/landing.png")
const CELL := Vector2(360,300)
const ENTRY_DELAY := .26
const ENTRY_FPS := 30.0
const LAND_FRAME := 20
const REST_FRAME := 31
const BREATH_START := REST_FRAME + 1
const SNORT_START := BREATH_START + 12
const FLIGHT_TIME := LAND_FRAME / ENTRY_FPS
const TOUCHDOWN := ENTRY_DELAY + FLIGHT_TIME
const ENTRY_END := ENTRY_DELAY + REST_FRAME / ENTRY_FPS
const SERIF := preload(FINAL_ART + "NotoSerifKR-Black.ttf")
const AUTO_HUNT_FONT := preload(FINAL_ART + "auto-hunt-NotoSerifKR-Black.ttf")
const CAMP_SHADER := preload("res://assets/ui/ch01-hill/fire.gdshader")
const PANEL_SCALE := 1.04
const CAMP_OFFSET := Vector2(148,0)
const LANDSCAPE := preload("res://assets/ui/ch01-hill/breeze.gdshader")
# Visible widths on the 1672-wide design canvas, independent of PNG padding.
const STONE_GAP := 27.
const STONE_BASE := 697.
const STONE_WIDTHS := [108.,108.,108.,108.,121.,108.,108.,108.,108.,129.]
const IDLE_EXTRA := preload("res://assets/ui/ch01-hill/idle.png")

func stone_rect(slot:int)->Rect2:
	var x:=(DESIGN.x-float(STONE_WIDTHS.reduce(func(total,width):return total+width))-(STONE_WIDTHS.size()-1)*STONE_GAP)*.5
	for i in slot:x+=STONE_WIDTHS[i]+STONE_GAP
	var height:=112. if slot==9 else 79. if slot==4 else 75.
	return Rect2(x,STONE_BASE-height,STONE_WIDTHS[slot],height)

const D0097 := "res://assets/ui/d0097/"
const NUMBER_SIZE := 42
const NUMBER_BOX := Vector2(110, 88)
const DIGIT_CAP_HEIGHT := .733
const SELECTION_SECONDS := .23
const ORBIT_DELAY := .12
const STONE_ART := [
	"stage-01-selected.png", "stage-02-cleared.png", "stage-03-next.png", "stage-04-base.png",
	"stage-05-base.png", "stage-06-base.png", "stage-07-base.png", "stage-08-base.png",
	"stage-09-base.png", "stage-10-base.png",
]
const ORBIT_GLOW := """
shader_type canvas_item;
varying vec4 tint;
uniform float pulse = 0.0;

void vertex() { tint = COLOR; }

void fragment() {
	vec4 stone_glow = texture(TEXTURE, UV);
	vec2 spot = (UV - vec2(.835, .835)) * vec2(9.0, 11.0);
	float flash = exp(-dot(spot, spot)) * pulse;
	COLOR = vec4(mix(stone_glow.rgb, vec3(1.0, .90, .62), flash),
		max(stone_glow.a, .42 * flash)) * tint;
}
"""
const STONE_BLEND := """
shader_type canvas_item;
varying vec4 tint;
uniform sampler2D selected_texture : source_color, filter_linear;
uniform float selection = 0.0;

void vertex() { tint = COLOR; }

void fragment() {
	vec4 idle = texture(TEXTURE, UV);
	vec4 selected = texture(selected_texture, UV);
	float alpha = mix(idle.a, selected.a, selection);
	vec3 rgb = mix(idle.rgb * idle.a, selected.rgb * selected.a, selection);
	COLOR = vec4(rgb / max(alpha, .0001), alpha) * tint;
}
"""

class StageAppearance:
	var tile: DemoButton
	var rock: TextureRect
	var number: Label
	var orbit: TextureRect
	var contact: TextureRect
	var halo: TextureRect
	var marker: TextureRect
	var dim := Color.WHITE
	var number_color: Color
	var shadow_color: Color
	var selection := 0.0
	var pulse := 0.0
	var transition: Tween

	func paint(weight: float) -> void:
		selection = weight
		contact.modulate.a=.84+.16*weight
		if halo != null: halo.modulate.a = weight
		rock.modulate = dim
		if rock.material != null and not rock.has_meta("next_sheen"):
			rock.material.set_shader_parameter("selection", weight)
		number.scale = Vector2.ONE
		number.add_theme_color_override("font_color", number_color)
		number.add_theme_color_override("font_shadow_color", shadow_color)

	func paint_pulse(value: float) -> void:
		pulse = value
		orbit.material.set_shader_parameter("pulse", value)

	func show_selection(selected: bool, animate: bool) -> void:
		var target := 1.0 if selected else 0.0
		if transition != null: transition.kill()
		if not animate:
			paint(target)
			if orbit != null: orbit.modulate.a = target
			if marker != null: marker.modulate.a = 1.0 - target
			return
		# The chosen stone changes immediately; only its light pulses.
		if selected: paint(target)
		transition = tile.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		transition.tween_method(paint, selection, target, SELECTION_SECONDS)
		if marker != null:
			transition.tween_property(marker, "modulate:a", 1.0 - target, .18)
		if orbit == null: return
		if selected:
			transition.tween_property(orbit, "modulate:a", 1.0, .11).set_delay(ORBIT_DELAY)
			transition.tween_method(paint_pulse, pulse, 1.0, .11).set_delay(ORBIT_DELAY)
			transition.chain().tween_method(paint_pulse, 1.0, 0.0, .21)
		else:
			transition.tween_property(orbit, "modulate:a", 0.0, .15)
			transition.tween_method(paint_pulse, pulse, 0.0, .15)

var app: Node
var page: Control
var top_group: Control
var footer: Control
var chapter_title: Label
var chapter_number: Label
var stage_appearances: Dictionary[int, StageAppearance] = {}
var prepare_button: DemoButton
var auto_hunt_button: DemoButton
var orbit_shader := Shader.new()
var selection_halo: GradientTexture2D
var stone_blend_shader := Shader.new()
var backdrop: TextureRect
var landscape:=ShaderMaterial.new()
var planes:Array[ShaderMaterial]=[]
var contact_gradient:=GradientTexture2D.new()
var pollen:Node2D
var camp_idle: Node2D
var sparks: Node2D
var camp_age := 0.0
var camp_material := ShaderMaterial.new()
var static_motion := false
var boar: TextureRect
var shadow: TextureRect
var breath_layer: Control
var boar_frame := AtlasTexture.new()
var frame_index := -1
var elapsed := 0.0
var entry_presented := false
var wildlife:=preload("res://scripts/chapter_selection_audio.gd").new()
var skip_hint: Label
var skip_mouse := false
var skip_touch := -1
var skip_entrance := false
var entry_finished := false
var idle_elapsed := 0.0
var regular_font := FontVariation.new()
var bold_font := FontVariation.new()
const EYE_OPEN := preload("res://assets/ui/ch01-hill/eye-open.svg")
const EYE_CLOSED := preload("res://assets/ui/ch01-hill/eye-closed.svg")
const INFO_FADE_SECONDS := .25
var info_button: DemoButton
var eye_icon: TextureRect
var info_hidden := false
var info_opacity := 1.0
var enemy_info: Panel
var information_stage := -1
var information_revealed := false
var information_stone:TextureRect
var information_loading:=false
const INFORMATION_STONE_GAP:=80.0
var sparrow:TextureRect
var sparrow_flight:Tween
var next_shine_age:=0.0

func _ready() -> void:
	orbit_shader.code = ORBIT_GLOW
	stone_blend_shader.code = STONE_BLEND
	var halo_stops := Gradient.new()
	halo_stops.offsets = PackedFloat32Array([0.0, .42, 1.0])
	halo_stops.colors = PackedColorArray([Color(1.0, .79, .29, .60), Color(1.0, .75, .24, .23), Color(1.0, .73, .22, 0.0)])
	selection_halo = GradientTexture2D.new()
	selection_halo.gradient = halo_stops
	selection_halo.width = 256
	selection_halo.height = 256
	selection_halo.fill = GradientTexture2D.FILL_RADIAL
	selection_halo.fill_from = Vector2(.5, .5)
	selection_halo.fill_to = Vector2(1.0, .5)
	var weight := TextServerManager.get_primary_interface().name_to_tag("wght")
	regular_font.base_font=FigmaArt.NOTO
	regular_font.variation_opentype={weight:400.0}
	bold_font.base_font=FigmaArt.NOTO
	bold_font.variation_opentype={weight:700.0}
	app.warm_hunt_resources()
	mouse_filter=Control.MOUSE_FILTER_STOP
	clip_contents=true
	backdrop=app.picture(self,FINAL_FIELD,Rect2())
	landscape.shader=LANDSCAPE
	backdrop.material=landscape
	planes.append(landscape)
	for i in [1,2]:
		var plane:=TextureRect.new()
		plane.name="Campsite" if i==1 else "NearGrass"
		plane.texture=FINAL_FIELD
		plane.mouse_filter=Control.MOUSE_FILTER_IGNORE
		plane.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		backdrop.add_child(plane)
		plane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var mat:=ShaderMaterial.new()
		mat.shader=LANDSCAPE
		mat.set_shader_parameter("depth_band",i)
		planes.append(mat)
		plane.material=mat
	pollen=Node2D.new()
	pollen.draw.connect(draw_pollen)
	add_child(pollen)
	backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var gradient := Gradient.new()
	gradient.offsets=PackedFloat32Array([0.,.5,1.])
	var soft := GradientTexture2D.new()
	gradient.colors=PackedColorArray([Color(.16,.083,.041,.67),Color(.23,.12,.04,.29),Color(.23,.12,.04,0)])
	soft.gradient=gradient
	soft.width=256
	soft.height=64
	soft.fill=GradientTexture2D.FILL_RADIAL
	soft.fill_from=Vector2(.5,.5)
	soft.fill_to=Vector2(1,.5)
	var shade:=Gradient.new()
	shade.offsets=PackedFloat32Array([0.,.5,.78,1.])
	shade.colors=PackedColorArray([Color(.12,.085,.018,.34),Color(.14,.10,.02,.30),Color(.16,.12,.02,.13),Color(.15,.12,.02,0)])
	contact_gradient.gradient=shade
	contact_gradient.width=192
	contact_gradient.height=32
	contact_gradient.fill=GradientTexture2D.FILL_RADIAL
	contact_gradient.fill_from=Vector2(.5,.5)
	contact_gradient.fill_to=Vector2(1.,.5)
	shadow=app.picture(self,soft,Rect2())
	shadow.stretch_mode=TextureRect.STRETCH_SCALE
	boar=app.picture(self,null,Rect2())
	boar.stretch_mode=TextureRect.STRETCH_SCALE
	boar_frame.atlas=BOAR
	boar_frame.filter_clip=true
	boar.texture=boar_frame
	breath_layer=layer(self)
	breath_layer.draw.connect(draw_breath)
	boar.material=ShaderMaterial.new()
	boar.material.shader=preload("res://assets/ui/forest-selection-preview/coat.gdshader")
	add_child(wildlife)
	wildlife.configure(1)
	skip_hint=title(self,"스킵",Rect2(),23)
	skip_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	skip_hint.add_theme_color_override("font_outline_color",Color("432e1c"))
	skip_hint.add_theme_constant_override("outline_size",4)
	static_motion=reduce_motion()
	if app.chapter_one_story_number(app.hunt_stage)>10:skip_entrance=true
	if static_motion or skip_entrance:
		entry_finished = true
		elapsed = ENTRY_END
		wildlife.skip(ENTRY_END)
		information_stage = -1
	resized.connect(draw_page)
	draw_page()
	if app.chapter_one_story_number(app.hunt_stage)>10:open_chapter_preview()
	if not entry_finished:
		if DisplayServer.get_name()=="headless":
			entry_presented=true
		else:
			RenderingServer.frame_post_draw.connect(mark_entry_presented,CONNECT_ONE_SHOT)

	if not app.model.state.get("tutorial_skipped",false) and not bool(app.chapter_one_story_completions().get(HUNT_CHAPTER_ONE.STAGE_KEYS[0],false)):
		hint=preload("res://scripts/hunt_field_hint.gd").new()
		hint.quiet=static_motion
		add_child(hint)
		boss_tag=Label.new()
		boss_tag.text="1장 보스"
		boss_tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		boss_tag.add_theme_font_override("font",FigmaArt.NOTO)
		boss_tag.add_theme_font_size_override("font_size",16)
		boss_tag.add_theme_color_override("font_color",Color("ffedba"))
		boss_tag.add_theme_color_override("font_outline_color",Color("301d0a"))
		boss_tag.add_theme_constant_override("outline_size",5)
		boss_tag.size=Vector2(116,26)
		boss_tag.mouse_filter=MOUSE_FILTER_IGNORE
		boss_tag.hide()
		add_child(boss_tag)

var boss_tag: Label
var hint: Control
func mark_entry_presented() -> void:
	entry_presented=true

func reduce_motion() -> bool:
	if OS.get_cmdline_user_args().has("--reduce-motion") or app.settings.get_value("app","reduce_motion",false):
		return true
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):return false
	var wrapper := Engine.get_singleton("JavaClassWrapper")
	if wrapper==null:return false
	var settings_class: Variant=wrapper.wrap("android.provider.Settings$Global")
	var activity: Variant=Engine.get_singleton("AndroidRuntime").getActivity()
	return settings_class!=null and activity!=null and float(settings_class.getFloat(activity.getContentResolver(),"animator_duration_scale",1.0))<=0.0

func _process(delta: float) -> void:
	if is_instance_valid(hint):
		if entry_finished and not info_hidden and app.application_active and not app.modal and not information_loading and not has_node("ChapterPreview") and is_instance_valid(enemy_info) and enemy_info.visible and app.chapter_one_story_number(app.hunt_stage)==1:
			var info: Rect2 = get_global_transform().affine_inverse()*enemy_info.get_global_rect()
			var button_rect:Rect2=get_global_transform().affine_inverse()*prepare_button.get_global_rect()
			var at:=Vector2((size.x-354.)*.5,maxf(67.,info.end.y-170.))
			hint.present_step("route","첫 사냥   ·   1-1 초원","꽃사슴 발견! 전투 준비를 눌러 주세요","전투 준비",at,button_rect,prepare_button.is_pressed())
		else:hint.hide()
		if is_instance_valid(enemy_info):enemy_info.modulate.a=0. if hint.visible else 1.
		boss_tag.visible = hint.visible
		boss_tag.position = Vector2(shadow.position.x+shadow.size.x*.5-58,boar.position.y-21)
	if app.application_active:
		next_shine_age+=delta
		var target:=0.0 if info_hidden else 1.0
		if info_opacity!=target:
			info_opacity=move_toward(info_opacity,target,delta/INFO_FADE_SECONDS)
			_refresh_panel_visibility()
		for button in [auto_hunt_button,prepare_button]:
			if not is_instance_valid(button):continue
			var shade:=button.get_node("ContactShadow") as TextureRect
			var pressed:bool=not button.disabled and (button.is_pressed() or button.finger>=0)
			shade.scale=shade.scale.lerp(Vector2(.90,.54) if pressed else Vector2.ONE,1.-exp(-delta*35.))
		for appearance in stage_appearances.values():
			if appearance.rock.has_meta("next_sheen"):
				var faces:Array=appearance.rock.get_meta("next_faces")
				for i in faces.size():faces[i].modulate.a=next_face_alpha(next_shine_age,i)
	wildlife.pause(not app.application_active)
	if not app.application_active:return
	if static_motion:
		idle_elapsed+=delta
		wildlife.advance(ENTRY_END+idle_elapsed)
		return
	camp_age+=delta
	camp_material.set_shader_parameter("age",camp_age)
	sparks.queue_redraw()
	paint_uniform("age",camp_age)
	pollen.queue_redraw()
	boar.self_modulate=Color.WHITE*(.98+.02*cos(camp_age*.28+1.2))
	boar.self_modulate.a=1.
	if entry_finished:
		idle_elapsed+=delta
		wildlife.advance(ENTRY_END+idle_elapsed)
		layout_boar()
	elif entry_presented:
		elapsed+=delta
		wildlife.advance(elapsed)
		if elapsed>=ENTRY_END:finish_entry()
		else:layout_boar()

func finish_entry(skipped := false) -> void:
	if entry_finished:return
	entry_finished=true
	elapsed=ENTRY_END
	paint_uniform("arrival",0.)
	breath_layer.queue_redraw()
	if skipped:wildlife.skip(ENTRY_END)
	skip_hint.hide()
	layout_boar()
	update_groups()

func paint_uniform(key:StringName,value:Variant)->void:
	for mat in planes:mat.set_shader_parameter(key,value)

func sync_camp_idle() -> void:
	if not is_instance_valid(camp_idle):
		camp_idle=Node2D.new()
		camp_idle.name="CampfireAndSmoke"
		add_child(camp_idle)
		move_child(camp_idle,backdrop.get_index()+1)
		camp_idle.draw.connect(draw_firepit)
		var flame:=ColorRect.new()
		flame.mouse_filter=Control.MOUSE_FILTER_IGNORE
		flame.position=Vector2(-68,-181)
		flame.size=Vector2(174,210)
		camp_material.shader=CAMP_SHADER
		flame.material=camp_material
		camp_idle.add_child(flame)
		sparks=Node2D.new()
		sparks.draw.connect(draw_sparks)
		camp_idle.add_child(sparks)
	var cover:=maxf(size.x/MEADOW.x,size.y/MEADOW.y)
	var anchor:=Vector2(size.x-boss_anchor(cover).x,size.y*.5+69.*cover)
	var factor:=minf(1.,size.x/(1300.*cover))
	paint_uniform("camp_center",(anchor-backdrop.position)/cover)
	paint_uniform("camp_scale",factor)
	camp_idle.position=anchor+CAMP_OFFSET*cover*factor
	camp_idle.scale=Vector2.ONE*cover*factor

func boss_anchor(cover:float)->Vector2:
	return size*.5+Vector2(minf(411.,size.x*.5/cover-135.),31.)*cover

func draw_flock()->void:
	# Cross above the horizon below the title, gliding between wing beats.
	var t:=fposmod(camp_age-1.85,18.)
	if t>6.8:return
	var sky:=size.y
	for i in 3:
		var f:=(t-.33*i)/6.
		if f<=0. or f>=1.:continue
		var center:=Vector2(size.x*lerpf(.245,.763,f),sky*(.237-.049*sin(f*PI)+.012*sin(f*TAU+i)+i*.005))
		var wing:=sin(t*14.2+i*1.3)*smoothstep(-.4,.42,cos(t*3.5+i))*.55+.32
		var span:=sky*(.0115-.0016*i)
		var color:=Color(.15,.235,.29,.72*smoothstep(0.,.13,f)*(1.-smoothstep(.82,1.,f)))
		for side in [-1.,1.]:
			var elbow:=center+Vector2(span*side*.49,-span*(.25+.36*wing))
			pollen.draw_polyline(PackedVector2Array([center,elbow,center+Vector2(side*span,-span*wing)]),color,1.05,true)

func draw_pollen()->void:
	if static_motion:return
	draw_flock()
	for i in 18:
		var t:=fposmod(camp_age*(.076+.016*sin(i))+i*.618,1.)
		var at:=size*Vector2(fposmod(i*.382,1.)+.06*t,.91-.55*fposmod(i*.29,1.)-.1*t)
		at.y+=sin(i*4.+t*TAU)*4.
		var a:=sin(PI*t)*(.4+.2*sin(t*TAU*2.+i))
		pollen.draw_circle(at,1.65,Color(1.,.91,.43,a*.34))
		pollen.draw_circle(at,.78,Color(1.,.98,.72,a),true,-1.,true)

func draw_firepit() -> void:
	camp_idle.draw_set_transform(Vector2(0,2),0.,Vector2(1,.32))
	for i in 5:
		camp_idle.draw_circle(Vector2.ZERO,32.-i*3.,Color(.14,.07,.02,.16))
	camp_idle.draw_set_transform(Vector2.ZERO)
	for i in 12:
		var a:=i*TAU/12.
		var pos:=Vector2(cos(a)*22.,sin(a)*6.)
		var r:=3.+sin(i*13.3)
		camp_idle.draw_circle(pos,r,Color("513a29"))
		camp_idle.draw_circle(pos-Vector2(0,1.3),r*.87,Color("97714c"))
	for side in [-1.,1.]:
		var end:=Vector2(side*16,5)
		var top:=Vector2(-side*5,-8)
		camp_idle.draw_line(end,top,Color("492612"),6.,true)
		camp_idle.draw_line(end-Vector2(0,2),top,Color("bc5321"),1.6,true)

func draw_sparks() -> void:
	# A small fixed set of staggered emitters. No particle nodes per spark.
	for i in 9:
		var t:=fposmod(camp_age*(.57+.14*sin(i*7.))+i*.618,1.)
		var opacity:=smoothstep(.0,.18,t)*(1.-smoothstep(.46,.95,t))
		var x:=sin(i*17.)*11.+t*(15.+7.*sin(i+camp_age*3.))
		var pos:=Vector2(x,-10.-t*(49.+22.*cos(i*3.)))
		sparks.draw_circle(pos,2.6,Color(1.,.49,.06,.23*opacity))
		sparks.draw_line(pos,pos+Vector2(-.55,1.9),Color(1.,.93,.48,.98*opacity),1.35,true)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not app.application_active:return
	if not app.modal and not has_node("ChapterPreview") and (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		wildlife.activity()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed and not entry_finished and get_global_rect().has_point(event.position):
			skip_mouse=true
			finish_entry(true)
			get_viewport().set_input_as_handled()
		elif not event.pressed and skip_mouse:
			skip_mouse=false
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		if event.pressed and not entry_finished and get_global_rect().has_point(event.position):
			skip_touch=event.index
			finish_entry(true)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index==skip_touch:
			skip_touch=-1
			get_viewport().set_input_as_handled()

func layout_boar() -> void:
	# The plateau spans x=1210..1610 on the original painting.
	var cover:=maxf(size.x/MEADOW.x,size.y/MEADOW.y)
	var base:=boss_anchor(cover)
	var unit:=minf(cover*.89,size.x/1280.)
	var phase:=clampf((elapsed-ENTRY_DELAY)/FLIGHT_TIME,0.,1.)
	if not entry_finished:
		paint_uniform("arrival",1.-smoothstep(0.,ENTRY_END,elapsed))
	var previous_frame:=frame_index
	var idx:=clampi(roundi((elapsed-ENTRY_DELAY)*ENTRY_FPS),0,REST_FRAME)
	var puff:=snort_time()
	if entry_finished and not static_motion:
		# 20 snort frames, then four slow breathing cycles before the next snort.
		idx=SNORT_START+int(puff*25.) if puff<.8 else BREATH_START+int(fposmod(puff-.8,2.3)*12./2.3)
		if idle_elapsed<.02:idx=REST_FRAME
		var idle_cycle:=fposmod(idle_elapsed-.02,30.)
		var glance:=idle_cycle if idle_cycle<1.4 else idle_cycle-15.1
		var scrape:=idle_cycle-6.4 if idle_cycle<20. else idle_cycle-24.
		if glance>=0. and glance<1.4:idx=64+int(glance/1.4*16.)
		elif scrape>=0. and scrape<1.15:idx=80+int(scrape/1.15*16.)
	if idx!=frame_index:
		frame_index=idx
		boar.material.set_shader_parameter("rows",4. if idx>=64 else 8.)
		boar_frame.atlas=IDLE_EXTRA if idx>=64 else BOAR
		boar_frame.region=Rect2(Vector2(idx%8,floori((idx%64)/8.))*CELL,CELL)
	# Approach at a steady pace, then brake during the last quarter of the leap.
	var remaining:=1.-phase
	var travel:=remaining*remaining/.5 if remaining<.25 else remaining-.125
	var stride:=(size.x+135.*unit-base.x)*travel/.875
	var rise:=4.*phase*(1.-phase)*39.*unit
	boar.size=CELL*unit
	boar.position=base+Vector2(stride,-rise)-Vector2(180,250)*unit
	var contact:=smoothstep(.46,1.,phase)
	shadow.size=Vector2(278,51)*unit*lerpf(.72,1.,contact)
	shadow.position=base+Vector2(stride,0)-shadow.size*.5
	shadow.modulate.a=contact*.96
	if idx>=SNORT_START or previous_frame>=SNORT_START or (elapsed>=TOUCHDOWN and previous_frame<=REST_FRAME and idx!=previous_frame):
		breath_layer.queue_redraw()

func snort_time() -> float:
	return fposmod(idle_elapsed-1.85,10.)

func draw_impact() -> void:
	var unit:=boar.size.x/CELL.x
	for i in 18:
		var rear:=i>=11
		var t:=clampf((elapsed-TOUCHDOWN-(.092 if rear else 0.))/(.25 if rear else .36),0.,1.)
		if t<=0. or t>=1.:continue
		var origin:=Vector2(279,242) if rear else Vector2(159,252)
		var drift:=Vector2(cos(i*7.3)*(34.+i)*t,-sin(t*PI)*(6.+i*.57))
		var at:=boar.position+(origin+drift)*unit
		if i%3==0:
			breath_layer.draw_line(at,at+Vector2(4.,sin(i+t*TAU)*4.)*unit,Color(.47,.53,.08,.86*(1.-t)),1.3*unit,true)
		else:
			for k in 3:
				breath_layer.draw_circle(at,(4.+t*11.+k*3.)*unit,Color(1.,.82,.53,.095*sin(PI*t)))

func draw_breath() -> void:
	if static_motion:return
	if not entry_finished:
		draw_impact()
		return
	var t:=snort_time()-.28
	if t<0. or t>.48:return
	var u:=boar.size.x/CELL.x
	for i in 6:
		var f:=clampf((t-.024*i)/.34,0.,1.)
		var at:=boar.position+Vector2(72.-54.*f,184.-f*(17.+i*4.))*u
		breath_layer.draw_circle(at,(4.+10.*f)*u,Color(1.,.95,.78,.18*sin(f*PI)),true,-1.,true)

func update_groups() -> void:
	var extra:=page.position/page.scale
	top_group.position.y=-extra.y
	footer.position.y=extra.y
	page.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_ENABLED if entry_finished else Control.MOUSE_BEHAVIOR_DISABLED
	if is_instance_valid(enemy_info):enemy_info.position=information_position()

func layer(parent: Control) -> Control:
	var group := Control.new()
	group.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(group)
	return group

func screen_margin() -> float:
	return 48.0 / get_viewport().get_stretch_transform().get_scale().y

func draw_page() -> void:
	var preview := get_node_or_null("ChapterPreview")
	if size.x <= 0 or size.y <= 0: return
	information_stage=int(app.hunt_stage)
	backdrop.texture=FINAL_FIELD
	var art_scale:=maxf(size.x/MEADOW.x,size.y/MEADOW.y)
	backdrop.size=MEADOW*art_scale
	paint_uniform("plane_height",backdrop.size.y)
	backdrop.position=(size-backdrop.size)*.5
	backdrop.position.x+=minf(0.,size.x*.5-546.*art_scale)
	sync_camp_idle()
	layout_boar()
	if is_instance_valid(page):
		remove_child(page)
		page.queue_free()
	stage_appearances.clear()
	information_stone=null
	page=layer(self)
	var unit := minf(size.x/DESIGN.x,size.y/DESIGN.y)
	skip_hint.visible=not entry_finished
	skip_hint.position=Vector2(size.x-maxf(20.0,app.safe.x)-60.0,size.y-maxf(20.0,app.safe.y)-31.0)
	skip_hint.size=Vector2(60,31)
	move_child(skip_hint,-1)
	page.scale=Vector2.ONE*unit
	page.position=(size-DESIGN*unit)*.5
	var margin := page.position/unit
	var fog_size := Vector2(320,195)
	var left := -margin.x
	var right := DESIGN.x+margin.x-fog_size.x
	var bottom := DESIGN.y+margin.y-fog_size.y
	art(page,"fog-bottom-right.png",Rect2(Vector2(right,bottom),fog_size))
	art(page,"fog-bottom-left.png",Rect2(Vector2(left,bottom),fog_size))
	top_group=layer(page)
	footer=layer(page)
	# Stable centered title: no cloud, no moving sibling when previous is absent.
	chapter_number=title(top_group,"제1장",Rect2(690,48,118,54),26,Color("f5e8ce"),SERIF)
	chapter_title = title(top_group,"",Rect2(808,44,182,60),35,Color("f5e8ce"),SERIF)
	chapter_title.name = "HuntStageTitle"
	var shade206:TextureRect=preload("res://scripts/workshop_skin.gd").haze(top_group,Rect2(DESIGN.x*.5-285,1,570,145),Color("0d2b4f89"))
	shade206.name="ChapterContrast"
	var title_line:=HBoxContainer.new()
	title_line.name="CenteredChapterTitle"
	title_line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title_line.alignment=BoxContainer.ALIGNMENT_CENTER
	title_line.add_theme_constant_override("separation",14)
	title_line.position=Vector2((DESIGN.x-540.)*.5,42)
	title_line.size=Vector2(540,60)
	top_group.add_child(title_line)
	chapter_number.reparent(title_line)
	chapter_number.add_theme_color_override("font_shadow_color",Color("06162dea"))
	chapter_number.add_theme_constant_override("shadow_offset_y",2)
	chapter_title.reparent(title_line)
	chapter_title.add_theme_color_override("font_shadow_color",Color(.07,.13,.22,.72))
	chapter_title.add_theme_constant_override("shadow_offset_y",2)
	var divider:=ColorRect.new();divider.color=Color("d6bd80");divider.mouse_filter=Control.MOUSE_FILTER_IGNORE
	divider.position=Vector2((DESIGN.x-540.)*.5,114);divider.size=Vector2(540,1);top_group.add_child(divider)
	chapter_arrow(-1,Rect2(650,57,36,36),"chapter-prev.png")
	chapter_arrow(1,Rect2(986,57,36,36),"chapter-next.png")
	var back := action(top_group,Rect2(30-margin.x,50,65,64),exit_selection)
	back.name="HuntSelectionBack"
	back.accessibility_name="마을로"
	var village := title(top_group,"마을로",Rect2(back.position+Vector2(63,7),Vector2(110,45)),26,Color("fff6d2"))
	village.add_theme_color_override("font_outline_color",Color("331a0b"))
	village.add_theme_constant_override("outline_size",6)
	village.mouse_filter=MOUSE_FILTER_IGNORE
	app.picture(back,preload("res://assets/ui/combat-stone-00119/back.png"),Rect2(Vector2.ZERO,back.size))
	back.size.x += 107.0
	var reset := action(page,Rect2(46-margin.x,851+margin.y,175,44),confirm_progress_reset)
	reset.name="HuntSelectionReset"
	reset.visible = not app.chapter_one_story_completions().is_empty()
	reset.accessibility_name="사냥 초기화"
	app.picture(reset,preload("res://assets/ui/d0049/button-stone-silver@2x.png"),Rect2(Vector2.ZERO,reset.size)).stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	engraved_title(reset,"사냥 초기화",Rect2(Vector2.ZERO,reset.size),20,Color("171411"),Color("bcaA90"))
	var rules := action(top_group,Rect2(1479+margin.x,61,147,55),open_rules)
	info_button=action(top_group,Rect2(rules.position.x-108,46,92,85),_toggle_information)
	info_button.name="ToggleStageInformation"
	eye_icon=app.picture(info_button,EYE_OPEN,Rect2(12,19,68,47))
	_refresh_eye()
	rules.name="HuntSelectionRules"
	rules.accessibility_name="사냥 규칙"
	app.picture(rules,preload("res://assets/ui/hunt-selection-00120/rules_stone_plate.png"),Rect2(Vector2.ZERO,rules.size))
	title(rules,"규칙",Rect2(Vector2.ZERO,rules.size),28,Color("fff1d1"))
	for slot in 10:
		add_stage(slot)
	prepare_button = action(footer,Rect2(830.5,PREPARE_ORIGINAL_Y,286,94),app.prepare_selected_hunt)
	prepare_button.name="PrepareHunt"
	prepare_button.accessibility_name="전투 준비"
	ground_shadow(prepare_button,Vector2(143,88),Vector2(320,35))
	app.picture(prepare_button,preload(D0097+"figma-final/prepare-plate.png"),Rect2(0,0,286,90)).name = "FooterPlate"
	engraved_title(prepare_button,"전투 준비",Rect2(91,19,164,50),32,Color("2a1408"),Color("ffd183"))
	auto_hunt_button = action(footer, Rect2(555.5, PREPARE_ORIGINAL_Y, 247, 94), app.open_hunt_power_settings)
	auto_hunt_button.name = "ConfigureAutoHunt"
	auto_hunt_button.accessibility_name = "자동 전투"
	ground_shadow(auto_hunt_button,Vector2(124,88),Vector2(283,35))
	var auto_plate: TextureRect = app.picture(auto_hunt_button, preload(D0097+"figma-final/auto-plate.png"), Rect2(0, 0, 247, 90))
	auto_plate.name = "FooterPlate"
	auto_plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	engraved_title(auto_hunt_button,"자동 전투",Rect2(60,0,163,90),32,Color("0c1319"),Color("97afbe"))
	for disabled_button in [prepare_button,auto_hunt_button]:
		for connection in disabled_button.unavailable.get_connections():disabled_button.unavailable.disconnect(connection.callable)
		disabled_button.unavailable.connect(func(_reason):_locked_stage_feedback(disabled_button))
	update_prepare_button()
	_place_sparrow(false)
	update_groups()
	if preview:
		move_child(preview,-1)
		set_process(false)

func update_prepare_button() -> void:
	chapter_number.text="제1장"
	_update_enemy_info()
	var stage: int = app.hunt_stage
	chapter_title.text = "초원"
	prepare_button.disabled = not app.hunt_stage_is_unlocked(stage)
	auto_hunt_button.disabled = prepare_button.disabled or not bool(app.chapter_one_story_completions().get(app._hunt_auto_stage_key(stage), false))
	for button in [prepare_button, auto_hunt_button]:
		button.get_node("FooterPlate").texture = load(D0097+"buttons/"+("auto_" if button==auto_hunt_button else "prep_")+"disabled.png") if button.disabled else load(D0097+"figma-final/"+("auto-plate.png" if button==auto_hunt_button else "prepare-plate.png"))
		button.get_node("FooterPlate").self_modulate = Color.WHITE
		for label in ["FooterText","EngravedDepth","EngravedLight"]:button.get_node(label).visible=not button.disabled

func chapter_arrow(direction: int, rect: Rect2, asset: String) -> void:
	if direction < 0: return
	var button := action(top_group,rect.grow(10),open_chapter_preview)
	button.name="NextChapter"
	button.accessibility_name="다음 장 미리보기"
	button.focus_mode=Control.FOCUS_NONE
	art(button,asset,Rect2(Vector2(10,10),rect.size))

func open_chapter_preview() -> void:
	if app.modal or not entry_finished or has_node("ChapterPreview"): return
	var preview = load("res://scripts/hunt_chapter_preview.gd").new()
	preview.name = "ChapterPreview"
	preview.forest_unlocked = app.forest_entry_unlocked()
	preview.lakeside_unlocked=app.hunt_stage_is_unlocked(121)
	preview.mountain_unlocked=app.hunt_stage_is_unlocked(131)
	preview.dismissed.connect(close_chapter_preview)
	preview.rules_requested.connect(open_rules)
	wildlife.stop()
	add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)

func close_chapter_preview() -> void:
	var preview := get_node_or_null("ChapterPreview")
	if preview:
		preview.hide()
		if app.chapter_one_story_number(app.hunt_stage)>10:
			var target:int=mini(10,HUNT_CHAPTER_ONE.next_number(app.chapter_one_story_completions()))
			choose(HUNT_CHAPTER_ONE.route_id(10 if target==0 else target))
		preview.queue_free()
		wildlife.configure(1)
		wildlife.skip(ENTRY_END+idle_elapsed)
		set_process(true)

func ground_shadow(control:DemoButton,center:Vector2,extent:Vector2)->TextureRect:
	var shade:TextureRect=app.picture(control,contact_gradient,Rect2(center-extent*.5,extent))
	shade.name="ContactShadow"
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.stretch_mode=TextureRect.STRETCH_SCALE
	shade.pivot_offset=extent*.5
	return shade

func add_stage(slot: int) -> void:
	var boss := slot==9
	var midboss := slot==4
	var stage_id := HUNT_CHAPTER_ONE.route_id(slot+1)
	var unlocked := bool(app.hunt_stage_is_unlocked(stage_id))
	var completed: Dictionary = app.chapter_one_story_completions()
	var done: bool = unlocked and completed.get(HUNT_CHAPTER_ONE.STAGE_KEYS[slot], false) == true
	var selected: bool = unlocked and stage_id==app.hunt_stage
	var current := unlocked and HUNT_CHAPTER_ONE.next_number(completed)==slot+1
	var stone: Rect2 = stone_rect(slot)
	var tile := action(footer,stone.grow(7),choose.bind(stage_id))
	tile.name="HuntStage%d"%stage_id
	tile.disabled=not unlocked
	if not unlocked:
		for connection in tile.unavailable.get_connections():
			tile.unavailable.disconnect(connection.callable)
		tile.unavailable.connect(func(_reason): _locked_stage_feedback(tile,slot))
	tile.accessibility_name="%d단계%s"%[slot+1," 잠김" if not unlocked else ""]
	var appearance := StageAppearance.new()
	appearance.tile = tile
	var foot:=Vector2(stone.get_center().x,stone.end.y)-tile.position
	appearance.contact=ground_shadow(tile,foot,Vector2(stone.size.x*1.32,stone.size.x*.22))
	if unlocked:
		var spread := Vector2(22, 13) * (stone.size.x / 110.0)
		var halo_rect := Rect2(stone.position - tile.position - spread, stone.size + 2.0 * spread)
		appearance.halo = app.picture(tile, selection_halo, halo_rect)
		appearance.halo.name = "StageSelectedHalo"
	if boss or midboss:
		if appearance.halo!=null:appearance.halo.modulate=Color(1,.12,.08,1)
	var state:="cleared" if done else "next" if current else "locked"
	var skin:="boss_final_10.png" if boss else "boss_mid_05.png" if midboss else "%s_%02d.png"%[state,slot+1]
	var texture:Texture2D=load(D0097+"stages/"+skin)
	var ink:=Rect2(texture.get_image().get_used_rect())
	var extent:=texture.get_size()*(stone.size.x/ink.size.x)
	var factor:=extent/texture.get_size()
	var at:=Vector2(stone.get_center().x-ink.get_center().x*factor.x,stone.end.y-ink.end.y*factor.y)
	appearance.rock=app.picture(tile,load(D0097+"stages/"+skin),Rect2(at-tile.position,extent))
	appearance.rock.name="StageStone"
	if slot==4:
		information_stone=appearance.rock
		information_stone.set_meta("ink_top",ink.position.y*factor.y)
	appearance.rock.set_meta("state",state)
	if current and not boss and not midboss:
		var faces:Array=[]
		for i in 3:
			var face:TextureRect=app.picture(tile,load(D0097+"figma-final/next-face-%d.svg"%(i+1)),Rect2(stone.position-tile.position+Vector2(-.3,2),Vector2(110,76)))
			face.name="NextFace%d"%i;face.scale=Vector2.ONE*stone.size.x/110.;face.modulate.a=.08;faces.append(face)
		appearance.rock.set_meta("next_sheen",true);appearance.rock.set_meta("next_faces",faces)
	if unlocked and not boss and not midboss:
		var orbit_size := Vector2(146,122)*stone.size.x/110.0
		var orbit_position := Vector2(stone.get_center().x-orbit_size.x*.5,stone.end.y-orbit_size.y*.90)
		appearance.orbit = art(tile,"selected-orbit.png" if static_motion else "selected-orbit.svg",Rect2(orbit_position-tile.position,orbit_size))
		appearance.orbit.name = "StageSelectedOrbit"
		if not static_motion:
			var material := ShaderMaterial.new()
			material.shader = orbit_shader
			material.set_shader_parameter("pulse", 0.0)
			appearance.orbit.material = material
	# Scale around the center of the digits' ink. The full line box includes
	# extra space below the baseline and must not move when the font grows.
	var ink_offset := (bold_font.get_ascent(NUMBER_SIZE) - bold_font.get_descent(NUMBER_SIZE) - NUMBER_SIZE * DIGIT_CAP_HEIGHT) * .5
	var number_pivot := NUMBER_BOX * .5 + Vector2(0, ink_offset)
	var number_at := stone.get_center() - tile.position
	appearance.number_color = Color("a19f9a") if done else Color("131211")
	appearance.shadow_color = Color(.16,.10,.06,.72) if done else Color(.58,.53,.47,.55)
	appearance.number = title(tile, "", Rect2(number_at - number_pivot, NUMBER_BOX), NUMBER_SIZE)
	appearance.number.name = "StageNumber"
	if midboss or boss:
		# Match the engraved digit centers on the shared 328 x 268 plates.
		var glyph:=Vector2(156,134) if boss else Vector2(155,169)
		appearance.number.position=appearance.rock.position+glyph*factor-number_pivot
		appearance.number.text=str(slot+1)
		appearance.number.add_theme_font_size_override("font_size",34 if boss else 30)
		appearance.number_color=Color("ffe8bd") if unlocked else Color("bfae98")
		appearance.shadow_color=Color("231719")
		appearance.number.add_theme_color_override("font_outline_color",Color("28191a"))
		appearance.number.add_theme_constant_override("outline_size",3)
	appearance.number.pivot_offset = number_pivot
	appearance.number.add_theme_constant_override("shadow_offset_y",1)
	appearance.show_selection(selected, false)
	if unlocked: stage_appearances[stage_id] = appearance
	if not unlocked:
		var lock_size := 40.3 if boss else 39.0 if midboss else 35.1
		var lock_art := ""
		var lock_origin := Vector2(stone.get_center().x-lock_size*.5,stone.position.y-17.5)-tile.position
		app.picture(tile,preload(D0097+"selector/lock_silver.png"),Rect2(lock_origin,Vector2.ONE*lock_size)).name="StageLockedIcon"


func choose(stage_id: int) -> void:
	var upcoming: StageAppearance = stage_appearances.get(stage_id)
	if not entry_finished or upcoming == null or not app.hunt_stage_is_unlocked(stage_id): return
	var previous: StageAppearance = stage_appearances.get(int(app.hunt_stage))
	var changed := stage_id != int(app.hunt_stage)
	app.hunt_stage=stage_id
	if previous != null: previous.show_selection(false, false)
	upcoming.show_selection(true, not static_motion)
	information_stage = stage_id
	if changed and info_hidden:_set_information_hidden(false)
	update_prepare_button()
	_place_sparrow(changed and not static_motion)
	if changed: app.warm_hunt_resources(stage_id)

func _place_sparrow(animate:bool)->void:
	var selected:StageAppearance=stage_appearances.get(int(app.hunt_stage))
	if selected==null:return
	var rock_ink:=Rect2(selected.rock.texture.get_image().get_used_rect())
	var rock_factor:=selected.rock.size/selected.rock.texture.get_size()
	var bird:Texture2D=preload(D0097+"selector/sparrow_source_rgba.png")
	var bird_ink:=Rect2(bird.get_image().get_used_rect())
	var bird_factor:=Vector2(60,44)/bird.get_size()
	var goal:=selected.tile.position+selected.rock.position+Vector2(rock_ink.get_center().x*rock_factor.x,rock_ink.position.y*rock_factor.y)-Vector2(bird_ink.get_center().x*bird_factor.x,bird_ink.end.y*bird_factor.y)+Vector2(0,6)
	if not is_instance_valid(sparrow) or sparrow.get_parent()!=footer:
		sparrow=app.picture(footer,preload(D0097+"selector/sparrow_source_rgba.png"),Rect2(goal,Vector2(60,44)))
		sparrow.name="SelectedStageSparrow"
	if sparrow_flight!=null:sparrow_flight.kill()
	if not animate:sparrow.position=goal;return
	sparrow_flight=sparrow.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	sparrow_flight.tween_property(sparrow,"position",(sparrow.position+goal)*.5-Vector2(0,24),.12)
	sparrow_flight.tween_property(sparrow,"position",goal,.16)

func _locked_stage_feedback(tile: Control, prior_slot:=0) -> void:
	var now := Time.get_ticks_msec()
	if now-int(tile.get_meta("warning_at",-1000)) < 200: return
	tile.set_meta("warning_at",now)
	if prior_slot>0:app.toast("1-%d 승리 후 열려요." % prior_slot, 1.8)
	elif tile==auto_hunt_button:app.toast("첫 승리 후 자동 전투를 사용할 수 있어요.",1.8)
	var origin: Vector2 = tile.get_meta("stone_origin",tile.position)
	tile.set_meta("stone_origin",origin)
	var previous: Tween = tile.get_meta("stone_shake") if tile.has_meta("stone_shake") else null
	if previous != null and previous.is_valid(): previous.kill()
	tile.position = origin
	var shake := tile.create_tween()
	tile.set_meta("stone_shake",shake)
	for offset in [7.0,-7.0,4.0,-4.0,0.0]:
		shake.tween_property(tile,"position:x",origin.x+offset,.045)
	if bool(app.settings.get_value("app","sound",true)):
		app.audio.cue("upgrade_insufficient")

func exit_selection() -> void:
	app.show_screen("play")

func confirm_progress_reset() -> void:
	app.confirm_hunt_progress_reset(refresh_after_reset)

func refresh_after_reset() -> void:
	app.warm_hunt_resources(app.hunt_stage)
	draw_page()

func open_rules() -> void:
	if app.modal:return
	var scroll: ScrollContainer = app.show_modal("사냥 규칙","",[],false,true,false,Vector2(735,429),false,true)
	var overlay: Control = app.overlay
	var standard_panel := scroll.get_parent().get_parent() as Control
	standard_panel.hide()
	var backdrop_button := overlay.get_node("ModalBackdrop") as ColorRect
	backdrop_button.color=Color.TRANSPARENT
	var scrim := art(overlay,"rules-scrim.png",Rect2())
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := layer(overlay)
	panel.size=Vector2(1280,748)
	panel.mouse_filter=Control.MOUSE_FILTER_STOP
	var fit_panel := func():
		var area := overlay.size
		var factor := minf(area.x/DESIGN.x,area.y/DESIGN.y)
		panel.scale=Vector2.ONE*factor
		panel.position=(area-panel.size*factor)*.5
	overlay.resized.connect(fit_panel)
	fit_panel.call()
	var ink:=preload("res://scripts/hunt_guide_ink.gd").new()
	ink.rules=true
	ink.unit=1.8
	ink.size=panel.size
	panel.add_child(ink)
	var close:=action(panel,Rect2(1197,-45,126,126),app.close_modal)
	close.name="HuntRulesClose"
	close.accessibility_name="사냥 규칙 닫기"
	Field.cross(close,51.)
	var statements:=[
		"전장을 고르고 [b]전투 준비[/b]를 누르세요. 첫 사냥에는 한결 혼자 나서요.",
		"기본 공격은 자동이에요. 스킬 버튼이 빛나면 눌러 보세요.",
		"초원 [b]1-5[/b]에는 강적이, [b]1-10[/b]에는 최종 보스가 나타나요.",
		"승리하면 [b]다음 전장[/b]이 열려요. 이긴 전장에 다시 도전할 수도 있어요.",
		"[b]1-1~1-5[/b]는 첫 승리까지 고정 편성이에요. 이후엔 1~3명을 고르세요.",
		"[b]패링 성공[/b] 후 시간이 끝나기 전에 빛나는 동료 버튼을 눌러요."
	]
	for i in statements.size():
		var row:=RichTextLabel.new()
		row.name="HuntRule%d"%(i+1)
		row.position=Vector2(368,171+i*94)
		row.size=Vector2(862,66)
		row.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.bbcode_enabled=true
		row.scroll_active=false
		row.add_theme_font_override("normal_font",ink.typeface(500))
		row.add_theme_font_override("bold_font",ink.typeface(750))
		row.add_theme_font_size_override("normal_font_size",27)
		row.add_theme_font_size_override("bold_font_size",27)
		row.add_theme_color_override("default_color",Color("e2eaf8"))
		row.text=statements[i].replace("[b]","[color=#ffda99][b]").replace("[/b]","[/b][/color]")
		panel.add_child(row)

func art(parent: Control, asset: String, rect: Rect2) -> TextureRect:
	var picture: TextureRect = app.picture(parent,load(FINAL_ART+asset),rect)
	picture.stretch_mode=TextureRect.STRETCH_SCALE
	return picture

func title(parent: Control, value: String, rect: Rect2, font_size: int, color := Color("fff1cd"), font: Font = null) -> Label:
	return FigmaArt.text(parent,value,rect,font_size,bold_font if font == null else font,color)

func engraved_title(parent:Control,value:String,rect:Rect2,px:int,ink:Color,highlight:Color)->Label:
	# Three native text layers reproduce the approved inset lettering; no baked UI text.
	for spec in [["EngravedDepth",-.75,Color(.067,.059,.047,.77)],["EngravedLight",1.25,Color(highlight,.78)],["FooterText",0.,ink]]:
		var label:=title(parent,value,Rect2(rect.position+Vector2(0,spec[1]),rect.size),px,spec[2])
		label.name=spec[0];label.add_theme_constant_override("outline_size",0)
		label.add_theme_constant_override("shadow_offset_x",0);label.add_theme_constant_override("shadow_offset_y",0)
	return parent.get_node("FooterText")

static func next_face_alpha(age:float,index:int)->float:
	# Figma 5346:931/933/935: one shared eight-second timeline, staggered faces.
	var offset:float=[0.,.12,.24][index]
	var t:=fposmod(age,8.)-offset
	for start in [1.2,6.7]:
		if t>=start and t<=start+.15:return lerpf(.08,.83,(t-start)/.15)
		if t>start+.15 and t<=start+.37:return lerpf(.83,.08,(t-start-.15)/.22)
	return .08


func action(parent: Control, rect: Rect2, callback: Callable) -> DemoButton:
	var button: DemoButton=app.button(parent,"",callback if callback.is_valid() else func():pass)
	button.custom_minimum_size=Vector2.ZERO
	button.position=rect.position
	button.size=rect.size
	for state in ["normal","hover","pressed","disabled","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	return button

const StageInformation := preload("res://scripts/meadow_info.gd")

func information_position()->Vector2:
	var top:=stone_rect(4).position.y+footer.position.y
	if is_instance_valid(information_stone):
		var global_top:=information_stone.get_global_transform()*Vector2(0,float(information_stone.get_meta("ink_top",0.)))
		top=(page.get_global_transform().affine_inverse()*global_top).y
	return Vector2((size.x*.5-page.position.x)/page.scale.x-StageInformation.PANEL_SIZE.x*PANEL_SCALE*.5,top-INFORMATION_STONE_GAP-StageInformation.PANEL_SIZE.y*PANEL_SCALE)

func _toggle_information()->void:
	if not entry_finished or app.modal or information_loading or has_node("ChapterPreview"):return
	_set_information_hidden(not info_hidden)

func _set_information_hidden(hidden:bool)->void:
	info_hidden=hidden
	if static_motion:info_opacity=0.0 if hidden else 1.0
	_refresh_eye()
	_refresh_panel_visibility()

func _refresh_eye()->void:
	eye_icon.texture=EYE_CLOSED if info_hidden else EYE_OPEN
	info_button.accessibility_name="전장정보 표시" if info_hidden else "전장정보 숨기기"

func _refresh_panel_visibility()->void:
	if not is_instance_valid(enemy_info):return
	enemy_info.set_reveal(info_opacity)
	enemy_info.visible=info_opacity>0. and not information_loading and information_stage==int(app.hunt_stage)

func set_information_loading(active:bool)->void:
	information_loading=active
	if active:
		if is_instance_valid(enemy_info):enemy_info.hide()
	else:_update_enemy_info()

func _update_enemy_info() -> void:
	if information_loading or information_stage != int(app.hunt_stage):
		if is_instance_valid(enemy_info):enemy_info.hide()
		return
	var number:=int(app.chapter_one_story_number(information_stage))
	if number<1 or number>10:return
	if is_instance_valid(enemy_info) and enemy_info.get_parent()!=page:enemy_info=null
	if not is_instance_valid(enemy_info):
		enemy_info=StageInformation.new()
		enemy_info.scale=Vector2.ONE*PANEL_SCALE
		# Relative to the visible top of stone5, even when it is locked.
		enemy_info.position=information_position()
		page.add_child(enemy_info)
		enemy_info.enable_reveal()
	_refresh_panel_visibility()
	enemy_info.present(number, information_revealed and not static_motion and info_opacity==1.)
	information_revealed = true
