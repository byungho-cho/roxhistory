extends "res://scripts/gahui28/skill18.gd"
func tick(delta):
	if s.active!="barrage" and t<0:return
	if s.active=="barrage":
		if t<0 or s.age<t:start.clear()
		t=s.age
		head=s.camera.unproject_position(s.rig.head())
		tip=s.camera.unproject_position(s.rig.staff_tip())
		if not start.has(0):
			aim=tip.lerp(s.camera.unproject_position(s._aim()),.81)+Vector2.UP*5
		for i in [0,1,2]:
			if s.water_launches.has(i):start[i]=s.water_launches[i]
	elif t>2.7 and t<3.46:t+=1.3*delta
	else:t=-1.
	queue_redraw()
func surf(i):
	var side=1-2*i
	if not start.has(i):return
	var u=t-[18.,27.][i]*1.3/30.
	if u>.47:return
	var f=clampf(1.+u/.2,0.,1.)
	var o=start[i]
	var h=side*44./maxf(1.,o.distance_to(aim))
	var travel=f+maxf(0.,u)*2.5
	if u<0.:
		var flash=1.-smoothstep(.0,.56,f)
		glow(o,52.,C,flash*.74)
		star(o,32.,flash)
	ribbon(i,o,aim,travel,h,18.)
	var prev=o.lerp(aim,f)+Vector2.UP*sin(f*PI)*(h+.033*sin(f*TAU))*o.distance_to(aim)
	if u<0:
		var r=17.+7.*smoothstep(0.,.6,f)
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
	if t<1.4:return
	if not start.has(4):start[4]=head+Vector2(98,-87)
	var center=start[4]
	var source=start.get(2,tip)
	var lift=smoothstep(1.4,1.87,t)
	var origin=source.lerp(center,lift)+Vector2(29.,-12.)*sin(PI*lift)
	var charge=.19+.81*smoothstep(1.4,2.33,t)
	if lift<1.:
		var last=tip
		for j in range(1,15):
			var frac=j/14.
			var next=tip.lerp(origin,frac)+Vector2(15.,6.)*sin(frac*PI)
			jetline(last,next,3.+6.*frac,.62*sin(PI*lift))
			last=next
	var d=origin.direction_to(aim)
	var n=d.orthogonal()
	var u=t-59.*1.3/30.
	if not start.has(3) and s.water_launches.has(2):start[3]=origin
	if start.has(3):origin=start[3]
	var travel=clampf((t-56.*1.3/30.)/.13,0.,1.) if start.has(3) else 0.
	if travel>0.:star(origin,80.,1.-travel)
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
			if t<1.82:continue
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
			if u<0:iceball(p,14.+37.*smoothstep(1.43,2.33,t)+7.*travel)
			if travel>0.:punch_fx(aim,origin,u*2.9 if u<0 else u)
			crush(aim,u)
			return
	