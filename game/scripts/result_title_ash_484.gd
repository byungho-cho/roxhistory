extends Node2D
## Brief edge-only ash from the approved SVG. No changes to its opaque strokes.
var source:Texture2D
var points:=PackedVector2Array()
var age:=0.0
func _ready()->void:
	var image:=source.get_image()
	if image.is_compressed():image.decompress()
	for y in range(2,image.get_height()-2,3):
		for x in range(2,image.get_width()-2,3):
			if image.get_pixel(x,y).a<.55:continue
			var edge:=minf(minf(image.get_pixel(x-2,y).a,image.get_pixel(x+2,y).a),minf(image.get_pixel(x,y-2).a,image.get_pixel(x,y+2).a))
			if edge<.15 and (x*13+y*7)%5==0:points.append(Vector2(x,y))
	set_process(false)
func sample(seconds:float,still:bool)->void:
	age=seconds
	visible=not still and age>.22 and age<1.12
	if visible:queue_redraw()
func _draw()->void:
	var t:=clampf((age-.22)/.90,0.,1.)
	for i in points.size():
		var delay:=float(i%7)*.025
		var phase:=clampf((t-delay)/(1.-delay),0.,1.)
		var offset:=Vector2(sin(float(i)*7.17)*13.,-6.-float(i%5)*2.8)*phase
		var alpha:=sin(phase*PI)*.65
		draw_circle(points[i]+offset,.6+float(i%3)*.35,Color(.70,.71,.70,alpha))
