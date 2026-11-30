extends Node2D
const DURATION:=1.48
var age:float
var dust:=ShaderMaterial.new()
var faults:Array=[]
var clods:Array=[]

func setup()->void:
	dust.shader=preload("ground.gdshader")
	var patch:=ColorRect.new()
	patch.mouse_filter=Control.MOUSE_FILTER_IGNORE
	patch.position=Vector2(-220.,-121.)
	patch.size=Vector2(440.,242.)
	patch.material=dust
	patch.show_behind_parent=true
	add_child(patch)
	var rng:=RandomNumberGenerator.new()
	rng.seed=80733
	for i in range(12):
		faults.append([TAU*(i+rng.randf_range(-.34,.34))/12.,rng.randf_range(.035,.20),rng.randf_range(.66,.99),rng.randf_range(.34,.78),rng.randf_range(85.,149.)])
	for i in range(29):
		clods.append([TAU*(i+rng.randf())/29.,rng.randf_range(.0,.14),rng.randf_range(.35,.72),rng.randf_range(47.,154.),rng.randf_range(5.,22.),rng.randf_range(1.,2.7)])

func sample(center:Vector2,elapsed:float)->void:
	visible=elapsed>=0. and elapsed<DURATION
	if not visible:return
	position=center
	age=elapsed
	dust.set_shader_parameter("seconds",elapsed)
	queue_redraw()

func _draw()->void:
	for band in faults:
		var p:=clampf((age-float(band[1]))/float(band[2]),0.,1.)
		if p<=0. or p>=1.:continue
		var env:=sin(PI*p)
		var out:=1.-pow(1.-p,2.4)
		var strip:=PackedVector2Array()
		var back:=PackedVector2Array()
		for i in range(17):
			var u:=i/16.
			var a:float=band[0]+p*.43+u*band[3]*env
			var r:float=14.+(band[4]+u*19.)*out
			var dir:=Vector2(cos(a),sin(a)*.51)
			var at:=dir*r+Vector2.UP*((1.+3.*env)*sin(PI*u))
			var thickness:float=(.15+1.22*sin(PI*u))*env
			strip.append(at+dir*thickness)
			back.append(at-dir*thickness)
		if env>.17:
			for i in range(1,strip.size()):
				var mid:Vector2=strip[i].lerp(back[i],.5)
				var prev:Vector2=strip[i-1].lerp(back[i-1],.5)
				var taper:=sin(PI*(float(i)-.5)/16.)
				draw_line(prev,mid,Color(.95,.84,.65,.54*env*taper),.45+1.6*env*taper,true)
	for clod in clods:
		var t:=clampf((age-float(clod[1]))/float(clod[2]),0.,1.)
		if t<=.015 or t>=.985:continue
		var d:=Vector2(cos(clod[0]),sin(clod[0])*.51)
		var at:Vector2=d*(5.+clod[3]*(1.-pow(1.-t,1.8)))
		var lift:float=clod[4]*4.*t*(1.-t)
		var grit:float=clod[5]*(1.-smoothstep(.67,1.,t))
		var strength:=sin(PI*t)
		if grit<.55:continue
		draw_set_transform(at,0.,Vector2(1.,.42))
		draw_circle(Vector2.ZERO,grit*1.24,Color(.31,.19,.12,.22*strength))
		draw_set_transform(Vector2.ZERO)
		var pos:Vector2=at+Vector2.UP*lift
		var axis:=Vector2.from_angle(clod[0]+t*2.)
		var tail:=axis.orthogonal()*grit*.53
		draw_colored_polygon(PackedVector2Array([pos+axis*grit,pos+tail*.84,pos-axis*grit,pos-tail]),Color(.58,.4,.26,strength*.96))
		if grit>1.7:draw_line(pos-axis*grit*.59,pos+tail*.84,Color(.94,.76,.55,strength*.83),.9,true)
