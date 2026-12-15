extends "res://scripts/gahui_approved/res073_basic.gd"
var pick=-1
const PATTERNS=[[[.25,.35,.14,.042],[.49,.36,-.10,.041]],[[.33,.27,.062,.072]],[[.14,.46,.20,.046],[.53,.28,.026,.056]]]
var bag=[]
var rng=RandomNumberGenerator.new()
var starts={}
var ends={}
const SOUNDS = [
	[preload("res://scripts/retouch170/cast0.wav"), preload("res://scripts/retouch170/break0.wav")],
	[preload("res://scripts/retouch170/cast1.wav"), preload("res://scripts/retouch170/break1.wav")],
	[preload("res://scripts/retouch170/cast2.wav"), preload("res://scripts/retouch170/break2.wav")],
	[preload("res://scripts/retouch170/cast3.wav"), preload("res://scripts/retouch170/break3.wav")],
	[preload("res://scripts/retouch170/cast4.wav"), preload("res://scripts/retouch170/break4.wav")],
]
const FIRST = [0,2,3]
var previous=-1.
var voices=[]
var detached:=-1.
var released:=0
func detach(t:float):
	detached=t
	released=0
	for shot in PATTERNS[pick]:
		if t>=shot[0]:released+=1
func carry(dt:float):
	if detached<0.:return
	detached+=dt
	elapsed=detached
	for j in released:
		var shot=PATTERNS[pick][j]
		var contact=shot[0]+shot[1]
		if previous<contact and elapsed>=contact:voices[(FIRST[pick]+j)*2+1].play()
	previous=elapsed
	queue_redraw()
	if detached>1.3:detached=-1.
func begin():
	detached=-1.
	if bag.is_empty():
		bag=range(PATTERNS.size())
		for j in range(bag.size()-1,0,-1):
			var k=rng.randi_range(0,j)
			var tmp=bag[j]
			bag[j]=bag[k]
			bag[k]=tmp
		if bag.back()==pick:bag.push_front(bag.pop_back())
	pick=bag.pop_back()
	starts.clear()
	ends.clear()
	previous=-1.
func advance(t):
	for i in PATTERNS[pick].size():
		var shot=PATTERNS[pick][i]
		var index=FIRST[pick]+i
		for part in 2:
			var at=shot[0]+shot[1]*part
			if previous<at-.000001 and t>=at-.000001:
				voices[index*2+part].play()
	previous=t
func ground(t):
	var delay=PATTERNS[pick][0][0]
	if t>delay and host.target.is_finite():
		var v=(host.target-host.position)/host.scale
		place(pool,v*.13,v*.94,t-delay,pick*2.,.1)
	else:pool.hide()
func path(o,e,p,h):
	return o.lerp(e,p)+Vector2.UP*sin(PI*p)*(h+sin(p*TAU)*.033)*o.distance_to(e)
func jet(idx,start,travel,h,w):
	var t=elapsed-start
	if t<0 or t>travel+.39:return
	if not starts.has(idx):
		starts[idx]=tip
		ends[idx]=tip.lerp(target,.81)+Vector2.UP*5
	var o=starts[idx]
	var e=ends[idx]
	var head=minf(1.,t/travel)
	var s=6.+o.distance_to(e)*w*.64
	var age=(t-travel)/.44
	var frozen=true
	water_tail(o,e,t/travel,h,s,idx)
	if age<0:
		var center=path(o,e,head,h)
		var dir=(path(o,e,head+.01,h)-center).angle()
		var rr=s*smoothstep(.0,.22,head)
		crystal(center,rr*1.77*.8,t*3.5,1.,false)

	else:
		var k=1.-age
		if frozen:
			draw_circle(e,1.7*s*k,ink(FOAM,pow(k,8)*.81),true,-1,true)
			for j in 19:
				var v=Vector2.from_angle(j*2.4+idx)*s*(2.+fmod(j*2.47,3.9))
				v.y-=s*1.8
				var pos=e+v*(1.-k*k)+Vector2.DOWN*age*age*s*6.5
				var radius=s*(.22+fmod(j*.36,.68))*pow(k,.68)
				if j%3==0:draw_line(pos,pos-v*.27*k,ink(FOAM,k*.72),k*2,true)
				crystal(pos,radius,v.angle()+age*6.,k,true)
			return
func bead(p,r,a):
	if r<.35:return
	draw_circle(p,r,ink(Color("0576ac"),a*.86),true,-1,true)
	draw_circle(p+Vector2.DOWN*r*.21,r*.72,ink(AQUA,a),true,-1,true)
	draw_circle(p-Vector2(.26,.39)*r,r*.36,ink(FOAM,a),true,-1,true)
func _draw():
	for strip in strips:strip.hide()
	if pick<0:return
	if elapsed<.34:
		crystal(tip,7.2*sin(PI*elapsed/.34),elapsed*4.,.95,false)
	for idx in (released if detached>=0. else PATTERNS[pick].size()):
		var shot=PATTERNS[pick][idx]
		jet(idx,shot[0],shot[1],shot[2],shot[3])
var water_shader=Shader.new()
var strips=[]
var pool
var host
func plane(parent,ground):
	var rect=ColorRect.new()
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	rect.material=ShaderMaterial.new()
	rect.material.shader=water_shader
	rect.material.set_shader_parameter("ground",ground)
	rect.hide()
	return rect
func setup(pv):
	host=pv
	for pair in SOUNDS:
		for sound in pair:
			var voice=AudioStreamPlayer.new()
			voice.bus=&"Combat"
			voice.stream=sound
			add_child(voice)
			voices.append(voice)
	water_shader.code=preload("res://assets/characters/gahui28/silk.gdshader").code
	pool=plane(pv,true)
	pv.move_child(pool,0)
	var light=Shader.new()
	light.code=water_shader.code.replace("shader_type canvas_item;","shader_type canvas_item; render_mode blend_add;")
	for j in 4:
		var rect=plane(self,false)
		rect.show_behind_parent=true
		if j>=2:
			rect.material.shader=light
			rect.material.set_shader_parameter("bloom",true)
		strips.append(rect)
func place(rect,o,e,t,h,w):
	var length=o.distance_to(e)
	rect.size=Vector2(length*1.4,length)
	rect.rotation=(e-o).angle()
	rect.position=o-Vector2(.2,.5).rotated(rect.rotation)*length
	rect.material.set_shader_parameter("t",t)
	rect.material.set_shader_parameter("bend",h)
	rect.material.set_shader_parameter("radius",w)
	rect.show()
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
		draw_colored_polygon(PackedVector2Array([center,a,ridge]),ink(colors[i],alpha*.94))
		draw_colored_polygon(PackedVector2Array([center,ridge,b]),ink(colors[(i+3)%9],alpha*.9))
		draw_colored_polygon(PackedVector2Array([a,b,ridge]),ink(colors[(i+5)%9],alpha))
		draw_line(a,b,ink(FOAM,alpha*.84),maxf(.5,r*.085),true)
		if i%4==0:draw_line(center,b,ink(FOAM,alpha*.82),maxf(.36,r*.052),true)
	draw_set_transform(Vector2.ZERO,0.)
func water_tail(o,e,phase,h,s,idx):
	if phase>1.56:return
	for j in [idx,idx+2]:
		var rect=strips[j]
		place(rect,o,e,phase,h,s*.97/o.distance_to(e))
		rect.material.set_shader_parameter("up",Vector2.UP.rotated(-rect.rotation))
	var k=1.-smoothstep(1.,1.45,phase)
	for j in 22:
		var lag=.09+fmod(j*.153,.56)
		var x=phase-lag
		if x<.02 or x>.99:continue
		var q=path(o,e,x,h)
		var tangent=path(o,e,x-.002,h).direction_to(path(o,e,x+.002,h))
		q+=tangent.orthogonal()*s*(sin(j*2.38+idx)*1.45+lag*.6)*(lag+.47)
		q.y+=lag*lag*s
		var r=s*(.06+fmod(j*.063,.127))
		var a=k*(1.-smoothstep(.36,.72,lag))
		if j%3==0:draw_line(q-tangent*r*3.,q,ink(AQUA,a),r*1.25,true)
		bead(q,r,a)
