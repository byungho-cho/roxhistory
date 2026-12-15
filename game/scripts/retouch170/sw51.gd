extends "res://scripts/gahui28/suwol18.gd"
var portrait51:Node2D
var center51:Vector2
var zoom51:float
func setup(src):
	super.setup(src)
	portrait51=Node2D.new()
	add_child(portrait51)
	portrait51.draw.connect(draw51)
	var sh=Shader.new()
	sh.code=preload("res://assets/characters/gahui28/dew.gdshader").code.replace("void fragment(){COLOR=dissolve(COLOR,pos,0.);}","""
	uniform float phase51;
	void fragment(){
		vec4 c=COLOR;
		float radial=length((pos+vec2(9.,91.))/vec2(114.,136.));
		float d=max(1.-smoothstep(.12,.89,phase51),smoothstep(3.22,4.48,phase51));
		float threshold=0.33*n(pos/15.)+0.13*n(pos/4.)+0.54*(1.-clamp(radial,0.,1.));
		float m=smoothstep(-.095,.095,threshold-mix(-.11,1.11,d));
		c.rgb=mix(c.rgb,vec3(.6,1.,.98),.65*4.*m*(1.-m));
		COLOR=vec4(c.rgb,c.a*m);
	}""")
	portrait51.material=ShaderMaterial.new()
	portrait51.material.shader=sh
func draw51():
	if t>=0 and t<4.7:R.Atlas.draw(portrait51,R.Frames.SKY_SPIRIT_PAGES,R.Frames.SKY_SPIRIT_FRAMES,int(t*30.),center51+Vector2(10.,94.)*zoom51,zoom51)
func tick(delta):
	super.tick(delta)
	portrait51.visible=t>=0 and t<4.7
	if portrait51.visible:
		portrait51.material.set_shader_parameter("phase51",t)
		portrait51.queue_redraw()
func veil51(focus,scale51):
	center51=focus
	zoom51=scale51
	var flash=exp(-absf(t-1.08)*6.)
	var mist=smoothstep(.06,.58,t)*(1.-smoothstep(.6,1.48,t))
	var leave51=smoothstep(3.05,3.91,t)*(1.-smoothstep(4.02,4.99,t))
	for i in 13:
		var x=sin(i*3.844+t*.65)*98.
		var y=91.-fposmod(i*31.+t*88.,173.)
		haze(focus+Vector2(x,y),Vector2(55.,30.),GREEN,.16*(mist+leave51))
	glow(focus,192.,GREEN,flash*.51)
	if t>1.02 and t<1.72:
		var f=(t-1.02)/.70
		ring(focus,83.+79.*f,(1.-f)*.77,.88)
	if t>3.2 and t<5.1:
		for i in 42:
			var v=clampf((t-3.2-fmod(i*.237,1.04))/.85,0.,1.)
			var p=focus+Vector2.from_angle(i*2.4)*(104.-fmod(i*7.7,85.)+v*44.)+Vector2(13.*sin(v*4.+i),-56.*v)
			var a=sin(PI*v)*leave51
			if a<.01:continue
			glow(p,10.,C,a*.68)
			draw_circle(p,2.6*a,col(W,a),true,-1,true)
	if t<1.05 or t>2.35:return
	for dest in friends:
		var phase=(t-1.05)/.67
		for j in 18:
			var f=phase-j*.024
			if f<0 or f>1.:continue
			var p=focus.lerp(dest,f)+Vector2(36.*sin(PI*f)*sign(dest.x-focus.x),-73.*sin(PI*f))
			var a=pow(1.-j/18.,1.7)
			glow(p,23.*a,GREEN,.49*a)
			draw_circle(p,4.*a,col(W,.86*a),true,-1,true)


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
	veil51(focus,.78+.36*lift-.075*crowd)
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
