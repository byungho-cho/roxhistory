extends Node2D

var home:=Vector2.ZERO
var prey:=Vector2.ZERO
var runner:=Vector2.ZERO
var t:=-1.
func arc_stroke(p:Vector2, r:Vector2, a:float, b:float, c:Color,w:float)->void:
	var pts:=PackedVector2Array()
	for i in 23:
		var angle:=lerpf(a,b,i/22.)
		pts.append(p+Vector2(cos(angle),sin(angle))*r)
	draw_polyline(pts,c,w,true)
func _draw()->void:
	if t<0.:return
	var gap:=home.distance_to(prey)
	var dir:=home.direction_to(prey)
	if t>.24 and t<.52:
		var a:=sin(PI*inverse_lerp(.24,.52,t))
		var lead:=runner+Vector2(0,-gap*.32)
		for j in 3:
			var along:=.54-.12*j
			var normal:=dir.orthogonal()*(j-1)*gap*.023
			draw_line(lead-dir*gap*along+normal,lead+normal,Color(.64,.88,1.,.46*a),2.-j*.3,true)
	if t>.33 and t<.55:
		var p:=clampf(inverse_lerp(.33,.55,t),0.,1.)
		var c:=prey+Vector2(0,-gap*.24)
		var axis:=Vector2(.91,-.42)
		draw_line(c-axis*gap*(.12+p*.10),c+axis*gap*(.12+p*.14),Color(.75,.95,1.,1.-p),2.6*(1.-p)+.6,true)
	if t>.81 and t<1.08:
		var p:=inverse_lerp(.81,1.08,t)
		var end:=home+(prey-home)*1.60
		for j in 3:
			var tip:=end+Vector2(-gap*.18,-gap*(.22+j*.075))
			draw_line(tip-dir*gap*(.38+p*.25),tip+dir*gap*.16,Color(.58,.82,1.,sin(p*PI)*.4),1.4,true)
	if t>1.055 and t<1.43:
		var p:=inverse_lerp(1.055,1.43,t)
		for j in 3:
			arc_stroke(home,Vector2(1.,.29)*gap*(.10+.18*p),j*2.1+.22,j*2.1+1.43,Color(.85,.72,.49,.52*(1.-p)),1.6)
