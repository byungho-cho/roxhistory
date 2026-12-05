extends Node2D
var born:=Vector2.ZERO
var target:=Vector2.ZERO
var pos:=Vector2.ZERO
var travel:=-1.0
var impact:=-1.0
var soft:GradientTexture2D
var normal:=Vector2.RIGHT

func _init():
	var g=Gradient.new()
	g.offsets=PackedFloat32Array([0.,.18,.55,1.])
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.78),Color(1,1,1,.28),Color(1,1,1,0.)])
	soft=GradientTexture2D.new()
	soft.gradient=g
	soft.fill=GradientTexture2D.FILL_RADIAL
	soft.fill_from=Vector2(.5,.5)
	soft.fill_to=Vector2(1.,.5)
	soft.width=64
	soft.height=64

var show_approved_projectile := false

# A tapered piece of the same blue edge detaches and reaches the contact point.
func draw_wave() -> void:
	var forward := normal.normalized()
	var across := forward.orthogonal()
	var size := lerpf(.78,1.0,travel)
	var tint := lerpf(.68,1.0,travel)
	for layer in 3:
		var strip := PackedVector2Array()
		var inner := PackedVector2Array()
		var colors := PackedColorArray()
		var inner_colors := PackedColorArray()
		var half_width: float = [11.0,6.5,2.3][layer]
		var color: Color = [Color(.08,.50,1,.22),Color(.12,.76,1,.71),Color(.78,.98,1,.91)][layer]
		for i in 23:
			var u := float(i+1)/24.0
			var v := 2.0*u-1.0
			var envelope := pow(sin(PI*u),.82)
			var middle := pos + (across*(v*33.0) + forward*(4.0-22.0*v*v+6.0*v))*size
			var radius := forward*(half_width*envelope*size)
			strip.append(middle+radius)
			inner.append(middle-radius)
			var c := color
			c.a *= envelope*tint
			colors.append(c)
			inner_colors.append(c)
		inner.reverse()
		inner_colors.reverse()
		strip.append_array(inner)
		colors.append_array(inner_colors)
		draw_polygon(strip,colors)

func _draw():
	if show_approved_projectile and travel >= 0.0: draw_wave()
	if impact<0. or impact>=.31:return
	var t:=impact/.31
	var fwd:=normal.normalized()
	var side:=fwd.orthogonal()
	var glow:=Vector2(48.,37.)*(.73+.37*sin(PI*t))
	draw_texture_rect(soft,Rect2(target-glow*.5,glow),false,Color(.16,.70,.99,.69*(1.-t)*(1.-t)))
	for i in 6:
		var angle:float=[-.94,.58,-.42,1.16,-2.27,2.51][i]
		var v:=fwd.rotated(angle)
		var p:=target+v*(3.+(21.+float(i%3)*5.)*(1.-pow(1.-t,2.2)))
		var thick:float=(1.45+float(i%2)*.45)*(1.-t)
		var span:float=(5.5+float(i%3)*1.8)*(1.-t)
		var perp:=v.orthogonal()*thick
		draw_colored_polygon(PackedVector2Array([p+v*span,p+perp,p-v*span*1.6,p-perp]),Color(.56,.91,1.,.92*(1.-t)))
	if t<.48:
		var a:float=1.-t/.48
		var axis:=(side*.81+fwd*.38).normalized()
		var rim:=axis.orthogonal()*1.9*a
		draw_colored_polygon(PackedVector2Array([target+axis*15.*a,target+rim,target-axis*11.*a,target-rim]),Color(.90,.99,1.,a))