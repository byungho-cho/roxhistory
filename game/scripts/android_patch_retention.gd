extends RefCounted
## Normal retention only touches the running channel.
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

# Only these shipped packs became obsolete with the 568 APK. Keep other data,
# partial downloads, unknown files and the active channel's recovery pair.
const RETIRED_554 := {
	"bcd4c16b8d42bacc64c2f3b0a1775970e29cff6632293911adaf3273f5a9da4d.pck": 20997844,
	"42a2b99b6e76fdd3597ffb7e3b8c662ac6af1d95fe161c2d1e608fc7e5e93c5d.pck": 21902928,
	"5d5c275007da2cbaeacfe326489db060e9cae4222adba361c759970b2225a753.pck": 21962012,
	"f26d58808bad93814c429963a7a391ef72025cb3066e940f4b52fe67b0b49d27.pck": 22080748,
	"83d61ed911b6a0589bc4ef796b27d54c15381492abe158b6888dc33cb243ed2c.pck": 22081180,
	"c42b4c1e39baf3a0f687a7961926b2c851a8fe39da4866224be1e07bc45f59b6.pck": 27250916,
	"e614f6fa66776f758649b38313b699c2e819c556071063c6590b318a7b287e56.pck": 27294624,
	"94fe7d8a4f488a83c6d51c1a8698db8dad4bc85b4b1c073e388d9ec1e479f834.pck": 28287228,
	"2e8040b893839b62c760dfb6c7d4b67615701634331e695c69da5a30a3ad047f.pck": 43497768,
	"d9892b2ba718fad6839affeeff006c2fc1c1edc8cf9548bc11fd838e7ac972fb.pck": 43511952,
	"ecde5fb28d8920f3d970da46b1cba659ef5e27376114fba4df74db0cc49b01a7.pck": 55193916,
	"7b052789a3c486e7218ac8bd61672118d7a7ecd5c090b25e6f4ea8c741e3406d.pck": 84409384,
	"55b2704401e969f5c6fa9881cb2711eb69c2ed19d762db2029ecdfbcddf0fdfe.pck": 206074060,
}

static func retire_554(app:Node,updates:Control)->void:
	if not OS.has_feature("android") or updates.windows_channel or updates.channel_base!="0.568.568":return
	var root:=DirAccess.open("user://")
	if not root or root.is_link("rox-patches-0.554.554"):return
	var dir:=DirAccess.open("user://rox-patches-0.554.554")
	if not dir:return
	for name in RETIRED_554:
		if not dir.file_exists(name):continue
		await app.get_tree().create_timer(.25).timeout
		if not is_instance_valid(app) or not app.is_inside_tree() or app.screen!="play" or not app.application_active:return
		if not is_instance_valid(updates) or updates.downloading or updates.restart_pending:return
		remove_retired_pack(dir,name)

static func remove_retired_pack(dir:DirAccess,name:String)->void:
	if not RETIRED_554.has(name) or not _complete(dir,name):return
	var f:=FileAccess.open(dir.get_current_dir().path_join(name),FileAccess.READ)
	if not f:return
	var size:=f.get_length()
	f.close()
	if size==RETIRED_554[name] and dir.remove(name)!=OK:push_warning("Previous Android pack retained: "+name)
