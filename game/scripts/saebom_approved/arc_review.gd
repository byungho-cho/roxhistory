extends RefCounted
const SPEED := 1.6
const ACTION_FPS := 30.0 * SPEED
const CRANE_SIZE := 1.5
const BODY_END := 90.0
const LINGER := 0.16
const CRANE_END := BODY_END + LINGER * ACTION_FPS
const Crane := preload("res://assets/characters/res073/saebom/frames.gd")
const START := [7.,16.,25.,34.,43.]
const HITS := [58.,61.,64.,67.,70.]
const ANGLES := [0.,-143.,70.,-76.,140.]
const DIST := [1.,1.04,.90,1.10,1.22]
const SLANTS := [-.55,.84,-1.05,.38,-.80]
const OFFSETS := [Vector2(-4,-38),Vector2(5,-34),Vector2(-9,-32),Vector2(8,-39),Vector2(0,-35)]

static func tick(f:float)->int:
	var i:=0
	while i<4 and f>=START[i+1]:i+=1
	return i

static func endpoint(home:Vector2,prey:Vector2,i:int)->Vector2:
	var delta:=prey-home
	var axis:=Vector2(delta.x,delta.y/.64).rotated(deg_to_rad(ANGLES[i]))
	axis.y*=.64
	return prey+axis*float(DIST[i])

static func present(f:float)->bool:
	if f<7. or f>=56.:return true
	if f>=52.:return false
	return f-float(START[tick(f)])>=3.

static func path(f:float,home:Vector2,prey:Vector2)->Vector2:
	if f<7. or f>=56.:return home
	return endpoint(home,prey,tick(f))

static func direction(f:float,home:Vector2,prey:Vector2)->Vector2:
	var front:=home.direction_to(prey)
	if f<7.:return front
	if f>=52.:return front.rotated(deg_to_rad(123.)*(1.-.16*smoothstep(55.,64.,f)-.84*smoothstep(69.,90.,f)))
	return prey.direction_to(endpoint(home,prey,tick(f)))

static func ribbon(layer:Node2D,pts:PackedVector2Array,rad:float,c:Color)->void:
	var left:=PackedVector2Array()
	var right:=PackedVector2Array()
	for j in pts.size():
		var t:=float(j)/(pts.size()-1.)
		var n:=pts[maxi(0,j-1)].direction_to(pts[mini(pts.size()-1,j+1)]).orthogonal()
		var width:=maxf(.04,pow(maxf(0.,sin(PI*t)),.75)*rad)
		left.append(pts[j]+n*width)
		right.append(pts[j]-n*width*.65)
	right.reverse()
	left.append_array(right)
	layer.draw_colored_polygon(left,c)

static func scratch(layer:Node2D,center:Vector2,angle:float,radius:float,width:float,alpha:float)->void:
	var ray:=Vector2.from_angle(angle)
	var n:=ray.orthogonal()
	var points:=PackedVector2Array()
	for k in 11:
		var t:=k/10.
		points.append(center+ray*lerpf(-radius,radius,t)+n*(sin(PI*t)*radius*.085))
	var shadow:=PackedVector2Array()
	for pt in points:shadow.append(pt+n*width*.65)
	ribbon(layer,shadow,width*1.18,Color(.41,.20,.13,.77*alpha))
	ribbon(layer,points,width*1.8,Color(1.,.57,.15,.28*alpha))
	ribbon(layer,points,width,Color(1.,.91,.61,.95*alpha))
	ribbon(layer,points,width*.32,Color(1.,1.,.95,alpha))

static func sparks(layer:Node2D,center:Vector2,age:float,i:int,sc:float,major:bool)->void:
	if age<0. or age>=8.:return
	var t:=age/8.
	for j in (12 if major else 7):
		var ray:=Vector2.from_angle(j*2.39996+i*.83)
		var length:=(20.+j%4*5.) if major else (10.+j%4*3.)
		var pos:=center+ray*(2.+(1.-pow(1.-t,2.))*length)*sc
		layer.draw_line(pos,pos+ray*(1.-t)*(9. if major else 4.)*sc,Color(1.,.80+.15*(j%2),.52,(1.-t)*.9),maxf(.8,2.*(1.-t)*sc),true)

# A pair of torn sheets curls back into the space Saebom has just vacated.
static func departure(layer:Node2D,feet:Vector2,axis:Vector2,age:float,index:int,sc:float)->void:
	if age<0. or age>=15.:return
	var t:=age/15.
	var open:=1.-pow(1.-t,3.)
	var alpha:=(1.-smoothstep(.15,1.,t))
	var flow:=axis.normalized()
	var normal:=flow.orthogonal()
	var center:=feet+Vector2.UP*31.*sc
	var drag:=1.-pow(1.-t,2.2)
	var burst:=1.-smoothstep(.08,.48,t)
	for j in (4 if index==0 or index==4 else 3):
		var trail:=PackedVector2Array()
		var trim:=.52*smoothstep(.23,1.,t)
		for k in 20:
			var u:=lerpf(trim,1.,k/19.)
			var xs:float=[-44.,-38.,-27.,-49.][j]
			var xe:float=[16.,8.,24.,-3.][j]
			var x:=lerpf(xs-15.*open,xe,u)
			var y:float=[-12.,0.,10.,-19.][j]+(14.+j*2.)*sin((u*.86+.10*j)*PI)-15.*u*u+open*(3.-j*3.)
			trail.append(center+(flow*(x-10.*open)+normal*y+Vector2.UP*(8.*open+3.*u))*sc)
		var width:float=[4.2,2.7,1.9,1.3][j]*(1.-.72*t)*sc
		ribbon(layer,trail,width*1.9,Color(.93,.59,.18,.32*alpha))
		ribbon(layer,trail,width,Color(1.,.85,.45,.93*alpha))
		ribbon(layer,trail,width*.46,Color(1.,1.,.94,alpha))
	for j in 16:
		var theta:=j*2.39996+float(index)*.77
		var fan:=(-flow*(.5+.45*cos(theta)) + normal*sin(theta)*.95).normalized()
		var pos:=center+(fan*(10.+(17.+j%4*5.)*drag)+normal*sin(theta)*6.)*sc
		var size:=(3.+j%5)*sc*(1.-t)
		if size<.8:continue
		var splinter:=PackedVector2Array([pos-fan*size*.8,pos+fan.orthogonal()*size*.25,pos+fan*size*1.55,pos-fan.orthogonal()*size*.2])
		layer.draw_colored_polygon(splinter,Color(1.,.88,.59,alpha*.92))
	if burst>.01:
		for j in 2:
			var slash:=PackedVector2Array()
			var tip:=center+flow*(10.+j*3.)*sc-normal*(2.+j*4.)*sc
			slash.append(tip+normal*(18.-j*26.)*sc-flow*(14.+j*4.)*sc)
			slash.append(tip+normal*(7.-j*10.)*sc-flow*6.*sc)
			slash.append(tip)
			ribbon(layer,slash,(3.3-j)*sc,Color(1.,.98,.8,burst*.92))
	for j in 7:
		var theta:=2.4*j+float(index)
		var air:=Vector2(cos(theta),.24*sin(theta))
		var pos:=feet+(air*(7.+drag*(15.+(j%3)*5.))-flow*drag*7.)*sc
		layer.draw_circle(pos,(1.-t)*(2.2+j%3*.4)*sc,Color(1.,.83,.57,alpha*.52))

# A short moving section of the slash, tapered at both ends. Its extremities stay local to the deer.
static func blade_pass(layer:Node2D, center:Vector2, direction:Vector2, age:float, index:int, sc:float)->void:
	if age<0. or age>=7.:return
	var head:=smoothstep(0.,3.8,age)
	var tail:=smoothstep(2.2,7.,age)
	if head-tail<.035:return
	var fade:=1.-smoothstep(3.4,7.,age)
	var reach:float=[62.,57.,69.,60.,79.][index]*sc
	var bend:float=[.13,-.09,.16,-.14,.12][index]
	var side:=direction.orthogonal()
	var main:=PackedVector2Array()
	var echo:=PackedVector2Array()
	for k in 19:
		var u:=lerpf(tail,head,k/18.)
		var span:=2.*u-1.
		var arc:=center+direction*(span*reach)+side*(span*span*reach*bend)
		main.append(arc)
		echo.append(arc+side*(sin(PI*u)*4.+span*1.2)*sc-direction*(6.*sc))
	var width:float=(3.4 if index<4 else 4.7)*sc
	ribbon(layer, main, width*2.05, Color(1.,.52,.14,.33*fade))
	ribbon(layer, main, width, Color(1.,.77,.29,.88*fade))
	ribbon(layer, main, width*.42, Color(1.,1.,.87,fade))
	ribbon(layer, echo, width*.24, Color(1.,.93,.61,.60*fade))
	if age>1.8:
		var phase:float=(age-1.8)/5.2
		for k in (5 if index==4 else 3):
			var u:float=.32+float(k)*.12
			var drift:=direction*(8.+k*2.)+side*((-1. if k%2 else 1.)*(5.+k))
			var pos:=center+direction*((2.*u-1.)*reach)+drift*sc*phase
			var offset:=direction*(4.+k)*sc*(1.-phase)
			layer.draw_line(pos-offset,pos+offset,Color(1.,.93,.69,.75*fade),maxf(.85,1.7*sc*fade),true)

static func paint_cuts(layer:Node2D,f:float,home:Vector2,prey:Vector2,sc:float)->void:
	for i in 5:
		var age:=f-float(START[i])-1.
		if age<=0.:continue
		var center:Vector2=prey+OFFSETS[i]*sc
		var hit:=f-float(HITS[i])
		var prev:=home if i==0 else endpoint(home,prey,i-1)
		var arrive:=prev.direction_to(prey)
		var leave:=prey.direction_to(endpoint(home,prey,i))
		var ray:=(arrive+leave).normalized()
		if ray.length_squared()<.5:ray=leave
		var angle:=ray.angle()
		blade_pass(layer,center,ray,age+.65,i,sc)
		if hit<0.:
			var reach:float=(12.+i%3*2.)*sc*1.5
			var head:=smoothstep(0.,2.5,age)
			if head>.02:
				var moving_center:=center-ray*reach*(1.-head)
				var opacity:=.25+.75*(1.-smoothstep(3.,10.,age))
				scratch(layer,moving_center,angle,reach*head,3.3*sc,opacity)
		elif hit<8.:
			var fade:=1.-hit/8.
			scratch(layer,center,angle,(23.+i*3.+5.*(1.-fade))*sc*1.5,(3.8+i*.5)*sc*1.5,fade)
			sparks(layer,center,hit,i,sc,true)

static func spirit_arm_point(p:Vector2,turn:float)->Vector2:
	var shoulder:=Vector2(67,74)
	var a:=Vector2(45,54)
	var region:=1.-smoothstep(10.,31.,Geometry2D.get_closest_point_to_segment(p,a,shoulder).distance_to(p))
	var lock:=smoothstep(1.,19.,shoulder.distance_to(p))*(1.-smoothstep(56.,72.,p.x))*smoothstep(40.,49.,p.y)
	return shoulder+(p-shoulder).rotated(turn*region*lock)

static var arm_meshes:Dictionary={}
static func paint_spirit(layer:Node2D,turn:float,alpha:float)->void:
	var cell:Array=Crane.SPIRIT_FRAMES[56]
	var size:=Vector2(cell[3],cell[4])
	var tex:Texture2D=Crane.SPIRIT_PAGES[cell[0]]
	var key:=roundi(turn*100.)
	if arm_meshes.has(key):
		layer.draw_mesh(arm_meshes[key],tex,Transform2D.IDENTITY,Color(1.,.98,.91,alpha))
		return
	var origin:=Vector2(cell[1],cell[2])
	var vertices:=PackedVector3Array()
	var coords:=PackedVector2Array()
	var indices:=PackedInt32Array()
	const COLS:=20
	const ROWS:=22
	for y in ROWS+1:
		for x in COLS+1:
			var p:=size*Vector2(float(x)/COLS,float(y)/ROWS)
			var v:=spirit_arm_point(p,turn)
			vertices.append(Vector3(v.x,v.y,0.))
			coords.append((origin+p.clamp(Vector2(.5,.5),size-Vector2(.5,.5)))/tex.get_size())
			if x<COLS and y<ROWS:
				var i:=y*(COLS+1)+x
				indices.append_array(PackedInt32Array([i,i+1,i+COLS+1,i+1,i+COLS+2,i+COLS+1]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=coords
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	arm_meshes[key]=mesh
	layer.draw_mesh(mesh,tex,Transform2D.IDENTITY,Color(1.,.98,.91,alpha))

static func spirit_blade(layer:Node2D,palm:Vector2,angle:float,pulse:float,opacity:float)->void:
	var axis:=Vector2.from_angle(angle)
	var normal:=axis.orthogonal()
	var hilt:=palm+axis*2.
	var ridge:=PackedVector2Array()
	var spine:=PackedVector2Array()
	var edge:=PackedVector2Array()
	for i in 15:
		var t:=float(i)/14.
		var center:=hilt+axis*(t*51.)+normal*(6.*t*t)
		var width:=(.7+3.8*pow(sin(PI*t),.80))*(1.-smoothstep(.78,1.,t))
		ridge.append(center)
		spine.append(center-normal*width*.70)
		edge.append(center+normal*width)
	var reverse_ridge:=ridge.duplicate()
	reverse_ridge.reverse()
	spine.append_array(reverse_ridge)
	edge.append_array(reverse_ridge)
	layer.draw_colored_polygon(spine,Color(1.,.77,.21,.94*opacity))
	layer.draw_colored_polygon(edge,Color(1.,.99,.78,.99*opacity))
	layer.draw_line(palm-axis*4.,hilt,Color(1.,.73,.31,.95*opacity),2.1,true)
	layer.draw_line(hilt-normal*3.,hilt+normal*3.,Color(1.,.95,.68,opacity),1.4,true)
	if absf(pulse)<.01:return
	var fan:=PackedVector2Array()
	for i in 19:
		var u:=float(i)/18.
		var dir:=Vector2.from_angle(angle-(1.-u)*pulse*1.22)
		fan.append(palm+dir*(46.+3.*u)+dir.orthogonal()*4.)
	ribbon(layer,fan,3.8,Color(1.,.61,.12,.44*absf(pulse)*opacity))
	ribbon(layer,fan,1.45,Color(1.,.96,.63,.94*absf(pulse)*opacity))

static func crane_cast(layer:Node2D,f:float,home:Vector2,prey:Vector2,sc:float)->void:
	if f<=0. or f>=BODY_END or not present(f):return
	var opacity:=smoothstep(0.,7.,f)*(1.-smoothstep(76.,90.,f))
	var size:=1.85*sc
	var cell:Array=Crane.SPIRIT_FRAMES[56]
	var anchor:=path(f,home,prey)+Vector2(0.,-19.)*sc
	layer.draw_set_transform(anchor+Vector2(cell[5],cell[6])*size,0.,Vector2.ONE*size)
	paint_spirit(layer,0.,.88*opacity)
	layer.draw_set_transform_matrix(Transform2D.IDENTITY)

const HYBRID := [preload("res://scripts/saebom_approved/hybrid_v6/pose0.png"),preload("res://scripts/saebom_approved/hybrid_v6/pose1.png"),preload("res://scripts/saebom_approved/hybrid_v6/pose2.png"),preload("res://scripts/saebom_approved/hybrid_v6/pose3.png")]
static func avatar_alpha(f:float)->float:
	if f>=52.:return 0.
	return smoothstep(1.,5.,f)
static func avatar(layer:Node2D,f:float,home:Vector2,prey:Vector2,height:float)->void:
	layer.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	layer.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var alpha:=avatar_alpha(f)
	if alpha<.005 or not present(f):return
	var feet:=path(f,home,prey)
	if f<52.:
		var index:=1 if f<7. else 2 if tick(f)%2==0 else 3
		var tex:Texture2D=HYBRID[index]
		var ratio:=height/475.
		var span:=tex.get_size()*ratio
		var leap:=0. if f<7. else sin(PI*clampf((f-START[tick(f)]-3.)/6.,0.,1.))*height*.055
		layer.draw_texture_rect(tex,Rect2(feet-Vector2(span.x*.5,span.y+leap),span),false,Color(1.,.98,.93,alpha))
