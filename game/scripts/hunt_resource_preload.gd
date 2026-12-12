extends RefCounted
## Queues resources only. Never creates or moves scene nodes on a worker thread.
enum State { MISSING, PENDING, READY, FAILED }

var wanted: Dictionary = {}
var in_flight: Dictionary = {}
var held: Dictionary = {}
var failed: Dictionary = {}
var last_pump_frame := -1
var observed_progress: Dictionary = {}

func finish_pending() -> void:
	# Drain worker tokens before engine teardown, including requests no longer wanted.
	for path: String in in_flight.keys():
		var resource := _collect(path)
		if wanted.has(path) and _is_usable(path,resource):held[path]=resource
		in_flight.erase(path)


# Limit optional frame uploads per tick. They never gate the progress bar or
# cause a failed entry. Drop outstanding work on stage exit / memory pressure.
var optional: Dictionary = {}
var queue: Array[String] = []

func set_paths(paths: PackedStringArray, effects := PackedStringArray()) -> void:
	wanted.clear()
	optional.clear()
	queue.clear()
	for path in effects:
		optional[path] = true
		if not held.has(path) and not in_flight.has(path):queue.append(path)
	queue.reverse()
	for path in paths:
		wanted[path] = true
	for path in held.keys():
		if not wanted.has(path) and not optional.has(path):held.erase(path)
	for path in failed.keys():
		if not wanted.has(path):failed.erase(path)
	for path in observed_progress.keys():
		if not wanted.has(path):observed_progress.erase(path)
	for path in paths:request(path)


func state(path: String) -> State:
	if held.has(path):return State.READY
	if in_flight.has(path):return State.PENDING
	if failed.has(path):return State.FAILED
	return State.MISSING


func request(path: String, retry := false) -> bool:
	var current := state(path)
	if current == State.READY or current == State.PENDING:return true
	if current == State.FAILED and not retry:return false
	failed.erase(path)
	var ready := _cached(path)
	if _is_usable(path, ready):
		held[path] = ready
		return true
	if _exists(path) and _request(path) == OK:
		in_flight[path] = true
		return true
	failed[path] = true
	return false


func pump() -> void:
	if in_flight.is_empty() and queue.is_empty():return
	var frame := Engine.get_process_frames()
	if last_pump_frame == frame:return
	last_pump_frame = frame
	# Drain old requests too. Only the current stage and shared resources stay pinned.
	for path: String in in_flight.keys():
		var status := _status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		var resource: Resource = null
		# A failed but finished token must also be collected before retrying.
		if status in [ResourceLoader.THREAD_LOAD_LOADED, ResourceLoader.THREAD_LOAD_FAILED]:
			resource = _collect(path)
		in_flight.erase(path)
		if not wanted.has(path) and not optional.has(path):continue
		if status == ResourceLoader.THREAD_LOAD_LOADED and _is_usable(path,resource):
			held[path] = resource
		else:
			failed[path] = true
	# No more than eight auxiliary loads pending, even on slow storage.
	if not queue.is_empty():
		var budget := 8
		for path in in_flight:
			if optional.has(path):budget-=1
		while budget>0 and not queue.is_empty():
			request(queue.pop_back())
			budget-=1


func _is_usable(path: String, resource: Resource) -> bool:
	if path.ends_with(".glb"):
		return resource is PackedScene and resource.can_instantiate()
	return resource != null


func _cached(path: String) -> Resource:
	return ResourceLoader.get_cached_ref(path)


func _exists(path: String) -> bool:
	return ResourceLoader.exists(path)


func _request(path: String) -> Error:
	return ResourceLoader.load_threaded_request(path)


func _status(path: String) -> int:
	var progress: Array = []
	var result := ResourceLoader.load_threaded_get_status(path, progress)
	if wanted.has(path) and not progress.is_empty():observed_progress[path] = clampf(float(progress[0]),0.,1.)
	return result


func progress() -> float:
	if wanted.is_empty():return 0.
	var total := 0.
	var completed := 0.
	for path: String in wanted:
		# The screen script brings in its own model/art dependency graph. Treating
		# it like one tiny icon made an equal-count bar jump to 98% and wait.
		var weight := 64. if path.ends_with("/deer_hunt_screen.gd") else 16. if path.ends_with("/hunt_duel_local_squad.gd") else 1.
		total += weight
		if held.has(path):completed += weight
		elif in_flight.has(path):completed += weight * minf(.98,float(observed_progress.get(path,0.)))
	return clampf(completed/total,0.,1.)


func _collect(path: String) -> Resource:
	return ResourceLoader.load_threaded_get(path)
