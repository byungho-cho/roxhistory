extends RefCounted

const Atlas := preload("res://scripts/res073_atlas.gd")
const Frames := preload("res://assets/characters/res073/gahui/frames.gd")
const FPS := 30.0
const RELEASES := [18, 30, 42, 74]
const CONTACTS := [24, 36, 48, 77]
const HEAL_CONTACT := 1.72
const SPEAR_OFFSET := Vector2(13.37, -63.34)
const SPEAR_REFERENCE_DISTANCE := 137.481
const POSE_TIMES := [0.0, 18.0, 30.0, 42.0, 71.0, 89.0]
const POSE_FRAMES := [20.0, 54.0, 67.0, 54.0, 105.0, 126.0]

static func spear_origin(head: Vector2) -> Vector2:
	return head + SPEAR_OFFSET

static func draw_reservoir(layer:Node2D,tip:Vector2,age:float,aim:Vector2)->void:
	if age<0. or age>1.60:return
	var fill:=smoothstep(0.,.53,age)
	var volume:=1.
	for release:float in [.60,1.0,1.40]:volume-=smoothstep(release,release+.12,age)/3.
	volume=maxf(0.,volume)
	var radius:float=(4.+12.*sqrt(volume))*fill
	var fade:=fill*minf(1.,volume*4.)
	if fade>.001:
		for shell in range(4,0,-1):layer.draw_circle(tip,radius*(.40+float(shell)*.19),Color(.20,.69,.91,.055*fade),true,-1,true)
		# Three fluid strata converge into one shared volume. It does not refill.
		for k in 3:
			var pts:=PackedVector2Array()
			for j in 24:
				var u:=float(j)/23.
				var angle:=TAU*u+float(k)*2.09+age*3.2
				var rr:=radius*(.72+.15*sin(angle*2.+age*4.+k))
				pts.append(tip+Vector2(cos(angle)*rr,sin(angle)*rr*.72))
			layer.draw_polyline(pts,Color(.30,.83,1.,fade*.38),1.4,true)
		layer.draw_circle(tip,radius*.61,Color(.12,.59,.88,fade*.30),true,-1,true)
		layer.draw_circle(tip+Vector2(-radius*.20,-radius*.18),radius*.27,Color(.80,.98,1.,fade*.70),true,-1,true)
		if age<.54:
			for k in 9:
				var angle:=float(k)*2.3999+age*4.
				var distance:=radius+(1.-fill)*25.
				var p:=tip+Vector2(cos(angle),sin(angle)*.72)*distance
				layer.draw_line(p,p.lerp(tip,.18),Color(.50,.90,1.,fill*.55),1.2,true)
	for release:float in [.60,1.,1.40]:
		var phase:=age-release
		if phase<0. or phase>.14:continue
		var direction:=tip.direction_to(aim)
		var strength:=1.-phase/.14
		layer.draw_line(tip-direction*3.,tip+direction*(10.+phase*100.),Color(.36,.88,1.,strength*.75),5.*strength+.8,true)
