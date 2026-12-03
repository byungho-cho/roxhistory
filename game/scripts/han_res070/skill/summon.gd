extends Node2D
var body:=Node2D.new()
var drawing
var floor_target:=Vector2.ZERO
var frames:Array[Texture2D]=[]
var field:Rect2
var unit:=1.
var size_factor:=1.
var shot:=0
var age:=0.
var charge:=0.
var blade:=Vector2.ZERO
var halo:=GradientTexture2D.new()
const WAIST=[Vector2(281,448),Vector2(321,448),Vector2(205,442),Vector2(264,446)]
const TIP=[Vector2(507,6),Vector2(34,23),Vector2(657,212),Vector2(646,493)]
const HILT=[Vector2(421,246),Vector2(260,150),Vector2(405,271),Vector2(409,382)]
func setup(folder:String,view:Rect2,k:float):
	unit=k
	field=view
	# Draw the guardian and its attached weapon over battlefield actors and effects.
	# The separate summon dim stays on the under-effects layer.
	body.z_as_relative=false
	body.z_index=100
	add_child(body)
	drawing=load(folder.path_join("bound_mesh.gd")).new()
	body.add_child(drawing)
	drawing.setup(folder,false)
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

func sample(t:float,back:Vector2,tip:Vector2,strength:float,release:float):
	age=t
	charge=strength
	blade=tip
	var grow:=smoothstep(.12,.81,t)
	var clock:=t-release
	var swing:=smoothstep(-.23,.30,clock)
	var opacity:=grow*(1.-smoothstep(.61,1.00,clock))
	shot=0 if t<.88 else (1 if t<1.70 else (2 if t<1.90 else 3))
	body.visible=opacity>.002
	body.scale=Vector2.ONE*(.026+.324*grow)*unit
	body.position=back+Vector2(-4.-19.*grow,-3.-56.*grow)*unit
	body.rotation= -.12*smoothstep(.87,1.48,t)+.27*swing
	body.modulate=Color(.92,.97,1.,.91*opacity)
	var hilt:Vector2=drawing.HILT[shot]
	var original:Vector2=drawing.TIP[shot]-hilt
	var reach:Vector2=(body.transform.affine_inverse()*floor_target)-(hilt-drawing.WAIST[shot])
	var power:=smoothstep(.86,2.18,t)
	var angle:=original.angle()
	if shot==2:
		angle=lerp_angle(-.85,-.25,smoothstep(1.70,1.90,t))
	elif shot==3:
		angle=lerp_angle(-.25,reach.angle(),smoothstep(1.90,2.23333,t))
	var blade_len:=lerpf(original.length()*(1.+.38*power),reach.length(),smoothstep(1.90,2.23333,t))
	drawing.pose(shot,back,t,Vector2.from_angle(angle)*blade_len,1.+.97*power)
	queue_redraw()

func _draw():
	var dim:=smoothstep(.11,.66,age)*(1.-smoothstep(2.27,3.16,age))
	draw_rect(field,Color(.035,.071,.14,.19*dim))
	if charge>.025:
		glow(blade,Vector2.ONE*(6.+6.*charge)*unit,Color(.40,.83,1.,charge*.68))
