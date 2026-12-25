extends Control
const GOLD=Color("f6d28c")
const CREAM=Color("fff3d2")
const IRON=Color("102630")
const BRUSH=preload("res://assets/fonts/NanumBrushScript-Regular.ttf")
const FIELD=preload("res://assets/era253/field.webp")
const SITE=preload("res://assets/figma-latest/94b86.png")
const ERA=preload("res://scripts/atlas161.gdshader")
const AREAS=preload("res://assets/era253/influence.png")
const TITLES=["연천 전곡리","부산 동삼동","서울 암사동"]
const OBJECTS=["주먹도끼","결합식 낚싯바늘","빗살무늬 토기"]

const POINTS=[Vector2(776,260),Vector2(919,512),Vector2(781,300)]
const CUES=[
 [[.29,1.5,"연천 전곡리.","전곡리"],[2.,6.35,"한탄강이 굽이치는 이곳에서\n주먹도끼가 발견됐다.","주먹도끼"],[6.91,10.9,"구석기 사람들은 돌을 깨뜨려\n날을 세웠다.","날을 세웠다"],[11.4,16.5,"먹을거리를 찾아 나설 때,\n이 돌 하나가 얼마나 든든했을까.","이 돌 하나"]],
 [[.31,1.6,"부산 동삼동.","동삼동"],[2.,6.32,"바닷가 조개더미에서\n낚싯바늘과 물고기 뼈가 나왔다.","낚싯바늘"],[6.61,11.35,"신석기 사람들은 굴을 따고,\n먼바다에 나가 다랑어도 잡았다.","다랑어"],[11.74,16.6,"무심코 버린 조개껍데기가\n그날의 식단을 알려 준 셈이다.","조개껍데기"]],
 [[.34,1.65,"서울 암사동.","암사동"],[1.98,6.25,"한강이 넘치자 모래 언덕에서\n빗살무늬 토기 조각이 드러났다.","빗살무늬 토기"],[6.53,11.64,"이곳에 움집을 짓고 살던 이들은\n강에 그물을 쳐 물고기를 잡았다.","움집"]]]
static func art(id):
	var path="res://atlas161/"+id
	if FileAccess.file_exists(path+".import") and ResourceLoader.exists(path):return load(path)
	var img=Image.load_from_file(path)
	if img==null:return null
	if id.ends_with("-replica.png") or id.begins_with("founder"):
		img.resize(roundi(640.*img.get_width()/img.get_height()),640,Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
static var fourth_cache
static func backdrop(parent,period,scene_mode,box):
	if period==2 and fourth_cache==null:fourth_cache=art("fourth.png")
	var t=TextureRect.new()
	t.texture=FIELD
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter=MOUSE_FILTER_IGNORE
	t.size=box
	parent.add_child(t)
	var sh=ShaderMaterial.new()
	sh.shader=ERA
	sh.set_shader_parameter("local_map",SITE)
	sh.set_shader_parameter("influence",fourth_cache if period==2 else AREAS)
	sh.set_shader_parameter("period",period)
	sh.set_shader_parameter("scene_mode",scene_mode)
	sh.set_shader_parameter("aspect",box.aspect())
	t.material=sh
	return t
var site=0
var t=0.
var duration=12.
var plates
var life
var item
var map
var mode=1
var period=0
func build(parent,index):
	site=index
	duration=[17.,17.,12.,7.79][site]
	if site<3:plates=art("sites.png")
	if site<3:life=art("Illustration.png")
	if site<3:item=art(["jeongok-dogam.png","dongsam-replica.png","amsa-replica.png"][site])
	size=Vector2(1280,720)
	mouse_filter=MOUSE_FILTER_IGNORE
	parent.add_child(self)
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
func word(s,p,px,font=FigmaArt.BODY,color=CREAM,center=false):
	if center:p.x-=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x/2
	draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color("061d29bd"))
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)
func box(area,col,border,radius=9):
	var sty=StyleBoxFlat.new()
	sty.bg_color=col
	sty.set_corner_radius_all(radius)
	sty.border_color=border
	sty.set_border_width_all(2)
	sty.shadow_size=9
	sty.shadow_color=Color("06182766")
	draw_style_box(sty,area)
func focus(p):
	draw_circle(p,17.+9.*sin(3*t),Color("ffd18680"),false,1.7,true)
	draw_circle(p,10,IRON)
	draw_circle(p,7,GOLD)
	draw_circle(p,3,CREAM)
const SERIF=preload("res://assets/ui/s40800-relic-codex/ChosunGs.ttf")
const YELLOW=Color("ffdc54")
var scene_art
var surface
var duration_title=8.4
var reduced=false
var intro_bird
func create_spread(parent,index:int,low:bool):
	site=index
	reduced=low
	if index<3:
		plates=art("sites.png")
		life=art("Illustration.png")
		item=art(["jeongok-dogam.png","dongsam-replica.png","amsa-replica.png"][site])
		duration=[17.,17.,12.][site]
	else:
		scene_art=art("dawn162.png")
		duration=duration_title
	if not (scene_art or (item and life and plates)):return false
	surface=TextureRect.new()
	surface.texture=scene_art if index==4 else SITE
	surface.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://scripts/atlas_spread.gdshader")
	mat.set_shader_parameter("opening",index==4)
	if index<3:
		mat.set_shader_parameter("village",plates)
		mat.set_shader_parameter("people",life)
		mat.set_shader_parameter("terrain",SITE)
		mat.set_shader_parameter("area",float(index))
	surface.material=mat
	parent.add_child(surface)
	size=Vector2(1280,720)
	mouse_filter=MOUSE_FILTER_IGNORE
	parent.add_child(self)
	return true

func lettering(s,p,sz,face,c,align=false,w=0):
	var width=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	if align:p.x-=round(width*.5)
	draw_string_outline(face,p+Vector2(1,2),s,0,-1,sz,5,Color(.015,.035,.054,.68*c.a))
	if w>0:draw_string_outline(face,p,s,0,-1,sz,w,c)
	draw_string(face,p,s,0,-1,sz,c)

func diamond(p,r,c):
	if r<.25 or c.a<.01:return
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(.8*r,0),p+Vector2(0,r),p-Vector2(.8*r,0)]),c)

func stroke(p:Vector2,width:float,fraction:float,col:Color,weight=1.):
	if fraction<.005:return
	var top=PackedVector2Array()
	var bottom=PackedVector2Array()
	for i in 49:
		var u=fraction*i/48.
		var y=-4.*u+1.55*sin(5.5*u)+.16*sin(57.*u)
		var thick=weight*(.32+2.7*pow(1.-u,.68)+1.15*sin(PI*u))*(1.+.066*sin(39.*u))
		var at=p+Vector2((width+7)*u,y)
		top.append(at+Vector2(0,-thick))
		bottom.append(at+Vector2(0,thick))
	bottom.reverse()
	top.append_array(bottom)
	draw_colored_polygon(top,col)
	draw_line(p+Vector2(3,4*weight),p+Vector2(width*fraction*.85,4*weight-4*fraction),Color(col,.55*col.a),1.05,true)
	draw_line(p+Vector2(-1,-3*weight),p+Vector2(width*fraction*.41,-1.8*weight),Color(col,.60*col.a),.9,true)

func sentence(line:String,key:String,p:Vector2,sz:int,alpha:float,phase:float):
	var j=line.find(key) if key!="" else -1
	var cream=Color("fffae8",alpha)
	if j<0:
		lettering(line,p,sz,BRUSH,cream,false,1)
		return
	var first=line.left(j)
	var after=line.substr(j+key.length())
	if first!="":lettering(first,p,sz,BRUSH,cream,false,1)
	var start=p+Vector2(BRUSH.get_string_size(first,0,-1,sz).x,0)
	var span=BRUSH.get_string_size(key,0,-1,sz).x
	var yellow=Color(YELLOW,alpha)
	var shade=cream.lerp(yellow,minf(1.,3.*phase))
	lettering(key,start,sz,BRUSH,shade,false,3 if phase>.04 else 1)
	if after!="":lettering(after,start+Vector2(span+2,0),sz,BRUSH,cream,false,1)
	stroke(start+Vector2(-3,11),span,phase,Color("ffca39",alpha),.83)

func dawn():
	var alpha=smoothstep(.24,1.13,t)*(1.-smoothstep(7.44,8.3,t))
	var ink=Color(CREAM,alpha)
	var gold=Color(GOLD,alpha)
	lettering("제 1 막",Vector2(91,201),24,SERIF,gold)
	draw_line(Vector2(195,192),Vector2(252,192),Color(gold,alpha*.74),1.6,true)
	diamond(Vector2(259,192),4,gold)
	lettering("문명의 새벽",Vector2(278,201),24,SERIF,gold)
	lettering("선사시대",Vector2(72,352),138,BRUSH,ink,false,2)
	stroke(Vector2(91,377),381,smoothstep(.84,1.68,t),Color("eeb75c",alpha),1.2)
	if t>1.46:sentence("해가 뜨면 길을 나서던 사람들이,","",Vector2(92,469),44,smoothstep(1.46,2.13,t)*alpha,0.)
	if t>3.89:sentence("어느 아침, 짐을 풀었습니다.","짐을 풀었습니다",Vector2(92,532),44,smoothstep(3.89,4.56,t)*alpha,smoothstep(4.46,5.18,t))
	if not reduced:
		for i in 33:
			var a=i*13.25
			var x=676.+80.*sin(a)+11.*sin(a+t*1.7)
			var y=463.+69.*cos(a*1.94)
			var power=pow(maxf(0.,sin(a+t*2.32)),6.)*alpha
			var pt=Vector2(x,y)
			draw_line(pt-Vector2(5.*power,0),pt+Vector2(7.*power,0),Color(1.,.95,.66,power*.8),1.4,true)
		for i in 26:
			var h=fposmod(i*.637+t*.41,1.)
			var u=Vector2(966.+sin(47.*i+t*1.8)*h*18.+sin(i)*4,388.-h*55.)
			diamond(u,.7+sin(PI*h),Color(1.,.75,.29,.83*alpha*sin(PI*h)))

func cartography(fade):
	if fade<.01:return
	var place=RegionCatalog.REGIONS[["jeongok","dongsam","amsa"][site]]
	var P=Vector2(649,101)+place.point*.51
	var a=Vector2(59,44) if site!=1 else Vector2(-58,-43)
	var Q=P+a
	var L=Q+Vector2(104 if site!=1 else -104,0)
	var ink=Color("ffdf94",fade)
	draw_line(P,Q,Color("19150a",fade),4.,true)
	draw_line(P,Q,ink,1.9,true)
	draw_line(Q,L,ink,1.8,true)
	diamond(L,4,ink)
	var center=(Q+L)*.5
	lettering(place.name,center+Vector2(0,-13),31,SERIF,Color("fff3d4",fade),true,1)
	draw_circle(P,17.+(0. if reduced else 4.*sin(t*3)),Color("ffcb62",fade*.66),false,1.6,true)
	draw_circle(P,10,Color("371c0d",fade),true,-1,true)
	draw_circle(P,9,ink,false,2.,true)
	draw_circle(P,5,Color("ffe9a3",fade),true,-1,true)

var bounds=Rect2()
func collection(fade):
	if fade<.001:return
	var h=Vector2(1030,281)
	var brass=Color("e7bf77",fade)
	var speed=0. if reduced else t
	var hit=0. if reduced else maxf(0.,1.-absf(t-2.86)*2.5)
	for j in 4:
		var a=PI*.5*j+.12+speed*.034
		draw_arc(h,151.,a,a+1.34,48,Color(brass,.44*fade),1.25,true)
		diamond(h+Vector2.from_angle(a-.115)*151.,4.,brass)
	for i in 48:
		var axis=Vector2.from_angle(TAU*i/48)
		draw_line(h+axis*156.,h+axis*(165. if i%4==0 else 159.),Color(brass,.50*fade),1.25,true)
	if hit>.004:draw_arc(h,151.+(t-2.86)*87.,0,TAU,96,Color(brass,hit*.47*fade),1.2,true)
	if not reduced:
		for j in 27:
			var frac=fposmod(.237*j+t*.27,1.)
			var pt=h+Vector2.from_angle(j*2.4)*139.+Vector2(11.*sin(t+j),55.-110.*frac)
			var k=pow(sin(PI*frac),2.)*fade
			diamond(pt,2.6*k,Color(brass,k))
			if j%4==0:draw_line(pt+Vector2(-6*k,0),pt+Vector2(6*k,0),Color(CREAM,k),1.25,true)
	if bounds.size.x<=0:bounds=Rect2(item.get_image().get_used_rect())
	var fit=bounds.size*minf(240./bounds.size.x,248./bounds.size.y)
	if not reduced:fit*=.86+.14*smoothstep(2.41,2.85,t)+.04*hit
	var b=Rect2(h-fit*.5+Vector2(0,sin(speed*2.)*4.),fit)
	draw_texture_rect_region(item,Rect2(b.position+Vector2(6,8),fit),bounds,Color(.01,.023,.04,.43*fade))
	draw_texture_rect_region(item,b,bounds,Color(1.,1.,1.,fade))
	lettering(OBJECTS[site],Vector2(1030,487),31,SERIF,Color("fff4d9",fade),true,1)
	var credit=["해동도감  ·  유물 재현","동삼동패총전시관 자료 참고  ·  재현","국립중앙박물관 신수22891 활용  ·  재현"][site]
	lettering(credit,Vector2(1030,522),17,FigmaArt.BODY,Color("ebd5b2",fade),true)


func _draw():
	if site==4:
		surface.material.set_shader_parameter("progress",t/duration)
		dawn()
		return
	if site==3:
		lettering("해동여지도",Vector2(61,82),29,SERIF,GOLD)
		lettering("새 시대의 문턱에서",Vector2(65,215),25,SERIF,CREAM)
		lettering("고조선",Vector2(51,347),111,BRUSH,CREAM,false,2)
		stroke(Vector2(61,372),303,smoothstep(.25,.90,t),GOLD)
		sentence("마을과 마을 사이로 길이 열렸다.","길이 열렸다",Vector2(63,481),39,smoothstep(.45,.92,t),smoothstep(1.1,1.7,t))
		if t>3.1:sentence("그 길을 따라, 고조선의 여명이 밝아 온다.","고조선의 여명",Vector2(63,550),39,smoothstep(3.1,3.5,t),smoothstep(3.45,4.18,t))
		focus(Vector2(525,272))
		return
	if mode==2:
		focus(Vector2(523,279) if period==1 else Vector2(628,454))
		return
	var change=smoothstep(6.14,7.16,t)
	var reveal=smoothstep(2.01,2.94,t)*(1.-smoothstep(7.57,8.74,t))
	surface.material.set_shader_parameter("change",change)
	surface.material.set_shader_parameter("exhibit",reveal)
	cartography(1.-smoothstep(0.,.46,reveal))
	collection(smoothstep(.45,1.,reveal))
	lettering("해동여지도",Vector2(61,79),29,SERIF,GOLD,false,1)
	draw_line(Vector2(221,68),Vector2(271,68),Color("edc27eb3"),1.4,true)
	diamond(Vector2(275,68),3.6,GOLD)
	lettering("유적 재현도" if change<.5 else "생활상 재현",Vector2(290,76),20,FigmaArt.BODY,Color(CREAM,abs(1.-2.*change)))
	lettering("구석기 시대" if site==0 else "신석기 시대",Vector2(64,537),23,SERIF,GOLD)
	lettering(TITLES[site],Vector2(54,632),86,BRUSH,CREAM,false,2)
	for cue in CUES[site]:
		if t<cue[0] or t>=cue[1] or cue==CUES[site][0]:continue
		var lines=cue[2].split("\n")
		var fade=smoothstep(0.,.17,t-cue[0])*(1.-smoothstep(cue[1]-.13,cue[1],t))
		for i in lines.size():
			sentence(lines[i],cue[3],Vector2(546,578+58*i),43,fade,smoothstep(.24,.75,t-cue[0]))
	draw_line(Vector2(64,676),Vector2(1216,676),Color("e4c4824d"),1.3)
	var end=Vector2(64+1152*clampf(t/duration,0,1),676)
	draw_line(Vector2(64,676),end,GOLD,2.)
	diamond(end,4.2,GOLD)
