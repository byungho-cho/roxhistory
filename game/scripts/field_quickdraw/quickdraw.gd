extends Node2D

var model
var camera:Camera3D
var project:Callable
var goal:Vector2
var ready_clock:float
var art: Array[Texture2D] = []
var waist := [Vector2(280,350),Vector2(336,355),Vector2(212,347),Vector2(258,357)]
var armed
var case3d
var residue := Sprite2D.new()
var show_spirit := true
var past_positions: Array[Vector2] = []
var launched := false
var origin := Vector2.ZERO
var end := Vector2.ZERO
var finish := Vector2.ZERO
var spirit_at := Vector2.ZERO
var field: Rect2
var unit := 1.
var frame := 0
var shade := GradientTexture2D.new()
const CONTACT := 36
const SHEET := preload("res://scripts/han_res070/guardian.png")
const ArmedSpirit := preload("armed_spirit.gd")
const HipSheath := preload("hip_sheath.gd")
const CUTS := [51,54,57,60]
func setup(actor, lens:Camera3D, project_point:Callable, floor_point:Vector2, ready:float, depth:int):
	model=actor; camera=lens; project=project_point;goal=floor_point;ready_clock=ready
	z_as_relative=false; z_index=depth
	field=get_global_transform_with_canvas().affine_inverse()*get_viewport_rect()
	unit=field.size.x/1333.
	var sheet := SHEET.get_image()
	var cell=Vector2i(sheet.get_size()/2)
	for i in 4:
		var im=sheet.get_region(Rect2i(Vector2i(i%2,floori(i/2.))*cell,cell))
		im.generate_mipmaps()
		art.append(ImageTexture.create_from_image(im))
	residue.centered=false
	residue.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(residue)
	armed=ArmedSpirit.new()
	add_child(armed)
	armed.setup(sheet)
	case3d=HipSheath.new()
	model.approved_weapon.get_parent().add_child(case3d)
	case3d.setup(model,camera)
	var g=Gradient.new()
	g.offsets=PackedFloat32Array([0.,.25,.62,1.])
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.8),Color(1,1,1,.15),Color.TRANSPARENT])
	shade.gradient=g
	shade.fill=GradientTexture2D.FILL_RADIAL
	shade.fill_from=Vector2(.5,.5)
	shade.fill_to=Vector2(1.,.5)

func bend(model, bone:String, axis:Vector3, angle:float):
	var index:int=model.rig.find_bone(bone)
	var xf:Transform3D=model.bone_world(index)
	xf.basis=Basis(axis,angle)*xf.basis
	model.rig.set_bone_global_pose(index,model.rig.global_transform.affine_inverse()*xf)
	model.rig.force_update_all_bone_transforms()

func sample_pose(age:float):
	frame=roundi(age*30.)
	var m=model
	m.show_battle_ready(ready_clock+age)
	var weight=smoothstep(0.,12.,frame)*(1.-smoothstep(65.,85.,frame))
	var axis:Vector3=camera.global_basis.z
	bend(m,"Spine",axis,-.13*weight)
	bend(m,"LeftForeArm",axis,.19*weight)
	case3d.sample(frame)
	var left:Vector3=m.bone_world(m.rig.find_bone("LeftFoot")).origin
	var right:Vector3=m.bone_world(m.rig.find_bone("RightFoot")).origin
	var feet:Vector2=project.call(left.lerp(right,.5))
	if not launched:
		# The visible tail tip of pose 2 sits about 210 atlas pixels below the waist.
		origin=feet-Vector2(-5,44)*unit
		launched = frame >= 30
	if frame <= CONTACT:
		end=goal-Vector2(0,28)*unit+Vector2(10,6)*unit
		finish=end+(end-origin).normalized()*144.*unit
	# Carry the incoming velocity across the target, then ease out along the same line.
	var direction=(end-origin).normalized()
	var approach=origin.distance_to(end)
	var launch=clampf((frame-30.)/6.,0.,1.)
	if frame<=CONTACT:
		spirit_at=origin.lerp(end,launch*launch*(2.-launch))
	else:
		var coast_length=end.distance_to(finish)
		var duration=3.*coast_length/maxf(approach/6.,.01)
		var coast=clampf((frame-CONTACT)/duration,0.,1.)
		spirit_at=end+direction*coast_length*(1.-pow(1.-coast,3.))
	var show=smoothstep(2.,16.,frame)
	var materialize=smoothstep(24.,34.,frame)
	var clear=1.-smoothstep(62.,79.,frame)
	var lean=smoothstep(29.,35.,frame)*(1.-smoothstep(41.,52.,frame))
	armed.position=spirit_at
	armed.scale=Vector2.ONE*(.215+.074*materialize)*unit
	var gather=smoothstep(21.,27.,frame)*(1.-smoothstep(27.,34.,frame))
	armed.rotation=-.055-.065*gather+.15*lean
	armed.skew=-.045*lean
	armed.modulate=Color(.77,.95,1.,show*(.40+.55*materialize)*clear)
	armed.sample(frame)
	armed.visible = show_spirit
	past_positions.append(spirit_at)
	if past_positions.size()>3:past_positions.pop_front()
	residue.texture=art[2]
	residue.offset=-waist[2]
	residue.position=past_positions[0]
	residue.scale=armed.scale
	residue.rotation=armed.rotation
	residue.skew=armed.skew
	residue.modulate=Color(.39,.80,1.,.08*smoothstep(31.,36.,frame)*(1.-smoothstep(38.,46.,frame)))
	residue.visible=show_spirit and frame>31 and frame<46
	queue_redraw()

func streak(a:Vector2,b:Vector2,half:float,color:Color):
	var d=b-a
	if d.length()<.1 or half<.01:return
	var n=d.normalized().orthogonal()*half
	draw_colored_polygon(PackedVector2Array([a,a+d*.57+n,b,a+d*.45-n]),color)

func _draw():
	var t=frame
	if show_spirit and t>=31 and t<47:
		var age=clampf((t-30.)/12.,0.,1.)
		var alpha=(1.-smoothstep(39.,47.,t))*minf(1.,age*3.)
		var lead=spirit_at+Vector2(7,-11)*unit
		var base=origin+Vector2(3,-8)*unit
		var trail=lead.lerp(base, .76*(1.-smoothstep(38.,47.,t)))
		streak(trail,lead,2.7*unit,Color(.20,.72,1.,.6*alpha))
		streak(trail,lead,1.05*unit,Color(.83,1.,1.,.9*alpha))
	var offsets=[Vector2(-3,-7),Vector2(12,3),Vector2(21,-1),Vector2(8,7)]
	var dirs=[Vector2(.76,-.65),Vector2(.8,.60),Vector2(.48,-.88),Vector2(.97,-.25)]
	for i in CUTS.size():
		var age=t-CUTS[i]
		if age<0 or age>=14:continue
		var a=1.-smoothstep(1.2,8.5,age)
		if a<.005:continue
		var center=end+offsets[i]*unit
		var dir=dirs[i].normalized()
		var half=(44.+7*i)*unit
		var tip=center+dir*half*lerpf(.48,1.,smoothstep(0.,2.,age))
		var tail=center-dir*half
		var rect=Vector2(70,52)*unit*a
		draw_texture_rect(shade,Rect2(center-rect*.5,rect),false,Color(.33,.75,1.,a*.64))
		streak(tail,tip,9.2*unit*a,Color(.05,.25,.62,.58*a))
		streak(tail,tip,6.5*unit*a,Color(.05,.55,1.,.9*a))
		streak(tail,tip,3.0*unit*a,Color(.86,1.,1.,a))
		for j in 9:
			var aa=i*1.6+j*2.4
			var v=Vector2.from_angle(aa)
			var p=center+v*(5.+age*(2.3+fmod(j*.87,2.1)))*unit
			streak(p-v*8.*unit,p,1.7*unit*a,Color(.55,.91,1.,a))

func _exit_tree():
	if is_instance_valid(case3d):case3d.queue_free()
