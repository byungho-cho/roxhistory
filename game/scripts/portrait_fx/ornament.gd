extends Control

# Stationary, input-transparent details. Coordinates use the growth board's units.
enum Part { RECORD, SOCKET, PORTRAIT, TITLE, SEAL }
var part: Part
var accent := Color.WHITE
var variant := 0

func _init(which: Part, tone: Color, detail := 0):
	part = which
	accent = tone
	variant = detail
	mouse_filter = MOUSE_FILTER_IGNORE

func _draw():
	match part:
		Part.RECORD: record()
		Part.SOCKET: socket()
		Part.PORTRAIT: cameo()
		Part.TITLE: heading()
		Part.SEAL: seal()

func gem(at: Vector2, r: float, col: Color):
	var points := PackedVector2Array([at+Vector2.UP*r,at+Vector2.RIGHT*r,at+Vector2.DOWN*r,at+Vector2.LEFT*r])
	draw_polygon(points,PackedColorArray([col.lightened(.65),col,col.darkened(.5),col]))

func band(rect: Rect2, left: Color, right: Color):
	draw_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]),PackedColorArray([left,right,right,left]))

func record():
	band(Rect2(11,14,340,102),Color(accent,.105),Color(accent,0.))
	band(Rect2(12,119,296,1.6),Color(accent,.68),Color(accent,0.))
	for i in 3:
		var y := 206.+48*i
		band(Rect2(20,y-19,316,39),Color("05152388"),Color("09151c21"))
		var tint: Color = [Color("ffa98e"),Color("ffc666"),Color("8fdefb")][i]
		var center := Vector2(43,y)
		draw_circle(center,15,Color("07141e"),true,-1,true)
		draw_arc(center,14.5,0,TAU,32,Color(tint,.48),1.35,true)
		draw_set_transform(center)
		if i==0:
			draw_circle(Vector2(-4,-3),5,tint,true,-1,true)
			draw_circle(Vector2(4,-3),5,tint,true,-1,true)
			draw_colored_polygon(PackedVector2Array([Vector2(-8,0),Vector2(8,0),Vector2(0,9)]),tint)
		elif i==1:
			draw_colored_polygon(PackedVector2Array([Vector2(-5,1),Vector2(5,-9),Vector2(9,-9),Vector2(9,-5),Vector2(-1,5)]),tint)
			draw_line(Vector2(-7,0),Vector2(0,7),tint,2.7,true)
			draw_line(Vector2(-3,3),Vector2(-8,8),tint,3.,true)
		else:
			gem(Vector2.ZERO,10,tint)
			gem(Vector2.ZERO,5,Color("213951"))
			draw_line(Vector2(-9,0),Vector2(9,0),tint,1.6,true)
		draw_set_transform(Vector2.ZERO)
	band(Rect2(22,338,316,42),Color("50443288"),Color("4c372324"))
	for x in [37,181,325]:
		gem(Vector2(x,119),3.,accent)

func socket():
	# An empty setting, not a representation of the eventual skill.
	var c := Vector2(66,42)
	draw_circle(c,31,Color("081b26"),true,-1,true)
	draw_circle(c,24,Color(accent,.08),true,-1,true)
	for radius in [30.,24.]:
		draw_arc(c,radius,0,TAU,64,Color(accent,.65 if radius==30. else .34),1.6,true)
	for i in 4:
		var a := i*PI/2.
		draw_arc(c,27.,a+.2,a+PI/2.-.2,14,Color(accent,.32),2.,true)
		gem(c+Vector2.from_angle(a)*29.,3.1,accent)
	for dir in [-1,1]:
		draw_line(c+Vector2(33*dir,0),c+Vector2(53*dir,0),Color(accent,.5),1.6,true)
		gem(c+Vector2(48*dir,0),3.,accent)
		if variant==1:
			for j in [-1,1]:
				draw_line(c+Vector2(30*dir,8*j),c+Vector2(43*dir,5*j),Color(accent,.6),2.,true)
	gem(c,15.,Color(accent,.85))
	gem(c,12.,Color("102533"))
	gem(c,5.,accent)

func cameo():
	var c := Vector2(size.x*.5,size.y*.46)
	for r in [size.x*.36,size.x*.405]:
		draw_arc(c,r,0,TAU,48,Color(accent,.27),1.5,true)
	for i in 12:
		var dir := Vector2.from_angle(i*PI/6.)
		draw_line(c+dir*size.x*.37,c+dir*size.x*.41,Color(accent,.42),1.4,true)

func heading():
	for x in [27,size.x-27]:
		gem(Vector2(x,32),4.,accent)
	band(Rect2(14,52,size.x*.5-14,1.4),Color(accent,0),Color(accent,.76))
	band(Rect2(size.x*.5,52,size.x*.5-14,1.4),Color(accent,.76),Color(accent,0))

func seal():
	for sign_ in [-1,1]:
		var start := size*.5+Vector2(sign_*60,0)
		band(Rect2(start,Vector2(58*sign_,1.4)),Color(accent,.74),Color(accent,0))
		gem(start,4.,accent)
