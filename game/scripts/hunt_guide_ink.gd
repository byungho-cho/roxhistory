extends Control
## Shared illustration and typography for hunt help only. No input handling.
const PAPER:=Color("fff7e4")
const GOLD:=Color("f3d39a")
const PALE:=Color("bcd0ec")
const ICE:=Color("8de0ff")
const SERIF=preload("res://assets/ui/hunt-prep-02e/NotoSerifKR-Bold.ttf")
static var fonts:Dictionary={}
static var shadows:Dictionary={}
var unit:=1.
var story:=false
var rules:=false
var close_icon:=false

func _init()->void:
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static func typeface(weight:int)->Font:
	if not fonts.has(weight):
		var face:=FontVariation.new()
		face.base_font=FigmaArt.NOTO
		face.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):float(weight)}
		fonts[weight]=face
	return fonts[weight]

func line(a:Vector2,b:Vector2,col:Color,w:=1.)->void:
	draw_line(a,b,col,w,true)

func star(p:Vector2,r:float,col:Color)->void:
	var tips:=PackedVector2Array()
	for i in 8:
		tips.append(p+Vector2.from_angle(i*PI/4.)*r*(.32 if i%2 else 1.))
	draw_colored_polygon(tips,col)

func words(p:Vector2,txt:String,px:int,ink:Color,weight:=700)->void:
	var f:=SERIF if weight==0 else typeface(weight)
	draw_string(f,p+Vector2(0,1),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("030a16b8"))
	draw_string(f,p,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)

func outline(r:Rect2,d:float)->PackedVector2Array:
	var a:=r.position
	var b:=r.end
	return PackedVector2Array([a+Vector2(d,0),Vector2(b.x-d,a.y),Vector2(b.x,a.y+d),b-Vector2(0,d),b-Vector2(d,0),Vector2(a.x+d,b.y),Vector2(a.x,b.y-d),a+Vector2(0,d),a+Vector2(d,0)])

func surface(r:Rect2,u:=1.,active:=false)->void:
	if not shadows.has(u):
		var box:=StyleBoxFlat.new()
		box.set_corner_radius_all(roundi(11*u))
		box.bg_color=Color("091124f5")
		box.shadow_color=Color("08091885")
		box.shadow_size=roundi(8*u)
		box.shadow_offset=Vector2(0,3*u)
		shadows[u]=box
	draw_style_box(shadows[u],r)
	var contour:=outline(r,10*u)
	var edge:=Color("89c7ec") if active else (Color("b4cbe1") if rules else Color("c2a578"))
	var top:=Color("1a4166") if active else Color("203656")
	var base:=Color("0a1930")
	var deep:=Color("101d36")
	draw_polygon(contour.slice(0,8),PackedColorArray([top,deep,deep,base,base,base,base,top]))
	# Two hazy mountain ridges fade into the lower right.
	for i in 2:
		var pts:=PackedVector2Array()
		var x:=r.end.x-6*u
		var y:=r.end.y-6*u
		var w:=r.size.x*.54
		var h:=minf(r.size.y*.57,55*u)
		var ridge:=[.93,.71,.77,.50,.39,.44,.28,.39,.23,.18,0.] if i==0 else [.52,.65,.44,.35,.39,.31,.16,.26,.09,.11,0.]
		for j in ridge.size():pts.append(Vector2(x-w*j/10.,y-h*float(ridge[j])))
		pts.append(Vector2(x,y))
		draw_colored_polygon(pts,Color("71a4e212") if i==0 else Color("040f2350"))
	draw_polyline(contour,Color("161626"),2.*u,true)
	draw_polyline(contour,edge,.9*u,true)
	line(r.position+Vector2(12,0)*u,r.position+Vector2(91,0)*u,PAPER,1.1*u)
	line(r.end-Vector2(94,0)*u,r.end-Vector2(12,0)*u,Color(edge,.60),1.2*u)

func _draw()->void:
	if close_icon:
		var p:=size*.5
		draw_circle(p,30,Color("162b48"),true,-1,true)
		draw_arc(p,29,0,TAU,64,GOLD,1.8,true)
		line(p-Vector2(10,10),p+Vector2(10,10),PAPER,3.3)
		line(p+Vector2(10,-10),p+Vector2(-10,10),PAPER,3.3)
		return
	surface(Rect2(Vector2.ZERO,size),unit)
	if story:
		line(Vector2(215,100),Vector2(size.x-60,100),Color("c7ab7659"),1.4)
		star(Vector2(size.x-60,100),6,GOLD)
	elif rules:
		star(Vector2(64,68),14,GOLD)
		words(Vector2(100,85),"사냥 규칙",48,PAPER,800)
		line(Vector2(53,130),Vector2(size.x-53,130),Color("b2976d"),1.7)
		for i in 6:
			var y:=146+i*94
			if i>0:line(Vector2(54,y),Vector2(size.x-54,y),Color("b2ccef2a"),1.4)
			words(Vector2(64,y+59),"%02d"%(i+1),32,GOLD,0)
			words(Vector2(148,y+59),["전투 준비","공격과 스킬","강적과 보스","전장 해금","출전 편성","패링 연계"][i],31,PAPER,750)
