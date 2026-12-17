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
	init_water()
	tex=GradientTexture2D.new()
	tex.width=128
	tex.height=128
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(1,.5)
	tex.gradient=Gradient.new()
	tex.gradient.offsets=PackedFloat32Array([0.,.24,.52,1.])
	tex.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.69),Color(1,1,1,.21),Color(1,1,1,0)])
func tick(delta):
	if s.active!="barrage" and t<0:return
	if s.active=="barrage":
		if t<0 or s.age<t:start.clear()
		t=s.age
		head=s.camera.unproject_position(s.rig.head())
		tip=s.camera.unproject_position(s.rig.staff_tip())
		if not start.has(0):
			aim=tip.lerp(s.camera.unproject_position(s._aim()),.81)+Vector2.UP*5
		for i in [0,1]:
			if s.water_launches.has(i):start[i]=s.water_launches[i]
	elif t>2.7 and t<3.46:t+=1.3*delta
	else:t=-1.
	queue_redraw()
func col(c,a):return Color(c,clampf(a,0.,1.))
func haze(p,r,c,a):
	draw_texture_rect(tex,Rect2(p-r,r*2),false,col(c,a))
func glow(p,r,c,a):haze(p,Vector2.ONE*r,c,a)
func tri(a,b,c,tint):
	if absf((b-a).cross(c-a))>.16:
		draw_set_transform(a,0.)
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO,b-a,c-a]),tint)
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
# Keep the authored segment and facet order but submit connected geometry
# together. Flush before the next glow or any other canvas command.
var water_batch:=preload("res://scripts/combat_particle_batch.gd").new()
func ring(p,r,a,ratio):
	var prev=p+Vector2(r,0)
	for j in range(1,65):
		var q=p+Vector2.from_angle(j*TAU/64.)*Vector2(r,r*ratio)
		water_batch.ray(prev,q,col(C,.42*a),5.)
		water_batch.ray(prev,q,col(W,a*(.6+.4*cos(j*.53))),1.7)
		prev=q
	water_batch.flush(self,tex)
func jetline(p,q,w,a):
	if w<.08 or a<.002:return
	draw_line(p,q,col(B,.16*a),2.25*w,true)
	draw_line(p,q,col(B,.5*a),1.79*w,true)
	draw_line(p,q,col(C,.81*a),w,true)
	draw_line(p,q,col(W,a),.36*w,true)
func surf(i):
	var side=1-2*i
	var u=(t-.8-.4*i)
	if u<-.51 or u>.47:return
	var f=smoothstep(-.42,.0,u)
	var a=smoothstep(-.51,-.34,u)*(1.-smoothstep(0.,.25,u))
	var o=head+Vector2(16,38)
	var h=side*64./o.distance_to(aim)
	var travel=f+maxf(0.,u)*2.5
	ribbon(i,o,aim,travel,h,18.)
	var prev=o.lerp(aim,f)+Vector2.UP*sin(f*PI)*(h+.033*sin(f*TAU))*o.distance_to(aim)
	if u<0:
		var r=24.*smoothstep(-.46,-.29,u)
		glow(prev,r*1.55,C,.32)
		crystal(prev,r,side*(u+.45)*4.,1.,false)
	else:
		var k=1.-u/.47
		ring(aim+Vector2.DOWN*44.,96.*(1.-k*k),k,.37)
		glow(aim,68*k,C,k)
		glow(aim,34*k,W,pow(k,5.))
		for j in 18:
			var v=Vector2.from_angle(j*2.4+i)*Vector2(77,65)*(.52+fmod(j*.373,.57))
			v.y-=23.
			var q=aim+v*(1.-k*k)+Vector2.DOWN*68.*(1.-k)*(1.-k)
			if j%3==0:draw_line(q,q-v*.26*k,col(W,k),2.*k,true)
			crystal(q,(4.+fmod(j*2.73,7.))*k,v.angle()+u*8.,k,true)
func _draw():
	for l in layers:l.hide()
	if t<0:return
	surf(0)
	surf(1)
	if t>=1.26 and t<3.:R.Atlas.draw(self,R.Frames.SPIRIT_PAGES,R.Frames.SPIRIT_FRAMES,int(t*30),head)
	var charge=smoothstep(1.26,2.26,t)
	if charge<=0:return
	var origin=head+Vector2(82,-84)
	var d=origin.direction_to(aim)
	var n=d.orthogonal()
	var u=(t-2.57)
	var travel=smoothstep(2.32,2.57,t)
	var p=origin.lerp(aim,travel)
	var fade=1.-smoothstep(.0,.36,u)
	var a=charge*fade
	if travel>0 and u<.29:
		for j in 27:
			var x=j/26.
			var pos=origin.lerp(p,x)+n*sin(x*12.+t*7.)*9.
			haze(pos,Vector2(60,42)*(1.4-x*.7),C,.19*fade)
			star(pos+n*sin(j*4.8)*39.*(1.-x),6.*fade,fade)
	if a>0:
		glow(origin,106.*charge,B,.62*a)
		for j in 36:
			var z=fposmod(t*1.49+j*.193,1.)
			var v=Vector2.from_angle(j*2.4+z*1.7)
			var q=origin+v*Vector2(130,98)*(1.-z)
			draw_line(q,q+v.rotated(-.8)*17.*z,col(C,a*sin(z*PI)),2.,true)
			if j%4==0:star(q,8.*z,a)
		for side in [-1,1]:
			var prev=tip
			for j in 35:
				var f=j/34.
				var q=tip.lerp(origin,f)+Vector2(side*63.*sin(PI*f)*sin(t*3.+f*2.),-19.*sin(PI*f))
				draw_line(prev,q,col(C,.42*a),6.*sin(f*PI)+.3,true)
				draw_line(prev,q,col(W,.74*a),1.5,true)
				prev=q
		glow(origin,50.*charge,C,a)
		star(origin,44.*charge,a)
		if travel>0:ribbon(2,origin,aim,travel+maxf(0.,u)*2.35,.0,29.)
		if orb:
			if u<0:iceball(p,(51.+7.*travel)*charge)
			punch_fx(aim,origin,u)
			crush(aim,u)
			return
		var length=174.*charge
		var nose=p+d*(length*.49*(1.-travel))
		for j in 32:
			var f=j/31.
			var q=nose-d*f*(length+110.*travel)+n*sin(f*11.+t*7.)*13.*f
			glow(q,(23.+43.*f)*charge,C,.19*a*(1.-f))
			if j%2==0:draw_circle(q+n*sin(j*14.)*28.*f,2.4,col(W,a),true,-1,true)
		if u<0:
			for side in [-1,1]:
				ice(nose-d*length*.38+n*side*18.*charge,d.rotated(-side*.17),length*.62,7.*charge,a)
			ice(nose,d,length,26.*charge,a)
			star(nose,21.*charge,a)
			for j in 2:
				var prev=nose
				for m in range(1,34):
					var f=m/33.
					var q=nose-d*length*1.29*f+n*sin(f*7.+t*9.+PI*j)*27.*sin(f*PI)*charge
					draw_line(prev,q,col(C,.54*a),6.*sin(f*PI),true)
					draw_line(prev,q,col(W,a),1.6,true)
					prev=q
	punch_fx(aim,origin,u)
	if orb:crush(aim,u)
	else:burst(aim,u/.76,true)
func burst(p,u,big):
	if u<0 or u>=1:return
	var k=1.-u
	var size=1.35 if big else .56
	var f=1.-k*k*k
	haze(p+Vector2.DOWN*38,Vector2(175,55)*size,B,k*.62)
	ring(p+Vector2.DOWN*38,155.*size*f,k,.32)
	glow(p,167*size*k,C,.8*k)
	for j in (48 if big else 16):
		var d=Vector2.from_angle(j*2.4+.32)
		var v=d*(48.+fmod(79.16*j,98.))
		v.y=v.y*.81-47.
		var q=p+(v*(1.-k*k)+Vector2.DOWN*111.*u*u)*size
		var r=22.+15.*sin(j*3.7)
		haze(q,Vector2(r*1.32,r)*size,C,.28*k)
		if j%3==0:
			ice(q,d.rotated(u*3.),(25.+j*.7)*size*k,7.*size*k,k)
		else:
			draw_line(q,q-v*.20*size*k,col(C,k),3.8*size*k,true)
			draw_circle(q,2.6*size*k,col(W,k),true,-1,true)
		if j%5==0:star(q,11*size*k,k)
	if big:
		for j in 9:
			var d=Vector2.from_angle(-2.93+j*.34)
			var q=p+Vector2(0,38)
			var l=(133.+62.*cos(j*4.7))*f
			ice(q+d*l,d,l*(1.-smoothstep(.22,.83,u)),l*.16*k,k)
		haze(p,Vector2(175,20)*k,W,k*k)
		ring(p,116.*f,k*k,1.)
	glow(p,72*size*k,W,k*k)
func punch_fx(pt,from,u):
	if u<-.31 or u>.75:return
	var dir=from.direction_to(pt)
	var n=dir.orthogonal()
	if u<.03:
		var f=smoothstep(-.31,-.035,u)
		var k=sin(f*PI)
		for j in 24:
			var o=from+n*sin(j*4.6)*53.
			var end=o.lerp(pt,f)
			draw_line(o.lerp(end,.23),end,col(C,k*.42),2.7,true)
			draw_line(o.lerp(end,.54),end,col(W,k*.7),1.,true)
		haze(from,Vector2(86,110)*k,C,.57*k)
		star(from,73*k,k)
	if u<0:return
	var k=1.-u/.75
	var f=1.-pow(k,4)
	var flash=pow(k,8)
	haze(pt,Vector2(240,128)*k,B,.73*k)
	haze(pt,Vector2(308,46),W,flash*.89)
	for j in 27:
		var v=Vector2.from_angle(j*2.4)*Vector2(195,134)
		var pos=pt+v*f*(.71+.29*cos(j*3.1))
		var vv=v.normalized()
		tri(pos,pt+v*f*.31+vv.orthogonal()*6*k,pt+v*f*.31-vv.orthogonal()*6*k,col(C,k*k*.78))
		draw_line(pos,pos-v*k*.32,col(W,k),2.4*k,true)
		star(pos,13*k,k)
	ring(pt+Vector2.DOWN*47.,205.*f,k*k,.29)

const orb=true
var layers=[]
var faces=[]
func init_water():
	var source=preload("res://assets/characters/gahui28/silk.gdshader").code
	for glow_pass in [false,true]:
		var sh=Shader.new()
		sh.code=source.replace("shader_type canvas_item;","shader_type canvas_item; render_mode blend_add;") if glow_pass else source
		for j in 3:
			var rect=ColorRect.new()
			rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
			rect.material=ShaderMaterial.new()
			rect.material.shader=sh
			rect.material.set_shader_parameter("bloom",glow_pass)
			add_child(rect)
			rect.show_behind_parent=true
			rect.hide()
			layers.append(rect)
	for j in 5:
		var a=TAU*j/5.
		var b=TAU*(j+1)/5.
		var v=Vector3(cos(a)*.8944,-.4472,sin(a)*.8944)
		var w=Vector3(cos(b)*.8944,-.4472,sin(b)*.8944)
		var x=Vector3(cos(a+PI/5)*.8944,.4472,sin(a+PI/5)*.8944)
		var y=Vector3(cos(b+PI/5)*.8944,.4472,sin(b+PI/5)*.8944)
		facet(Vector3.DOWN,v,w)
		facet(v,w,x)
		facet(x,y,w)
		facet(Vector3.UP,x,y)
func facet(a,b,c):
	var x=(a+b).normalized()
	var y=(b+c).normalized()
	var z=(a+c).normalized()
	faces.append_array([[a,x,z],[x,b,y],[y,c,z],[x,y,z]])
func iceball(pos,r):
	if r<1:return
	var rot=Basis(Vector3.FORWARD,t*.95)*Basis(Vector3.UP,t*3.)*Basis(Vector3.RIGHT,.4)
	glow(pos,2.*r,C,.67)
	draw_circle(pos,r*.94,B,true,-1,true)
	for face in faces:
		var norm=rot*(face[0]+face[1]+face[2]).normalized()
		if norm.z<0:continue
		var pts=PackedVector2Array()
		for v in face:
			var q=rot*v
			pts.append(pos+Vector2(q.x,q.y)*r)
		var l=norm.dot(Vector3(-.54,-.74,.4))
		var g=clampf(.3+.47*l+.18*sin(norm.x*15.+norm.y*7.+t*6.),0.,1.)
		var color=D.lerp(B,g*1.6).lerp(C,g*g).lerp(W,smoothstep(.6,.95,g))
		color=color.lerp(Color("83eeff"),.68*pow(1.-norm.z,2.))
		tri(pts[0],pts[1],pts[2],color)
		draw_line(pts[0],pts[1],col(W,.18+.65*g),1.35,true)
	draw_arc(pos,r*.97,.0,TAU,40,col(C,.87),2.,true)
	star(pos-Vector2(.44,.61)*r,r*.49,.94)
	for j in 3:
		var prev=pos
		for i in 38:
			var ang=i*.074+t*3.6+j*TAU/3.
			var q=pos+Vector2(cos(ang)*1.39,sin(ang)*.42).rotated(-.42)*r
			if i>0 and (sin(ang)>.0 or pos.distance_to(q)>r):
				var k=sin(i*PI/38.)
				jetline(prev,q,3.9*k,.89*k)
			prev=q
func ribbon(index,o,e,phase,h,w):
	for j in [index,index+3]:
		var rect=layers[j]
		var span=o.distance_to(e)
		rect.size=Vector2(1.4,1.)*span
		rect.rotation=(e-o).angle()
		rect.position=o-Vector2(.2,.5).rotated(rect.rotation)*span
		for key in ["t","bend","radius","up"]:
			rect.material.set_shader_parameter(key,{"t":phase,"bend":h,"radius":w/span,"up":Vector2.UP.rotated(-rect.rotation)}[key])
		rect.show()
	for i in 29:
		var x=phase-fmod(i*.127,.65)
		if x<0. or x>1.:continue
		var q=o.lerp(e,x)+Vector2.UP*sin(PI*x)*(h+.033*sin(x*TAU))*o.distance_to(e)
		q+=Vector2.from_angle(2.4*i)*w*(.63+fmod(i*.32,1.16))
		draw_circle(q,1.2+sin(i)*.74,col(W,.85*(1.-smoothstep(1.,1.51,phase))),true,-1,true)
func crush(pt,u):
	if u<0 or u>.78:return
	var k=1.-u/.78
	var f=1.-k*k*k
	haze(pt,Vector2(215,188)*k,B,k*.84)
	haze(pt+Vector2.DOWN*42.,Vector2(214,60),Color("83eeff"),k*.45)
	ring(pt+Vector2.DOWN*42.,198.*f,k,.32)
	for j in 44:
		var v=Vector2.from_angle(j*2.4)*Vector2(154,137)*(.56+.41*sin(j*3.45))
		v.y-=61.
		var q=pt+v*(1.-k*k)+Vector2.DOWN*149.*u*u
		var r=k*(17.+11.*sin(j*4.8))
		var d=Vector2.from_angle(j*1.4+u*7.)
		var n=d.orthogonal()
		glow(q,r*2.,C,.43*k)
		tri(q+d*r,q-n*r*.55,q-d*r*.73,col(B,k))
		tri(q+d*r,q+n*r*.52,q-d*r*.73,col(Color("83eeff"),k))
		draw_line(q+d*r,q-d*r*.73,col(W,k),1.8*k,true)
		if j%5==0:star(q,11.*k,k)
	for j in 56:
		var v=Vector2.from_angle(j*2.4)*Vector2(172,124)
		var q=pt+v*f*(.81+.24*cos(j*4.))-Vector2.DOWN*57.*sin(u*4.)
		draw_line(q,q-v*.14*k,col(C,k),3.*k,true)
		draw_circle(q,2.4*k,col(W,k),true,-1,true)
	ring(pt,153.*f,k*k,1.)
	glow(pt,95.*k,W,k*k)

func crystal(p,r,spin,alpha,shard):
	if r<.72:return
	draw_set_transform(p,spin,Vector2(1.5,.67) if shard else Vector2(1.08,1.))
	var corners=5 if shard else 9
	var center=Vector2(-.31,-.16)*r
	var colors=[Color("1475ac"),Color("6ee0ff"),Color("cbfaff"),Color("2882c6"),Color("8ae4fe"),Color("2380b8"),Color("dbffff"),Color("4fcdff"),Color("0277b9")]
	for i in corners:
		var a=Vector2.from_angle(TAU*i/corners)*r
		var b=Vector2.from_angle(TAU*(i+1)/corners)*r
		var ridge=(a+b)*(.29+.08*sin(i*2.5))
		water_batch.shard(center,a,ridge,col(colors[i],alpha*.94))
		water_batch.shard(center,ridge,b,col(colors[(i+3)%9],alpha*.9))
		water_batch.shard(a,b,ridge,col(colors[(i+5)%9],alpha))
		water_batch.ray(a,b,col(W,alpha*.84),maxf(.5,r*.085))
		if i%4==0:water_batch.ray(center,b,col(W,alpha*.82),maxf(.36,r*.052))
	water_batch.flush(self,tex)
	draw_set_transform(Vector2.ZERO,0.)
