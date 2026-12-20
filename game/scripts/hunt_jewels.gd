extends RefCounted
## Hunt atlas. Local render cache, no per-frame vector rasterization.
const Ink=preload("res://scripts/hunt_guide_ink.gd")
static var atlas:Dictionary={}
static func gradient(id:String,palette:String,horizontal:=false)->String:
	var colors:=palette.split(" ")
	var result:='<linearGradient id="'+id+'" x1="0%" y1="0%" '+('x2="100%" y2="0%">' if horizontal else 'x2="0%" y2="100%">')
	for i in colors.size():
		result+='<stop offset="%d%%" stop-color="#%s"/>'%[roundi(100.*i/(colors.size()-1)),colors[i]]
	return result+'</linearGradient>'

static func raster(key:String,w:int,h:int,defs:String,paths:String,dim:=false)->Texture2D:
	var im:=Image.new()
	var source:='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><defs>%s</defs>%s</svg>'%[w,h,w,h,defs,paths]
	var status:=im.load_svg_from_string(source,3.)
	assert(status==OK)
	if dim:
		im.adjust_bcs(.77,1.,.12)
	im.generate_mipmaps()
	atlas[key]=ImageTexture.create_from_image(im)
	return atlas[key]

static func pulse(seconds:float,quiet:bool)->float:
	return .86 if quiet else .78+.20*cos(seconds*TAU/2.8)

static func rock(n:int,selected:bool,available:bool,vein:=false)->Texture2D:
	var key:="slate_%d_%d"%[2 if n==10 else 1 if n==5 else [0,3,4,0,1,3,0,4,3,2][n-1],3 if vein else 2 if selected else 1 if available else 0]
	if not atlas.has(key):
		atlas[key]=load("res://scripts/"+key+".res")
	return atlas[key]

static func nameplate(enabled:bool)->Texture2D:
	var key:="tag"+str(enabled)
	if not atlas.has(key):
		var defs:=gradient("gild","f5d59b c59a60 9a663d")
		defs+=gradient("wood","652f20 42231a 2e1a15")
		var paths:='<path d="M1 13L8 3Q55 0 102 3L109 13L102 23Q55 26 8 23Z" fill="url(#wood)" stroke="url(#gild)" stroke-width="1.35"/><path d="M5 13L8 10L11 13L8 16ZM99 13L102 10L105 13L102 16Z" fill="#e5bb78"/>'
		return raster(key,110,26,defs,paths,not enabled)
	return atlas[key]

static func lock_icon()->Texture2D:
	if atlas.has("lock"):return atlas["lock"]
	return raster("lock",32,36,gradient("metal","fffadc e4c595 b69266"),'<path d="M7 17V11A9 9 0 0 1 25 11V17" stroke="#231c1b" stroke-width="7" fill="none"/><path d="M7 17V11A9 9 0 0 1 25 11V17" stroke="#f4d9a7" stroke-width="3" fill="none"/><rect x="2" y="14" width="28" height="20" rx="4" fill="url(#metal)" stroke="#281d18" stroke-width="2.5"/><circle cx="16" cy="22" r="3.6" fill="#33241a"/><path d="M16 22V29" stroke="#33241a" stroke-width="4"/>')

static func plate(prep:bool,available:bool)->Texture2D:
	var key:="plate_%d_%d"%[int(prep),int(available)]
	if atlas.has(key):return atlas[key]
	var defs:=gradient("rim","ffe1a1 d59750 935f39 7d4f27 e2bf7e") if prep else gradient("rim","eed8ad b28b59 755840 594634 be985e")
	defs+=gradient("outer","935219 482310 28190e")
	defs+=gradient("inner","ffdf90 f5c368 e5a342 c88638") if prep else gradient("inner","4b6370 364f5c 2a424e 203542")
	defs+=gradient("edge","fff2be f8cb78 c48d40 9f612a") if prep else gradient("edge","d6e6e4 7592a4 557487 1c3546")
	defs+=gradient("disc","56341e 844821 9d5d2e") if prep else gradient("disc","192b38 233846 365361")
	defs+=gradient("ink","fffbe0 fff0b0 ffc36b")
	var w:=286 if prep else 247
	var art:=""
	for a in [[0,3,"#4e351e"],[1,1,"url(#outer)"],[2,0,"url(#rim)"],[4,0,"#68462d"],[5,0,"url(#edge)"],[8,0,"url(#inner)"]]:
		var i:int=a[0]
		var yy:int=4+i+a[1]
		var radius:=maxi(8,17-i)
		art+='<rect x="%d" y="%d" width="%d" height="%d" rx="%d" fill="%s"/>'%[i+1,yy,w-2*i-2,77-2*i,radius,a[2]]
	art+='<path d="M15 21Q16 13 24 13H%dQ%d 13 %d 20Q%d 15 %d 15H25Q17 15 15 21Z" fill="#fff6c8" opacity=".56"/>'%[w-22,w-15,w-15,w-17,w-26]
	art+='<path d="M14 62Q17 71 26 71H%dQ%d 71 %d 61" fill="none" stroke="#342416" opacity=".3" stroke-width="1.2"/>'%[w-26,w-15,w-14]
	for x in [0,w]:
		var scale_x:=1 if x==0 else -1
		art+='<g transform="translate(%d 0) scale(%d 1)"><path d="M4 43L8 38 13 43 8 48Z" fill="url(#rim)" stroke="#5e4628"/></g>'%[x,scale_x]
	# Low-contrast mountain silhouette below the label.
	var glaze:="603314" if prep else "bcd2d1"
	art+='<g transform="translate(%d 0)" fill="#%s"><path opacity=".14" d="M0 69L13 65 19 66 34 59 42 62 59 52 70 56 79 48 80 62 75 69Z"/><path opacity=".12" d="M36 69L51 65 60 59 69 62 79 58 78 66 73 69Z"/></g>'%[w-92,glaze]
	var x0:=54 if prep else 51
	art+='<g transform="translate(%d 43)"><circle r="26.8" fill="#5b3d24"/><circle r="25.7" fill="url(#rim)"/><circle r="23.6" fill="url(#disc)" stroke="#503322" stroke-width="1"/>'%x0
	if not available:
		art+='<path d="M-9 -3V-8A9 9 0 0 1 9 -8V-3" stroke="#efe2cc" stroke-width="4" fill="none"/><rect x="-13" y="-5" width="26" height="20" rx="4" fill="#efe2cc"/><circle cy="3" r="3" fill="#312b25"/><path d="M0 4V10" stroke="#312b25" stroke-width="3"/>'
	elif prep:
		for dir in [-1,1]:
			art+='<g transform="scale(%d 1) rotate(45)"><path d="M-3 9V-14L0 -22 4 -14V9Z" fill="url(#ink)" stroke="#562805" stroke-width="1.4"/><path d="M0 -19L3 -14V8H0Z" fill="#cc8636"/><path d="M-8 6L-5 7H5L8 6 8 11H2V17H-2V11H-8Z" fill="#ffd473" stroke="#4f2d14"/><circle cy="18" r="2.8" fill="#fff0ab"/></g>'%dir
	else:
		art+='<path d="M-17 -2C-16 -17 2 -24 13 -11M17 2C16 17 -2 24 -13 11" fill="none" stroke="#ffe6ab" stroke-width="3.1"/><path d="M16 -18L17 -6 6 -8ZM-16 18L-17 6 -6 8ZM-4 -7L7 0 -4 7Z" fill="url(#ink)"/>'
	art+='</g>'
	return raster(key,w,90,defs,art,not available)

static func label(c:CanvasItem,face:Font,txt:String,pos:Vector2,px:int,color:Color,shade:Color)->void:
	var bounds:=face.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
	var origin:=(pos+Vector2(-bounds.x,face.get_ascent(px)-face.get_descent(px))*.5).round()
	c.draw_string(face,origin+Vector2(0,1.4),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,shade)
	c.draw_string(face,origin,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

static func legend(c:CanvasItem,rect:Rect2,n:int,available:bool)->void:
	var boss:=n==5 or n==10
	var u:=rect.size.x/float(129 if n==10 else 121 if n==5 else 108)
	var ctr:=rect.get_center().x
	var y:=rect.position.y+rect.size.y*(.49 if n==10 else .45 if boss else .515)
	var warm:=Color("fff1cb") if boss else Color("fff4dd")
	label(c,Ink.typeface(770),str(n),Vector2(ctr,y),roundi(u*(35 if n==10 else 31 if boss else 34)),warm if available else Color("b9bec0"),Color("0b0f16"))
	if boss:
		c.draw_texture_rect(nameplate(available),Rect2(ctr-52*u,rect.end.y-27*u,104*u,25*u),false)
		label(c,Ink.typeface(730),"중간 보스" if n==5 else "최종 보스",Vector2(ctr,rect.end.y-u*15),roundi(u*16),Color("ffdfa7") if available else Color("c0c0bd"),Color("160a07"))

static func button(c:CanvasItem,rect:Rect2,prep:bool,available:bool,retry:=false)->void:
	c.draw_texture_rect(plate(prep,available),rect,false)
	var unit:=rect.size.y/90.
	var p:=rect.get_center()+Vector2(30 if prep else 26,-2)*unit
	var fg:=Color("3e1d09") if prep else Color("fff3d5")
	var sh:=Color("ffdf76") if prep else Color("10171e")
	label(c,Ink.typeface(770),"다시 도전" if retry and prep and available else "전투 준비" if prep else "자동 전투",p,roundi((33 if prep else 30)*unit),fg if available else Color("c5cace"),sh if available else Color("292e31"))
