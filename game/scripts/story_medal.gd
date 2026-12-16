extends Control
var overview:=false
static func attach(button:Control,map:bool)->void:
	var disc:=preload("res://scripts/story_medal.gd").new()
	disc.overview=map
	disc.mouse_filter=MOUSE_FILTER_IGNORE
	disc.size=button.size
	button.add_child(disc)
func _draw()->void:
	paint(self,size*.5,33. if overview else 29.,overview)
static func paint(c:Control,p:Vector2,r:float,map:=false)->void:
	var scale_factor:=r/32.
	c.draw_set_transform(p,0.,Vector2.ONE*scale_factor)
	for i in 5:c.draw_circle(Vector2(0,3),36.-i,Color(.07,.033,.015,.12),true,-1,true)
	for pair in [[32,"392012"],[30.5,"c68432"],[28,"ffe6a2"],[26.7,"6e3d19"],[25.,"301d17"],[23.6,"54311e"]]:
		c.draw_circle(Vector2.ZERO,pair[0],Color(pair[1]),true,-1,true)
	c.draw_arc(Vector2.ZERO,29.1,3.39,5.35,40,Color("fff3bd"),2.5,true)
	c.draw_arc(Vector2.ZERO,29.1,.31,1.9,35,Color("995219"),2.,true)
	c.draw_arc(Vector2.ZERO,24.,.24,2.90,36,Color("a4632d"),1.25,true)
	for i in 14:
		c.draw_circle(Vector2(0,-6),21.-i,Color(1.,.68,.28,.026),true,-1,true)
	for layer in 2:
		var off:=Vector2(0,2 if layer==0 else 0)
		var col:=Color("23130c") if layer==0 else Color("ffebae")
		if map:
			for a in [-1.,1.]:
				for b in [-1.,1.]:
					var v:=Vector2(a,b)
					var tip:=v*13.+off
					for t in [Vector2(9,0),Vector2(0,9),Vector2(8,8)]:stroke(c,tip,tip-t*v,col,3.4)

		else:
			for a in [-1.,1.]:
				var d:=Vector2(10.6,10.6*a)
				stroke(c,-d+off,d+off,col,4.6)
	c.draw_set_transform(Vector2.ZERO)
static func stroke(c:Control,a:Vector2,b:Vector2,t:Color,w:float)->void:
	c.draw_line(a,b,t,w,true)
	for pt in [a,b]:c.draw_circle(pt,w*.5,t,true,-1,true)
