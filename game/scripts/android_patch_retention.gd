extends RefCounted
## Only the running Android channel is eligible. Never visit save directories,
## sibling channels, partial downloads, or files newer than the mounted pack.
const HASH_FILE := "^[a-f0-9]{64}\\.pck$"
const RECOVERY := "previous-good.json"
const SUCCESS := "last-good.json"

static func _store(path:String, data:PackedByteArray)->bool:
	var f:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if f==null:return false
	f.store_buffer(data)
	f.close()
	if FileAccess.get_file_as_bytes(path+".tmp")!=data:return false
	return DirAccess.rename_absolute(path+".tmp",path)==OK

static func _complete(dir:DirAccess,name:String)->bool:
	if dir.is_link(name):return false
	var f:=FileAccess.open(dir.get_current_dir().path_join(name),FileAccess.READ)
	return f!=null and f.get_length()>128 and f.get_32()==0x43504447

static func candidates(dir:DirAccess,current:String,previous:String)->Array[String]:
	var result:Array[String]=[]
	var pattern:=RegEx.create_from_string(HASH_FILE)
	if not pattern.search(current) or not _complete(dir,current):return result
	var root:=dir.get_current_dir()
	var mounted_at:=FileAccess.get_modified_time(root.path_join(current))
	var newest:=""
	var newest_at:=0
	for file in dir.get_files():
		if file==current or not pattern.search(file) or not _complete(dir,file):continue
		var time:=FileAccess.get_modified_time(root.path_join(file))
		if time<=0 or time>=mounted_at:continue
		if time>newest_at:
			newest_at=time
			newest=file
		result.append(file)
	if pattern.search(previous) and _complete(dir,previous):
		result.erase(previous)
	else:
		result.erase(newest)
	return result

static func after_village(app:Node,updates:Control)->void:
	if not OS.has_feature("android") or updates.windows_channel:return
	var folder:String=updates.cache
	if not RegEx.create_from_string("^user://rox-patches-[0-9]+[.][0-9]+[.][0-9]+/$").search(folder):return
	if updates.index!=folder+"current.json":return
	var dir:=DirAccess.open(folder)
	if not dir or dir.is_link("current.json") or dir.is_link(SUCCESS) or dir.is_link(RECOVERY):return
	var bytes:=FileAccess.get_file_as_bytes(updates.index)
	var mounted:Dictionary=updates.verified_manifest(bytes)
	if mounted.is_empty() or mounted!=updates.cached:return
	var current:String=mounted.sha256+".pck"
	if not _complete(dir,current):return
	var previous:Dictionary={}
	if dir.file_exists(SUCCESS):
		var last:=FileAccess.get_file_as_bytes(folder+SUCCESS)
		var confirmed:Dictionary=updates.verified_manifest(last)
		if confirmed.is_empty() or updates.version_number(confirmed.version)>updates.version_number(mounted.version):return
		if confirmed.sha256!=mounted.sha256:
			if not _store(folder+RECOVERY,last):return
	if dir.file_exists(RECOVERY):
		previous=updates.verified_manifest(FileAccess.get_file_as_bytes(folder+RECOVERY))
		if previous.is_empty():return
	if not dir.file_exists(SUCCESS) or FileAccess.get_file_as_bytes(folder+SUCCESS)!=bytes:
		if not _store(folder+SUCCESS,bytes):return
	var old:=candidates(dir,current,previous.get("sha256","")+".pck")
	for name in old:
		await app.get_tree().create_timer(.2).timeout
		if not is_instance_valid(app) or not app.is_inside_tree() or app.screen!="play" or not app.application_active:return
		if not is_instance_valid(updates) or updates.downloading or updates.restart_pending:return
		if dir.file_exists("system-download.cfg") or dir.file_exists("incoming.part") or dir.file_exists("incoming.full"):return
		if FileAccess.get_file_as_bytes(folder+"current.json")!=bytes or not _complete(dir,current):return
		if _complete(dir,name) and dir.remove(name)!=OK:push_warning("Old patch retained: "+name)
