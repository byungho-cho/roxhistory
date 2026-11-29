extends RefCounted

const Spirit := preload("./forest_deer_spirit_light.gd")
const Shell := preload("./boar_wind_cap.gdshader")
const Flame := preload("./boar_eye_flame.gdshader")
const AFTER_HIT := .065
var light := Spirit.new()
var shell := ColorRect.new()
var eye_fire := ColorRect.new()
var launch_time := -1.0
var launch_foot := Vector2.ZERO
var previous_foot := Vector2.INF
var previous_tip := Vector2.INF

func install(field: CanvasItem) -> void:
	shell.name = "BoarWindPressure"
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.z_index = 9
	shell.hide()
	var mat := ShaderMaterial.new()
	mat.shader = Shell
	shell.material = mat
	field.add_child(shell)
	eye_fire.name="BoarEyeFlame"
	eye_fire.mouse_filter=Control.MOUSE_FILTER_IGNORE
	eye_fire.z_index=10
	var fire_material:=ShaderMaterial.new()
	fire_material.shader=Flame
	eye_fire.material=fire_material
	eye_fire.hide()
	field.add_child(eye_fire)

func reset() -> void:
	previous_foot = Vector2.INF
	previous_tip = Vector2.INF
	launch_time = -1.0
	shell.hide()
	eye_fire.hide()

func update_eye(eye: Vector2, forward: Vector2, boss: bool, age: float, clock: float, since_hit: float, release: float) -> void:
	var power:=smoothstep(.06,.47,age)*(1.-smoothstep(.0,.20,since_hit))*release
	eye_fire.visible=power>.004
	if not eye_fire.visible:return
	eye_fire.size=Vector2(52,39)*(1.20 if boss else 1.)*lerpf(.81,1.06,smoothstep(.4,1.25,age))
	eye_fire.position=eye-eye_fire.size*Vector2(.5,.73)
	var mat:=eye_fire.material as ShaderMaterial
	mat.set_shader_parameter("clock",clock)
	mat.set_shader_parameter("strength",power)
	mat.set_shader_parameter("lean",-signf(forward.x) if absf(forward.x)>.01 else 1.)

func sample(wake: Array, foot: Vector2, tip: Vector2, forward: Vector2, age: float, windup: float, clock: float, since_hit: float) -> void:
	if previous_foot.is_finite() and launch_time < 0.0 and age >= windup-.27:
		if (foot-previous_foot).dot(forward)>.15 or age>=windup:
			launch_time = clock
			launch_foot = previous_foot
			wake.append({"foot":previous_foot,"tip":previous_tip,"at":clock,"stroke_start":clock,"distance":0.0})
	previous_foot = foot
	previous_tip = tip
	if launch_time<0.0 or since_hit>AFTER_HIT or wake.is_empty():
		return
	var last: Dictionary = wake.back()
	var distance := tip.distance_to(last.tip)
	if distance<.9 or (since_hit>=0.0 and (tip-Vector2(last.tip)).dot(forward)<-.25):
		return
	wake.append({"foot":foot,"tip":tip,"at":clock,"stroke_start":launch_time,"distance":float(last.distance)+distance})

func wisp(layer: Node2D, points: PackedVector2Array, half_width: float, alpha: float, pointed: bool) -> void:
	var last_a := Vector2.ZERO
	var last_b := Vector2.ZERO
	var old_color := Color.TRANSPARENT
	for i in points.size():
		var u:=float(i)/(points.size()-1)
		var tangent := points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
		var size_factor:=pow(1.-u,.67) if pointed else lerpf(.22,1.,u)
		var normal:=tangent.normalized().orthogonal()*half_width*size_factor
		var a:=points[i]-normal
		var b:=points[i]+normal
		var color:=Color(1.,1.,1.,alpha*((1.-u*.62) if pointed else u))
		if i>0:
			var old_u:=float(i-1)/(points.size()-1)
			layer.draw_primitive(PackedVector2Array([last_a,a,b,last_b]),PackedColorArray([old_color,color,color,old_color]),PackedVector2Array([Vector2(old_u,0),Vector2(u,0),Vector2(u,1),Vector2(old_u,1)]),light.silk)
		last_a=a
		last_b=b
		old_color=color

func draw_ground(layer: Node2D, foot: Vector2, age: float, windup: float, clock: float, boss: bool, ring: Texture2D, release: float) -> void:
	var elapsed := clock-launch_time if launch_time>=0. else -1.
	if age<0.0 or elapsed>.20: return
	var center := launch_foot if elapsed>=0. else foot
	var fade := smoothstep(.01,.23,age)*(1.0-smoothstep(0.,.19,elapsed))*release
	var gather := smoothstep(windup-1.05,windup-.035,age)
	var size := (65. if boss else 48.)*lerpf(1.,.91,gather)
	size *= 1.+.033*sin(clock*14.)*gather
	# The contact rings use this same projected ground ellipse. Streams turn
	# inward progressively; a broad outer rim survives the entire planted pose.
	var ellipse := Vector2(size,size*.45)
	light.glow(layer,center,ellipse*2.42,Color("#176b65"),fade*(.38+.20*gather))
	light.glow(layer,center,ellipse*2.25,Spirit.JADE,fade*(.32+.18*gather))
	layer.draw_texture_rect(ring,Rect2(center-ellipse*1.46,ellipse*2.92),false,Color(Spirit.MINT,fade*(.56+.39*gather)))
	for lane in 2:
		var t := fposmod(age*1.24+lane*.5,1.)
		var v := ellipse*lerpf(1.41,.47,t)
		layer.draw_texture_rect(ring,Rect2(center-v*1.45,v*2.9),false,Color(Spirit.JADE.lerp(Spirit.PEARL,.43*t),fade*sin(t*PI)*.58))
	for j in 9:
		var t := fposmod(age*.97+j*.381966,1.)
		var arc:=PackedVector2Array()
		for m in 8:
			var p:=maxf(0.,t-.23+.23*m/7.)
			var a := j*2.39996+p*1.9
			arc.append(center+Vector2(cos(a),sin(a)*.45)*size*lerpf(1.35,.46,p))
		var strength:=fade*sin(PI*t)*(.58+.42*gather)
		wisp(layer,arc,3.1,strength,false)
		light.glow(layer,arc[-1],Vector2(7.3,4.5),Spirit.PEARL,strength)

func draw_head(layer: Node2D, eye: Vector2, tusk: Vector2, forward: Vector2, age: float, windup: float, clock: float, boss: bool, since_hit: float, release: float) -> void:
	if age<0.: return
	var tailoff := 1.-smoothstep(0.,.19,since_hit)
	var power := smoothstep(.08,.48,age)*tailoff*release
	if power<.005: return
	var gather := smoothstep(windup-1.0,windup,age)
	var breath := .84+.16*sin(14.*clock+sin(8.*clock))
	var scale_fx := (1.18 if boss else 1.)*(.76+.28*gather)*breath
	light.glow(layer,eye,Vector2(42,30)*scale_fx,Spirit.JADE,power*.83)
	light.glow(layer,eye,Vector2(12,7)*scale_fx,Spirit.MINT,power*.97)
	light.glow(layer,eye,Vector2(5,4)*scale_fx,Spirit.PEARL,power)
	light.glow(layer,tusk,Vector2(29,19)*scale_fx,Spirit.JADE,power*.86)
	light.glow(layer,tusk,Vector2(8,5)*scale_fx,Spirit.PEARL,power*.98)
	var ivory_glint := tusk-forward*2.5+Vector2.UP*(2.8+breath)
	light.glow(layer,ivory_glint,Vector2(11.,14.)*scale_fx,Spirit.MINT,power*.76)
	if boss and shell.visible:
		var radius:=shell.size.x/2.32
		var center:=shell.position+shell.size*.5
		var flight:=clock-launch_time
		for j in 3:
			var phase:=fposmod(flight*2.3+j*.345,1.)
			var edge:=PackedVector2Array()
			for i in 12:
				var t:float=.24+.87*phase+.98*i/11.
				var reach:=.64*cos(t)-.23*smoothstep(1.20,2.1,t)
				var band:=.88 if j==0 else (.43 if j==1 else -.73)
				edge.append(center+forward*radius*reach+Vector2.UP*radius*band*sin(t))
			var flow:=smoothstep(.01,.10,flight)*(.30+.69*sin(PI*phase))*tailoff*release
			wisp(layer,edge,2.9,flow,true)

func update_shell(live: bool, tip: Vector2, heading: Vector3, clock: float, since_hit: float, release: float) -> void:
	var power := 0.0
	if live and launch_time>=0.:
		power=smoothstep(0.,.065,clock-launch_time)*(1.-smoothstep(.025,.22,since_hit))*release
	shell.visible=power>.005
	if not shell.visible:return
	var f := Vector2(heading.x,heading.y).normalized()
	var radius := lerpf(34.,46.,smoothstep(0.,.13,clock-launch_time))
	var center := tip - f*6. + Vector2.UP*22.
	shell.size=Vector2.ONE*radius*2.32
	shell.position=center-shell.size*.5
	var mat := shell.material as ShaderMaterial
	mat.set_shader_parameter("heading",heading)
	mat.set_shader_parameter("phase",clock-launch_time)
	mat.set_shader_parameter("power",power)
