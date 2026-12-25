extends RefCounted
const FONT=preload("res://assets/fonts/DoHyeon-Regular.ttf")
const TITLES=preload("res://scripts/dawn158.gd").TITLES

static func paint(canvas:CanvasItem, at:Vector2, chapter:int, has_next:bool, k:=1.0):
	var caption:="제%d장  %s"%[chapter+1,TITLES[chapter]]
	var px:=roundi(24.*k)
	while FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>254.*k and px>15:
		px-=1
	var base:=(at+Vector2(-FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5,(FONT.get_ascent(px)-FONT.get_descent(px))*.5)).round()
	canvas.draw_string(FONT,base+Vector2(0,2*k),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("101827c8"))
	canvas.draw_string_outline(FONT,base,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px,maxi(2,roundi(2.2*k)),Color("142338cd"))
	canvas.draw_string(FONT,base,caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("fff2d6"))
	for d in [-1,1]:
		if (d==-1 and chapter==0) or (d==1 and not has_next):continue
		var pos:=at+Vector2(160*d*k,0)
		canvas.draw_circle(pos+Vector2(0,2*k),18*k,Color("15233562"),true,-1,true)
		canvas.draw_circle(pos,17*k,Color("102237dd"),true,-1,true)
		canvas.draw_arc(pos,17*k,0.,TAU,48,Color("f9d79f"),1.25*k,true)
		canvas.draw_arc(pos,14.4*k,PI,1.98*PI,24,Color("fffad843"),.85*k,true)
		canvas.draw_polyline(PackedVector2Array([pos+Vector2(-3*d,-7)*k,pos+Vector2(4*d,0)*k,pos+Vector2(-3*d,7)*k]),Color("fff3da"),2.6*k,true)
