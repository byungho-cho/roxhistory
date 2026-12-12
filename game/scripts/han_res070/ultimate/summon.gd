extends Node2D
var body:=Node2D.new()
var show_spirit := true
var drawing
var smoke:MeshInstance2D
var floor_target:=Vector2.ZERO
var frames:Array[Texture2D]=[]
var field:Rect2
var unit:=1.
var size_factor:=1.
var shot:=0
var age:=0.
var fade_start:=2.10
var fade_seconds:=.64
var charge:=0.
var blade:=Vector2.ZERO
var halo:=GradientTexture2D.new()
const WAIST=[Vector2(281,448),Vector2(321,448),Vector2(205,442),Vector2(264,446),Vector2(291,395),Vector2(342,401),Vector2(260,382),Vector2(286,389)]
const TIP=[Vector2(507,6),Vector2(34,23),Vector2(657,212),Vector2(646,493)]
const HILT=[Vector2(421,246),Vector2(260,150),Vector2(405,271),Vector2(409,382)]
const TAIL_EXTENSION := 40.0
func setup(folder:String,view:Rect2,k:float,atlas:=false):
	unit=k
	field=view
	smoke=load(folder.path_join("smoke_tail.gd")).new()
	add_child(smoke)
	# The cast owner places this entire summon, including its cut ribbons,
	# behind the actual caster. Do not escape to an absolute foreground Z.
	body.z_as_relative=true
	body.z_index=0
	add_child(body)
	drawing=load(folder.path_join("bound_mesh.gd")).new()
	body.add_child(drawing)
	drawing.setup(folder,true,atlas)
	var shade := load(folder.path_join("spirit_belt.gdshader")) as Shader
	drawing.material=ShaderMaterial.new()
	drawing.material.shader=shade
	var g:=Gradient.new()
	g.offsets=PackedFloat32Array([0.,.23,.67,1.])
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.86),Color(1,1,1,.17),Color.TRANSPARENT])
	halo.gradient=g
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1,.5)
	body.hide()

func glow(p:Vector2,s:Vector2,c:Color):
	draw_texture_rect(halo,Rect2(p-s,s*2.),false,c)

func sample(t:float,back:Vector2,tip:Vector2,strength:float,_release:float):
	age=t
	blade=tip
	charge=strength
	var rise:=smoothstep(.04,.52,t)
	var grow:=rise*lerpf(.36,1.0,smoothstep(1.30,1.60,t))
	var fade:=1.-smoothstep(fade_start,fade_start+fade_seconds,t)
	var opacity:=rise*fade
	if t<.76:shot=0
	elif t<1.095:shot=1
	elif t<1.18:shot=2
	elif t<1.36:shot=3
	elif t<1.44:shot=4
	elif t<1.68:shot=5
	elif t<1.78:shot=6
	else:shot=7
	body.visible=show_spirit and opacity>.002
	body.scale=Vector2.ONE*(.026+.345*grow)*1.50*unit/size_factor
	var wind:=smoothstep(.66,1.04,t)
	var down:=smoothstep(1.045,1.245,t)
	var coil:=smoothstep(1.30,1.63,t)
	var up:=smoothstep(1.635,1.835,t)
	var settle:=smoothstep(1.90,2.21,t)
	var waist:=back-Vector2(0.,TAIL_EXTENSION*rise)*unit
	body.position=waist+Vector2(-4.-8.*grow-13.*wind+26.*down-22.*coil+18.*up,-3.-21.*grow-5.*wind+11.*down-5.*coil-10.*up+2.*settle)*unit
	body.rotation=-.32*wind+.73*down-.59*coil-.065*up+.11*settle
	body.modulate=Color(.90,.96,1.,.89*opacity)
	drawing.material.set_shader_parameter("belt_at",to_global(waist))
	drawing.material.set_shader_parameter("unit",unit*global_transform.y.length())
	drawing.pose(shot,waist+Vector2(0.,4.*grow)*unit,t)
	var smoke_source:=back+Vector2(-2.,5.)*unit
	var smoke_top:=waist+Vector2((body.position.x-waist.x)*.31,-15.*grow*unit)
	smoke.sample(smoke_source,smoke_top,unit,rise,grow,fade,t)
	smoke.visible = show_spirit
	record_tip(t)
	queue_redraw()

# Preserve the actual tip positions for each cut. A short ribbon follows the
# accelerating blade, then holds the crossed silhouette while the rain starts.
const REVERSE_TIPS:=[Vector2(643,508),Vector2(44,451),Vector2(638,67),Vector2(643,4)]
var cuts:Array[PackedVector2Array]=[PackedVector2Array(),PackedVector2Array()]

func record_tip(t:float):
	var idx:=-1
	if t>=1.0 and t<=1.28:idx=0
	elif t>=1.60 and t<=1.87:idx=1
	if idx<0:return
	var tip:Vector2=drawing.actual_tip
	if shot>=4:
		tip=body.transform*(REVERSE_TIPS[shot-4]-drawing.WAIST[shot])
	var path:=cuts[idx]
	if not path.is_empty() and path[-1].distance_to(tip)>26.*unit:
		# The atlas has discrete arm poses. Reconstruct the blade-tip arc
		# about the shoulder between them instead of joining poses by chords.
		var shoulder:=body.transform*Vector2(22.,-125.)
		var last:=path[-1]
		var origin:=last-shoulder
		var dest:=tip-shoulder
		for j in range(1,10):
			var f:=j/10.
			var arc:=shoulder+Vector2.from_angle(lerp_angle(origin.angle(),dest.angle(),f))*lerpf(origin.length(),dest.length(),f)
			path.append(last.lerp(tip,f).lerp(arc,.72))
	if path.is_empty() or path[-1].distance_to(tip)>2.*unit:
		path.append(tip)
	cuts[idx]=path

func draw_cut(idx:int,fade:float):
	var src:=cuts[idx]
	if fade<.01 or src.size()<2:return
	var curve:=Curve2D.new()
	for j in src.size():
		var prev:=src[maxi(0,j-1)]
		var next:=src[mini(src.size()-1,j+1)]
		var tangent:=prev.direction_to(next)*.31
		curve.add_point(src[j],-tangent*prev.distance_to(src[j]),tangent*next.distance_to(src[j]))
	var points:=curve.get_baked_points()
	if points.size()<2:return
	for i in range(1,points.size()):
		var u:=float(i)/float(points.size()-1)
		var w:=(.14+.86*pow(sin(PI*u),.61))*unit
		draw_line(points[i-1],points[i],Color(.12,.44,1.,.24*fade),18.*w,true)
		draw_line(points[i-1],points[i],Color(.14,.74,1.,.76*fade),7.*w,true)
		draw_line(points[i-1],points[i],Color(.75,.97,1.,.96*fade),2.4*w,true)

func _draw():
	draw_cut(0,1.-smoothstep(1.30,1.97,age))
	draw_cut(1,1.-smoothstep(1.87,2.26,age))
