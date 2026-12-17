extends Control

const ROOT = "res://assets/ui/folio181/"
const RANKS = ["normal", "elite", "rare"]
const LABELS = ["일반", "정예", "레어"]
const COLORS = [Color("c0ebdc"), Color("84d9ff"), Color("ffce69")]
const PAPER = Color("ffebbc")
var app
var rank := 0
var age := -1.0
var serial := -1
var layer := Control.new()
var panel := Control.new()
var action: Button
var skip: Button
var options: Array[Button] = []
var art := {}
var mist: GradientTexture2D

func _ready():
	name = "HaedongFolio"
	mouse_filter = MOUSE_FILTER_STOP
	for key in ["pavilion","folio-closed","folio-cracked","folio-open","hero-eulji","status-locked"]:
		art[key] = load(ROOT+key+(".svg" if key=="status-locked" else ".png"))
	mist = GradientTexture2D.new()
	mist.fill = GradientTexture2D.FILL_RADIAL
	mist.fill_from = Vector2(.5,.5)
	mist.fill_to = Vector2(1,.5)
	mist.width = 128
	mist.height = 128
	mist.gradient = Gradient.new()
	mist.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	add_child(layer)
	layer.size = Vector2(1200,560)
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.draw.connect(paint)
	layer.add_child(panel)
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	var back = QuestRewards.art_button(app,self,"FolioBack",Rect2(0,0,62,62),app.close_modal,"")
	app.picture(back,preload("res://assets/ui/combat-stone-00119/back.png"),Rect2(4,4,54,54))
	for j in 3:
		options.append(make_button(panel,"Rank"+str(j),LABELS[j],Rect2(438+j*110,425,104,40),choose.bind(j)))
	action = make_button(panel,"SummonOnce","1회 소환",Rect2(480,478,240,62),start)
	skip = make_button(layer,"SkipSummon","건너뛰기",Rect2(975,485,178,54),finish)
	resized.connect(fit)
	fit()
	choose(0)
	reset()

func fit():
	var k = minf(size.x/1200.,size.y/560.)
	layer.scale = Vector2.ONE*k
	layer.position = (size-layer.size*k)*.5
	$FolioBack.scale = Vector2.ONE*k
	$FolioBack.position = Vector2(23,9)*k
	queue_redraw()

func make_button(parent,id,text,rect,callback):
	var btn = QuestRewards.art_button(app,parent,id,rect,callback,"")
	btn.text = text
	btn.add_theme_font_override("font",FigmaArt.BODY)
	btn.add_theme_font_size_override("font_size",24)
	btn.add_theme_color_override("font_color",PAPER)
	return btn

func style(btn,active):
	for state in ["normal","hover","pressed","focus"]:
		var style = VillageHudArt.panel(Color("744627") if active else Color("162232e8"),10)
		style.set_border_width_all(2)
		style.border_color = Color("e6be76") if active else Color("7b858b")
		if state=="pressed":style.bg_color=Color("473023")
		btn.add_theme_stylebox_override(state,style)

func choose(i):
	rank=i
	for j in options.size():style(options[j],j==rank)
	style(action,true)
	style(skip,false)
	layer.queue_redraw()

func reset():
	app.audio.stop_summon()
	age=-1.
	action.text="1회 소환"
	for btn in options:btn.show()
	skip.hide()
	panel.show()
	layer.queue_redraw()

func start():
	if age>=2.1:
		reset()
		return
	if age>=0.:return
	panel.hide()
	age=0.
	serial=app.audio.start_summon()
	skip.show()
	layer.queue_redraw()

func finish():
	if age<0. or age>=2.1:return
	app.audio.stop_summon()
	reveal()

func reveal():
	age=2.1
	skip.hide()
	action.text="확인"
	for btn in options:btn.hide()
	panel.show()
	layer.queue_redraw()

func _exit_tree():
	if is_instance_valid(app.audio) and serial==app.audio.summon_serial:app.audio.stop_summon()

func _process(delta):
	if not app.application_active or age<0. or age>=2.1:return
	var prev=age
	age+=delta
	for j in 3:
		var at=[.23,.90,1.67][j]
		if prev<at and age>=at:app.audio.summon_marker(serial,["page","ink",RANKS[rank]][j])
	if age>=2.1:reveal()
	layer.queue_redraw()

func _draw():
	if art.is_empty():return
	var tex=art.pavilion
	var extent=tex.get_size()*maxf(size.x/tex.get_width(),size.y/tex.get_height())
	draw_texture_rect(tex,Rect2((size-extent)*.5,extent),false)
	draw_rect(Rect2(Vector2.ZERO,size),Color(.07,.035,.02,.14))
	var k=layer.scale.x
	draw_string(FigmaArt.BODY,Vector2(99,52)*k,"해동의 서",0,-1,roundi(32*k),PAPER)

func stamp(tex,pt,w,opacity=1.,tone=Color.WHITE):
	var box=tex.get_size()*(float(w)/tex.get_width())
	layer.draw_texture_rect(tex,Rect2(pt-box*.5,box),false,Color(tone,opacity))

func word(value,at,sz,col):
	for off in [Vector2(1,2),Vector2.ZERO]:
		layer.draw_string(FigmaArt.BODY,at+off-Vector2(250,0),value,HORIZONTAL_ALIGNMENT_CENTER,500,sz,Color(.08,.03,.014,col.a) if off!=Vector2.ZERO else col)

func page(origin,phase,width,height,cover):
	# Sweep a textured leaf around the binding. A lag at the free edge bends the sheet.
	var tex=art["folio-cracked"] if cover else art["folio-open"]
	var bend=sin(PI*phase)
	var tip=cos(PI*phase)*width
	if absf(tip)>1.:layer.draw_colored_polygon([origin,origin+Vector2(tip,16*bend),origin+Vector2(tip*1.10,height+13*bend),origin+Vector2(0,height)],Color(.13,.06,.01,.37*bend))
	var prev=origin
	var foot=origin+Vector2(0,height)
	for j in range(1,25):
		var u=j/24.
		var theta=PI*phase-.49*bend*u
		var lift=width*(.58*sin(theta)*u+.19*bend*sin(PI*u))
		var top=origin+Vector2(width*u*cos(theta),-lift)
		var low=top+Vector2(19*u*cos(theta),height+.28*lift)
		var x0=(j-1)/24.
		var tint=1.-.33*bend*(1.-u)
		if absf(top.x-prev.x)>.01:
			var uv=PackedVector2Array([Vector2(x0,0),Vector2(u,0),Vector2(u,1),Vector2(x0,1)])
			if not cover:
				for n in 4:uv[n].x=.5+.5*uv[n].x
			var pts=PackedVector2Array([prev,top,low,foot])
			for tri in [[0,1,2],[0,2,3]]:
				var a=tri[0]
				var b=tri[1]
				var c=tri[2]
				if absf((pts[b]-pts[a]).cross(pts[c]-pts[a]))>.1:
					layer.draw_polygon([pts[a],pts[b],pts[c]],[Color(tint,tint,tint,1)],[uv[a],uv[b],uv[c]],tex)
		layer.draw_line(foot,low,Color("d9b87e"),2.,true)
		prev=top
		foot=low

func paint():
	var t=maxf(0.,age)
	var accent=COLORS[rank]
	if age<0.:
		for j in 3:
			var x=423+j*177
			layer.draw_style_box(VillageHudArt.panel(Color("244969dd") if j==0 else Color("221f1fea"),12),Rect2(x-83,77,166,47))
			word(["선사 시대","고조선","삼국 · 가야"][j],Vector2(x+10 if j else x,109),22,PAPER if j==0 else Color("c2b9a7"))
			if j>0:stamp(art["status-locked"],Vector2(x-55,100),19)
		word("시연할 등급을 선택하세요",Vector2(600,409),22,PAPER)
	if t<.29:
		var pulse=sin(PI*minf(1.,t/.26))
		stamp(art["folio-closed"],Vector2(600,257),296+9*pulse,1.-smoothstep(.16,.28,t))
		stamp(art["folio-cracked"],Vector2(600,257),296+9*pulse,smoothstep(.12,.23,t)*(1.-smoothstep(.24,.29,t)))
		stamp(mist,Vector2(600,282),102,pulse*.56,Color("ff5426"))
	var open=smoothstep(.21,.6,t)
	var cy=302+123*smoothstep(.45,1.46,t)
	if open>0:
		stamp(art["folio-open"],Vector2(600,cy),454,open)
		for j in 3:
			var u=(t-.23-.155*j)/.36
			if u>=0. and u<1.:page(Vector2(600,cy-75),u,187,146,j==0)
	if t<.90:return
	var rise=smoothstep(.9,1.63,t)
	var clear=smoothstep(1.48,2.1,t)
	var face=smoothstep(1.43,1.99,t)
	stamp(mist,Vector2(600,cy),226,rise*.63,accent)
	for j in 42:
		var k=j/41.
		var u=clampf((t-.90-.32*k)*1.64,0.,1.)
		var x=sin(51.*j+u*2.)*u*(42+199*k)
		var y=(140+178*(1.-k))*u
		stamp(mist,Vector2(600+x,cy-y),65+176*u,(1.-clear)*sin(u*2.)*.72,Color("1c1314"))
	stamp(art["hero-eulji"],Vector2(600,236+109*(1.-rise)),682,rise,Color("150f13").lerp(Color.WHITE,face))
	if face>0:
		stamp(mist,Vector2(600,365),396,face*.92,Color("16100f"))
		word("고구려   ·   "+LABELS[rank],Vector2(600,333),24,Color(PAPER,face))
		word("을지문덕",Vector2(600,389),58,Color(accent,face))
		word("고구려의 장수",Vector2(600,419),21,Color(PAPER,face))
