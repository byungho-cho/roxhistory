extends RefCounted
# Tiny visual receipt. Credit is already durable; only the HUD interpolation waits.
const TRAVEL := .54
const ARRIVAL := .62
const END := 1.22
var time := 0.
var key: String
var source: Vector2
var value: int
var quiet: bool
var font := FigmaArt.BODY

func _init(kind:String, location:Vector2, amount:int, reduced:bool)->void:
	key=kind
	source=location
	value=amount
	quiet=reduced

func point(t:float,goal:Vector2,chip:int)->Vector2:
	var s:=clampf(t,0.,1.)
	var f:=s*s*(2.55-1.55*s)
	var offset:=Vector2(-63.+chip*23.,-69.-chip*16.)
	if goal.x>source.x:offset.x*=-1.
	return source.lerp(goal,f)+offset*sin(f*PI)

func glint(c:Control,p:Vector2,r:float,k:float)->void:
	if r<.2:return
	c.draw_circle(p,r*1.45,Color(1,.73,.14,.16*k))
	var pts:=PackedVector2Array()
	for i in 8:
		var v:=Vector2.from_angle(i*PI*.25)*Vector2(.76,1.)
		pts.append(v*(1. if i%2==0 else .28))
	# Triangulate the star in unit coordinates even at subpixel sizes.
	c.draw_set_transform(p,0.0,Vector2.ONE*r)
	c.draw_colored_polygon(pts,Color(1,.97,.7,k))
	c.draw_set_transform(Vector2.ZERO)

func display(c:Control,goal:Vector2,tex:Texture2D)->void:
	if quiet:return
	for i in range(2,-1,-1):
		var t:float=(time-.076-.068*i)/TRAVEL
		if t<-.14 or t>1.25:continue
		var pos:=point(t,goal,i)
		for j in 15:
			var progress:=t-.012*j
			if progress<0. or progress>1.:continue
			var a:=point(progress,goal,i)
			var b:=point(maxf(0.,progress-.012),goal,i)
			var q:float=(1.-j/15.)*sin(progress*PI)
			c.draw_line(a,b,Color(1.,.7,.08,.22*q),11.*q+1.,true)
			c.draw_line(a,b,Color(1.,.94,.55,q),3.*q+.3,true)
			if j%4==1:glint(c,a+Vector2.from_angle(4.*j+i+t*2.)*9.,3.6*q,q)
		if t>1. or (i>0 and t<0.):continue
		var s:=1. if i==0 else smoothstep(.0,.24,t)
		var r:float=(19.-4.*i)*s*(1.+.18*sin(t*TAU))*(1.-.47*smoothstep(.73,1.,t))
		c.draw_circle(pos,r*1.14,Color(1.,.62,.02,.27))
		c.draw_set_transform(pos,.13*sin(t*TAU))
		c.draw_texture_rect(tex,Rect2(-Vector2.ONE*r,Vector2.ONE*r*2.),false)
		c.draw_set_transform(Vector2.ZERO)
	var k:=clampf((time-ARRIVAL)/.59,0.,1.)
	if k<=0.:return
	var p:=1.-pow(1.-k,3.)
	c.draw_arc(goal,13.+p*19.,0.,TAU,56,Color(1.,.9,.48,1.-p),2.,true)
	for i in 10:glint(c,goal+Vector2.from_angle(.62832*i)*lerpf(9.,29.+6.*sin(i),p),4.6*sin(PI*k),1.-k)
	var msg:="+"+str(value)
	var opacity:=smoothstep(.0,.12,k)*(1.-smoothstep(.62,1.,k))
	var w:=font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
	var at:=(goal+Vector2(6.-w*.5,56.-p*13.)).round()
	c.draw_string_outline(font,at,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,19,5,Color(.20,.11,.01,.84*opacity))
	c.draw_string(font,at,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color(1.,.94,.55,opacity))
