extends CanvasLayer
## 00390. Never mount remote archives. The signed app supplies every allowed path and digest.
const ROOT="user://chapters650/"
const CDN="https://github.com/byungho-cho/roxhistory/releases/download/content-0.650.650/"
const EXTRA_CDN="https://github.com/byungho-cho/roxhistory/releases/download/content-0.651.651/"
const CHUNK=8388608
const GOJOSEON=101
const BANGUDAE=102
const EXTRAS=[GOJOSEON,BANGUDAE]

static func pack_ids():
	return range(2,31)+EXTRAS

static func caption(n:int)->String:
	return data(n).title if n in EXTRAS else "제%d장"%n

static func bundled(n:int)->bool:
	if n not in EXTRAS:return false
	var info=data(n)
	for key in info.files:
		if not ResourceLoader.exists(info.root+key):return false
	return true

static func extra_path(n:int,key:String)->String:
	return data(n).root+key if bundled(n) else path(n,key)

static func audio(file:String)->AudioStream:
	if file.begins_with("res://") and ResourceLoader.exists(file):return load(file)
	return AudioStreamOggVorbis.load_from_file(file) if FileAccess.file_exists(file) else null
static var catalog:Dictionary={}
static var valid:Dictionary={}
var app
var base_url=CDN
var request:HTTPRequest
var worker=Thread.new()
var queue=[]
var current=0
var busy=false
var received=0
var target=0
var status=""
var popup
var note
var yes
var cancel
var callback:Callable
var all=false
var saved_modal=false
var interactive=false
var failed=0
var job=""
var resume_queue=false

static func data(n:int)->Dictionary:
	if catalog.is_empty():
		catalog=JSON.parse_string(FileAccess.get_file_as_string("res://data/content650.json"))
		catalog.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/extra_films.json")))
	return catalog.get(str(n),{})

static func folder(n:int)->String:
	return ROOT+str(n)+"-"+str(data(n).sha).left(16)+"/"

static func path(n:int,key:String)->String:
	return folder(n)+key if n in pack_ids() and data(n).files.has(key) else ""

static func ready_for(n:int)->bool:
	return n==1 or valid.get(n,false) or bundled(n)

static func video(file:String)->VideoStream:
	if file.begins_with("res://") and ResourceLoader.exists(file):return load(file)
	if not FileAccess.file_exists(file):return null
	var stream=VideoStreamTheora.new()
	stream.file=file
	return stream

func _ready():
	app=get_parent()
	layer=128
	request=HTTPRequest.new()
	request.use_threads=true
	request.timeout=180.
	request.accept_gzip=false
	request.max_redirects=5
	add_child(request)
	request.request_completed.connect(receive)
	DirAccess.make_dir_recursive_absolute(ROOT)
	data(1)
	valid.clear()
	for n in pack_ids():
		if not ready_for(n) and not data(n).is_empty() and DirAccess.dir_exists_absolute(folder(n)):queue.append(n)
	pump.call_deferred()

func prefetch(n:int):
	if not n in pack_ids() or n==current or ready_for(n) or queue.has(n):return
	queue.append(n)
	pump()

func temp(n):
	return ROOT+str(data(n).sha)+".part"

func length_of(file):
	var f=FileAccess.open(file,FileAccess.READ)
	return f.get_length() if f else 0

func pump():
	if busy or queue.is_empty() or not is_inside_tree():return
	current=queue.pop_front()
	if ready_for(current):
		pump.call_deferred()
		return
	busy=true
	received=length_of(temp(current))
	if DirAccess.dir_exists_absolute(folder(current)):
		job="check"
		worker.start(check.bind(current))
	else:download()

func check(n):
	for key in data(n).files:
		if FileAccess.get_sha256(path(n,key))!=data(n).files[key][1]:return false
	return true

func download():
	var item=data(current)
	var total=int(item.size)
	if received>total:
		DirAccess.remove_absolute(temp(current))
		received=0
	if DirAccess.open(ROOT).get_space_left()<total*2-received+16777216:
		finish(false,"저장 공간이 부족합니다.")
		return
	if received==total:
		job="install"
		worker.start(install.bind(current))
		return
	job="network"
	var end=mini(total,received+CHUNK)-1
	request.download_file=temp(current)+".chunk"
	request.body_size_limit=total
	var endpoint=EXTRA_CDN if current in EXTRAS and base_url==CDN else base_url
	var code=request.request(endpoint+item.name,["Range: bytes=%d-%d"%[received,end],"Accept-Encoding: identity"])
	if code!=OK:finish(false,"네트워크 연결을 확인해 주세요.")

func receive(result,code,headers,_body):
	if job!="network":return
	var file=temp(current)
	var count=length_of(file+".chunk")
	var total=int(data(current).size)
	if result!=HTTPRequest.RESULT_SUCCESS or code not in [200,206] or count==0:
		finish(false,"연결이 끊겼습니다. 받은 부분부터 재개합니다.")
		return
	if code==206:
		var found=false
		for h in headers:
			if h.to_lower()=="content-range: bytes %d-%d/%d"%[received,received+count-1,total]:found=true
		if not found or received+count>total:
			finish(false,"이어받기 범위를 확인할 수 없습니다.")
			return
	elif count==total:received=0
	else:
		finish(false,"응답 크기가 올바르지 않습니다.")
		return
	job="append"
	worker.start(append.bind(file,count,received))

func append(file,count,start):
	var input=FileAccess.open(file+".chunk",FileAccess.READ)
	var output=FileAccess.open(file,FileAccess.READ_WRITE if start else FileAccess.WRITE)
	if not output or not input:return false
	output.seek(start)
	while count>0:
		var buf=input.get_buffer(mini(count,524288))
		if buf.is_empty() or not output.store_buffer(buf):return false
		count-=buf.size()
	output.close()
	input.close()
	DirAccess.remove_absolute(file+".chunk")
	return true

func install(n):
	var file=temp(n)
	if FileAccess.get_sha256(file)!=data(n).sha:
		DirAccess.remove_absolute(file)
		return false
	var dir=folder(n).trim_suffix("/")
	var pending=dir+".new"
	DirAccess.make_dir_recursive_absolute(pending)
	var input=FileAccess.open(file,FileAccess.READ)
	if not input:return false
	for key in data(n).files:
		if key!=key.get_file() or key.get_extension() not in ["ogv","ogg","png"]:return false
		var dest=pending+"/"+key
		var output=FileAccess.open(dest,FileAccess.WRITE)
		if not output:return false
		var left=int(data(n).files[key][0])
		while left>0:
			var buf=input.get_buffer(mini(left,524288))
			if buf.is_empty() or not output.store_buffer(buf):return false
			left-=buf.size()
		output.close()
		if FileAccess.get_sha256(dest)!=data(n).files[key][1]:return false
	input.close()
	if DirAccess.dir_exists_absolute(dir):
		if DirAccess.rename_absolute(dir,dir+".bad"+str(Time.get_ticks_usec()))!=OK:return false
	if DirAccess.rename_absolute(pending,dir)!=OK:return false
	DirAccess.remove_absolute(file)
	return true

func _process(_dt):
	if worker.is_started() and not worker.is_alive():
		var ok=worker.wait_to_finish()
		if job=="check" and not ok:
			if interactive and (target==current or all):download()
			else:finish(false,"저장한 자료를 다시 받아야 합니다.")
		elif job=="append" and ok:
			received=length_of(temp(current))
			if resume_queue:finish(false,"중단됨")
			else:download()
		else:finish(ok,"파일 검증 실패 · 다시 받아 주세요.")
	if interactive and is_instance_valid(note):
		var n=current if all else target
		if n>1 and busy:
			n=current
			var amount=received+(request.get_downloaded_bytes() if job=="network" else 0)
			var total=int(data(n).size)
			note.text="%s   %s   %d%%\n%.1f / %.1f MB   ·   남은 팩 %d개"%[caption(n),"검증 중" if job in ["check","install"] else "다운로드",clampi(roundi(100.*amount/total),0,100),amount/1e6,total/1e6,queue.size()+1]

func finish(ok,reason=""):
	var n=current
	busy=false
	current=0
	job=""
	if ok:
		valid[n]=true
		if is_instance_valid(app.history_view):app.history_view.page.queue_redraw()
	else:failed=n
	if resume_queue:resume_queue=false
	elif interactive and (all or n==target):
		if not ok:
			queue.clear()
			interactive=false
			note.text=reason
			yes.text="다시 받기"
			yes.show()
		elif not all or queue.is_empty():
			var done=callback
			close()
			if done.is_valid():done.call_deferred()
	pump.call_deferred()

func ask(n:int,action:Callable=Callable(),everything=false):
	if is_instance_valid(popup):return
	if not everything and ready_for(n):
		if action.is_valid():action.call_deferred()
		return
	saved_modal=app.modal
	app.modal=true
	target=n
	callback=action
	all=everything
	var amount=0
	for i in pack_ids():
		if not ready_for(i) and (everything or i==n):amount+=maxi(0,int(data(i).size)-length_of(temp(i)))
	popup=ColorRect.new()
	popup.color=Color("020c14d9")
	add_child(popup)
	popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center=CenterContainer.new()
	popup.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel=PanelContainer.new()
	var style=StyleBoxFlat.new()
	style.bg_color=Color("102a30")
	style.border_color=Color("e8bf76")
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(25)
	panel.add_theme_stylebox_override("panel",style)
	center.add_child(panel)
	var stack=VBoxContainer.new()
	panel.add_child(stack)
	stack.add_theme_constant_override("separation",18)
	var title=app.label(stack,"전체 자료 받기" if all else "해동실록   ·   "+caption(n),30,Color("f6cd80"))
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	note=app.label(stack,"%.1f MB를 받을까요?\n모바일 데이터가 사용될 수 있습니다."%(amount/1e6),21,Color("fff4e0"))
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var buttons=HBoxContainer.new()
	buttons.alignment=BoxContainer.ALIGNMENT_CENTER
	stack.add_child(buttons)
	cancel=app.button(buttons,"나중에",close)
	yes=app.button(buttons,"받기",accept)
	for b in [yes,cancel]:b.custom_minimum_size=Vector2(175,61)

func accept():
	resume_queue=false
	yes.hide()
	cancel.text="취소"
	interactive=true
	if all:
		for i in pack_ids():prefetch(i)
	elif not ready_for(target) and current!=target:
		queue.erase(target)
		queue.push_front(target)
		if job=="network":
			request.cancel_request()
			finish(false)
		else:pump()
	if (all and not busy and queue.is_empty()) or (not all and ready_for(target)):
		var done=callback
		close()
		if done.is_valid():done.call_deferred()

func close():
	if not is_instance_valid(popup):return
	if interactive:
		queue.clear()
		if job=="network":
			request.cancel_request()
			job=""
			current=0
			busy=false
		elif job=="append":resume_queue=true
	popup.hide()
	popup.queue_free()
	popup=null
	interactive=false
	callback=Callable()
	app.modal=saved_modal
	app.sync_audio()

func _exit_tree():
	if is_instance_valid(request):request.cancel_request()
	if worker.is_started():worker.wait_to_finish()
