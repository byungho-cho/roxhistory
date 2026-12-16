extends Node2D

var model
var camera:Camera3D
var project:Callable
var goal:Vector2
var show_input_glint := false
var ready_clock:float
var art: Array[Texture2D] = []
var waist := [Vector2(280,350),Vector2(336,355),Vector2(212,347),Vector2(258,357)]
var skill_stance
var armed
var case3d
var residue := Sprite2D.new()
var show_spirit := true
var show_effects := true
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
const SHEET := preload("res://scripts/field_quickdraw/guardian.png")
const ArmedSpirit := preload("armed_spirit.gd")
const HipSheath := preload("hip_sheath.gd")
const CUT_RATE := 0.7
const CUTS := [51.0,51.0+3.0/CUT_RATE,51.0+6.0/CUT_RATE,51.0+9.0/CUT_RATE]
var cut_frame := 0.0
var cut_damage := PackedInt32Array()
var number_origin := Vector2.ZERO
const NUMBER_SIZES := [22, 27, 32, 42]
const NUMBER_COLORS := [Color("#ffb8ad"), Color("#ff8b73"), Color("#ffa74e"), Color("#fff0a2")]

const FIRST_CUT_TIME := float(CUTS[0]) / 30.0
func setup(actor, lens:Camera3D, project_point:Callable, floor_point:Vector2, ready:float, depth:int):
	model=actor; camera=lens; project=project_point;goal=floor_point;ready_clock=ready
	z_as_relative=false; z_index=depth
	field=get_global_transform_with_canvas().affine_inverse()*get_viewport_rect()
	unit=field.size.x/1333.
	if model.hunt137:
		# Han's blade and frost are drawn in the battle layer. Do not read back
		# the hidden spirit atlas or build a second sheath for this rig.
		show_spirit=false
		add_child(residue)
		residue.hide()
	else:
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
		skill_stance=preload("res://scripts/han_hunt_motion/hip_blade_draw.gd").new(model,camera)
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

func sample_pose(age:float,pose_actor:=true):
	frame=floori(age*30. + .00003)
	cut_frame=age*30.
	var m=model
	# Compress the body's first heavy pass into the spirit's six-frame dash.
	var wind:=smoothstep(10.,29.,frame)
	var sweep:=smoothstep(29.,38.,frame)
	var settle:=smoothstep(43.,73.,frame)
	var cut_clock:=(17.*wind+18.*sweep+5.*settle)/30.
	var extension:=(.18*wind+.82*sweep)*(1.-settle)
	if pose_actor and skill_stance!=null:
		skill_stance.sample_quickdraw_skill(2.,ready_clock+age,extension,cut_clock,wind*(1.-sweep),settle)
		skill_stance.skill_follow_through(frame)
	var left:Vector3=m.bone_world(m.rig.find_bone("LeftFoot")).origin
	var right:Vector3=m.bone_world(m.rig.find_bone("RightFoot")).origin
	var feet:Vector2=project.call(left.lerp(right,.5))
	if not launched:
		# The visible tail tip of pose 2 sits about 210 atlas pixels below the waist.
		if pose_actor or frame<24 or origin==Vector2.ZERO: origin=feet-Vector2(-5,44)*unit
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
	var clear=1.-smoothstep(39.,64.,frame)
	var lean=smoothstep(29.,35.,frame)*(1.-smoothstep(41.,52.,frame))
	if armed==null:
		queue_redraw()
		return
	armed.position=spirit_at
	# Increase the spirit along its actual path, including the glide past the target.
	var travel_fraction := 0.0
	if launched:
		var travel_length := origin.distance_to(finish)
		travel_fraction = origin.distance_to(spirit_at) / maxf(travel_length, .001)
	var growth := 1.0 + smoothstep(0.0, 1.0, travel_fraction)
	armed.scale = Vector2.ONE * (.215 + .074 * materialize) * unit * growth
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

const StrokeBatch = preload("res://scripts/combat_stroke_batch.gd")

func streak(a:Vector2,b:Vector2,half:float,color:Color,batch:StrokeBatch = null):
	var d=b-a
	if d.length()<.1 or half<.01:return
	var n=d.normalized().orthogonal()*half
	var quad := PackedVector2Array([a,a+d*.57+n,b,a+d*.45-n])
	if batch == null:
		draw_colored_polygon(quad,color)
		return
	var j := batch.points.size()
	batch.points.append_array(quad)
	batch.colors.append_array(PackedColorArray([color,color,color,color]))
	batch.indices.append_array(PackedInt32Array([j,j+1,j+2,j,j+2,j+3]))

func _draw():
	if show_effects:
		_draw_effects()
	draw_cut_damage()

func _draw_effects() -> void:
	var t=frame
	if show_input_glint and t < 7 and is_instance_valid(case3d):
		var mouth: Vector2 = project.call(model.approved_weapon.to_global(HipSheath.HANDLE.lerp(model.APPROVED_BLADE_TIP, .24)))
		var light := 1.0 - smoothstep(1., 7., t)
		var extent := Vector2(41., 29.) * unit * (.72 + .28*light)
		draw_texture_rect(shade, Rect2(mouth-extent*.5, extent), false, Color(.23,.78,1.,.85*light))
		for axis in [Vector2(.94,-.34), Vector2(.34,.94)*.50]:
			var ray: Vector2 = axis * unit * (6.+10.*light)
			streak(mouth-ray, mouth+ray, 2.*unit*light, Color(.82,.97,1.,light))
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
		var age=(cut_frame-CUTS[i])*CUT_RATE
		if age<0 or age>=14:continue
		var last_cut := i == CUTS.size() - 1
		var a=1.-smoothstep(1.2,13.0 if last_cut else 8.5,age)
		if a<.005:continue
		var center=end+offsets[i]*unit
		var dir=dirs[i].normalized()
		var half=(44.+7*i)*unit*(1.14 if last_cut else 1.0)
		var width=unit*(1.55 if last_cut else 1.0)
		var tip=center+dir*half*lerpf(.48,1.,smoothstep(0.,2.,age))
		var tail=center-dir*half
		var rect=Vector2(70,52)*unit*a
		draw_texture_rect(shade,Rect2(center-rect*.5,rect),false,Color(.33,.75,1.,a*.64))
		# Keep the next cut's glow above this cut's sparks.
		var batch := StrokeBatch.new()
		streak(tail,tip,9.2*width*a,Color(.05,.25,.62,.58*a),batch)
		streak(tail,tip,6.5*width*a,Color(.05,.55,1.,.9*a),batch)
		streak(tail,tip,3.0*width*a,Color(.96 if last_cut else .86,1.,1.,a),batch)
		for j in 9:
			var aa=i*1.6+j*2.4
			var v=Vector2.from_angle(aa)
			var p=center+v*(5.+age*(2.3+fmod(j*.87,2.1)))*unit
			streak(p-v*8.*unit,p,1.7*unit*a,Color(.55,.91,1.,a),batch)
		batch.submit(self)

func _exit_tree():
	if is_instance_valid(case3d):case3d.queue_free()


func split_damage(amount: int, anchor: Vector2) -> void:
	# Cumulative rounding leaves every last point in the displayed total.
	var previous := 0
	cut_damage.clear()
	for percent in [8, 24, 52, 100]:
		var subtotal := roundi(amount * percent / 100.0)
		cut_damage.append(subtotal - previous)
		previous = subtotal
	number_origin = anchor
	queue_redraw()

func show_cut_damage(index: int, loss: int, anchor: Vector2) -> void:
	cut_damage.resize(CUTS.size())
	cut_damage[index] = loss
	number_origin = anchor
	queue_redraw()


# A single raster size keeps the four pop animations on the same glyph atlas.
const HIT_FONT_PX := 42
const HIT_OUTLINE := 5

static func warm_numbers(canvas:Node2D) -> void:
	var font:=ThemeDB.fallback_font
	var digits:="−0123456789"
	font.draw_string_outline(canvas.get_canvas_item(), Vector2.ZERO, digits, HORIZONTAL_ALIGNMENT_LEFT, -1, HIT_FONT_PX, HIT_OUTLINE)
	font.draw_string(canvas.get_canvas_item(), Vector2.ZERO, digits, HORIZONTAL_ALIGNMENT_LEFT, -1, HIT_FONT_PX)

func draw_cut_damage() -> void:
	var font := ThemeDB.fallback_font
	for i in cut_damage.size():
		var age: float = cut_frame - CUTS[i]
		var final_cut := i == CUTS.size() - 1
		var life := 19 if final_cut else 6
		if age < 0 or age >= life or cut_damage[i] <= 0: continue
		var fade := 1.0 - smoothstep(10.0 if final_cut else 2.0, float(life), age)
		var pop := 1.0 + (.19 if final_cut else .09) * (1.0 - smoothstep(0, 4, age))
		var size_px := maxi(1, roundi(NUMBER_SIZES[i] * unit * pop))
		var caption := "−%d" % cut_damage[i]
		var t := clampf(float(age) / life, 0.0, 1.0)
		var rise := 1.0 - (1.0 - t) * (1.0 - t)
		var height := 54.0 if final_cut else 44.0
		var baseline := number_origin + Vector2(4.0 + 6.0 * i + 9.0 * rise, -height * rise) * unit
		draw_set_transform(baseline, 0., Vector2.ONE * (float(size_px) / HIT_FONT_PX))
		var shade := Color("#46202b")
		shade.a = fade
		var fill: Color = NUMBER_COLORS[i]
		fill.a = fade
		font.draw_string_outline(get_canvas_item(), Vector2.ZERO, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, HIT_FONT_PX, HIT_OUTLINE, shade)
		font.draw_string(get_canvas_item(), Vector2.ZERO, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, HIT_FONT_PX, fill)
		draw_set_transform(Vector2.ZERO)
