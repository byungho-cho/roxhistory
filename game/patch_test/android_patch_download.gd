extends RefCounted

const PENDING := 1
const RUNNING := 2
const PAUSED := 4
const SUCCESSFUL := 8

var manager: Object
var activity: Object
var java: Object
var folder := ""


func _init() -> void:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):
		return
	java = Engine.get_singleton("JavaClassWrapper")
	activity = Engine.get_singleton("AndroidRuntime").getActivity()
	if activity == null:
		return
	var external: Object = activity.getExternalFilesDir("Download")
	if external == null:
		return
	folder = external.getAbsolutePath()
	manager = activity.getSystemService("download")


func path_for(file_hash: String) -> String:
	return folder.path_join("roxhistory-patch-" + file_hash + ".part")


func enqueue(url: String, file_hash: String) -> int:
	# Only signed release manifests can request a platform-managed download.
	if manager == null or not url.begins_with("https://github.com/byungho-cho/roxhistory/releases/download/android-patches-"):
		return -1
	var path := path_for(file_hash)
	if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
		return -1
	var uri: Object = java.wrap("android.net.Uri").parse(url)
	var request: Object = java.wrap("android.app.DownloadManager$Request").call("DownloadManager$Request", uri)
	if request == null:
		return -1
	request.setDestinationInExternalFilesDir(activity, "Download", path.get_file())
	if java.get_exception() != null:
		return -1
	request.setNotificationVisibility(0)
	request.setTitle("해동록 업데이트")
	var job: Variant = manager.enqueue(request)
	return int(job) if job is int and java.get_exception() == null else -1


func snapshot(job: int) -> Vector2i:
	if manager == null:
		return Vector2i.ZERO
	var query: Object = java.wrap("android.app.DownloadManager$Query").call("DownloadManager$Query")
	query.setFilterById(PackedInt64Array([job]))
	var cursor: Object = manager.query(query)
	if cursor == null:
		return Vector2i.ZERO
	var progress := Vector2i.ZERO
	if cursor.moveToFirst():
		progress.x = cursor.getInt(cursor.getColumnIndexOrThrow("status"))
		progress.y = cursor.getLong(cursor.getColumnIndexOrThrow("bytes_so_far"))
	cursor.close()
	return progress


func remove(job: int) -> void:
	if manager != null:
		manager.remove(PackedInt64Array([job]))
