extends Node2D

const DURATION := 1.50
var material_fx := ShaderMaterial.new()
var grains: Array[Vector4] = []
var unit := 1.
var age := -1.

func setup(dir: String, width: float):
	unit=width/1333.
	var shader := load(dir.path_join("ground_burst.gdshader")) as Shader
	material_fx.shader=shader
	var patch:=ColorRect.new()
	patch.mouse_filter=Control.MOUSE_FILTER_IGNORE
	patch.size=Vector2(990.,446.)*unit
	patch.position=-patch.size*.5
	patch.material=material_fx
	patch.show_behind_parent=true
	add_child(patch)
	var rng:=RandomNumberGenerator.new()
	rng.seed=19427
	for i in 39:
		grains.append(Vector4(TAU*(i+rng.randf_range(-.4,.4))/39.,rng.randf_range(52.,169.),rng.randf_range(11.,46.),rng.randf_range(1.4,4.2)))
	hide()

func sample(s:float):
	age=s
	visible=s>=0. and s<DURATION
	if visible:
		material_fx.set_shader_parameter("sec",s)
		queue_redraw()

func _draw():
	for i in grains.size():
		var g:=grains[i]
		var t:=clampf((age-.015*(i%5))/(.48+.09*(i%4)),0.,1.)
		if t<=0. or t>=1.: continue
		var dir:=Vector2(cos(g.x),sin(g.x)*.40)
		var floor_pos:Vector2=(dir*g.y*(1.-pow(1.-t,1.9))+Vector2(17.,6.)*t)*unit
		var lift:=4.*t*(1.-t)
		var radius:=unit*g.w*(1.-smoothstep(.74,1.,t))
		if radius<.25:continue
		draw_set_transform(floor_pos,0.,Vector2(1.,.34))
		draw_circle(Vector2.ZERO,1.4*radius,Color(.26,.17,.10,.27*(1.-t)))
		draw_set_transform(Vector2.ZERO)
		var p:=floor_pos+Vector2.UP*g.z*lift*unit
		var axis:=Vector2.from_angle(g.x+t*4.3)*radius
		var side:=axis.orthogonal()*.56
		var tone:=Color(.46,.32,.22).lerp(Color(.82,.67,.48),float(i%5)*.16)
		draw_colored_polygon(PackedVector2Array([p+axis,p+side,p-axis*.7,p-side*.8]),tone)
