extends RefCounted
const SPEED := 1.6
const ACTION_FPS := 30.0 * SPEED
const CRANE_SIZE := 1.5
const BODY_END := 90.0
const LINGER := 0.16
const CRANE_END := BODY_END + LINGER * ACTION_FPS
const Crane := preload("res://assets/characters/res073/saebom/frames.gd")
const START := [7.,16.,25.,34.,43.]
const HITS := [56.,58.,60.,62.,64.]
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
	if f>=55.:return false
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
	var contour:=left.duplicate()
	var reverse:=right.duplicate();reverse.reverse();contour.append_array(reverse)
	if not Geometry2D.triangulate_polygon(contour).is_empty():
		layer.draw_colored_polygon(contour,c)
		return
	# Preserve the approved rails/width/color when an extremely short curved
	# ribbon has a self-overlapping contour. Explicit strip triangles avoid
	# renderer triangulation failure without changing the visual timing.
	for k in range(left.size()-1):
		layer.draw_primitive(PackedVector2Array([left[k],right[k],left[k+1]]),PackedColorArray([c]),PackedVector2Array())
		layer.draw_primitive(PackedVector2Array([right[k],right[k+1],left[k+1]]),PackedColorArray([c]),PackedVector2Array())

static func scratch(layer:Node2D,center:Vector2,angle:float,radius:float,width:float,alpha:float)->void:
	var ray:=Vector2.from_angle(angle)
	var n:=ray.orthogonal()
	var points:=PackedVector2Array()
	for k in 11:
		var t:=k/10.
		points.append(center+ray*lerpf(-radius,radius,t)+n*(sin(PI*t)*radius*.085))
	# Luminous gold blade mark: no dark brown offset stroke.
	ribbon(layer,points,width*4.2,Color(1.,.81,.28,.055*alpha))
	ribbon(layer,points,width*2.75,Color(1.,.87,.43,.12*alpha))
	ribbon(layer,points,width*1.55,Color(1.,.92,.58,.35*alpha))
	ribbon(layer,points,width*.82,Color(1.,.97,.77,.91*alpha))
	ribbon(layer,points,width*.28,Color(1.,1.,.98,alpha))
	# A bright highlight slides along the cut as the afterglow clears.
	var phase:=clampf(1.-alpha,0.,1.)
	var glint_u:=lerpf(-.50,.60,phase)
	var pos:=center+ray*radius*glint_u+n*(radius*.085*(1.-glint_u*glint_u))
	var pulse:=pow(maxf(0.,alpha),.65)
	var reach:=width*2.5*pulse
	layer.draw_line(pos-ray*reach*1.8,pos+ray*reach*1.8,Color(1.,1.,.94,.95*pulse),maxf(.65,width*.20),true)
	layer.draw_line(pos-n*reach,pos+n*reach,Color(1.,.97,.78,.8*pulse),maxf(.65,width*.16),true)
	for j in 3:
		var offset:=(-.45+j*.43)*radius
		var spark_pos:=center+ray*offset+n*(width*(1.8+j*.65)*(1. if j%2 else -1.)+phase*width*3.)
		var extent:=width*(.65+j*.18)*pulse
		layer.draw_line(spark_pos-ray*extent,spark_pos+ray*extent,Color(1.,.96,.70,.65*pulse),maxf(.65,width*.16),true)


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
	var alpha:=(1.-smoothstep(.15,1.,t))*.48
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
	var width:float=(2.6 if index<4 else 4.2)*sc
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

static var tail_drag:=Vector2.ZERO
static func spirit_presence_point(p:Vector2,opening:float)->Vector2:
	# One broad shoulder/wing breath, never an isolated wrist or elbow twitch.
	var edge:=smoothstep(25.,58.,absf(p.x-77.5))
	var wing_band:=smoothstep(32.,59.,p.y)*(1.-smoothstep(128.,161.,p.y))
	var weight:=edge*wing_band
	var side:=signf(p.x-77.5)
	var q:=p+Vector2(side*3.2*opening,-4.6*opening)*weight
	# The chest follows subtly; the lower spirit attachment remains anchored.
	var upper:=1.-smoothstep(103.,166.,p.y)
	q+=Vector2(.45*opening,-.65*opening)*upper
	q+=tail_drag*smoothstep(113.,166.,p.y)
	return q

static var headpiece_detach:=0.
static func headpiece_mask(p:Vector2)->float:
	return smoothstep(31.,42.,p.x)*(1.-smoothstep(108.,117.,p.x))*smoothstep(3.,10.,p.y)*(1.-smoothstep(40.,48.,p.y))
static var arm_meshes:Dictionary={}
static func paint_spirit(layer:Node2D,turn:float,alpha:float)->void:
	var cell:Array=Crane.SPIRIT_FRAMES[56]
	var size:=Vector2(cell[3],cell[4])
	var tex:Texture2D=Crane.SPIRIT_PAGES[cell[0]]
	var key:=roundi(turn*100.)*101+roundi(headpiece_detach*100.)+roundi(tail_drag.x*3.)*100000
	if arm_meshes.has(key):
		layer.draw_mesh(arm_meshes[key],tex,Transform2D.IDENTITY,Color(1.,.98,.91,alpha))
		return
	var origin:=Vector2(cell[1],cell[2])
	var vertices:=PackedVector3Array()
	var coords:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	const COLS:=20
	const ROWS:=22
	for y in ROWS+1:
		for x in COLS+1:
			var p:=size*Vector2(float(x)/COLS,float(y)/ROWS)
			var v:=spirit_presence_point(p,turn)
			vertices.append(Vector3(v.x,v.y,0.))
			colors.append(Color(1.,1.,1.,1.-headpiece_detach*headpiece_mask(p)))
			coords.append((origin+p.clamp(Vector2(.5,.5),size-Vector2(.5,.5)))/tex.get_size())
			if x<COLS and y<ROWS:
				var i:=y*(COLS+1)+x
				indices.append_array(PackedInt32Array([i,i+1,i+COLS+1,i+1,i+COLS+2,i+COLS+1]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_COLOR]=colors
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

static func crane_whole_path(f:float,home:Vector2,prey:Vector2,sc:float)->Vector2:
	var origin:=home+Vector2(0.,-19.)*sc
	var axis:=home.direction_to(prey)
	var load:=origin-axis*12.*sc+Vector2.UP*3.*sc
	# The blade reaches the target at64; the body continues past it without a stop.
	var contact:=prey-axis*88.*sc+Vector2.DOWN*7.*sc
	var exit_point:=prey+axis*180.*sc+Vector2.UP*6.*sc
	if f<50.:return origin
	if f<56.:return origin.lerp(load,smoothstep(50.,56.,f))
	if f<64.:
		var u:=pow(clampf((f-56.)/8.,0.,1.),1.35)
		return load.bezier_interpolate(load+axis*27.*sc+Vector2.UP*8.*sc,contact-axis*22.*sc,contact,u)
	return contact.lerp(exit_point,clampf((f-64.)/12.,0.,1.))

static func crane_cut_trail(layer:Node2D,f:float,prey:Vector2,sc:float)->void:
	if f<61. or f>=81.:return
	var head:=smoothstep(61.,66.,f)
	var tail:=smoothstep(66.,81.,f)
	if head-tail<.02:return
	var center:=prey+Vector2.UP*35.*sc
	var points:=PackedVector2Array()
	for k in 26:
		var u:=lerpf(tail,head,float(k)/25.)
		var a:=center+Vector2(-58.,-18.)*sc
		var b:=center+Vector2(4.,1.)*sc
		var c:=center+Vector2(66.,20.)*sc
		points.append(a.lerp(b,u).lerp(b.lerp(c,u),u))
	var alpha:=1.-smoothstep(67.,81.,f)
	ribbon(layer,points,8.2*sc,Color(1.,.58,.10,.24*alpha))
	ribbon(layer,points,4.5*sc,Color(1.,.83,.32,.88*alpha))
	ribbon(layer,points,1.55*sc,Color(1.,1.,.89,alpha))


const GEUMHAK_POSES := [preload("res://scripts/saebom_approved/geumhak_v16/pose0.png"),preload("res://scripts/saebom_approved/geumhak_v16/pose1.png"),preload("res://scripts/saebom_approved/geumhak_v16/pose2.png")]

static func draw_geumhak_pose(layer:Node2D,index:int,alpha:float,sc:float)->void:
	if alpha<.005:return
	var tex:Texture2D=GEUMHAK_POSES[index]
	var factor:=214.*sc/float(tex.get_height())
	# Shared head/waist registration; no scaling of a fixed old pose.
	var anchor:=tex.get_size()*Vector2(350./724.,700./724.)
	layer.draw_texture_rect(tex,Rect2(-anchor*factor,tex.get_size()*factor),false,Color(1.,.94,.77,alpha))

static func golden_missile(layer:Node2D,tip:Vector2,axis:Vector2,length:float,width:float,alpha:float)->void:
	var n:=axis.orthogonal()
	var base:=tip-axis*length
	var blade:=PackedVector2Array([tip,base+axis*length*.25+n*width,base+n*width*.55,base-n*width*.55,base+axis*length*.25-n*width])
	layer.draw_colored_polygon(blade,Color(1.,.70,.17,alpha))
	layer.draw_colored_polygon(PackedVector2Array([tip,base+axis*length*.25+n*width,base]),Color(1.,.96,.65,alpha))
	layer.draw_line(base,tip,Color(1.,1.,.93,alpha),maxf(1.,width*.18),true)
	layer.draw_line(base-axis*length*.15,base,Color(1.,.84,.35,alpha),width*.40,true)
	layer.draw_line(base-n*width,base+n*width,Color(1.,.96,.66,alpha),maxf(1.,width*.2),true)

static func crane_cast(layer:Node2D,f:float,home:Vector2,prey:Vector2,sc:float)->void:
	if f<=0. or f>=BODY_END:return
	var opacity:=smoothstep(0.,2.,f)*(1.-smoothstep(72.,86.,f))*.87
	var face:=1. if prey.x>=home.x else -1.
	var anchor:=home+Vector2(0.,-19.)*sc
	var release:=smoothstep(55.,59.,f)
	var relax:=smoothstep(64.,74.,f)
	layer.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var gather:=smoothstep(49.,55.,f)*(1.-smoothstep(55.,60.,f))
	var throw_weight:=smoothstep(55.,59.,f)*(1.-smoothstep(60.,72.,f))
	layer.draw_set_transform(anchor+Vector2((-1.8*gather+2.2*throw_weight)*face,-.7*gather)*sc,deg_to_rad(-1.5*gather+2.5*throw_weight)*face,Vector2(face,1.))
	if OS.get_environment("CRANE")=="1":draw_geumhak_pose(layer,0,(1.-release)*opacity,sc)
	if OS.get_environment("CRANE")=="1":draw_geumhak_pose(layer,1,release*(1.-relax)*opacity,sc)
	if OS.get_environment("CRANE")=="1":draw_geumhak_pose(layer,2,relax*opacity,sc)
	layer.draw_set_transform_matrix(Transform2D.IDENTITY)
	var origin:=home+Vector2(67.*face,-145.)*sc
	var target:=prey+Vector2(0.,-32.)*sc
	var axis:=origin.direction_to(target)
	var n:=axis.orthogonal()
	if f>=59. and f<64.:
		var u:=clampf((f-59.)/5.,0.,1.)
		var travel:=pow(u,.82)
		var tip:=origin.lerp(target,travel)
		var growth:=sin(u*PI*.5)
		var length:=lerpf(25.,113.,growth)*sc
		var width:=lerpf(3.,17.,growth)*sc
		# The wake stays behind the blade, along the actual flight direction.
		var flown:=origin.distance_to(tip)
		for j in 3:
			var back:=minf(flown,maxf(9.*sc,length*.88))
			var trail:=PackedVector2Array()
			for k in 12:
				var t:=float(k)/11.
				trail.append(tip-axis*lerpf(back,length*.22,t)+n*(j-1)*width*.40*(1.-t))
			ribbon(layer,trail,(3.4-j*.8)*sc,Color(1.,.78,.27,.32))
		var glow:=PackedVector2Array([tip-axis*length*.92,tip-axis*length*.48,tip])
		ribbon(layer,glow,width*.86,Color(1.,.77,.25,.19))
		golden_missile(layer,tip,axis,length,width,1.)
	var hit:=f-64.
	if hit>=0. and hit<18.:
		var t:=hit/18.
		var fade:=1.-smoothstep(.13,1.,t)
		if hit<3.:
			golden_missile(layer,target+axis*minf(hit,2.)*4.*sc,axis,113.*sc,17.*sc,1.-hit/3.)
		# Short contact flash, then an elongated burst aligned with the incoming weapon.
		var flash:=maxf(0.,1.-hit/3.2)
		if flash>.0:
			layer.draw_circle(target,19.*sc*flash,Color(1.,.98,.75,.78*flash))
			scratch(layer,target,axis.angle()+PI*.5,41.*sc,6.5*sc,flash)
		for j in 9:
			var fan:=axis.rotated((float(j)-4.)*.19)
			var reach:=(1.-pow(1.-t,3.))*(51.+j%3*13.)*sc
			var head:=target+fan*reach
			layer.draw_line(head-fan*(10.+j%3*6.)*sc*(1.-t),head,Color(1.,.90,.52,.80*fade),maxf(.8,2.6*sc*(1.-t)),true)
		layer.draw_circle(target,(13.+26.*t)*sc,Color(1.,.73,.2,.26*fade))
		layer.draw_circle(target,(5.+12.*t)*sc,Color(1.,1.,.84,.80*maxf(0.,1.-hit/6.)))
		var ring:=PackedVector2Array()
		for k in 49:
			var theta:=TAU*k/48.
			ring.append(prey+Vector2(cos(theta),.36*sin(theta))*(8.+88.*(1.-pow(1.-t,3.)))*sc)
		layer.draw_polyline(ring,Color(1.,.84,.37,.72*fade),maxf(.7,3.*sc*fade),true)
		for j in 22:
			var ray:=Vector2.from_angle(j*2.39996)
			var pos:=target+ray*(5.+(28.+j%5*8.)*(1.-pow(1.-t,2.)))*sc+Vector2.DOWN*(17.*t*t)*sc
			var size:=(7.+j%4*3.)*sc*(1.-t)
			if size<.45*sc:continue
			var side:=ray.orthogonal()
			layer.draw_colored_polygon(PackedVector2Array([pos+ray*size,pos+side*size*.25,pos-ray*size*.65,pos-side*size*.25]),Color(1.,.87,.42,fade))
		sparks(layer,target,hit,4,sc,true)


static func crane_bird_position(t:float,origin:Vector2,prey:Vector2,sc:float)->Vector2:
	var target:=prey+Vector2(22.,-66.)*sc
	if t<=.54:
		var u:=pow(clampf(t/.54,0.,1.),1.55)
		return origin.bezier_interpolate(origin+Vector2(58.,-24.)*sc,target+Vector2(-44.,-48.)*sc,target,u)
	var u:=smoothstep(0.,1.,(t-.54)/.46)
	return target.bezier_interpolate(target+Vector2(76.,-70.)*sc,origin+Vector2(38.,-64.)*sc,origin,u)

static var headpiece_mesh:ArrayMesh
static func paint_flying_headpiece(layer:Node2D,alpha:float)->void:
	var cell:Array=Crane.SPIRIT_FRAMES[56]
	var tex:Texture2D=Crane.SPIRIT_PAGES[cell[0]]
	if headpiece_mesh==null:
		var vertices:=PackedVector3Array()
		var uv:=PackedVector2Array()
		var colors:=PackedColorArray()
		var indices:=PackedInt32Array()
		for y in 17:
			for x in 29:
				var p:=Vector2(30.+88.*float(x)/28.,2.+48.*float(y)/16.)
				var v:=p-Vector2(78,27)
				vertices.append(Vector3(v.x,v.y,0.))
				uv.append((Vector2(cell[1],cell[2])+p)/tex.get_size())
				colors.append(Color(1.,1.,1.,headpiece_mask(p)))
				if x<28 and y<16:
					var i:=y*29+x
					indices.append_array(PackedInt32Array([i,i+1,i+29,i+1,i+30,i+29]))
		var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_COLOR]=colors;arrays[Mesh.ARRAY_INDEX]=indices
		headpiece_mesh=ArrayMesh.new();headpiece_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	layer.draw_mesh(headpiece_mesh,tex,Transform2D.IDENTITY,Color(1.,.98,.86,alpha))

static func crane_bird_orbit(layer:Node2D,f:float,home:Vector2,prey:Vector2,sc:float)->void:
	if f<6. or f>72.:return
	var t:=clampf((f-6.)/66.,0.,1.)
	var cell:Array=Crane.SPIRIT_FRAMES[56]
	var size:=2.475*sc
	var origin:=home+Vector2(0.,-19.)*sc+(Vector2(cell[5],cell[6])+Vector2(78,27))*size
	var pos:=crane_bird_position(t,origin,prey,sc)
	var direction:=crane_bird_position(minf(1.,t+.012),origin,prey,sc)-crane_bird_position(maxf(0.,t-.012),origin,prey,sc)
	var fade:=smoothstep(0.,.06,t)*(1.-smoothstep(.90,1.,t))
	var face:=1. if direction.x>=0. else -1.
	var bank:=clampf(atan2(direction.y,absf(direction.x)),-.55,.55)*face
	var trail:=PackedVector2Array()
	for i in 15:
		trail.append(crane_bird_position(maxf(0.,t-float(14-i)*.0025),origin,prey,sc))
	ribbon(layer,trail,1.8*sc,Color(1.,.86,.48,.33*fade))
	layer.draw_set_transform(pos,bank,Vector2(face*size,size))
	paint_flying_headpiece(layer,fade)
	layer.draw_set_transform_matrix(Transform2D.IDENTITY)


const HYBRID := [preload("res://scripts/saebom_approved/hybrid_v6/pose0.png"),preload("res://scripts/saebom_approved/hybrid_v6/pose1.png"),preload("res://scripts/saebom_approved/hybrid_v6/pose2.png"),preload("res://scripts/saebom_approved/hybrid_v6/pose3.png")]
static func avatar_alpha(f:float)->float:
	if f>=55.:return 0.
	return smoothstep(1.,5.,f)
static func avatar(layer:Node2D,f:float,home:Vector2,prey:Vector2,height:float)->void:
	layer.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	layer.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var alpha:=avatar_alpha(f)
	if alpha<.005 or not present(f):return
	var feet:=path(f,home,prey)
	if f<55.:
		var index:=1 if f<7. else 2 if tick(f)%2==0 else 3
		var tex:Texture2D=HYBRID[index]
		var ratio:=height/475.
		var span:=tex.get_size()*ratio
		var leap:=0. if f<7. else sin(PI*clampf((f-START[tick(f)]-3.)/6.,0.,1.))*height*.055
		var box:=Rect2(feet-Vector2(span.x*.5,span.y+leap),span)
		if prey.x<home.x:box.position.x+=span.x;box.size.x=-span.x
		layer.draw_texture_rect(tex,box,false,Color(1.,.98,.93,alpha))
