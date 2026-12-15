extends "res://scripts/gahui28/basic_types.gd"
func halo51(p,r,a):
	for i in range(7,0,-1):
		draw_circle(p,r*i/7.,ink(AQUA,a*(8-i)/29.),true,-1,true)
func jet(idx,start,travel,h,w):
	var u=elapsed-start
	if u<-.11 or u>travel+.54:return
	if u<0.:
		var power=smoothstep(-.11,0.,u)
		halo51(tip,34.,power*.52)
		bead(tip,7.*power,power)
		return
	if not starts.has(idx):
		starts[idx]=tip
		ends[idx]=tip.lerp(target,.81)+Vector2.UP*5
	var o=starts[idx]
	var e=ends[idx]
	var head=minf(1.,u/travel)
	var size=6.+o.distance_to(e)*w*.64
	var time=u-travel
	water_tail(o,e,u/travel,h,size,idx)
	halo51(o,32.,.48*(1.-smoothstep(0.,.13,u)))
	if time<0.:
		var center=path(o,e,head,h)
		halo51(center,2.35*size,.47)
		crystal(center,size*1.42*(.52+.48*smoothstep(0.,.22,head)),u*3.5,1.,false)
		return
	var flash=exp(-time*14.)
	halo51(e,size*3.25,.77*exp(-time*6.7))
	draw_circle(e,size*1.45*flash,ink(FOAM,flash*.86),true,-1,true)
	for j in 17:
		var life=.24+fmod(j*.137,.28)
		var k=clampf(time/life,0.,1.)
		if k>=1.:continue
		var v=Vector2.from_angle(j*2.4+idx)*size*(2.+fmod(j*2.47,3.9))
		v.y-=size*1.72
		var pos=e+v*(1.-pow(1.-k,2.6))+Vector2.DOWN*time*time*size*27.
		var alpha=1.-smoothstep(.12,1.,k)
		var rad=size*(.23+fmod(j*.36,.57))*sqrt(alpha)
		if j%3==0:
			halo51(pos,rad*2.,.4*alpha)
			bead(pos,rad*.68,alpha)
		else:crystal(pos,rad,v.angle()+k*5.,alpha,true)

