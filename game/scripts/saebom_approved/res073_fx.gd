extends RefCounted

const Atlas := preload("res://scripts/res073_atlas.gd")
const Frames := preload("res://assets/characters/res073/saebom/frames.gd")
const RELEASE_FRAME := 55
const GROUND_FRAME := 58
const RELEASE := RELEASE_FRAME / 30.0
const BOLT_FRAMES := []
const BOLT_CELLS := [Frames.BOLT_0_FRAMES, Frames.BOLT_1_FRAMES, Frames.BOLT_2_FRAMES]
const BOLT_PAGES := [Frames.BOLT_0_PAGES, Frames.BOLT_1_PAGES, Frames.BOLT_2_PAGES]

static func palm(hip: Vector2, frame: int, scale: float, facing: float) -> Vector2:
	var gather := smoothstep(35.0, 56.0, frame)
	var size := (36.0 + 117.0 * gather) * (1.0 + .015 * sin(frame * .34))
	var throw := smoothstep(62.0, 67.0, frame)
	var angle := deg_to_rad(-5.0 * gather + 13.0 * throw - 3.0 * smoothstep(73.0, 82.0, frame))
	var offset := Vector2(lerpf(.04, .58, throw), lerpf(-.72, -.27, throw)) * size
	return hip + (Vector2(-3.0 * gather, 1.0) + offset.rotated(angle)) * Vector2(facing, 1.0) * scale

static func draw_spirit(layer: Node2D, frame: int, hip: Vector2, scale: float, facing: float) -> void:
	Atlas.draw(layer, Frames.SPIRIT_PAGES, Frames.SPIRIT_FRAMES, frame, hip, scale, facing)

static func draw_blade(layer: Node2D, frame: int, hand: Vector2, target: Vector2, scale: float) -> void:
	if frame < 48 or frame >= GROUND_FRAME:
		return
	var axis := hand.direction_to(target)
	var gather := smoothstep(48.,67.,frame)
	var flight := clampf((frame-RELEASE_FRAME)/4.,0.,1.)
	var tip := hand.lerp(target,flight) + axis * 30. * gather * (1.-flight)*scale
	var length := (12.+78.*gather+37.*flight)*scale
	var width := (1.2+9.4*gather)*scale
	var alpha := smoothstep(48.,54.,frame)
	layer.draw_set_transform(tip,axis.angle(),Vector2.ONE)
	# Gilded lance with a warm edge, pearl core and two tapered feather vanes.
	for band in [2.15,1.30,1.,.49]:
		var tint := Color(1.,.64,.13,.09) if band>1.5 else Color(1.,.73,.22,.31) if band>1. else Color(.98,.66,.16,.96) if band>.5 else Color(1.,.97,.78,.99)
		tint.a *= alpha
		var r:float=width*float(band)
		layer.draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(-length*.35,-r),Vector2(-length*.77,-r*.45),Vector2(-length,0),Vector2(-length*.64,r*.51),Vector2(-length*.32,r*.78)]),tint)
	for sign_y in [-1.,1.]:
		var pts:=PackedVector2Array()
		for j in 25:
			var u:=j/24.
			var curl:=sin(u*PI*1.36+flight*2.)*u
			pts.append(Vector2(-length*(.17+u*1.17),float(sign_y)*width*(sin(u*PI)*.93+curl*.83)))
		layer.draw_polyline(pts,Color(1.,.82,.37,alpha*.74),maxf(.8,1.45*scale),true)
	layer.draw_set_transform_matrix(Transform2D.IDENTITY)
	# Two filaments coil from the caster into the lance, then relax into its wake.
	if frame<RELEASE_FRAME:
		var n:=axis.orthogonal()
		for strand in 2:
			var curve:=PackedVector2Array()
			for j in 27:
				var u:=j/26.
				var phase:=u*TAU*.93+frame*.12+strand*PI
				var radius:=(10.+9.*(1.-gather))*sin(u*PI)*scale
				curve.append(hand+axis*((u-.54)*length*.93)+n*radius*sin(phase))
			layer.draw_polyline(curve,Color(1.,.85,.46,alpha*.68),maxf(.8,1.4*scale),true)
	else:
		silk(layer,hand,tip,flight,1.,scale)

static func silk(layer:Node2D, start:Vector2, finish:Vector2, phase:float, opacity:float, scale:float)->void:
	if start.distance_to(finish)<2. or opacity<.01:return
	var n:=start.direction_to(finish).orthogonal()
	for strand in 2:
		var prev:=start
		for j in range(1,27):
			var u:=j/26.
			var bow:=sin(u*PI)*sin(u*TAU*1.18+phase*2.6+strand*PI)
			var point:=start.lerp(finish,u)+n*bow*(5.+strand*3.)*scale
			var strength:=sin(u*PI)*opacity
			layer.draw_line(prev,point,Color(1.,.81+.13*strand,.33+.29*strand,strength*.72),maxf(.65,(1.2+.75*strength)*scale),true)
			prev=point

static func draw_bolt(layer: Node2D, index: int, age: float, start: Vector2, target: Vector2, scale: float) -> void:
	var frame := floori(age * 30.0 + .0001)
	var progress := clampf((frame + 1.0) / 5.0, 0.0, 1.0)
	var facing := -1.0 if target.x < start.x else 1.0
	Atlas.draw(layer, BOLT_PAGES[index % 3], BOLT_CELLS[index % 3], frame, start.lerp(target, progress), scale, facing)

static func draw_ground(layer: Node2D, age: float, floor_point: Vector2, scale: float) -> void:
	Atlas.draw(layer, Frames.GROUND_PAGES, Frames.GROUND_FRAMES, floori(age * 30.0 + .0001), floor_point, scale)

static func spin_wake(layer:Node2D, frame:int, hip:Vector2, scale:float, facing:float)->void:
	if frame<36 or frame>67:return
	var progress:=clampf((frame-36.)/29.,0.,1.)
	var visibility:=smoothstep(36.,42.,frame)*(1.-smoothstep(59.,67.,frame))
	var angle:=progress*TAU*1.12
	for strand in 2:
		var previous:=Vector2.ZERO
		for k in 24:
			var u:=k/23.
			var a:=angle-u*1.95+strand*.24
			var radius:=((22.+9.*sin(progress*PI))*(1.-.17*u)+strand*2.)*scale
			var point:=hip+Vector2(cos(a)*radius*facing,sin(a)*radius*.36-(progress*22.+7.*u)*scale)
			if k>0:
				var width:=(1.-u)*visibility
				layer.draw_line(previous,point,Color(1.,.79+.15*strand,.40+.21*strand,.74*width),maxf(.65,(1.+1.9*width)*scale),true)
			previous=point

static func burst(layer:Node2D,age:float,center:Vector2,axis:Vector2,scale:float)->void:
	if age<0. or age>.36:return
	var t:=age/.36
	var travel:=1.-pow(1.-t,2.4)
	var alpha:=1.-smoothstep(.2,1.,t)
	for i in 13:
		var v:=Vector2.from_angle(i*2.39996)
		v.y*=.78
		var start:=center+scale*v*(3.+travel*(16.+i%4*5.))
		var tip:=start+scale*v*(1.-t)*(7.+i%3*5.)
		var wing:=v.orthogonal()*scale*(1.4+1.5*(1.-t))
		layer.draw_colored_polygon(PackedVector2Array([start, start.lerp(tip,.4)+wing,tip,start.lerp(tip,.38)-wing*.48]),Color(1.,.76+.16*(i%2),.32+.26*(i%3),alpha))
	if t<.48:
		var n:=axis.normalized().orthogonal()
		var flare:=(1.-t/.48)*scale
		layer.draw_line(center-n*flare*19.,center+n*flare*19.,Color(1.,.94,.7,alpha),maxf(.5,3.*flare),true)
