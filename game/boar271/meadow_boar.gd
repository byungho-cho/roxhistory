extends Node
const SOUND=[preload("res://boar271/land.wav"),preload("res://boar271/call.wav"),preload("res://boar271/sniff.wav")]
signal sound_played(index:int,db:float)
var h
var rng:=RandomNumberGenerator.new()
var player:=AudioStreamPlayer.new()
var age:=0.
var idle:=0.
var mode:="entry"
var cooldown:=0.
var birds:=10.
var breath:=10.
var glint:=10.
var timers:=[]
var origin:=Vector2.ZERO
var sky:=Vector2.ZERO
var unit:=1.
var nose:=Vector2.ZERO
var start:=Vector2.ZERO
var mist:=GradientTexture2D.new()
var fx_age:=5.
var last_idx:=-1
var camera_delta:=0.
var consumed:={}
var repeat_in:=10.
var touch_flash:Tween
var pressed_id:=-99

func _ready():
	h=get_parent()
	rng.randomize()
	player.bus="SFX"
	add_child(player)
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0,.36,1])
	ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.68),Color(1,1,1,0)])
	mist.gradient=ramp
	mist.width=64
	mist.height=64
	mist.fill=GradientTexture2D.FILL_RADIAL
	mist.fill_from=Vector2(.5,.5)
	mist.fill_to=Vector2(1,.5)
	reset_clocks()

func reset_clocks():
	timers=[rng.randf_range(3,6),rng.randf_range(5,9),rng.randf_range(8,14),10.]

func sound(index:int,db:float):
	if h.static_motion:return
	player.stream=SOUND[index]
	player.volume_db=db
	player.play()
	sound_played.emit(index,db)

func quiet():
	player.stop()
	repeat_in=10.
	if h.backdrop:h.backdrop.position.y-=camera_delta
	camera_delta=0.
	fx_age=5.
	birds=10.
	breath=10.
	glint=10.
	idle=0.
	mode="idle"
	age=0.
	reset_clocks()
	if h.breath_layer:h.breath_layer.queue_redraw()

func react(full:bool):
	if h.static_motion:return
	if not full and (cooldown>0. or mode=="boss" or (mode=="entry" and age<2.55)):return
	if full and mode=="entry" and age>=1.30 and age<2.22:
		# The opening roar is still visible. Do not restart it.
		mode="boss"
		age-=28./24.
		cooldown=2.4
		return
	if full and mode=="boss":return
	quiet()
	mode="boss" if full else "touch"
	cooldown=2.4 if full else 1.7

func hit(event:InputEvent)->bool:
	var id:int=event.index if event is InputEventScreenTouch else -1
	if not event.pressed:
		if pressed_id==id:
			pressed_id=-99
			return true
		return false
	if not h.entry_finished or h.static_motion or not h.visible:return false
	var p:Vector2=h.get_global_transform().affine_inverse()*event.position
	var local:Vector2=(p-h.boar.position)/unit
	if local.y<77 or local.y>336 or local.x<25 or local.x>300:return false
	if ((local-Vector2(166,218))/Vector2(128,122)).length_squared()>1. and not Rect2(26,164,91,100).has_point(local):return false
	if h.page:
		for button in h.page.find_children("*","BaseButton",true,false):
			if button.is_visible_in_tree() and button.get_global_rect().has_point(event.position):return false
	if is_instance_valid(h.enemy_info) and h.enemy_info.is_visible_in_tree() and h.enemy_info.get_global_rect().has_point(event.position):return false
	pressed_id=id
	if touch_flash and touch_flash.is_valid():touch_flash.kill()
	h.boar.self_modulate=Color(1.32,1.19,1.09)
	touch_flash=h.boar.create_tween()
	touch_flash.tween_property(h.boar,"self_modulate",Color.WHITE,.16)
	if mode in ["idle","dip"]:react(true)
	return true

func stand_down():
	var from:int=h.frame_index
	quiet()
	if from>=35 and from<=63:
		age=clampf((maxi(53,from)-53)/49.,0.,.42)
		mode="recover"

func advance(dt:float):
	if h.static_motion:return
	repeat_in-=dt
	var prev:=age
	age+=dt
	birds+=dt
	breath+=dt
	glint+=dt
	fx_age+=dt
	cooldown=maxf(0.,cooldown-dt)
	if mode=="entry":
		age=h.elapsed+h.idle_elapsed+dt
		if prev<.625 and age>=.625:
			fx_age=0.
			sound(0,-3.)
	var full:=mode in ["entry","boss"]
	if full or mode=="touch":
		var call_start:=28./24. if mode=="entry" else 0.
		if prev<call_start+.29 and age>=call_start+.29:
			if full:repeat_in=9.71
			birds=0.
			sound(1,-4. if full else -8.)
		if prev<call_start+.44 and age>=call_start+.44:
			breath=0.
			glint=0.
			start=origin+Vector2(-114,-175)*unit
		var stop:=call_start+(47./24. if full else 1.24)
		if age>=stop:
			mode="idle"
			age=0.
			reset_clocks()
	elif mode=="idle":
		idle+=dt
		for j in 4:timers[j]-=dt
		if repeat_in<=0.:
			react(true)
		elif timers[2]<=0. and repeat_in>1.2:
			mode="dip"
			age=0.
			timers[2]=rng.randf_range(8,14)
		elif timers[1]<=0. and repeat_in>1.:
			breath=0.
			start=origin+Vector2(-125,-106)*unit
			sound(2,-6.)
			timers[1]=rng.randf_range(5,9)
		elif timers[0]<=0. and repeat_in>.7:
			mode="tail"
			age=0.
			timers[0]=rng.randf_range(3,6)
	elif age>=(.43 if mode=="recover" else (.66 if mode=="tail" else 1.16)):
		mode="idle"
		age=0.
	if fx_age<=.16 or camera_delta!=0.:
		var a:=clampf(fx_age/.12,0.,1.)
		var shake:=sin(TAU*1.4*a)*3.35*(1.-a)*unit
		h.backdrop.position.y+=shake-camera_delta
		camera_delta=shake
	if fx_age<.72+dt or breath<.66+dt or glint<.42+dt:h.breath_layer.queue_redraw()

func frame()->int:
	if mode=="entry":return mini(74,int(age*24.+.0001))
	if mode=="boss":return mini(74,28+int(age*24.))
	if mode=="touch":
		if age<.37:return 29+int(age*29.)
		if age<.65:return 40+int((age-.37)*23.)
		return mini(74,49+int((age-.65)*44.))
	if mode=="recover":return mini(74,53+int(age*49.))
	if mode=="tail":return 29+roundi(4.*sin(PI*age/.66))
	if mode=="dip":return 72-roundi(10.*sin(PI*age/1.16))
	return 75+int(fposmod(idle,1.5)*12.)

func layout(base:Vector2,u:float):
	origin=base
	unit=u
	var phase:=clampf(age/.625,0.,1.) if mode=="entry" else 1.
	var idx:=frame()
	if h.static_motion:
		h.boar.texture=h.HQ
		h.boar.size=Vector2.ONE*278.*unit
		h.boar.position=base-Vector2(138.,251.)*unit
		h.frame_index=-2
	else:
		if idx!=h.frame_index:
			h.frame_index=idx
			h.boar_frame.atlas=h.PAGES[idx/25]
			h.boar_frame.region=Rect2(Vector2(idx%5,(idx%25)/5)*h.CELL,h.CELL)
		h.boar.size=h.CELL*unit
		h.boar.position=base-Vector2(156.,337.)*unit
	var left:=1.-phase
	var travel:=left*left/.48 if left<.24 else left-.12
	var stride:float=(h.size.x+133.*unit-base.x)*travel/.88
	var arc:=maxf(0.,1.-pow(absf(2.*phase-1.),2.38))
	var lift:=0.
	if idx<15 and not h.static_motion:
		lift=337.-float(h.SOLE[idx])-arc*87.
	h.boar.position+=Vector2(stride,lift*unit)
	h.shadow.size=Vector2(258,46)*unit*lerpf(1.,.66,arc)
	h.shadow.position=base+Vector2(stride,2.*unit)-h.shadow.size*.5
	h.shadow.modulate.a=lerpf(.91,.26,arc)
	if not h.entry_finished:h.paint_uniform("arrival",1.-smoothstep(0.,h.ENTRY_END,h.elapsed))
	if h.static_motion:return
	if idx!=last_idx and glint<.4:h.breath_layer.queue_redraw()
	last_idx=idx

func cloud(c:CanvasItem,at:Vector2,rad:Vector2,tint:Color):
	c.draw_texture_rect(mist,Rect2(at-rad,rad*2.),false,tint)

func paint(c:CanvasItem):
	if h.static_motion:return
	c.draw_set_transform(origin,0,Vector2.ONE*unit)
	if fx_age<.67:
		for side in [-1,1]:
			var delay:=.0 if side<0 else .069
			var u:=clampf((fx_age-delay)/.53,0.,1.)
			if u<=0. or u>=1.:continue
			for i in 17:
				var q:=clampf((u-(i%3)*.048)*1.14,0.,1.)
				var a:=sin(PI*sqrt(q))
				var x:float=side*(57.+14.*sin(i*53.)+(1.-pow(1.-q,2.))*(42.+39.*absf(cos(i*1.7))))
				var p:=Vector2(x,-2.-sin(q*PI)*(.32+absf(cos(7.2*i)))*18.)
				if i%3==0:
					p.y-=sin(q*PI)*12.
					c.draw_line(p,p+Vector2(side*4.,sin(i+q*TAU)*5.),Color("889839" if i%2 else "6e4b32",.86*a),2.2,true)
				else:
					cloud(c,p,Vector2(16.+q*14.,9.+q*9.),Color("dca359",.25*a))
					cloud(c,p-Vector2(0,2),Vector2(12.+q*12.,8.+q*9.),Color("ffe6ae",.46*a))
			for i in 7:
				var p:=Vector2(side*(100.+i*5.),5.+sin(i*2.)*2.)
				var bend:=sin(u*TAU)*7.*(1.-u)
				c.draw_line(p,p+Vector2(side*(bend+1.),-6.-i*.34),Color("749c27",.76*sin(u*PI)),1.4,true)
	if breath<.57:
		var tip:Vector2=(start-origin)/unit
		for i in 8:
			var u:=clampf((breath-i*.018)/.42,0.,1.)
			var puff:=tip+Vector2(-10.-u*(38.+i*3.),-sin(u*1.7)*(12.+i*2.6)+3.*sin(i*9.))
			cloud(c,puff,Vector2(8.+13.*u,5.+10.*u),Color("fff8d9",.175*sin(PI*sqrt(u))))
	if glint<.30 and h.frame_index in range(38,55):
		var nose_y:float=[150,154,146,141,142,147,137,132,137,136,141,131,134,138,141,140,151][h.frame_index-38]
		var tip:=Vector2(-73,nose_y-332.)
		var a:=sin(PI*glint/.30)
		cloud(c,tip,Vector2.ONE*15.,Color("ffd584",.43*a))
		for d in [Vector2(.95,.30),Vector2(-.30,.95)]:
			c.draw_line(tip-d*9.*a,tip+d*9.*a,Color("fff9cf",a),1.25,true)
		cloud(c,tip,Vector2.ONE*4.,Color(1,1,1,a))
	c.draw_set_transform(Vector2.ZERO)
