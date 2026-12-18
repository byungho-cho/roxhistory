extends Node2D
# Presentation only. The combat resolver owns contact, damage and guard input.
var chief := false
var charge := 0.0
var center := Vector2.ZERO
var strike := Vector2.ZERO
var after := 10.0
var was_slam := false

func sample(move:String,age:float,contact:float,feet:Vector2,target:Vector2,since_hit:float,hit:Vector2)->void:
	if move=="skill":was_slam=true
	elif move in ["","brace","attack"]:was_slam=false
	charge=clampf(age/maxf(.01,contact),0.,1.) if move=="skill" else 0.
	center=feet+feet.direction_to(target)*18.-Vector2(0,39.+36.*smoothstep(.38,.72,charge))
	after=since_hit if was_slam else 10.
	strike=hit
	visible=(charge>0. and charge<1.) or (after>=0. and after<.62)
	if visible:queue_redraw()

func _draw()->void:
	if charge>0. and charge<1.:
		var gain:=smoothstep(0.,.23,charge)*(1.-smoothstep(.88,1.,charge))
		for j in 36:
			var a:=j*2.4+charge*1.75
			var t:=fposmod(charge*(1.75+fposmod(j*.482,1.))+j*.318,1.)
			var span:=Vector2(99.*cos(a),66.*sin(a)+29.)
			var at:=center+span*pow(1.-t,1.45)
			var alpha:=gain*sin(PI*t)
			draw_line(at,at+span*.11,Color(1.,.66,.21,alpha*.74),1.25,true)
			draw_circle(at,1.2,Color(1.,.96,.74,alpha))
	if after<0. or after>=.62:return
	var t:=after/.62
	draw_set_transform(strike,0.,Vector2(1,.36))
	if chief:
		var radius:=15.+1160.*(1.-pow(1.-t,2.))
		for w in [5.,20.,52.]:
			draw_arc(Vector2.ZERO,radius,0.,TAU,112,Color(1.,.58,.12,4.*(1.-t)/w),w,true)
		for j in 13:
			var direction:=Vector2.from_angle(j*2.4)
			var start:=Vector2.ZERO
			for k in 6:
				var end:=direction*minf(radius,(k+1)*(47.+14.*sin(j*37.)))+direction.orthogonal()*sin(k*28.+j)*13.
				draw_line(start,end,Color(.24,.09,.02,.58*(1.-t)),6.-k,true)
				draw_line(start,end,Color(1.,.69,.14,.87*pow(1.-t,3.)),(6.-k)*.55,true)
				start=end
				if end.length()>=radius:break
	for w in [3.,9.,17.]:
		draw_arc(Vector2.ZERO,15.+100.*(1.-pow(1.-t,3.)),0.,TAU,64,Color(1.,.78,.43,2.4*(1.-t)/w),w,true)
	draw_set_transform(Vector2.ZERO)
	for i in 27:
		var v:=Vector2.from_angle(2.4*i)
		var a:=minf(1.,t*(1.+.53*fposmod(17.1*i,.97)))
		var pos:=strike+v*Vector2(72,23)*(1.-pow(1.-a,3.))-Vector2(0,36.*sin(a*PI)*fposmod(i*.47,1.))
		draw_circle(pos,2.1*(1.-a),Color(.39,.18,.07,.86*(1.-a)))
