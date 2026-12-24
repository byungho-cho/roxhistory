extends Control
## 00263 · Read-only map. Gameplay actions and unlock checks belong to the host.
signal browsing_changed(index: int)
signal selection_changed(index: int, site_id: String)
const Data = preload("res://atlas263/data.gd")
const INFO = Data.MAP
const BODY = preload("res://assets/fonts/DoHyeon-Regular.ttf")
const SIZE = Vector2(1280,720)
const EXTENT = Vector2(1672,941)
const WIDE = Vector3(836,470.5,1)
const HOME = Vector3(1016,601,2.04)
var external_era := -1
var blocked: Callable
var cards := {}
var pulse := 0.0
var accent := GradientTexture2D.new()
signal repeat_site(site_id:String)
signal zoom_in_site(site_id:String)
var camera := HOME
var era := 0
var selected := -1
var reduced_motion := false
var previous := 0
var fade := 1.0
var old_panel := ""
var old_x := 0.0
var panel_x := 0.0
var closing := 1.0
var opening := 1.0
var strip := 0.0
var pan_strip := 0.0
var hits := []
var textures := {}
var active_inputs := {}
var gesture := ""
var start := Vector2.ZERO
var action := ""
var origin := HOME
var distance := 1.0
var glide: Tween

func _ready():
	clip_contents=true
	accent.gradient=Gradient.new()
	accent.gradient.colors=PackedColorArray([Color("efad404d"), Color("8b3a0600")])
	accent.fill=GradientTexture2D.FILL_RADIAL
	accent.fill_from=Vector2(.5,.5)
	accent.fill_to=Vector2(1,.5)
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	set_process(false)
	resized.connect(queue_redraw)
	visibility_changed.connect(cancel_input)

func start_at(index:int, close_view:bool=false):
	cancel_input()
	era=clampi(index,0,6)
	previous=era
	strip=era
	camera=HOME if close_view else WIDE
	selected=-1
	old_panel=""
	fade=1.0
	closing=1.0
	opening=1.0
	hits.clear()
	queue_redraw()

static func project_x(x:float)->float:
	var i=0 if x<800 else (1 if x<1270 else 2)
	return remap(x,INFO.raw[i],INFO.raw[i+1],INFO.screen[i],INFO.screen[i+1])

func point(x:float,y:float)->Vector2:
	return (Vector2(project_x(x),y)-Vector2(camera.x,camera.y))/EXTENT*SIZE*camera.z+SIZE*0.5

func set_camera(c:Vector3):
	var z=clampf(c.z,1.0,2.65)
	var h=EXTENT*0.5/z
	camera=Vector3(clampf(c.x,h.x,EXTENT.x-h.x),clampf(c.y,h.y,EXTENT.y-h.y),z)
	queue_redraw()

func smooth_to(c:Vector3):
	if glide: glide.kill()
	if reduced_motion:
		set_camera(c)
		return
	glide=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	glide.tween_method(set_camera,camera,c,0.32)

func dismiss():
	if selected<0: return
	old_panel="" if era==external_era else "panel"+str(INFO.sites[era][selected][1])
	old_x=panel_x
	closing=1.0 if reduced_motion else 0.0
	selected=-1
	hits.clear()
	selection_changed.emit(era,"")
	set_process(true)
	queue_redraw()

func browse(index:int):
	var next=clampi(index,0,6)
	pan_strip=0.0
	if next==era:
		queue_redraw()
		return
	cancel_input()
	dismiss()
	previous=era
	era=next
	fade=1.0 if reduced_motion else 0.0
	hits.clear()
	browsing_changed.emit(era)
	set_process(true)
	queue_redraw()

func select_site(i:int):
	if i<0 or i>=INFO.sites[era].size(): return
	if i==selected:
		repeat_site.emit(INFO.ids[era][i])
		return
	dismiss()
	selected=i
	panel_x=0.0
	for row in INFO.sites[era]:
		var anchor=point(row[2],row[3])
		if (anchor.x+row[4]>855 and anchor.y+row[5]>157) or (anchor.x>927 and anchor.y>243):
			panel_x=-827.0
	opening=1.0 if reduced_motion else 0.0
	selection_changed.emit(era,INFO.ids[era][i])
	set_process(true)
	queue_redraw()

func _process(dt):
	if selected>=0 and not reduced_motion: pulse=fmod(pulse+dt*.65,1.)
	fade=minf(1.0,fade+dt/0.43)
	strip=lerpf(previous,era,smoothstep(0.0,0.32,fade*0.43))
	closing=minf(1.0,closing+dt/0.19)
	opening=minf(1.0,opening+dt/0.26)
	if closing>=1.0: old_panel=""
	if minf(fade,minf(opening,closing))>=1.0 and previous!=era:
		previous=era
		for key in textures.keys():
			if key.begins_with("area") and key!="area"+str(era): textures.erase(key)
	if minf(fade,minf(opening,closing))>=1.0:
		set_process(selected>=0 and not reduced_motion)
	queue_redraw()

func tex(key:String)->Texture2D:
	if not textures.has(key): textures[key]=load(Data.ART[key])
	return textures[key]

func draw_layer(key:String,alpha:float):
	if alpha<=0.001: return
	var img=tex(key)
	for j in 3:
		var x=INFO.raw[j]
		var width=INFO.raw[j+1]-x
		var a=point(x,0)
		var b=point(x+width,EXTENT.y)
		draw_texture_rect_region(img,Rect2(a,b-a),Rect2(x,0,width,EXTENT.y),Color(Color.WHITE,alpha))

func label(t:String,p:Vector2,px:int,col:Color,center:bool=true):
	var at=p+Vector2(-BODY.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*0.5 if center else 0.0,px*0.32)
	draw_string_outline(BODY,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color("281709d0"))
	draw_string(BODY,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func diamond(p:Vector2,r:float,c:Color):
	draw_colored_polygon(PackedVector2Array([p+Vector2.LEFT*r,p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r]),c)

func draw_pins(index:int,alpha:float,live:bool):
	var used=[]
	for j in INFO.sites[index].size():
		var row=INFO.sites[index][j]
		var p=point(row[2],row[3])
		var c=(p+Vector2(row[4],row[5])).clamp(Vector2(140,154),Vector2(1180,541))
		var inside=Rect2(105,69,1125,538).has_point(p)
		if not inside: c=(p+Vector2(146 if p.x<640 else -146,0)).clamp(Vector2(176,176),Vector2(1140,511))
		for u in used:
			if absf(c.x-u.x)<155 and absf(c.y-u.y)<127:
				c.x=clampf(u.x+(176 if u.x<600 else -176),145,1180)
				if absf(c.x-u.x)<155: c.y=u.y+(-140 if u.y>310 else 140)
		used.append(c)
		var anchor=p.clamp(Vector2(109,69),Vector2(1229,606))
		if live: cards[INFO.ids[index][j]]=Rect2(c-Vector2(76,55),Vector2(152,128))
		var hot=live and selected==j
		var ink=Color(Color("ffe180" if hot else "fff0c8"),alpha)
		var line=PackedVector2Array([anchor,c+Vector2(clampf((anchor.x-c.x)*0.66,-86,86),0),c])
		draw_polyline(line,Color(0.08,0.1,0.11,0.8*alpha),5,true)
		draw_polyline(line,ink,2,true)
		if inside:
			if hot and not reduced_motion: draw_arc(p,12+17*pulse,0,TAU,40,Color(ink,alpha*(1.-pulse)),2,true)
			draw_circle(p,10,ink,true,-1,true)
			draw_circle(p,8,Color(0.06,0.1,0.16,alpha),true,-1,true)
			draw_circle(p,5,ink,true,-1,true)
			if live: hits.append([Rect2(p-Vector2(22,22),Vector2(44,44)),"pin"+str(j)])
		else:
			var dir=(p-anchor).normalized()
			draw_colored_polygon(PackedVector2Array([anchor+dir*8,anchor-dir*6+dir.orthogonal()*6,anchor-dir*6-dir.orthogonal()*6]),ink)
		var scale_k=1.07 if hot else 0.94
		draw_texture_rect(tex("pin"+str(row[1])+("1" if hot else "0")),Rect2(c-Vector2(95,76)*scale_k,Vector2(190,162)*scale_k),false,Color(Color.WHITE,alpha))
		if live: hits.append([Rect2(c-Vector2(76,55),Vector2(152,128)),"pin"+str(j)])

func draw_panel(key:String,x:float,a:float):
	draw_texture(tex(key),Vector2(913+x+(1.0-a)*(38 if x==0 else -38),189+(1.0-a)*8),Color(Color.WHITE,a))

func draw_ribbon():
	var pos=clampf(strip-pan_strip/157.0,0.0,6.0)
	var offset=640-clampf(strip,2,4)*157+pan_strip*0.84
	draw_line(Vector2(179,629),Vector2(1101,629),Color("d7bb86aa"),1.5,true)
	for i in 7:
		var x=offset+i*157
		if x<220 or x>1060: continue
		var k=clampf(1-absf(pos-i),0,1)
		if k>0:
			var poly=PackedVector2Array([Vector2(x-75,641),Vector2(x-65,632),Vector2(x+65,632),Vector2(x+75,641),Vector2(x+65,684),Vector2(x,694),Vector2(x-65,684),Vector2(x-75,641)])
			draw_colored_polygon(poly,Color(Color("773610"),k))
			draw_texture_rect(accent,Rect2(x-83,615,166,92),false,Color(Color.WHITE,k))
			draw_polyline(poly,Color(Color("f6c284"),k),2,true)
		diamond(Vector2(x,629),6+k*5,Color("402815"))
		diamond(Vector2(x,629),4+k*4,Color("ffd376"))
		label(INFO.eras[i],Vector2(x,660),roundi(22+k*3),Color("ffdf91" if k>0.5 else "eee8d8"))
		hits.append([Rect2(x-77,603,154,107),"era"+str(i)])
	for d in [-1,1]:
		var x=640+d*452
		var opacity=0.24 if era+d<0 or era+d>6 else 1.0
		draw_polyline(PackedVector2Array([Vector2(x-d*7,644),Vector2(x+d*3,654),Vector2(x-d*7,664)]),Color(Color("ffe6af"),opacity),3,true)
		hits.append([Rect2(x-30,620,60,72),"prev" if d<0 else "next"])

func _draw():
	cards.clear()
	hits.clear()
	draw_set_transform(Vector2.ZERO,0,size/SIZE)
	draw_layer("terrain",1.0)
	draw_rect(Rect2(Vector2.ZERO,SIZE),Color("0c282610"))
	var f=smoothstep(0.0,1.0,fade)
	for pair in [[previous,1-f],[era,f]]:
		var idx=pair[0]
		if idx>0: draw_layer("area"+str(idx),pair[1]*INFO.opacity[idx])
		if idx==2 and pair[1]>0.01:
			var p=point(INFO.gaya[0],INFO.gaya[1])
			if Rect2(30,50,1170,530).has_point(p): label("가야",p,23,Color(Color("fff4e2"),pair[1]))
	if f<0.52: draw_pins(previous,1.0-f/0.52,false)
	if f>0.28: draw_pins(era,(f-0.28)/0.72,true)
	draw_texture(tex("decor"),Vector2.ZERO)
	label(INFO.eras[era],Vector2(305,51),29,Color("fff8e4"),false)
	for j in 3: hits.append([Rect2(22,379+j*71,68,66),["plus","minus","home"][j]])
	if not old_panel.is_empty(): draw_panel(old_panel,old_x,1-smoothstep(0,1,closing))
	if selected>=0 and era!=external_era:
		draw_panel("panel"+str(INFO.sites[era][selected][1]),panel_x,smoothstep(0,1,opening))
		hits.append([Rect2(934+panel_x,230,305,349),"block"])
		hits.append([Rect2(1180+panel_x,250,62,64),"close"])
		hits.append([Rect2(938+panel_x,513,298,60),"focus"])
	draw_ribbon()

func artifact_rect(key:String)->Rect2:
	if cards.has(key):return get_global_transform()*cards[key]
	if era!=0 or not INFO.ids[0].has(key):return Rect2()
	var row=INFO.sites[0][INFO.ids[0].find(key)]
	var c=(point(row[2],row[3])+Vector2(row[4],row[5])).clamp(Vector2(140,154),Vector2(1180,541))
	return get_global_transform()*Rect2(c-Vector2(76,55),Vector2(152,128))

func hit(p:Vector2)->String:
	for j in range(hits.size()-1,-1,-1):
		if hits[j][0].has_point(p): return hits[j][1]
	return ""

func activate(op:String):
	if op.begins_with("pin"): select_site(int(op.substr(3)))
	elif op.begins_with("era"): browse(int(op.substr(3)))
	elif op=="next": browse(era+1)
	elif op=="prev": browse(era-1)
	elif op=="home": smooth_to(WIDE)
	elif op in ["plus","minus"]: smooth_to(Vector3(camera.x,camera.y,camera.z*pow(1.27,1 if op=="plus" else -1)))
	elif op=="focus" and selected>=0:
		var row=INFO.sites[era][selected]
		dismiss()
		smooth_to(Vector3(project_x(row[2]),row[3],2.45))
	elif op=="" or op=="close": dismiss()

func zoom_at(c:Vector3,base:Vector2,p:Vector2,ratio:float):
	var key=""
	if zoom_in_site.has_connections() and era==0 and ratio>1.:
		for site in cards:
			if cards[site].has_point(base):
				key=site
				break
	if zoom_in_site.has_connections() and ratio>1. and (c.z*ratio>2.65 or (gesture=="pinch" and ratio>1.4 and key!="")):
		cancel_input()
		zoom_in_site.emit(key)
		return
	var z=clampf(c.z*ratio,1.0,2.65)
	var now=Vector2(c.x,c.y)+((base-SIZE*0.5)/c.z-(p-SIZE*0.5)/z)*EXTENT/SIZE
	set_camera(Vector3(now.x,now.y,z))

func cancel_input():
	active_inputs.clear()
	gesture=""
	pan_strip=0
	if glide: glide.kill()
	queue_redraw()

func press(id:int,p:Vector2):
	if active_inputs.size()>=2: return
	if glide: glide.kill()
	active_inputs[id]=p
	origin=camera
	if active_inputs.size()==2:
		var pair=active_inputs.values()
		start=(pair[0]+pair[1])*0.5
		distance=maxf(1.0,pair[0].distance_to(pair[1]))
		pan_strip=0
		gesture="pinch"
	else:
		start=p
		action=hit(p)
		gesture="tap"

func move(id:int,p:Vector2):
	if not active_inputs.has(id): return
	active_inputs[id]=p
	if gesture=="pinch" and active_inputs.size()==2:
		var pair=active_inputs.values()
		zoom_at(origin,start,(pair[0]+pair[1])*0.5,pair[0].distance_to(pair[1])/distance)
		return
	if gesture=="tap" and start.distance_to(p)>7:
		gesture="slide" if start.y>=596 else ("hold" if action=="block" else "pan")
	if gesture=="slide":
		pan_strip=clampf(p.x-start.x,-345,345)
		queue_redraw()
	elif gesture=="pan": zoom_at(origin,start,p,1.0)

func release(id:int,p:Vector2):
	if not active_inputs.has(id): return
	active_inputs.erase(id)
	var finished=gesture
	gesture="" if active_inputs.is_empty() else "hold"
	if finished=="tap" and p.distance_to(start)<=12: activate(action)
	if finished=="slide":
		var dx=p.x-start.x
		pan_strip=0.0
		if absf(dx)>30: browse(era-signi(roundi(dx))*maxi(1,roundi(absf(dx)/157)))
		queue_redraw()

func _gui_input(event:InputEvent):
	if blocked.is_valid() and blocked.call():
		if not active_inputs.is_empty():cancel_input()
		return
	if event.device==InputEvent.DEVICE_ID_EMULATION: return
	if not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag): return
	if size.x<=0 or size.y<=0: return
	var p=event.position*SIZE/size
	if event is InputEventScreenTouch:
		if event.canceled: cancel_input()
		elif event.pressed: press(event.index,p)
		else: release(event.index,p)
	elif event is InputEventScreenDrag: move(event.index,p)
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed: press(-1,p)
			else: release(-1,p)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if glide: glide.kill()
			zoom_at(camera,p,p,1.16 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.16)
	elif event is InputEventMouseMotion: move(-1,p)
	accept_event()
