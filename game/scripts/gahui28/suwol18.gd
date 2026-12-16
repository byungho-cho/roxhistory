extends Node2D
const R=preload("res://scripts/gahui_approved/res073_fx.gd")
const C=Color("32eaff")
const B=Color("0672de")
const W=Color("eefeff")
const D=Color("154592")
var s
var tex
var t=-1.
var head
var aim
var tip
var start={}
func setup(src):
	s=src
	s.front.add_child(self)
	rear=get_script().new()
	rear.behind=true
	var pv=s.get_parent()
	pv.add_child(rear)
	pv.move_child(rear,0)
	rear.build_lotus()
	meshdata=rear.meshdata
	tex=GradientTexture2D.new()
	tex.width=128
	tex.height=128
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(1,.5)
	tex.gradient=Gradient.new()
	tex.gradient.offsets=PackedFloat32Array([0.,.24,.52,1.])
	tex.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.69),Color(1,1,1,.21),Color(1,1,1,0)])
	rear.tex=tex
	var shader=Shader.new()
	shader.code=preload("res://assets/characters/gahui28/dew.gdshader").code
	material=ShaderMaterial.new()
	material.shader=shader
	rear.material=material
func tick(delta):
	if s.active!="heal" and t<0:return
	if s.active=="heal":t=s.age
	elif t>=0. and t<8.35:t+=1.5*delta
	else:t=-1.
	var erosion=smoothstep(5.65,8.9,t)
	material.set_shader_parameter("erosion",erosion)
	rear.water.material.set_shader_parameter("erosion",erosion)
	rear.water.visible=t>=0
	if t>=0:
		head=s.camera.unproject_position(s.rig.head())
		feet=s.camera.unproject_position(s.hero_foot)
		rear.transform=s.field.get_global_transform().affine_inverse()*s.front.global_transform
		rear.global_transform=s.front.global_transform
		rear.water.position=feet-rear.water.size*.5
		rear.water.material.set_shader_parameter("t",t)
	friends=[]
	if t>=0:
		for foot in s.ally_feet:friends.append(s.camera.unproject_position(foot))
	rear.friends=friends
	rear.feet=feet
	rear.t=t
	rear.queue_redraw()
	queue_redraw()
var petals_by_scale := {}
func _draw():
	petals_by_scale.clear()
	if t>=0:
		if behind:flower(feet,t-1.72)
		else:bless()
		for pos in friends:receive_light(pos,t-1.72)
var friends=[]
func receive_light(p,u):
	if u<-.12 or u>6.35:return
	flower(p,u,.52)
	if behind or u<0:return
	var a=1.-smoothstep(2.6,6.25,u)
	var pulse=exp(-u*4.)
	haze(p,Vector2(104,34),GREEN,a*.52)
	haze(p+Vector2.UP*60.,Vector2(69.,163.),GREEN,pulse*.65)
	ring(p,44.+46.*smoothstep(0.,.84,u),a*.86,.36)
	for j in 30:
		var f=clampf((u-fmod(j*.217,.56)-floor(j/10.)*1.69)/1.95,0.,1.)
		var k=sin(PI*f)
		if k<.01:continue
		var q=p+Vector2(sin(j*2.4+f*1.2)*(47.+16.*cos(j*3.)),-f*(115.+63.*sin(j*3.7)))
		glow(q,15.*k,GREEN,.81*k)
		if j%5==0:
			for axis in [Vector2.UP,Vector2.RIGHT]:draw_line(q-axis*7.*k,q+axis*7.*k,col(GREEN,k),3.5,true)
		else:star(q,k*5.,k)
func col(c,a):return Color(c,clampf(a,0.,1.))
func haze(p,r,c,a):
	draw_texture_rect(tex,Rect2(p-r,r*2),false,col(c,a))
func glow(p,r,c,a):haze(p,Vector2.ONE*r,c,a)
func tri(a,b,c,tint):
	if absf((b-a).cross(c-a))>.16:
		draw_set_transform(a,0.)
		draw_primitive(PackedVector2Array([Vector2.ZERO,b-a,c-a]),PackedColorArray([tint]),PackedVector2Array())
		draw_set_transform(Vector2.ZERO,0.)
func ice(p,d,l,w,a):
	var n=d.orthogonal()*w
	var m=p-d*l*.63
	var tail=p-d*l
	var ridge=m+n*.18+d*l*.14
	tri(p,m+n,ridge,col(C,a))
	tri(ridge,m+n,tail,col(B,a))
	tri(p,ridge,m-n,col(B,a))
	tri(m-n,ridge,tail,col(D,a))
	tri(m-n*.72,ridge,p,col(Color("b7fcff"),a))
	tri(ridge,m+n*.5,tail,col(W,.84*a))
	draw_line(m+n,p,col(W,a),maxf(.7,w*.12),true)
	draw_line(tail,p,col(W,.87*a),maxf(.65,w*.08),true)
func star(p,r,a):
	glow(p,r,C,a*.65)
	for angle in [0.,PI*.5]:
		var d=Vector2.from_angle(angle+.16)
		for i in [-1,1]:tri(p+d*r*i,p+d.orthogonal()*r*.09,p-d.orthogonal()*r*.09,col(W,a))
func ring(p,r,a,ratio):
	var arc := PackedVector2Array()
	var shimmer := PackedColorArray()
	for j in 65:
		arc.append(p+Vector2.from_angle(j*TAU/64.)*Vector2(r,r*ratio))
		shimmer.append(col(W,a*(.6+.4*cos(j*.53))))
	draw_polyline(arc,col(C,.42*a),5.,true)
	draw_polyline_colors(arc,shimmer,1.7,true)
var rear
var behind=false
var meshdata
var water
var feet
const GREEN=Color("76ffce")
const PEARL=Color("fff2ae")
func build_lotus():
	meshdata=JSON.parse_string(FileAccess.get_file_as_string("res://data/gahui28-lotus.json"))
	water=ColorRect.new()
	water.size=Vector2(572,210)
	water.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var sh=Shader.new()
	sh.code=preload("res://assets/characters/gahui28/mist_basin.gdshader").code
	water.material=ShaderMaterial.new()
	water.material.shader=sh
	add_child(water)
	water.show_behind_parent=true
	water.hide()
func flower(p,u,factor=1.):
	var open=1.-pow(1.-smoothstep(-.12,.94,u),2.6)
	var a=smoothstep(-.38,.08,u)*(1.-smoothstep(1.23,5.22,u)*.48-.52*smoothstep(4.92,6.24,u))
	if a<.01:return
	# Front and rear are separate canvas items. Allies on each layer share
	# the same projection for this frame, with only the translation changing.
	if not petals_by_scale.has(factor):
		petals_by_scale[factor] = _project_petals(u, factor, open, a)
	draw_set_transform(p,0.)
	for petal in petals_by_scale[factor]:
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),petal.indices,petal.points,petal.colors)
		glow(petal.tip,petal.radius,C,a*.83*.65)
		draw_primitive(petal.spark_x,PackedColorArray([col(W,a*.83)]),PackedVector2Array())
		draw_primitive(petal.spark_y,PackedColorArray([col(W,a*.83)]),PackedVector2Array())
	draw_set_transform(Vector2.ZERO,0.)

func _project_petals(u:float,factor:float,open:float,a:float)->Array:
	var petals := []
	for m in 2:
		for j in 10:
			var theta=(j+.5*m)*TAU/10.+.15*u
			if behind!=(sin(theta)<.1):continue
			var tilt=(1.-open)*1.13+.30*m*open+.04*sin(theta*3.+u*6.)
			var scale0=factor*(.26+.74*open)*(136.-m*35.)
			var verts:=PackedVector2Array()
			var ct := cos(tilt)
			var st := sin(tilt)
			for v in meshdata.vs:
				var x=v[0]*ct-v[2]*st
				var z=v[0]*st+v[2]*ct
				var floorpos=Vector2(x,v[1]).rotated(theta)
				verts.append(Vector2(floorpos.x,floorpos.y*.39-z*(.79 if behind else .53))*scale0)
			var alpha=a*(.83 if behind else .36)
			# Submit one buffer per petal, preserving the authored face colours and depth order.
			var points := PackedVector2Array()
			var colors := PackedColorArray()
			var indices := PackedInt32Array()
			for face in meshdata.fs:
				var i=int(face[0])
				var f=(i/7.)/13.
				var edge=absf((i%7)-2.5)/2.5
				var color=B.lerp(GREEN if m==1 else C,minf(1.,f+.22*edge)).lerp(W,pow(f,4)*.87)
				var pt=verts[i]
				var b=verts[int(face[1])]
				var c=verts[int(face[2])]
				var d=verts[int(face[3])]
				var base := points.size()
				var tint = col(color,alpha*.77)
				points.append(pt)
				points.append(b)
				points.append(c)
				points.append(d)
				for vertex in 4:colors.append(tint)
				if absf((b-pt).cross(c-pt))>.24:
					indices.append(base)
					indices.append(base+1)
					indices.append(base+2)
				if absf((c-pt).cross(d-pt))>.24:
					indices.append(base)
					indices.append(base+2)
					indices.append(base+3)
			# Feather the three luminous seams in the same buffer as the petal.
			# Do not allocate a canvas polygon per line segment per ally.
			for edge in [0,3,6]:
				var width := 1.05 if edge==3 else .675
				for z in 13:
					var ix:int=z*7+edge
					var normal := (verts[mini(12,z+1)*7+edge]-verts[maxi(0,z-1)*7+edge]).normalized().orthogonal()
					var ink:Color=col(W if edge!=3 else GREEN,alpha*(.25+.73*maxi(0,z-1)/12.))
					var base := points.size()
					var center := verts[ix]
					points.append(center-normal*(width+.5))
					points.append(center-normal*(width-.5))
					points.append(center+normal*(width-.5))
					points.append(center+normal*(width+.5))
					colors.append(Color(ink,0.))
					colors.append(ink)
					colors.append(ink)
					colors.append(Color(ink,0.))
					if z==0:continue
					for k in 3:
						var n := base+k
						indices.append_array(PackedInt32Array([n-4,n-3,n,n,n-3,n+1]))
			var tip_pos := verts[87]
			var radius := (5.+3.*sin(j+u*4.))*a
			var dx := Vector2.from_angle(.16)*radius
			var dy := dx.orthogonal()
			petals.append({"points":points,"colors":colors,"indices":indices,"tip":tip_pos,"radius":radius,
				"spark_x":PackedVector2Array([tip_pos+dx,tip_pos+dy*.09,tip_pos-dx,tip_pos-dy*.09]),
				"spark_y":PackedVector2Array([tip_pos+dy,tip_pos+dx*.09,tip_pos-dy,tip_pos-dx*.09])})
	return petals
var offset=Vector2.ZERO
var avoid=0.
func bless():
	var u=t-1.72
	var a=smoothstep(.07,.86,t)*(1.-smoothstep(3.23,4.58,t))
	var lift=smoothstep(.07,1.08,t)
	if t<.12:
		avoid=0.
		for friend in friends:
			if friend.y<feet.y-65. and friend.y>feet.y-355.:
				var dist=friend.x-feet.x
				var gap=maxf(0.,123.-absf(dist))
				if gap>absf(avoid):avoid=-gap if dist>=0. else gap
	var crowd=absf(avoid)/123.
	var leave=smoothstep(2.68,4.4,t)
	var focus=feet+Vector2(avoid*lift,-96.-(150.+28.*crowd)*lift-12.*leave)
	offset=focus-feet+Vector2.DOWN*240.
	var rise=smoothstep(.14,1.19,t)
	var power=exp(-absf(u)*5.)
	var size=(103.-9.*crowd)*rise*(1.+.055*power)
	glow(focus,182.*rise,B,.46*a)
	glow(focus+Vector2.DOWN*61.,(50.+31.*power)*rise,GREEN,.37*a)
	glow(focus,109.*rise,GREEN,.29*a)
	glow(focus+Vector2.UP*52.,75.*rise,PEARL,.22*a)
	haze(feet+Vector2.UP*111.,Vector2(46.,102.)*rise,C,a*.32)
	for j in 3:
		var r=size*(1.+.083*j)
		draw_arc(focus,r,-PI,PI,90,col(GREEN if j==0 else C,a*[.74,.32,.19][j]),1.8,true)
	for j in 12:
		var p=focus+Vector2.from_angle(j*TAU/12.+t*.42)*size*1.08
		star(p,5.+3.*cos(t*5.+j),a*.9)
	for side in [-1,1]:
		for layer in 2:
			var prev=feet
			for i in 58:
				var f=i/57.
				var y=f*rise
				var theta=y*5.4+t*3.+layer*.29
				var q=feet+offset*smoothstep(0.,1.,y)+Vector2(side*(sin(theta)*23.+72.)*sin(.14+PI*y*.93),-239.*y+cos(theta)*17.*sin(y*PI))
				var k=sin(f*PI)*a*(1.-smoothstep(1.58,2.69,t))
				k*=.68+.28*cos(17.*f+3.*t)
				if i>0 and k>.02:
					draw_line(prev,q,col(B,k*.36),16*k,true)
					draw_line(prev,q,col(GREEN,k*.71),6*k,true)
					draw_line(prev,q,col(W,k),1.2,true)
				if i%6==0:glow(q,23.,C,k*.5)
				prev=q
	if t<4.7:R.Atlas.draw(self,R.Frames.SKY_SPIRIT_PAGES,R.Frames.SKY_SPIRIT_FRAMES,int(t*30.),focus+Vector2(10.,94.)*(.78+.36*lift-.075*crowd),.78+.36*lift-.075*crowd)
	for j in 47:
		var f=fposmod(j*.239+t*.67,1.)
		var p=focus-Vector2(offset.x*f,0.)+Vector2((sin(j*2.4)*137.+cos(j*5.+f*3.)*12.)*(1.-f*.45),f*(feet.y-focus.y))
		var k=a*smoothstep(.95,1.58,t)*sin(f*PI)
		haze(p,Vector2(3.,17.),GREEN,k*.65)
		draw_line(p-Vector2.DOWN*11.,p,col(W,k*.66),1.3,true)
		if j%4==0:star(p,5.*k,k)
	if u<-.42:return
	haze(feet,Vector2(179,61),GREEN,a*.28)
	flower(feet,u)
	if u<0:return
	haze(feet+Vector2.UP*78.,Vector2(86.,205.),GREEN,.43*power)
	haze(feet,Vector2(238.,24.),W,power)
	var k=1.-smoothstep(.02,1.34,u)
	if k>.02:ring(feet,222.*(1.-k*k),k,.36)
	for j in 64:
		var f=clampf((u-fmod(j*.217,.62)-floor(j/22.)*1.72)/1.97,0.,1.)
		var alpha=sin(PI*f)
		if alpha<.01:continue
		var q=feet+Vector2(1.2*sin(j*2.4+f*1.6)*(65.+35.*sin(j*5.)),-f*(153.+102.*cos(j*3.7)))
		var c=PEARL if j%4==0 else GREEN
		glow(q,14.*alpha,c,.73*alpha)
		if j%7==0:
			for axis in [Vector2.UP,Vector2.RIGHT]:draw_line(q-axis*6.*alpha,q+axis*6.*alpha,col(GREEN,alpha),3.3,true)
		else:draw_circle(q,2.4*alpha,col(c,.95*alpha),true,-1,true)
