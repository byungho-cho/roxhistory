extends AudioStreamPlayer
# Guide narration follows visible prompt changes, never the simulation tick.
const STORIES=["village_welcome","village_wood_reward","village_stone_reward","village_chief_reward","village_first_visitor","village_first_resident","village_chief_upgrade"]
const SAME={"hud_wood":"intro_point_tree","hud_stone":"intro_point_rock","hud_plot":"intro_plot","hud_check":"intro_check","hud_farmer_confirm":"first_farmer_offer"}
var app
var lines:Dictionary
var anchor
var screen=""
var key=""
var delay=0.
var gain=0.
var volume_before=0.
var bgm=-1
var overlay_source
var waiting=false

func _ready():
	app=get_parent()
	bus=&"SFX"
	bgm=AudioServer.get_bus_index("BGM")
	lines=JSON.parse_string(FileAccess.get_file_as_string("res://data/ayun650.json"))
	add_to_group("ayun650")

func reset():
	clear()
	if app.settings.has_section("ayun650"):app.settings.erase_section("ayun650")
	app.settings.save(app.prefs_path)

func clear():
	stop()
	waiting=false
	key=""
	anchor=null

func guide_text(source,line):
	var id=lines.get(line.replace("‘","").replace("’","").replace(" ","").replace(".","").replace("!",""),"")
	if id!="":offer(source,id)
	elif source==anchor:clear()

func offer(source,id):
	var s=app.model.state
	if id!="first_welcome" and (s.get("tutorial_skipped",false) or not s.get("guided_intro",false) or s.get("hunt_ch1_completed",{}).get("ch1-05",false)):return
	if id.begins_with("meadow") and s.get("hunt_ch1_completed",{}).get("ch1-"+id.substr(11,2),false):return
	if not is_instance_valid(source) or not source.is_inside_tree():return
	if id.begins_with("hud_") or id.begins_with("intro_"):
		if app.modal and id not in ["hud_upgrade_confirm","hud_farmer_confirm","hud_resident_accept"]:return
		if is_instance_valid(anchor) and (key.begins_with("village_") or key=="first_farmer_offer"):return
	if source==anchor and id==key:return
	if source==anchor:clear()
	if app.settings.get_value("ayun650",SAME.get(id,id),false):return
	clear()
	screen=app.screen
	key=id
	anchor=source
	overlay_source=app.overlay
	delay=.45 if id.begins_with("meadow") else .12
	waiting=true

func _process(dt):
	if not key.is_empty():
		if not is_instance_valid(anchor) or not anchor.is_visible_in_tree() or screen!=app.screen or not app.application_active or app.overlay!=overlay_source or AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")) or is_instance_valid(app.history_view) or is_instance_valid(app.era_view):
			clear()
		elif waiting:
			delay-=dt
			if delay<=0.:
				waiting=false
				stream=load("res://assets/ayun650/"+key+".wav")
				if stream:
					app.settings.set_value("ayun650",SAME.get(key,key),true)
					app.settings.save(app.prefs_path)
					play()
		elif not playing:clear()
	if bgm<0:return
	var target=-3.5 if playing else 0.
	if gain==0. and target==0.:return
	var level=AudioServer.get_bus_volume_db(bgm)
	if not is_equal_approx(level,volume_before+gain):volume_before=level
	gain=move_toward(gain,target,dt*14.)
	AudioServer.set_bus_volume_db(bgm,volume_before+gain)

func _exit_tree():
	if gain!=0. and bgm>=0:AudioServer.set_bus_volume_db(bgm,volume_before)
