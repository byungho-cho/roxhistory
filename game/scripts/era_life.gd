extends Control
# Animated accents share the image camera and never pass in front of the names.
var era:int
var wide:bool
var clock_s:=0.
var inspect:=0.
func advance(t:float,a:float)->void:
	clock_s=t
	inspect=a
	queue_redraw()

func project(p:Vector2)->Vector2:
	var ratio:=size/Vector2(2.,3.)
	var vis:=ratio/maxf(ratio.x,ratio.y)
	var focus:=Vector2(.5,.28)
	if wide:
		focus=Vector2(.495,.385 if era==0 else .33)
		vis*=minf(1.86,.55/vis.y)
	return ((p-focus)/vis*(1.+.042*inspect)+(Vector2(.228,.47) if wide else focus))*size

func opacity(at:Vector2)->float:
	var uv:=at/size
	var horizontal:=minf(uv.x,1.-uv.x)
	var strength:=smoothstep(.032,.097,horizontal)*smoothstep(.02,.064,uv.y)
	return strength*(1.-smoothstep(.28,.46,uv.x) if wide else 1.-smoothstep(.39,.565,uv.y))

func _draw()->void:
	if era==2:
		birds()
	else:
		leaves()

func birds()->void:
	var flight:=fposmod(clock_s*.094+.23,1.)
	for i in 5:
		var lag:=float(i)*.055
		var x:=1.21-1.51*flight+lag
		var y:=.149-.064*flight-.013*i+.009*sin(4.*flight+i*.87)
		var p:=project(Vector2(x,y))
		var alpha:=opacity(p)*smoothstep(.04,.19,flight)*(1.-smoothstep(.52,.75,flight))
		if alpha<.01:continue
		var k:=clampf(size.x/285.,.9,1.3)*(1.-.067*i)
		var flap:=sin(clock_s*(4.3+i*.25)+i*1.94)
		var lift:=lerpf(-1.6,4.,.5+.5*flap)
		var ink:=Color("fff7de",alpha*(.84+.16*inspect))
		draw_set_transform(p,-.18+.11*sin(2.1*clock_s+i),Vector2.ONE*k)
		for sign_x in [-1.,1.]:
			var a:=Vector2(sign_x,0.)
			var b:=Vector2(3.*sign_x,-1.6-.3*lift)
			var tip:=Vector2(6.9*sign_x,-lift)
			draw_colored_polygon(PackedVector2Array([Vector2(0.,.4),b,tip,b+Vector2(0.,1.16),a+Vector2(0.,.55)]),ink)
		draw_line(Vector2(-1.,-.3),Vector2(2.2,1.1),ink,.87,true)
	draw_set_transform(Vector2.ZERO)

func leaves()->void:
	for i in 6:
		var u:=fposmod(clock_s*(.145+.011*(i%3))+i*.618,1.)
		var angle:=clock_s*2.32+i*4.
		var x:=.59+.115*(i%3)+.16*u+.067*sin(angle+u)
		if era==1:x=.014+.043*(i%3)+.12*u+.058*sin(angle+u)
		var at:=project(Vector2(x,.04+.52*u+.009*cos(angle)))
		var alpha:=opacity(at)*sin(PI*u)
		if alpha<.015:continue
		var k:=clampf(size.x/285.,.85,1.22)*(.54+.17*(i%3))
		var tint:=Color("ffe47a") if i%2==0 else Color("b6d755")
		tint.a=alpha*.88
		draw_set_transform(at,.78*sin(angle+.5)-.34,Vector2(k,k*(.39+.61*abs(cos(angle)))))
		draw_colored_polygon(PackedVector2Array([Vector2(-4.,0.),Vector2(-1.,-2.),Vector2(2.,-1.6),Vector2(4.,0.),Vector2(.4,1.9),Vector2(-2.,1.2)]),tint)
		draw_line(Vector2(-3,0),Vector2(2.,0),Color(.43,.26,.057,.45*tint.a),.7,true)
	draw_set_transform(Vector2.ZERO)
