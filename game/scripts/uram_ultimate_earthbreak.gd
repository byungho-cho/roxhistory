extends Node2D
var b
func _draw():
	if not is_instance_valid(b) or b.uram_res072.slam.is_empty():return
	var slam:Dictionary=b.uram_res072.slam
	if not slam.has("hit_at"):return
	var t:float=b.elapsed-float(slam.hit_at)
	if t<0. or t>1.32:return
	var origin:Vector2=slam.get("wave_origin",slam.origin)
	var fade:=1.-smoothstep(.83,1.32,t)
	# Branches propagate on the ground plane, with uneven lengths and forks.
	for i in 13:
		var a:=i*2.39996
		var length:=175.+float(i%5)*38.
		var growth:=clampf((t-float(i%3)*.018)/.21,0.,1.)
		var points:=PackedVector2Array([origin])
		for j in range(1,9):
			var d:=length*float(j)/8.*growth
			var wobble:=sin(float(j*17+i*31))*24.*sin(PI*float(j)/9.)
			points.append(origin+Vector2(cos(a)*d-sin(a)*wobble,(sin(a)*d+cos(a)*wobble)*.36))
		draw_polyline(points,Color(.18,.105,.05,.78*fade),1.7+float(i%3)*.7,true)
		draw_polyline(points,Color(.59,.39,.19,.16*fade),.6,true)
		if growth>.6:
			var fork:=PackedVector2Array([points[4],points[4]+Vector2(cos(a+.65)*28.,sin(a+.65)*10.),points[4]+Vector2(cos(a+.5)*66.,sin(a+.5)*24.)])
			draw_polyline(fork,Color(.25,.15,.07,.64*fade),1.6,true)
	# Each slab tears free, rises, briefly hangs, then falls: no fireball burst.
	for i in 38:
		var a:=float(i)*2.39996
		var radius:=38.+sqrt(float(i)/37.)*260.
		var delay:=radius/1700.+float(i%4)*.012
		var u:=t-delay
		if u<0.:continue
		var flight:=.72+float(i%4)*.065
		var f:=clampf(u/flight,0.,1.)
		var h:float=(24.+float(i%7)*7.)*pow(sin(PI*f),.78)
		var drift:=minf(u,.65)*19.
		var ground:=origin+Vector2(cos(a)*(radius+drift),sin(a)*(radius+drift)*.36)
		var alpha:=fade*(1.-smoothstep(flight-.08,flight+.14,u))
		var size:=7.+float(i%6)*2.4
		if alpha<=0.:continue
		# Broad soft contact shadow stays on earth as its fragment ascends.
		draw_set_transform(ground,0.,Vector2(1.,.31))
		for s in range(3,0,-1):draw_circle(Vector2.ZERO,size*float(s)*.65,Color(.17,.10,.045,alpha*.065))
		draw_set_transform(Vector2.ZERO)
		var p:=ground-Vector2(0,h)
		var turn:=float(i)*.63+u*(.8 if i%2==0 else -.8)
		var top:=PackedVector2Array()
		for j in 5:
			var angle:=turn+TAU*float(j)/5.
			var rr:=size*(.8+.18*sin(float(i*13+j*7)))
			top.append(p+Vector2(cos(angle)*rr,sin(angle)*rr*.46))
		# The authored six-point side folds over itself at some rotations.
		# Draw its two original edge faces separately, keeping the same vertices,
		# depth, color and timing, instead of submitting an invalid polygon.
		for edge in 2:
			var side:=PackedVector2Array([top[edge],top[edge+1],top[edge+1]+Vector2(0,5.),top[edge]+Vector2(0,5.)])
			if absf((top[edge+1]-top[edge]).cross(Vector2(0,5.)))>.0001:
				draw_colored_polygon(side,Color(.29,.18,.095,alpha))
		draw_colored_polygon(top,Color(.59+float(i%3)*.035,.40+float(i%3)*.025,.21,alpha))
		draw_line(top[3],top[4],Color(.86,.64,.35,alpha*.7),1.,true)
		# Dust rises below the stone and settles after it, softly layered.
		if u>.08:
			var dust:=alpha*.055*sin(PI*clampf(u/1.03,0.,1.))
			for ring in range(3,0,-1):
				draw_set_transform(ground-Vector2(0,h*.3),0.,Vector2(1.,.55))
				draw_circle(Vector2.ZERO,(size+u*18.)*float(ring)*.48,Color(.67,.49,.28,dust))
				draw_set_transform(Vector2.ZERO)
