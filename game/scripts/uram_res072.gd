extends RefCounted
const Tempo := preload("res://scripts/combat_action_tempo.gd")
## Timings and layers from RES-072, registered on the live battle actors.

const Art := preload("res://assets/characters/res072/frames.gd")
const NOTICE := preload("res://assets/characters/res072/notice.png")
const BADGE := preload("res://assets/characters/res072/taunt-badge.png")
const WAVE_SHADER := preload("res://scripts/uram_res072_wave.gdshader")
const WAVE_CENTER := Vector2(880.0, 420.0)
const BULL_HEAD := preload("res://assets/characters/res072/jingak-head.res")
const BASIC_END := 1.20/1.15
const BASIC_RELEASE := .44
const BASIC_CONTACT := .36/1.15
const TauntTiming=preload("res://scripts/uram_00129/taunt_timing.gd")
const TAUNT_CONTACT := 1.42
const TAUNT_SETTLE := .5
const TAUNT_SECONDS := 20.0
const TAUNT_END := 2.31
const PARRY_HINT := 0.5
const PARRY_SHOVE := 0.3

var basic := {}
var taunt := {}
var parry := {}
var lab_contact_counter_v1 := false # Opt-in only from the 1-5 laboratory.
var slam:Dictionary={}
var slam_pressure:ColorRect
var parry_hint:Dictionary={}
var hint_layer:ColorRect
var pressure:ColorRect
var flare: ColorRect
var wave: ColorRect


func install(parent: Node2D) -> void:
	slam_pressure=ColorRect.new()
	slam_pressure.mouse_filter=Control.MOUSE_FILTER_IGNORE
	slam_pressure.size=Vector2(3200,1900)
	slam_pressure.z_index=parent.z_index-2
	var slam_material:=ShaderMaterial.new()
	slam_material.shader=load("res://scripts/uram_ultimate_pressure.gdshader")
	slam_pressure.material=slam_material
	slam_pressure.hide()
	parent.get_parent().add_child(slam_pressure)
	hint_layer=ColorRect.new()
	hint_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hint_layer.z_index=parent.z_index-1
	var hint_material:=ShaderMaterial.new()
	hint_material.shader=load("res://scripts/jingak_hint_dissolve.gdshader")
	hint_layer.material=hint_material
	hint_layer.hide()
	parent.get_parent().add_child(hint_layer)
	pressure=ColorRect.new()
	pressure.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pressure.size=Vector2(2400,1400)
	pressure.z_index=parent.z_index-2
	var pressure_material:=ShaderMaterial.new()
	pressure_material.shader=load("res://scripts/uram_taunt_pressure.gdshader")
	pressure.material=pressure_material
	pressure.hide()
	parent.get_parent().add_child(pressure)
	flare=ColorRect.new()
	flare.mouse_filter=Control.MOUSE_FILTER_IGNORE
	flare.size=Vector2(440,330)
	flare.z_index=parent.z_index-1
	var fire_material:=ShaderMaterial.new()
	fire_material.shader=load("res://scripts/uram_taunt_flare.gdshader")
	flare.material=fire_material
	flare.hide()
	parent.get_parent().add_child(flare)
	wave = ColorRect.new()
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave.size = WAVE_CENTER * 2.0
	wave.z_index = parent.z_index - 1
	var shader_material := ShaderMaterial.new()
	shader_material.shader = WAVE_SHADER
	wave.material = shader_material
	wave.hide()
	parent.get_parent().add_child(wave)


func clear() -> void:
	slam.clear()
	if is_instance_valid(slam_pressure):slam_pressure.hide()
	parry_hint.clear()
	if is_instance_valid(hint_layer):hint_layer.hide()
	if is_instance_valid(pressure):pressure.hide()
	if is_instance_valid(flare):flare.hide()
	basic.clear()
	taunt.clear()
	parry.clear()
	if is_instance_valid(wave):
		wave.hide()


func sync_wave(_now:float)->void:
	# New successful parry uses the arena pressure layer, not the old shield spirit.
	if is_instance_valid(wave):wave.hide()
	for layer in [slam_pressure,hint_layer,pressure,flare]:
		if is_instance_valid(layer):layer.hide()


func draw(canvas: CanvasItem, now: float, shield: Vector2, waist: Vector2, foot: Vector2) -> void:
	# Double-fist basic uses only the orange fist trails.
	if is_instance_valid(slam_pressure):slam_pressure.hide()
	if is_instance_valid(hint_layer):hint_layer.hide()
	if is_instance_valid(flare):flare.modulate=Color.WHITE
	if is_instance_valid(flare):flare.hide()
	if is_instance_valid(pressure):pressure.hide()
	if not taunt.is_empty():
		var age:=TauntTiming.source_age(Tempo.event_age(now,taunt))
		var visual_scale:float=taunt.scale*1.35
		if age>=0. and age<2.98:
			flare.visible=true
			flare.position=foot-Vector2(220,270)*visual_scale
			flare.scale=Vector2.ONE*visual_scale
			(flare.material as ShaderMaterial).set_shader_parameter("age",age)
			_draw_taunt_embers(canvas,age,foot,visual_scale)
			_draw_braced_jingak(canvas,age,foot,float(taunt.scale),float(taunt.sign_x))
			if age>=1.98:
				pressure.visible=true
				pressure.position=foot-Vector2(1200,700)
				(pressure.material as ShaderMaterial).set_shader_parameter("age",age-1.98)
	if not slam.is_empty() and Tempo.event_age(now,slam)<2.95:
		_draw_review_slam(canvas,now,foot)
		return
	# A quiet apparition accompanies shield preparation; only a native success
	# produces the full roar, impact flash and battlefield stun pressure.
	if not parry_hint.is_empty() and not parry.has("hit_at"):
		_sync_parry_hint(now)
	if parry.is_empty() or not parry.has("hit_at"):return
	var phase:=now-float(parry.hit_at)
	if phase<0. or phase>1.63:return
	if lab_contact_counter_v1:
		_draw_lab_parry_success(canvas,foot,phase)
		return
	var visual_scale:float=parry_hint.get("scale",parry.scale)
	var facing:float=parry.sign_x
	_draw_frame(canvas,Art.PARRY_GLINT_TEXTURES,Art.PARRY_GLINT_FRAMES,_frame(phase),parry.contact_point,visual_scale*1.65,facing)
	var spirit_age:=lerpf(1.72,1.94,smoothstep(0.,.15,phase))
	if phase>=.15:spirit_age=lerpf(1.94,2.10,smoothstep(.15,.30,phase))
	if phase>=.30:spirit_age=2.10+.32*(phase-.30)
	if phase>=1.0:spirit_age=lerpf(2.40,2.98,clampf((phase-1.0)/.60,0.,1.))
	var gain:=lerpf(.38,1.,smoothstep(0.,.10,phase))
	_draw_braced_jingak(canvas,spirit_age,foot,visual_scale,facing,gain)
	flare.visible=phase<1.30
	flare.modulate=Color(1.,1.,1.,.55)
	flare.position=foot-Vector2(220,270)*visual_scale*1.35
	flare.scale=Vector2.ONE*visual_scale*1.35
	(flare.material as ShaderMaterial).set_shader_parameter("age",1.82+.88*phase)
	if phase>=PARRY_SHOVE:
		pressure.visible=true
		pressure.position=foot-Vector2(1200,700)
		(pressure.material as ShaderMaterial).set_shader_parameter("age",phase-PARRY_SHOVE)



func _draw_bull_head(canvas: CanvasItem, flight: float, launch: Vector2, target: Vector2, scale_factor: float, facing: float, range_px: float) -> void:
	if flight < 0. or flight >= 18.:
		return
	var ray := target-launch
	var reach := ray.length()
	if reach < 1. or range_px <= reach: return
	var direction := ray/reach
	var u := clampf(flight/3.3,0.,1.)
	var exit_u := clampf((flight-3.3)/14.7,0.,1.)
	var distance_px := reach * u*(.82+.18*u)
	# Carry the release velocity through impact and ease off toward the exit.
	var tangent := minf(reach*2.*1.18,1.85*(range_px-reach))
	distance_px += exit_u*(tangent+(range_px-reach-tangent)*exit_u)
	var progress := clampf(distance_px/range_px,0.,1.)
	var size_curve := progress*(1.46-.46*progress)
	var width := scale_factor*lerpf(34.,148.,size_curve)
	var size := Vector2(width,width*301./384.)
	var muzzle := Vector2(.80,.84)
	var aim_angle := atan2(direction.y,absf(direction.x))-.57
	var tip := launch+direction*distance_px
	canvas.draw_set_transform(tip,aim_angle*facing,Vector2(facing,1.))
	var wake := smoothstep(0.,3.8,flight)*(1.-smoothstep(.51,.97,progress))
	for lane in 3:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for j in 12:
			var t := j/11.
			var curl := sin(4.4*t+.22*flight+lane)*.052*t
			var behind := minf(distance_px*.68,width*.68)*t
			points.append(Vector2(-width*.44-behind,size.y*(-.41+.13*lane+curl)-behind*.34))
			colors.append(Color(1.,.57+.075*lane,.24,.42*wake*sin(PI*t)*(1.-.35*t)))
		canvas.draw_polyline_colors(points,colors,maxf(.8,width*.021),true)
	_draw_jingak_surface(canvas,size,muzzle,flight,progress)
	canvas.draw_set_transform(Vector2.ZERO)

# Warp and dissolve the rear of the mane first. Keep the face and horns legible.
func _draw_jingak_surface(canvas: CanvasItem, size: Vector2, muzzle: Vector2, flight: float, progress: float) -> void:
	const NX := 18
	const NY := 11
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var dissolve := smoothstep(.52,1.,progress)
	var appear := .38+.62*smoothstep(0.,1.6,flight)
	for y in NY+1:
		for x in NX+1:
			var uv := Vector2(float(x)/NX,float(y)/NY)
			var mane := (1.-smoothstep(.06,.57,uv.x))*sin(PI*uv.y)
			var ripple := sin(7.*uv.x-8.*uv.y+.34*flight)
			var pos := (uv-muzzle)*size
			pos.y += mane*size.y*(.03+.034*dissolve)*ripple
			pos.x -= mane*size.x*(.035+.095*dissolve)
			var edge := 1.50*dissolve-.26
			var filament := uv.x+.075*sin(uv.y*17.+progress*4.)+.03*ripple
			var opacity := smoothstep(edge-.22,edge+.12,filament)
			var amber := (1.-opacity)*.48
			colors.append(Color(1.+.18*amber,1.-.28*amber,1.-.39*amber,appear*opacity))
			vertices.append(pos)
			uvs.append(uv)
			if x<NX and y<NY:
				var i := y*(NX+1)+x
				indices.append_array(PackedInt32Array([i,i+1,i+NX+1,i+1,i+NX+2,i+NX+1]))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,vertices,colors,uvs,PackedInt32Array(),PackedFloat32Array(),BULL_HEAD.get_rid())

func draw_taunt_mark(canvas:CanvasItem,now:float,contact:float,activate:float,expires:float,head:Vector2,visual_scale:float)->void:
	var t=now-contact
	if t>=.5:
		_draw_badge(canvas,now,contact,activate-.28,expires,head-Vector2(0,28),visual_scale*1.18)
		return
	var scale=(.63+.55*smoothstep(0.,.072,t)-.27*smoothstep(.076,.155,t))*(1.-.42*smoothstep(.36,.5,t))
	var center=head-Vector2(0,78+6*sin(min(1.,t/.32)*PI))
	var a=1.-smoothstep(.36,.5,t)
	for i in 6:
		var d=Vector2.RIGHT.rotated(-PI*.95+PI*.18*i)
		var l=smoothstep(.0,.18,t)
		var origin=center+d*(13.+l*15.)
		if t<.19:canvas.draw_line(origin,origin+d*(8.-l*6.),Color(1,.63,.16,(1.-l)),2.3,true)
	canvas.draw_set_transform(center,-.09+.12*smoothstep(0.,.10,t),Vector2.ONE*scale)
	for i in range(5,0,-1):canvas.draw_circle(Vector2.ZERO,4.*i,Color(1,.29,.01,a*.082))
	for i in 3:
		var w=[7.5,5.5,3.2][i]
		var color=[Color(.32,.085,.018,a),Color(1.,.88,.45,a),Color(1.,.34,.014,a)][i]
		var y=-20.+i*1.9
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-w,y+3),Vector2(-w*.68,y),Vector2(w*.68,y),Vector2(w,y+3),Vector2(w*.51,6.-i*1.5),Vector2(-w*.51,6.-i*1.5)]),color)
		canvas.draw_circle(Vector2(0,13.),w*.86,color)
	canvas.draw_set_transform(Vector2.ZERO)

func _draw_badge(canvas: CanvasItem, now: float, contact: float, activate: float, expires: float, head: Vector2, visual_scale: float) -> void:
	var t := now - contact
	if now < activate:return
	if now < activate+.28:
		var notice_age:=now-activate
		var width := 41.0 + 17.0 * smoothstep(0.0, .1, notice_age) - 10.0 * smoothstep(4.0 / 30.0, .4, notice_age)
		var rise := 25.0 + 7.0 * smoothstep(0.0, 10.0 / 30.0, notice_age)
		_draw_marker(canvas, NOTICE, head - Vector2(0, rise * visual_scale), width * visual_scale, 1.0 - smoothstep(.18,.28,notice_age))
	elif now >= activate and now < expires:
		var age := now - activate
		var warning := expires - 2.0
		var blink := .40 + .60 * (.5 + .5 * cos(TAU * age / 1.5))
		if now >= warning:
			blink = .16 + .84 * (.5 + .5 * cos(TAU * (now - warning) / .4))
		var finish := smoothstep(expires - 11.0 / 30.0, expires - 1.0 / 30.0, now)
		var width := (38.0 + 3.0 * (1.0 - smoothstep(0.0, 7.0 / 30.0, age))) * (1.0 - .24 * finish)
		_draw_marker(canvas, BADGE, head - Vector2(0, 24.0 * visual_scale), width * visual_scale, (.55 + .45 * smoothstep(0.0, 5.0 / 30.0, age)) * blink * (1.0 - finish))


static func _draw_marker(canvas: CanvasItem, texture: Texture2D, bottom: Vector2, width: float, opacity: float) -> void:
	var size := Vector2(width, width * float(texture.get_height()) / float(texture.get_width()))
	canvas.draw_texture_rect(texture, Rect2(bottom - Vector2(size.x * .5, size.y), size), false, Color(1, 1, 1, opacity))


static func _frame(age: float) -> int:
	return floori(age * 30.0 + .0001) if is_finite(age) else -1


static func _draw_frame(canvas: CanvasItem, textures: Array, frames: Array, index: int, origin: Vector2, visual_scale: float, sign_x: float, path := Vector2.ZERO) -> void:
	if index < 0 or index >= frames.size():
		return
	var frame: Array = frames[index]
	if frame.is_empty():
		return
	var size := Vector2(frame[3], frame[4])
	var offset := Vector2(frame[5], frame[6])
	canvas.draw_set_transform(origin + path * float(frame[7]), 0.0, Vector2(sign_x, 1.0) * visual_scale)
	canvas.draw_texture_rect_region(textures[frame[0]], Rect2(offset, size), Rect2(Vector2(frame[1], frame[2]), size))
	canvas.draw_set_transform(Vector2.ZERO)



func _draw_taunt_embers(canvas:CanvasItem, age:float, foot:Vector2, visual_scale:float)->void:
	# Close, upward pressure flecks; no explosion or travelling sparks.
	var power:=smoothstep(0.,1.85,age)*(1.-smoothstep(2.08,2.85,age))
	for i in 22:
		var k:=float(i)*2.399963
		var t:=fposmod(age*.48+k*.13,1.)
		var x:=cos(k)*(22.+8.*sin(t*PI))
		var point:=foot+Vector2(x,-7.-t*90.)*visual_scale
		var opacity:=power*sin(PI*t)*.48
		canvas.draw_line(point+Vector2(0,3.8)*visual_scale,point,Color(1.,.59,.17,opacity),1.1*visual_scale,true)


func _draw_braced_jingak(canvas:CanvasItem,age:float,foot:Vector2,base_scale:float,facing:float,gain:float=1.)->void:
	var growth:=smoothstep(.18,1.22,age)
	var fade:=1.-smoothstep(2.40,2.97,age)
	if growth<=0. or fade<=0.:return
	var index:=mini(18,int(maxf(0.,age-.18)*18.))
	if age>1.20:index=18+int(fposmod((age-1.20)*13.,20.))
	var f:Array=Art.TAUNT_SPIRIT_FRAMES[index]
	var size:=Vector2(f[3],f[4])
	var offset:=Vector2(f[5],f[6])
	var scale_value:=base_scale*lerpf(1.12,1.30,growth)*(1.+.045*smoothstep(1.96,2.08,age))
	var opacity:float=(.16+.54*growth)*fade*gain
	var anchor:=foot-Vector2(0,6.+2.*sin(age*3.))*base_scale
	var roar:=smoothstep(1.94,2.075,age)*(1.-smoothstep(2.28,2.70,age))
	canvas.draw_set_transform(anchor,0.,Vector2(facing,1.)*scale_value)
	var texture:Texture2D=Art.TAUNT_SPIRIT_TEXTURES[f[0]]
	var vertices:=PackedVector2Array()
	var uv_map:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	const NX:=16
	const NY:=24
	for y in NY+1:
		for x in NX+1:
			var uv:=Vector2(float(x)/NX,float(y)/NY)
			vertices.append(_jingak_roar_point(offset+uv*size,roar))
			uv_map.append((Vector2(f[1],f[2])+uv*size)/texture.get_size())
			colors.append(Color(1.,1.,1.,opacity))
			if x<NX and y<NY:
				var i:=y*(NX+1)+x
				indices.append_array(PackedInt32Array([i,i+1,i+NX+1,i+1,i+NX+2,i+NX+1]))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,vertices,colors,uv_map,PackedInt32Array(),PackedFloat32Array(),texture.get_rid())
	# Facial anchors are local to the selected atlas frame and follow the same pose.
	var hot:=smoothstep(.50,1.84,age)*growth*fade*gain
	for eye_uv in [Vector2(.545,.139),Vector2(.672,.155)]:
		var eye:=_jingak_roar_point(offset+size*eye_uv,roar)
		for i in 5:
			var glow_r:=4.5-float(i)*.65
			canvas.draw_circle(eye,glow_r,Color(1.,.28+.09*i,.025,.035*hot*(1.+roar)))
		var brow:=PackedVector2Array([eye+Vector2(-2.8,-2.6),eye+Vector2(-.8,-1.7),eye+Vector2(2.2,-2.1)])
		canvas.draw_polyline(brow,Color(.63,.09,.015,hot*.75),1.25,true)
		canvas.draw_line(eye-Vector2(1.65,.2),eye+Vector2(1.6,-.5),Color(1.,.64,.13,hot),1.7+roar*.6,true)
		canvas.draw_line(eye-Vector2(.85,.15),eye+Vector2(.9,-.35),Color(1.,.98,.70,hot),.75+roar*.45,true)
		if hot>.05:
			var points:=PackedVector2Array()
			var shades:=PackedColorArray()
			for j in 9:
				var u:=j/8.
				points.append(eye+Vector2(-3.*u+1.0*sin(u*6.-age*9.)*u,-(5.+roar*6.)*u))
				shades.append(Color(1.,.40+.42*(1.-u),.065,hot*(1.-u)*(.35+.45*roar)))
			canvas.draw_polyline_colors(points,shades,1.6,true)
	for nose_uv in [Vector2(.682,.190),Vector2(.707,.195)]:
		var nose:=_jingak_roar_point(offset+size*nose_uv,roar)
		_draw_jingak_breath(canvas,nose,age,fade)
	canvas.draw_set_transform(Vector2.ZERO)

func _jingak_roar_point(p:Vector2,power:float)->Vector2:
	# Local puppet action: open chest, send both clenched fists outward and lift chin.
	# Tail is pinned, face/horns stay rigid; no sheet rotation or global flattening.
	var upper:=1.-smoothstep(-62.,-27.,p.y)
	var chest:=exp(-pow((p.y+113.)/37.,4.))
	var left_arm:=exp(-pow((p.x+40.)/18.,2.)-pow((p.y+88.)/35.,4.))
	var right_arm:=exp(-pow((p.x-46.)/17.,2.)-pow((p.y+76.)/33.,4.))
	var out:=p+Vector2(power*(p.x*.055*chest-6.5*left_arm+8.0*right_arm),-power*(4.2*upper+3.*left_arm+4.*right_arm))
	var head_weight:=1.-smoothstep(-137.,-121.,p.y)
	var neck:=Vector2(13.,-126.)
	var rotated:=neck+(out-neck).rotated(deg_to_rad(-11.)*power)
	return out.lerp(rotated,head_weight)

func _draw_jingak_breath(canvas:CanvasItem,nose:Vector2,age:float,fade:float)->void:
	for pulse in 3:
		var start:float=[.84,1.38,1.98][pulse]
		var duration:=.42 if pulse<2 else .59
		var t:=age-start
		if t<0. or t>duration:continue
		var travel:=23. if pulse<2 else 56.
		var strength:=.52 if pulse<2 else .85
		for i in 13:
			var lag:=float(i)*.011
			var u:float=clampf((t-lag)/duration,0.,1.)
			if u<=0.:continue
			var life:=smoothstep(0.,.06,t-lag)*(1.-smoothstep(.16,duration,t-lag))*fade
			var dir:=Vector2(.92,-.39).normalized()
			var normal:=Vector2(-dir.y,dir.x)
			var drift:=sin(float(i)*2.4+u*4.)*(.5+u*3.)
			var point:=nose+dir*(2.+travel*pow(u,.8))+normal*drift+Vector2(0,-u*u*7.)
			var radius:=lerpf(1.1,5.5 if pulse<2 else 8.,u)
			for shell in range(5,0,-1):
				var a:=life*strength*.047*(1.-.045*float(i))
				canvas.draw_circle(point,radius*float(shell)/5.,Color(.95,.87,.69,a))

func _sync_parry_hint(now:float,hint:Dictionary={})->void:
	if hint.is_empty():hint=parry_hint
	var age:float=(now-float(hint.at))*float(hint.get("tempo",1.0))
	var phase:float=(now-float(hint.expected_contact))*float(hint.get("tempo",1.0))
	if age<0. or phase>.56:return
	var growth:=smoothstep(.04,1.35,age)
	if growth<=.001:return
	var index:=mini(18,int(maxf(0.,age-.04)*15.))
	var f:Array=Art.TAUNT_SPIRIT_FRAMES[index]
	var scale_value:float=hint.scale*lerpf(1.12,1.30,growth)
	var facing:float=hint.sign_x
	var size:=Vector2(f[3],f[4])*scale_value
	var offset:=Vector2(f[5],f[6])*scale_value
	var anchor:Vector2=hint.origin-Vector2(0,6.)*float(hint.scale)
	if facing<0.:offset.x=-offset.x-size.x
	hint_layer.position=anchor+offset
	hint_layer.size=size
	hint_layer.visible=true
	var hint_material:=hint_layer.material as ShaderMaterial
	var texture:Texture2D=Art.TAUNT_SPIRIT_TEXTURES[f[0]]
	var tex_size:=texture.get_size()
	hint_material.set_shader_parameter("atlas",texture)
	hint_material.set_shader_parameter("region",Vector4(float(f[1])/tex_size.x,float(f[2])/tex_size.y,float(f[3])/tex_size.x,float(f[4])/tex_size.y))
	hint_material.set_shader_parameter("opacity",.26*growth)
	hint_material.set_shader_parameter("age",age)
	hint_material.set_shader_parameter("dissolve",smoothstep(0.,.55,maxf(0.,phase)))
	hint_material.set_shader_parameter("facing",facing)

func _draw_review_slam(canvas:CanvasItem,now:float,foot:Vector2)->void:
	var age:=Tempo.event_age(now,slam)
	if age<0. or age>=2.95:return
	if not slam.has("hit_at"):
		_sync_parry_hint(now,slam)
		return
	var phase:float=(now-float(slam.hit_at))*float(slam.get("tempo",1.0))
	var scale_value:float=slam.scale
	var facing:float=slam.sign_x
	var spirit_age:=lerpf(1.94,2.10,smoothstep(0.,.07,phase))
	if phase>=.07:spirit_age=2.10+.23*(phase-.07)
	if phase>=.65:spirit_age=lerpf(2.40,2.98,clampf((phase-.65)/.64,0.,1.))
	var gain:=lerpf(.38,1.,smoothstep(0.,.06,phase))
	_draw_braced_jingak(canvas,spirit_age,foot,scale_value,facing,gain)
	flare.visible=phase<1.27
	flare.modulate=Color(1.,1.,1.,.50)
	flare.position=foot-Vector2(220,270)*scale_value*1.60
	flare.scale=Vector2.ONE*scale_value*1.60
	(flare.material as ShaderMaterial).set_shader_parameter("age",2.0+.80*phase)
	slam_pressure.visible=phase<1.04
	var origin:Vector2=slam.get("wave_origin",slam.origin)
	slam_pressure.position=origin-Vector2(1600,950)
	(slam_pressure.material as ShaderMaterial).set_shader_parameter("age",phase)

func _draw_lab_parry_success(canvas:CanvasItem,foot:Vector2,phase:float)->void:
	var visual_scale:float=parry_hint.get("scale",parry.scale)
	var facing:float=parry.sign_x
	# Contact is one short silver beat; pressure remains on the native +0.30s beat.
	if phase < .16:
		var contact_alpha:=1.-smoothstep(.07,.16,phase)
		canvas.draw_set_transform(parry.contact_point,0.,Vector2(facing,1.))
		var r:=visual_scale*(7.+17.*clampf(phase/.12,0.,1.))
		for ray in 6:
			var angle:=TAU*ray/6.+.23
			var direction:=Vector2.from_angle(angle)
			canvas.draw_line(direction*r*.25,direction*r,Color(.72,.88,1.,contact_alpha*.85),2.2*visual_scale,true)
		canvas.draw_line(Vector2(-r*.72,0),Vector2(r*.72,0),Color(1.,1.,.92,contact_alpha),3.*visual_scale,true)
		canvas.draw_circle(Vector2.ZERO,3.2*visual_scale,Color(1.,1.,1.,contact_alpha))
		canvas.draw_set_transform(Vector2.ZERO)
	# Jin-gak holds during the metal contact, then releases with the counter.
	var release:=maxf(0.,phase-PARRY_SHOVE)
	var spirit_age:=1.72+.10*clampf(phase/PARRY_SHOVE,0.,1.)
	if phase>=PARRY_SHOVE:spirit_age=lerpf(1.82,2.10,smoothstep(0.,.12,release))+.32*maxf(0.,release-.12)
	if phase>=1.:spirit_age=lerpf(2.40,2.98,clampf((phase-1.)/.60,0.,1.))
	var gain:=lerpf(.38,1.,smoothstep(0.,.08,release))
	_draw_braced_jingak(canvas,spirit_age,foot,visual_scale,facing,gain)
	flare.visible=phase>=PARRY_SHOVE and phase<1.30
	flare.modulate=Color(1.,1.,1.,.55)
	flare.position=foot-Vector2(220,270)*visual_scale*1.35
	flare.scale=Vector2.ONE*visual_scale*1.35
	(flare.material as ShaderMaterial).set_shader_parameter("age",1.98+.88*release)
	if phase>=PARRY_SHOVE:
		pressure.visible=true
		pressure.position=foot-Vector2(1200,700)
		(pressure.material as ShaderMaterial).set_shader_parameter("age",phase-PARRY_SHOVE)

