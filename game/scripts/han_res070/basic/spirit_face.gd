extends Node2D

const FLIGHT := 7.0/30.0 - .12
const EXIT := .24
const FACE_WIDTH := 96.0
var face := Sprite2D.new()
var shading := ShaderMaterial.new()
var wave: Node2D
var source := Vector2.ZERO
var control := Vector2.ZERO
var aim := Vector2.ZERO
var leave := Vector2.RIGHT
var runout := 0.0
var flight_time := 0.0
var was_flying := false
var has_path := false

func _ready():
	process_priority = 1210
	wave = get_parent()
	face.texture = preload("dokkaebi.png")
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.centered = false
	face.offset = -face.texture.get_size()*Vector2(.93,.58)
	shading.shader = preload("spirit.gdshader")
	face.material = shading
	add_child(face)
	hide()

func path(t:float)->Vector2:
	if t<=0.:return source
	if t<=1.:
		var u:=t*(.88+.12*t)
		return source.lerp(control,u).lerp(control.lerp(aim,u),u)
	var seconds:float=(t-1.)*FLIGHT
	var end_phase:=minf(seconds/EXIT,1.)
	var distance:=runout*end_phase*(2.-end_phase)
	return aim+leave*distance+Vector2.UP*(2.4*end_phase*end_phase)

func _process(_dt):
	var flying:bool=wave.travel>=0. and wave.impact<0.
	if flying and not was_flying:
		source=wave.born
		aim=wave.target
		var chord:=aim-source
		# Follow the end of the downward cut and level out across the shoulder.
		control=source+Vector2(chord.x*.47,chord.y*.65+minf(7.0,chord.length()*.09))
		leave=control.direction_to(aim)
		runout=clampf(chord.length()*.94,42.,85.)
		has_path=true
	if flying:
		aim=wave.target
		leave=control.direction_to(aim)
	elif was_flying and wave.impact>=0.:
		aim=wave.target
		leave=control.direction_to(aim)
	was_flying=flying
	if not has_path or (not flying and (wave.impact<0. or wave.impact>=EXIT)):
		hide()
		has_path=false
		return
	show()
	flight_time=wave.travel if flying else 1.+wave.impact/FLIGHT
	var pos:=path(flight_time)
	var tangent:=path(flight_time+.025)-path(maxf(0.,flight_time-.065))
	var exit_progress:=clampf((flight_time-1.)*FLIGHT/EXIT,0.,1.)
	var strength:float=(.40+.60*smoothstep(0.,.48,flight_time))*(1.-smoothstep(.06,.98,exit_progress))
	var width:=FACE_WIDTH*lerpf(.24,1.,smoothstep(0.,.63,flight_time))*lerpf(1.,.50,smoothstep(0.,.94,exit_progress))
	face.position=pos
	face.rotation=tangent.angle()
	face.scale=Vector2.ONE*width/face.texture.get_width()
	shading.set_shader_parameter("clock",flight_time*FLIGHT)
	shading.set_shader_parameter("opacity",strength)
	shading.set_shader_parameter("dissolve",exit_progress)
	queue_redraw()

func _draw():
	if not has_path:return
	var after:=clampf((flight_time-1.)*FLIGHT/EXIT,0.,1.)
	var life:float=smoothstep(0.,.35,flight_time)*(1.-smoothstep(.12,1.,after))
	if life<.02:return
	for strand in 2:
		var vertices:=PackedVector2Array()
		var colors:=PackedColorArray()
		for edge in 2:
			for j in 12:
				var u:=float(j if edge==0 else 11-j)/11.
				var t:=flight_time-u*minf(flight_time,.76+strand*.16)
				var forward:=path(t+.025)-path(maxf(0.,t-.05))
				var n:=forward.normalized().orthogonal()
				var width:float=(2.7 if strand==0 else 1.0)*sin(PI*(.02+.96*u))*life
				var curl:float=sin(PI*u)*(2.8+strand*3.0)*sin(u*4.2-flight_time*1.7+strand*2.9)
				vertices.append(path(t)+n*(curl+width*(1. if edge==0 else -1.)))
				var tint:=Color(.09,.59,1.) if strand==0 else Color(.53,.94,1.)
				tint.a=.53*(1.-u)*life
				colors.append(tint)
		# At the release frame the sampled tail has not extended yet.
		if flight_time>.27 and path(flight_time).distance_to(source)>3.:
			for j in 11:
				var k:=23-j
				draw_primitive(PackedVector2Array([vertices[j],vertices[j+1],vertices[k]]),PackedColorArray([colors[j],colors[j+1],colors[k]]),PackedVector2Array())
				draw_primitive(PackedVector2Array([vertices[j+1],vertices[k-1],vertices[k]]),PackedColorArray([colors[j+1],colors[k-1],colors[k]]),PackedVector2Array())
