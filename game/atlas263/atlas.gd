extends Control
## 00263 · Read-only map. Gameplay actions and unlock checks belong to the host.
signal browsing_changed(index: int)
signal selection_changed(index: int, site_id: String)
const Data = preload("res://atlas263/data.gd")
const INFO = Data.MAP
const BODY = preload("res://assets/fonts/DoHyeon-Regular.ttf")
const CODEX_NEW = preload("res://assets/ui/s40800-relic-codex/badge-new.png")
const SILVER=preload("res://atlas263/silver264.png")
const GOLD=preload("res://atlas263/gold264.png")
var opened_era=0
static func shortcut(host:Control,book:bool,cb:Callable):
	var b=TextureButton.new()
	b.name="Records" if book else "Cards"
	b.accessibility_name="해동여지도" if book else "목록"
	b.texture_normal=preload("res://atlas263/records264.png") if book else preload("res://atlas263/list264.png")
	b.ignore_texture_size=true
	b.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.position=Vector2(1130 if book else 16,601)
	b.size=Vector2(133,108)
	b.pressed.connect(cb)
	b.button_down.connect(func():b.modulate=Color(.8,.8,.8))
	b.button_up.connect(func():b.modulate=Color.WHITE)
	host.add_child(b)
var unread_sites := {}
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
var hits := []
var textures := {}
var active_inputs := {}
var gesture := ""
var start := Vector2.ZERO
var action := ""
var origin := HOME
var distance := 1.0
var glide: Tween

var relief
var ship
var shown_era:=0
var landing:=false
var start_strip:=0.
var drag_strip:=0.
var elapsed:=0.
var duration:=0.
var preview_alpha:=1.
var hold_time:=0.
var pad:=Vector2.ZERO
var bleed:=Vector2.ZERO
var extra:=Vector2.ZERO
var fit:=1.
signal preview_changed(amount:float)

# Rendering fills the viewport. Cards stay in logical units around its center.
static func inset_for(view:Vector2)->Vector2:
	var safe=preload("res://scripts/runtime_viewport_layout.gd").startup_controls_rect(view)
	var margin=safe.position.max(view-safe.end).min(view*.18)
	return margin.max(Vector2(14,9))

func fit_view(view:Vector2,unit:float,inset:Vector2):
	if unit<=0. or view.x<96. or view.y<96.:return
	cancel_input()
	size=view/unit
	pad=(size-SIZE)*.5
	bleed=(inset/unit).min(pad.max(Vector2.ZERO))
	extra=(pad-bleed).max(Vector2.ZERO)
	fit=maxf((size.x+3.)/SIZE.x,(size.y+3.)/SIZE.y)
	cached_index=-1
	last_card_pos.clear()
	set_camera(camera)

func pixels(z:float)->Vector2:
	return SIZE/EXTENT*(fit+maxf(1.,fit*.72)*(z-1.))

func place_buttons(host:Control):
	for item in host.get_children():
		if item.name in ["Return","RegionBack"]:item.position=Vector2(22,17)-extra
		if item.name=="Records":item.position=Vector2(1130,601)+extra
		if item.name=="Cards":item.position=Vector2(16-extra.x,601+extra.y)
		if item.name=="ReopenAmsa":item.position=Vector2(957,27)+Vector2(extra.x,-extra.y)

func _border():
	# Stretch only plain stretches of the gradient between the painted controls.
	var art=tex("decor")
	var sx=[0.,10.,398.,886.,1272.,1280.]
	var sy=[0.,8.,153.,325.,708.,720.]
	var dx=[-pad.x-1.,10.-extra.x,398.-extra.x,886.+extra.x,1272.+extra.x,1280.+pad.x+1.]
	var dy=[-pad.y-1.,8.-extra.y,153.-extra.y,325.+extra.y,708.+extra.y,720.+pad.y+1.]
	for y in 5:
		for x in 5:
			draw_texture_rect_region(art,Rect2(dx[x],dy[y],dx[x+1]-dx[x],dy[y+1]-dy[y]),Rect2(sx[x],sy[y],sx[x+1]-sx[x],sy[y+1]-sy[y]))


func _ready():
	relief=preload("res://atlas263/relief267.gd").new()
	add_child(relief)
	ship=preload("res://atlas263/vessel267.gd").new()
	add_child(ship)
	relief.sync()

	clip_contents=true
	accent.gradient=Gradient.new()
	accent.gradient.colors=PackedColorArray([Color("efad404d"), Color("8b3a0600")])
	accent.fill=GradientTexture2D.FILL_RADIAL
	accent.fill_from=Vector2(.5,.5)
	accent.fill_to=Vector2(1,.5)
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	set_process(false)
	resized.connect(refresh_map)
	visibility_changed.connect(cancel_input)

func refresh_map():
	if relief:relief.sync()
	queue_redraw()

func start_at(index:int, close_view:bool=false):
	cancel_input()
	era=clampi(index,0,6)
	previous=era
	shown_era=era
	strip=era
	landing=false
	camera=HOME if close_view else WIDE
	selected=-1
	old_panel=""
	fade=1.0
	closing=1.0
	opening=1.0
	hits.clear()
	refresh_map()

static func project_x(x:float)->float:
	var i=0 if x<800 else (1 if x<1270 else 2)
	return remap(x,INFO.raw[i],INFO.raw[i+1],INFO.screen[i],INFO.screen[i+1])

func point(x:float,y:float)->Vector2:
	return (Vector2(project_x(x),y)-Vector2(camera.x,camera.y))*pixels(camera.z)+SIZE*0.5

func set_camera(c:Vector3):
	var z=clampf(c.z,1.0,2.65)
	var h=size*.5/pixels(z)
	camera=Vector3(clampf(c.x,h.x,EXTENT.x-h.x),clampf(c.y,h.y,EXTENT.y-h.y),z)
	refresh_map()

func smooth_to(c:Vector3):
	if glide: glide.kill()
	if reduced_motion:
		set_camera(c)
		return
	glide=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var start_cam=camera
	move_from=last_card_pos
	set_camera(c)
	move_to=plan_cards(era)
	set_camera(start_cam)
	move_ratio=0.
	glide.tween_method(slide_cards.bind(start_cam,c),0.,1.,.32)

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

func present(value:float):
	strip=clampf(value,0.,6.)
	previous=floori(strip)
	shown_era=ceili(strip)
	fade=strip-previous if previous!=shown_era else 1.
	var alpha=1.-smoothstep(0.,.46,absf(strip-era))
	if alpha!=preview_alpha:
		preview_alpha=alpha
		preview_changed.emit(alpha)
	refresh_map()

func settle_strip():
	start_strip=strip
	elapsed=0.
	duration=clampf(absf(strip-era)*.32,.10,.48)
	landing=not reduced_motion and not is_equal_approx(strip,float(era))
	if not landing:present(era)
	set_process(true)

func browse(index:int):
	if glide:glide.kill()
	var next=clampi(index,0,6)
	if next!=era:
		var fading=preview_alpha<.99
		dismiss()
		if fading:old_panel=""
		last_card_pos.clear()
		era=next
		hits.clear()
		browsing_changed.emit(era)
	settle_strip()

func select_site(i:int):
	if i<0 or i>=INFO.sites[era].size(): return
	if i==selected:
		focus_selected()
		repeat_site.emit(INFO.ids[era][i])
		return
	var swap=selected>=0
	selected=i
	old_panel=""
	closing=1.
	if not swap:panel_x=0.
	opening=1.0 if reduced_motion or swap else 0.0
	selection_changed.emit(era,INFO.ids[era][i])
	focus_selected()
	set_process(true)
	queue_redraw()

func focus_selected():
	if selected<0:return
	var row=INFO.sites[era][selected]
	var z=maxf(2.35,camera.z)
	var aim=Vector2(499,338)
	var ctr=Vector2(project_x(row[2]),row[3])+(SIZE*.5-aim)/pixels(z)
	smooth_to(Vector3(ctr.x,ctr.y,z))
	set_process(true)
	queue_redraw()

func _process(dt):
	if selected>=0 and not reduced_motion: pulse=fmod(pulse+dt*.65,1.)
	if not active_inputs.is_empty() and blocked.is_valid() and blocked.call():
		cancel_input()
	if gesture in ["tap","zoom"] and action in ["plus","minus"]:
		hold_time+=dt
		if hold_time>=.31:
			gesture="zoom"
			var z=clampf(camera.z*exp((.87 if action=="plus" else -.87)*minf(dt,.05)),1.,2.65)
			if z!=camera.z:set_camera(Vector3(camera.x,camera.y,z))
			if z>=2.65 or z<=1.:gesture="hold"
	if landing:
		elapsed+=dt
		var q=clampf(elapsed/duration,0.,1.)
		landing=q<1.
		present(lerpf(start_strip,era,1.-pow(1.-q,3.)) if landing else float(era))
	closing=minf(1.0,closing+dt/0.19)
	opening=minf(1.0,opening+dt/0.26)
	if closing>=1.0:old_panel=""
	if not landing and gesture=="" and minf(opening,closing)>=1.0:
		for key in textures.keys():
			if key.begins_with("area") and key!="area"+str(era):textures.erase(key)
		set_process(selected>=0 and not reduced_motion)
	refresh_map()

func tex(key:String)->Texture2D:
	if not textures.has(key): textures[key]=load(Data.ART[key])
	return textures[key]

func label(t:String,p:Vector2,px:int,col:Color,center:bool=true):
	var at=p+Vector2(-BODY.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*0.5 if center else 0.0,px*0.32)
	draw_string_outline(BODY,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color(Color("281709"),.815*col.a))
	draw_string(BODY,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func diamond(p:Vector2,r:float,c:Color):
	draw_colored_polygon(PackedVector2Array([p+Vector2.LEFT*r,p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r]),c)

func in_map(p:Vector2)->bool:
	if not Rect2(109,82,1112,494).has_point(p):return false
	return selected<0 or p.x<896

func direction_mark(c:Vector2,dir:Vector2,k:float,alpha:float,live:bool,j:int):
	# Off-map sites stay selectable via their own frame, never via a line through other settlements.
	var p=c+Vector2(59,-46)*k
	var ink=Color(Color("fff0bb"),alpha)
	draw_circle(p+Vector2(0,2),17,Color(0,0,0,.38*alpha),true,-1,true)
	draw_circle(p,16,Color(Color("efc777"),alpha),true,-1,true)
	draw_circle(p,14,Color(Color("102e3b"),alpha),true,-1,true)
	var side=dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([p+dir*10,p-dir*7+side*7,p-dir*4,p-dir*7-side*7]),ink)
	if live:hits.append([Rect2(p-Vector2(22,22),Vector2(44,44)),"pin"+str(j)])

func plan_cards(index:int):
	var used=[]
	var pins=[]
	for row in INFO.sites[index]:pins.append(point(row[2],row[3]))
	var right=812 if selected>=0 else 1170
	for j in pins.size():
		var row=INFO.sites[index][j]
		var p:Vector2=pins[j]
		var inside=in_map(p)
		var target=(p+Vector2(row[4],row[5])) if inside else p.clamp(Vector2(191,170),Vector2(right-10,506))
		# Keep the offscreen Balhae card clear of the temple when focusing Silla.
		if index==3 and selected==1 and j==0 and not inside:
			target.x-=86.
		var c=target.clamp(Vector2(179,166),Vector2(right,514))
		var best=c
		var cost=INF
		for dx in [0,180,-180,360,-360]:
			for dy in [0,-162,162,324,-324]:
				var test=(c+Vector2(dx,dy)).clamp(Vector2(179,166),Vector2(right,514))
				var dist=test.distance_to(c)
				if not inside:
					if p.y>=576 or p.y<82:dist+=2.*absf(test.y-c.y)
					else:dist+=2.*absf(test.x-c.x)
				for u in used:
					if absf(test.x-u.x)<174 and absf(test.y-u.y)<155:dist+=2000.
				for other in pins:
					if not in_map(other):continue
					if absf(test.x-other.x)<103 and absf(test.y-other.y)<93:dist+=550.
				if dist<cost:
					best=test
					cost=dist
		used.append(best)
	return used

var move_from=[]
var move_to=[]
var move_ratio=1.
var last_card_pos=[]
var cached_layout=[]
var cached_cam=Vector3.ZERO
var cached_index=-1
var cached_selection=-1

func slide_cards(u:float,start_cam:Vector3,end_cam:Vector3):
	move_ratio=u
	set_camera(start_cam.lerp(end_cam,u))

func draw_pins(index:int,alpha:float,live:bool):
	var pins=[]
	for row in INFO.sites[index]:pins.append(point(row[2],row[3]))
	var used=[]
	if live and glide and glide.is_running() and move_ratio<1. and move_from.size()==pins.size() and move_to.size()==pins.size():
		for j in pins.size():used.append(move_from[j].lerp(move_to[j],move_ratio))
	elif live and camera==cached_cam and index==cached_index and selected==cached_selection:
		used=cached_layout
	else:
		used=plan_cards(index)
		if live:
			cached_cam=camera
			cached_index=index
			cached_selection=selected
			cached_layout=used
	if live:last_card_pos=used
	# All leaders sit underneath the cards. Stop short of the frame and keep the terminal dot round.
	for j in pins.size():
		var p:Vector2=pins[j]
		if not in_map(p):continue
		var c:Vector2=used[j]
		var hot=live and selected==j
		var ink=Color(Color("ffe28a" if hot else "fff1d0"),alpha)
		var dx=p.x-c.x
		var dy=p.y-c.y
		var edge=Vector2(signf(dx)*68,0) if absf(dx)*.71>=absf(dy) else Vector2(0,signf(dy)*48)
		var bend=c+edge*1.33
		var line=PackedVector2Array([p,c]) if p.distance_to(c)<122. else PackedVector2Array([p,bend,c+edge])
		draw_polyline(line,Color(.08,.09,.08,.84*alpha),5,true)
		draw_polyline(line,ink,2,true)
		if hot and not reduced_motion:draw_arc(p,12+14*pulse,0,TAU,40,Color(ink,alpha*(1.-pulse)),2,true)
		draw_circle(p,10,ink,true,-1,true)
		draw_circle(p,8,Color(.06,.1,.16,alpha),true,-1,true)
		draw_circle(p,5,ink,true,-1,true)
		if live:hits.append([Rect2(p-Vector2(22,22),Vector2(44,44)),"pin"+str(j)])
	for j in pins.size():
		var row=INFO.sites[index][j]
		var p:Vector2=pins[j]
		var c:Vector2=used[j]
		var hot=live and selected==j
		var scale_k=1.07 if hot else .94
		var bounds=Rect2(c-Vector2(76,55),Vector2(152,128))
		draw_texture_rect(tex("pin"+str(row[1])+("1" if hot else "0")),Rect2(c-Vector2(95,76)*scale_k,Vector2(190,162)*scale_k),false,Color(Color.WHITE,alpha))
		if index==0 and unread_sites.has(INFO.ids[0][j]):
			var badge_pos=(c-Vector2(64,43)*scale_k).round()
			draw_texture_rect(CODEX_NEW,Rect2(badge_pos,Vector2(53,23)),false,Color(Color.WHITE,alpha))
		if live:
			cards[INFO.ids[index][j]]=bounds
			hits.append([bounds,"pin"+str(j)])
		if not in_map(p):direction_mark(c,(p-c).normalized(),scale_k,alpha,live,j)


func draw_panel(key:String,x:float,a:float):
	draw_texture(tex(key),Vector2(913+x+(1.0-a)*(38 if x==0 else -38),189+(1.0-a)*8),Color(Color.WHITE,a))

func draw_ribbon():
	var pos=strip
	var offset=640-clampf(strip,2,4)*157
	draw_line(Vector2(179,629),Vector2(1101,629),Color("d7bb8690"),1.5,true)
	for i in 7:
		var x=offset+i*157
		if x<246 or x>1034: continue
		var k=clampf(1-absf(pos-i),0,1)
		if k>0:
			var poly=PackedVector2Array([Vector2(x-75,641),Vector2(x-65,632),Vector2(x+65,632),Vector2(x+75,641),Vector2(x+65,684),Vector2(x,694),Vector2(x-65,684),Vector2(x-75,641)])
			var fill=PackedColorArray()
			for v in poly:fill.append(Color(Color("b56c24" if v.y<650 else "56260d"),k))
			draw_polygon(poly,fill)
			draw_texture_rect(accent,Rect2(x-83,615,166,92),false,Color(Color.WHITE,k))
			draw_polyline(poly,Color(Color("f6c284"),k),2,true)
		if i>opened_era:
			draw_circle(Vector2(x,629),12,Color("2e261c"))
			draw_texture_rect(GOLD if k>.5 else SILVER,Rect2(x-14,615,28,28),false)
		else:
			diamond(Vector2(x,629),6+k*5,Color("402815"))
			diamond(Vector2(x,629),4+k*4,Color("ffd376"))
			if k>.95 and not reduced_motion:diamond(Vector2(x,629),7,Color(1,1,.9,.85*sin(PI*fade)))
		label(INFO.eras[i],Vector2(x,660),roundi(22+k*3),Color("ffdf91" if k>0.5 else "eee8d8"))
		hits.append([Rect2(x-77,603+extra.y,154,107),"era"+str(i)])
	for d in [-1,1]:
		var x=640+d*452
		var opacity=0.24 if era+d<0 or era+d>6 else 1.0
		draw_polyline(PackedVector2Array([Vector2(x-d*7,644),Vector2(x+d*3,654),Vector2(x-d*7,664)]),Color(Color("ffe6af"),opacity),3,true)
		hits.append([Rect2(x-30,620+extra.y,60,72),"prev" if d<0 else "next"])

func _draw():
	cards.clear()
	hits.clear()
	draw_set_transform(pad)
	var f=smoothstep(0.0,1.0,fade)
	for pair in [[previous,1-f],[shown_era,f]]:
		var idx=pair[0]
		if idx==2 and pair[1]>0.01:
			var p=point(INFO.gaya[0],INFO.gaya[1])
			if Rect2(30,50,1170,530).has_point(p): label("가야",p,23,Color(Color("fff4e2"),pair[1]))
	var front=previous if fade<.5 else shown_era
	var visibility=1. if previous==shown_era else smoothstep(.0,.44,absf(fade-.5))
	if visibility>.001:draw_pins(front,visibility,front==era)
	ship.sync()
	_border()
	label(INFO.eras[front],Vector2(640,50-extra.y),30,Color(Color("fff2cb"),maxf(.32,visibility)))

	var locked=[camera.z>=2.6499,camera.z<=1.0001,camera.is_equal_approx(WIDE)]
	for j in 3:
		if locked[j]:draw_circle(Vector2(56-extra.x,412+extra.y+j*71),29,Color("102638aa"),true,-1,true)
		hits.append([Rect2(22-extra.x,379+extra.y+j*71,68,66),"block" if locked[j] else ["plus","minus","home"][j]])
	if not old_panel.is_empty(): draw_panel(old_panel,old_x,1-smoothstep(0,1,closing))
	if selected>=0 and era!=external_era and preview_alpha>.01:
		draw_set_transform(pad,0,Vector2.ONE)
		draw_panel("panel"+str(INFO.sites[era][selected][1]),panel_x,preview_alpha*smoothstep(0,1,opening))
		hits.append([Rect2(934+panel_x,230,305,349),"block"])
		hits.append([Rect2(1180+panel_x,250,62,64),"close"])
		if opening>.85 and preview_alpha>.85:
			if era>opened_era:
				draw_texture_rect(SILVER,Rect2(989+panel_x,521,34,34),false)
				draw_string(BODY,Vector2(1032+panel_x,546),"시대 개막 전",HORIZONTAL_ALIGNMENT_CENTER,133,24,Color("553b29"))
			else:diamond(Vector2(1087+panel_x,538),7,Color("97582d"))
	draw_set_transform(pad+Vector2(0,extra.y))
	draw_ribbon()

func artifact_rect(key:String)->Rect2:
	if cards.has(key):return get_global_transform()*Rect2(cards[key].position+pad,cards[key].size)
	if era!=0 or not INFO.ids[0].has(key):return Rect2()
	var row=INFO.sites[0][INFO.ids[0].find(key)]
	var c=(point(row[2],row[3])+Vector2(row[4],row[5])).clamp(Vector2(140,154),Vector2(1180,541))
	return get_global_transform()*Rect2(pad+c-Vector2(76,55),Vector2(152,128))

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
	var now=Vector2(c.x,c.y)+((base-SIZE*0.5)/pixels(c.z)-(p-SIZE*0.5)/pixels(z))
	set_camera(Vector3(now.x,now.y,z))

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not active_inputs.is_empty():cancel_input()

func cancel_input():
	active_inputs.clear()
	gesture=""
	hold_time=0.
	action=""
	landing=false
	if strip!=era:present(era)
	if glide: glide.kill()
	queue_redraw()

func press(id:int,p:Vector2):
	if active_inputs.size()>=2: return
	hold_time=0.
	if glide and hit(p)!="block": glide.kill()
	active_inputs[id]=p
	origin=camera
	if active_inputs.size()==2:
		var pair=active_inputs.values()
		start=(pair[0]+pair[1])*0.5
		distance=maxf(1.0,pair[0].distance_to(pair[1]))
		if gesture=="slide":settle_strip()
		gesture="pinch"
	else:
		start=p
		action=hit(p)
		if action in ["plus","minus"]:set_process(true)
		gesture="tap"

func move(id:int,p:Vector2):
	if not active_inputs.has(id): return
	active_inputs[id]=p
	if gesture=="pinch" and active_inputs.size()==2:
		var pair=active_inputs.values()
		zoom_at(origin,start,(pair[0]+pair[1])*0.5,pair[0].distance_to(pair[1])/distance)
		return
	if gesture in ["tap","zoom"] and action in ["plus","minus"]:
		if hit(p)!=action:gesture="hold"
		return
	if gesture=="tap" and start.distance_to(p)>7:
		gesture="slide" if start.y>=596+extra.y else ("hold" if action=="block" else "pan")
		drag_strip=strip
	if gesture=="slide":
		landing=false
		present(drag_strip+(start.x-p.x)/157.)
	elif gesture=="pan": zoom_at(origin,start,p,1.0)

func release(id:int,p:Vector2):
	if not active_inputs.has(id): return
	active_inputs.erase(id)
	var finished=gesture
	gesture="" if active_inputs.is_empty() else "hold"
	if finished=="tap" and p.distance_to(start)<=12: activate(action)
	if finished=="slide":
		var dx=p.x-start.x
		if absf(dx)>30:browse(era-signi(roundi(dx))*maxi(1,roundi(absf(dx)/157)))
		else:settle_strip()
		queue_redraw()

func _gui_input(event:InputEvent):
	if blocked.is_valid() and blocked.call():
		if not active_inputs.is_empty():cancel_input()
		return
	if event.device==InputEvent.DEVICE_ID_EMULATION: return
	if not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag): return
	if size.x<=0 or size.y<=0: return
	var p=event.position-pad
	if event is InputEventScreenTouch:
		if event.canceled:
			if gesture=="slide":
				active_inputs.clear()
				gesture=""
				settle_strip()
			else:cancel_input()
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
