extends Node

const DIR="res://assets/dawn158/"
const TITLES=["돌에 날을 세우다","불빛이 닿는 곳","물가에 머문 사람들","바위에 새긴 약속","강 건너 발자국","단군왕검"]
const PLACES=["초원","숲길","반구대 물가","바위산","강 건너 발자국","단군왕검"]
const LOCATIONS=["연천 전곡리","단양 금굴","반구대 물가","울주 반구대"]
const RELICS=["주먹도끼와 찍개","긁개와 새기개","빗살무늬 토기와 갈돌","가락바퀴와 뼈바늘"]
const VOICES=[
 [2,-6.5,"한결 일행이 처음 나선 사냥길. 오늘은 마을 식구들의 저녁이 걸려 있다."],
 [8,-7.1,"해가 지기 전에 땔감을 모아야 했다."],
 [14,-3.7,"씨앗을 뿌린 사람들에게는, 이제 돌아올 곳이 생겼다."],
 [20,-4.6,"아이가 발견한 길을 따라, 한결 일행이 바위산에 올랐다."],
 [26,-6.2,"돌에 날을 세우던 손으로, 사람들은 마침내 바위에 이야기를 남겼다."],
 [27,-6.7,"이제, 마을 너머의 세상이 열린다."]]
const KEY="dawn158"
var app
var speaker:AudioStreamPlayer
var subtitle:Label
var elapsed=0.
var index=-1
var started=false
var fade:Tween
var pending=""

static func preview(_story:int)->String:
	# Chapters 1-4 no longer play standalone boss previews.
	return ""

static func endings(n:int)->Array:
	return ["end"+str(n)]

static func seen(model,id)->bool:
	return model.state.get(KEY,{}).get(id,false)==true

static func mark(model,id)->bool:
	if seen(model,id):return true
	if model.busy or model.state.is_empty():return false
	var next=model.state.duplicate(true)
	if not next.has(KEY):next[KEY]={}
	next[KEY][id]=true
	if next.get("dawn158_due","")==id:next.erase("dawn158_due")
	return model.commit(next)

var retry_at=0
func _ready():
	app=get_parent()
	speaker=AudioStreamPlayer.new()
	speaker.bus=&"SFX"
	add_child(speaker)
	speaker.finished.connect(voice_finished)

func voice_finished():
	if is_instance_valid(subtitle):subtitle.hide()
	if index==4:
		index=5
		started=false
	elif index==5:index=-1

func silence(soft=false):
	index=-1
	if is_instance_valid(subtitle):subtitle.queue_free()
	subtitle=null
	if fade:fade.kill()
	if soft and speaker.playing:
		fade=create_tween()
		fade.tween_property(speaker,"volume_db",-55.,.14)
		fade.tween_callback(speaker.stop)
	else:speaker.stop()

func select(chapter):
	if index==chapter-1:return
	silence(true)
	# Chapter 1 goes straight to its first-view reward. Keep later voice indices intact.
	if chapter not in range(2,5):return
	var id="select"+str(chapter)
	if seen(app.model,id) or pending==id or app.model.state.get("hunt_ch1_completed",{}).get("ch%d-01"%chapter,false):return
	index=chapter-1
	started=false
	elapsed=0.

func review(parent):
	silence()
	subtitle=parent
	index=4
	started=false
	elapsed=0.

func _process(dt):
	if pending!="" and not app.model.busy and not app.model.state.is_empty() and Time.get_ticks_msec()>=retry_at:
		retry_at=Time.get_ticks_msec()+1000
		if mark(app.model,pending):pending=""
	if index<0:return
	if index<4 and (app.screen!="hunt_select" or app.hunt_preparing or is_instance_valid(app.era_view)):
		silence(true)
		return
	if index>=4 and not is_instance_valid(subtitle):
		silence()
		return
	var blocked=not app.application_active or (index<4 and app.modal)
	speaker.stream_paused=blocked
	if blocked:return
	elapsed+=dt
	if started or elapsed<(.8 if index<4 else (.86 if index==4 else 7.2)):return
	started=true
	var row=VOICES[index]
	var path=DIR+"d158_%02d.ogg"%row[0]
	if not ResourceLoader.exists(path):
		silence()
		return
	speaker.stream=load(path)
	speaker.volume_db=row[1]
	speaker.play()
	if index<4:
		var id="select"+str(index+1)
		if not mark(app.model,id):
			pending=id
	else:
		subtitle.text=row[2]
		subtitle.show()
