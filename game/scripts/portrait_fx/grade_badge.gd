extends Control

# Metal edge, highlight, enamel, shadow, crest. Same order as gallery ranks.
const FINISHES = [
	[],
	["d28a35", "fff2ab", "883f16", "351318", "fff2be"],
	["4499e1", "b6f5ff", "15518d", "091c45", "dbfaff"],
	["8c9daa", "f2f6ff", "425363", "17232d", "f5f7ff"]
]
var grade := 0
var glint:Tween
var shine_at:=-1.

func set_grade(value: int, title: String) -> void:
	if grade == value:return
	grade = value
	if glint:glint.kill()
	shine_at=-1.
	accessibility_name = title
	queue_redraw()

func illuminate():
	if glint:glint.kill()
	glint=create_tween()
	glint.tween_method(sweep,0.,1.,.58).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)

func sweep(t: float):
	shine_at=t
	queue_redraw()

func plate(inset: float, top: Color, bottom: Color) -> void:
	var x := size.x - inset
	var y := size.y - inset
	var cut := 11. - inset * 0.5
	var points := PackedVector2Array([
		Vector2(inset+cut,inset), Vector2(x-cut,inset), Vector2(x,inset+cut),
		Vector2(x,y-cut), Vector2(x-cut,y), Vector2(inset+cut,y),
		Vector2(inset,y-cut), Vector2(inset,inset+cut)])
	var colors := PackedColorArray()
	for point in points:
		colors.append(top.lerp(bottom, (point.y-inset)/(y-inset)))
	draw_polygon(points,colors)
	points.append(points[0])
	draw_polyline(points,top.lerp(bottom,.5),1.,true)

func jewel(center: Vector2, radius: Vector2, light: Color, shade: Color) -> void:
	var up := Vector2(0,radius.y)
	var side := Vector2(radius.x,0)
	draw_polygon(PackedVector2Array([center-up,center+side,center+up,center-side]),
		PackedColorArray([Color.WHITE,light,shade,light]))

func _draw() -> void:
	if grade == 0:return
	var colors: Array = FINISHES[grade]
	var edge := Color(colors[0])
	var shine := Color(colors[1])
	var base := Color(colors[2])
	var shadow := Color(colors[3])
	var mid := size.x * .5
	draw_set_transform(Vector2(0,2))
	plate(0.,Color("091320"),Color("020711"))
	draw_set_transform(Vector2.ZERO)
	plate(0.8,shine,edge.darkened(.22))
	plate(3.,shadow.darkened(.35),shadow)
	plate(4.6,edge,shine)
	plate(5.8,base,shadow)
	# Small highlights on the stepped rim and an enamel inset.
	draw_line(Vector2(16,1),Vector2(40,1),Color.WHITE,1.3,true)
	draw_line(Vector2(39,67),Vector2(60,67),shine,1.,true)
	for x in [5.,size.x-5.]:
		jewel(Vector2(x,34),Vector2(3,6),edge,shadow)
		jewel(Vector2(x,33),Vector2(1.6,3),shine,edge)
	for y in [10.,58.]:
		for x in [15.,size.x-15.]:
			draw_circle(Vector2(x,y),1.25,Color(shine,.72),true,-1,true)
	var metal := Color(colors[4])
	draw_set_transform(Vector2(mid,0))
	match grade:
		1: phoenix(shine,edge,metal)
		2: guardian(shine,edge,metal,shadow)
		3: leaf(shine,edge,metal,shadow)
	draw_set_transform(Vector2.ZERO)
	if shine_at>0. and shine_at<1.:
		var pos := Vector2(12.+52.*shine_at,2.)
		var a := sin(shine_at*PI)
		draw_line(pos-Vector2(10,0),pos+Vector2(10,0),Color(shine,a),2.,true)
		draw_line(pos-Vector2(0,6),pos+Vector2(0,6),Color(Color.WHITE,a),1.6,true)
		if a>.01:jewel(pos,Vector2(3,5)*a,Color.WHITE,shine)

# A crest occupies the full enamel field. Keep each silhouette legible at 40 px.
func shape(coords: Array, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.append(Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(points,color)
	points.append(points[0])
	draw_polyline(points,color,1.,true)

func phoenix(light: Color, gold: Color, pearl: Color) -> void:
	for side in [-1,1]:
		draw_set_transform(Vector2(size.x*.5,0),0,Vector2(side,1))
		shape([3,35,10,21,29,12,25,23,11,32,8,39],gold)
		shape([5,32,10,21,29,12,20,22],light)
		shape([10,37,27,28,21,37,10,41],light)
		shape([9,45,20,42,13,49,6,50],gold)
		shape([11,26,29,12,20,22],pearl)
		shape([2,43,8,47,0,58,0,49],gold)
	draw_set_transform(Vector2(size.x*.5,0))
	shape([-5,13,2,16,7,21,1,20,-1,27,-5,31,-3,20],light)
	jewel(Vector2(0,37),Vector2(8,14),gold,gold)
	jewel(Vector2(0,36),Vector2(6,11),pearl,gold)
	jewel(Vector2(0,36),Vector2(3.6,7),Color("ff803a"),Color("931d0b"))
	jewel(Vector2(0,11),Vector2(3,5),pearl,gold)

func guardian(light: Color, blue: Color, pearl: Color, dark: Color) -> void:
	for side in [-1,1]:
		draw_set_transform(Vector2(size.x*.5,0),0,Vector2(side,1))
		shape([-24,14,-15,17,22,54,19,57,-21,23],light)
		draw_line(Vector2(12,53),Vector2(23,42),blue,4.,true)
	draw_set_transform(Vector2(size.x*.5,0))
	shape([-20,24,0,15,20,24,16,42,0,57,-16,42],dark)
	shape([-17,26,0,19,17,26,13,41,0,53,-13,41],light)
	shape([-13,28,0,23,13,28,10,39,0,48,-10,39],dark)
	shape([0,23,13,28,10,39,0,48],blue)
	jewel(Vector2(0,34),Vector2(5,9),pearl,blue)
	draw_line(Vector2(-14,27),Vector2(0,21),pearl,1.75,true)

func leaf(light: Color, silver: Color, pearl: Color, dark: Color) -> void:
	shape([-13,46,-15,35,-11,25,-3,20,17,13,16,29,12,39,4,46,-6,48],light)
	shape([-10,46,17,13,16,29,12,39,4,46,-6,48],silver)
	shape([-13,41,-10,26,1,20,14,15,-2,25],pearl)
	draw_line(Vector2(-17,54),Vector2(9,24),dark,3.,true)
	draw_line(Vector2(-5,40),Vector2(7,37),dark,2.5,true)
	draw_line(Vector2(-3,38),Vector2(-4,28),dark,2.,true)
	draw_line(Vector2(-18,55),Vector2(-10,46),light,3.,true)
