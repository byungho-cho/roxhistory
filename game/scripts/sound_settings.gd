class_name SoundSettings
extends RefCounted

const CHANNELS := [
	["bgm", "배경음", "시작 화면 · 마을 · 사냥의 배경음악", [&"BGM"]],
	["sfx", "효과음", "메뉴 · 알림 · 채집 · 주변 환경 소리", [&"SFX", &"Environment"]],
	["combat", "전투음", "타격 · 기술 · 피격 등 전투 효과", [&"Combat"]],
]
const SPEAKER_EDGE_INSET := 8
const BGM_REFERENCE_GAIN := .90 # D0029's pre-reduction -0.91515 dB reference.
const BGM_MIX := .70

static func apply(prefs: ConfigFile, hunting:=false) -> void:
	var master: bool = prefs.get_value("app", "sound", true)
	for channel in CHANNELS:
		var level := clampf(float(prefs.get_value("app", channel[0] + "_volume", 100)), 0, 100)
		apply_channel(channel, master and prefs.get_value("app", channel[0], true), level, hunting)

static func apply_channel(channel: Array, enabled: bool, level: float, hunting:=false) -> void:
	for bus in channel[3]:
		var index := AudioServer.get_bus_index(bus)
		var profile_gain := BGM_REFERENCE_GAIN*BGM_MIX if bus == &"BGM" else 1.0
		var trim := -6.5 if hunting and bus==&"Combat" else 0.0
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(level / 100, .0001)*profile_gain)+trim)
		AudioServer.set_bus_mute(index, not enabled or level == 0)


static func open(app: Node, return_action := Callable()) -> void:
	var ui:=preload("res://scripts/field_skin.gd").new(app)
	ui.begin("사운드 설정",558.,Callable() if return_action.is_valid() else app.show_game_settings,"ModalClose","SoundSettingsBack")
	var master:=new_speaker(ui,ui.panel,"MasterSoundSwitch","전체 사운드",Vector2(625,94))
	ui.label(ui.panel,"전체 사운드",Rect2(47,95,340,54),21,ui.text)
	var master_text:=ui.label(ui.panel,"",Rect2(515,95,106,54),17,ui.bright,true)
	var cards: Array[Panel]=[]
	var amounts: Array[Label]=[]

	var sliders: Array[HSlider] = []
	var switches: Array[DemoButton] = []
	var refresh := func():
		var master_on: bool = app.settings.get_value("app", "sound", true)
		master_text.text = "전체 켜짐" if master_on else "전체 꺼짐"
		master.set_meta("on",master_on)
		master.queue_redraw()
		for i in CHANNELS.size():
			var key: String = CHANNELS[i][0]
			var on: bool = app.settings.get_value("app", key, true)
			sliders[i].editable = master_on and on
			switches[i].disabled = not master_on
			switches[i].set_meta("on",master_on and on)
			switches[i].queue_redraw()
			cards[i].modulate=Color.WHITE if master_on else Color("b9bfca")
			sliders[i].modulate=Color.WHITE if master_on and on else Color("89919d90")
			amounts[i].text=("%d%%"%sliders[i].value) if master_on and on else "꺼짐"
	master.pressed.connect(func():
		if app.set_audio_preference("sound", not app.settings.get_value("app", "sound", true)):
			refresh.call())

	var knob := GradientTexture2D.new()
	knob.width=26
	knob.height=26
	knob.fill=GradientTexture2D.FILL_RADIAL
	knob.fill_from=Vector2(.5,.5)
	knob.fill_to=Vector2(1,.5)
	var grad:=Gradient.new()
	grad.offsets=PackedFloat32Array([0.,.4,.44,.67,.72,.82,.91,1.])
	grad.colors=PackedColorArray([Color.WHITE,ui.bright,ui.tile,ui.tile,ui.text,ui.edge,Color("0d1b25"),Color.TRANSPARENT])
	knob.gradient=grad
	for index in CHANNELS.size():
		var channel:Array=CHANNELS[index]
		var key:String=channel[0]
		var card:Panel=ui.W.pane(ui.panel,Rect2(30,156+105*index,660,96),ui.tile,Color(ui.edge,.32),10,0)
		cards.append(card)
		ui.channel_icon(card,["music","wave","swords"][index],Vector2(39,48))
		ui.label(card,channel[1],Rect2(82,7,96,37),20,ui.text)
		ui.label(card,["마을과 사냥터의 음악","메뉴 · 알림 · 채집 · 주변 소리","타격 · 스킬 · 피격"][index],Rect2(168,9,369,34),16,ui.soft,false,500)
		var toggle:=new_speaker(ui,card,"Toggle"+key,channel[1],Vector2(595,20))
		switches.append(toggle)
		toggle.pressed.connect(func():
			if app.set_audio_preference(key, not app.settings.get_value("app", key, true)):
				refresh.call())
		var slider:=preload("res://scripts/sound_volume_slider.gd").new()
		slider.name="Volume"+key
		slider.accessibility_name=channel[1]+" 음량"
		slider.position=Vector2(76,40)
		slider.size=Vector2(431,49)

		slider.max_value = 100
		slider.step = 1
		slider.scrollable = false
		slider.value = clampi(int(app.settings.get_value("app", key + "_volume", 100)), 0, 100)
		for icon in ["grabber", "grabber_highlight", "grabber_disabled"]:
			slider.add_theme_icon_override(icon, knob)
		for style_name in ["slider", "grabber_area", "grabber_area_highlight"]:
			var track := StyleBoxFlat.new()
			track.bg_color = Color("091727") if style_name == "slider" else ui.bright
			track.content_margin_top = 3
			track.content_margin_bottom = 3
			track.set_corner_radius_all(3)
			slider.add_theme_stylebox_override(style_name, track)
		card.add_child(slider)
		sliders.append(slider)
		var amount:=ui.label(card,"%d%%"%slider.value,Rect2(502,43,86,42),18,ui.bright,true)
		amounts.append(amount)

		slider.drag_started.connect(func(): slider.set_meta("dragging", true))
		slider.value_changed.connect(func(value: float):
			amount.text = "%d%%" % value
			if slider.get_meta("dragging", false):
				apply_channel(channel, true, value, app.screen=="hunt")
			else:
				app.set_audio_preference(key + "_volume", int(value)))
		slider.drag_ended.connect(func(changed: bool):
			slider.set_meta("dragging", false)
			if changed and not app.set_audio_preference(key + "_volume", int(slider.value)):
				apply(app.settings,app.screen=="hunt"))

	refresh.call()

	ui.primary("확인",app.close_modal,482.)

static func new_speaker(ui,parent:Control,id:String,caption:String,pt:Vector2)->DemoButton:
	var b:DemoButton=ui.hit(parent,id,caption,Rect2(pt,Vector2(55,55)),func():pass)
	b.draw.connect(func():
		var active:bool=b.get_meta("on",true)
		var c:=b.size*.5
		var r:=20. if b.button_pressed else 22.
		b.draw_circle(c,r,Color(ui.bright,.14) if active else Color("071321af"),true,-1,true)
		b.draw_arc(c,r,0.,TAU,56,Color(ui.bright,.61) if active else Color(ui.soft,.28),1.3,true)
		ui.glyph(b,c,"audio" if active else "muted",ui.bright if active else ui.soft,.89))
	return b
