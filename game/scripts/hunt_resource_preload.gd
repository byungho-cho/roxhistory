extends RefCounted
## Queues resources only. Never creates or moves scene nodes on a worker thread.
const HAN_DRIVER := "res://assets/runtime/combat470/han-skeleton.res"
enum State { MISSING, PENDING, READY, FAILED }

var wanted: Dictionary = {}
var in_flight: Dictionary = {}
var held: Dictionary = {}
var failed: Dictionary = {}
var last_pump_frame := -1
var observed_progress: Dictionary = {}

# Keep one owner for each asset job until its worker is joined. A worker
# writes only its own result. No scene or loader-state access from that thread.
class AssetJob:
	var task: int = -1
	var result: Resource

	func read(path: String) -> void:
		result = ResourceLoader.load(path)

var asset_jobs: Dictionary = {}
var deferred: Dictionary = {}
var background := false
var shutting_down := false

func begin_shutdown() -> void:
	shutting_down = true
	deferred.clear()
	queue.clear()

func finish_pending() -> void:
	deferred.clear()
	queue.clear()
	# Drain worker tokens before engine teardown, including requests no longer wanted.
	for path: String in in_flight.keys():
		var resource := _collect(path)
		if wanted.has(path) and _is_usable(path,resource):held[path]=resource
		in_flight.erase(path)


# Limit optional frame uploads per tick. They never gate the progress bar or
# cause a failed entry. Drop outstanding work on stage exit / memory pressure.
var optional: Dictionary = {}
var queue: Array[String] = []

static func result_assets(reduced:bool)->PackedStringArray:
	var effects := PackedStringArray()
	const RESULTS := "res://assets/ui/hunt-result/res065/"
	for button in ["button-gold.png","button-silver.png"]:
		effects.append(RESULTS+button)
	for outcome in ["success","failure"]:
		var base:String=RESULTS+"han-result-"+outcome
		effects.append(base+"-end.png")
		if not reduced:
			effects.append(base+"-start.png")
			effects.append(base+".ogv")
	for mix in ["victory1","victory2","victory3","defeat"]:
		effects.append("res://scripts/result191/"+mix+".res")
	return effects

# Direct entry and retry may skip the stage preparation queue.
func prioritize_results(reduced:bool, relic: String = "")->void:
	if shutting_down:return
	var paths := result_assets(reduced)
	# First manual clears open the discovery card on the payout frame.
	# Use the optional stage queue so these textures never block entry.
	if relic in ["handaxe", "chopper"]:
		for key in ["popup-panel", "stage-accent", "ribbon-new-discovery", "reward-card",
				"relic-" + relic, "button-secondary", "quick-dismantle-button", "button-primary"]:
			paths.append("res://assets/ui/craft173/" + key + ".png")
	for path in paths:
		if state(path)!=State.MISSING:continue
		optional[path]=true
		queue.erase(path)
		queue.append(path)

func set_paths(paths: PackedStringArray, effects := PackedStringArray(), idle := false) -> void:
	if shutting_down:return
	background = idle
	deferred.clear()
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
	for path in paths:
		if held.has(path) or in_flight.has(path) or failed.has(path):continue
		deferred[path] = true
	_dispatch()

func _dispatch() -> void:
	if deferred.is_empty():return
	# Godot scripts share imports. Never start two script graphs together.
	var script_busy := false
	for path: String in in_flight:
		if path.ends_with(".gd"):script_busy=true;break
	var budget := 2 if background else deferred.size()
	for path: String in deferred.keys():
		var script := path.ends_with(".gd")
		# One required asset worker alongside the script importer. This avoids
		# competing requests for shared textures. Cache hits need no worker.
		if script and script_busy:continue
		if not script and (not asset_jobs.is_empty() or in_flight.has(HAN_DRIVER)):continue
		deferred.erase(path)
		request(path)
		if script and in_flight.has(path):script_busy=true
		budget-=1
		if budget==0:break


func state(path: String) -> State:
	if held.has(path):return State.READY
	if in_flight.has(path) or deferred.has(path):return State.PENDING
	if failed.has(path):return State.FAILED
	return State.MISSING


func request(path: String, retry := false) -> bool:
	if shutting_down:return false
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
	if deferred.is_empty() and in_flight.is_empty() and queue.is_empty():return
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
	_dispatch()
	# The screen also imports effect textures. Only start optional requests after
	# that import completes, keeping at most eight optional uploads in flight.
	if not queue.is_empty() and deferred.is_empty() and not in_flight.has("res://scripts/deer_hunt_screen.gd"):
		var budget := 2 if background else 8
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
	# Dummy TextureStorage cannot initialize RIDs concurrently with drawing.
	# Keep the normal queue and retry lifecycle, but join no worker in headless QA.
	if DisplayServer.get_name()=="headless":
		var local_job := AssetJob.new()
		local_job.read(path)
		asset_jobs[path] = local_job
		return OK
	# The skeleton scene imports an animation library. Let Godot
	# join that dependency graph on exit, not a blocking custom worker.
	# Own speculative script work until the pool has finished, even on early exit.
	if (path.ends_with(".gd") and not background) or path==HAN_DRIVER:
		return ResourceLoader.load_threaded_request(path)
	var job := AssetJob.new()
	job.task = WorkerThreadPool.add_task(job.read.bind(path))
	if job.task < 0:return ERR_CANT_CREATE
	asset_jobs[path] = job
	return OK


func _status(path: String) -> int:
	if asset_jobs.has(path):
		var job: AssetJob = asset_jobs[path]
		if job.task<0:return ResourceLoader.THREAD_LOAD_LOADED if job.result!=null else ResourceLoader.THREAD_LOAD_FAILED
		return ResourceLoader.THREAD_LOAD_LOADED if WorkerThreadPool.is_task_completed(job.task) else ResourceLoader.THREAD_LOAD_IN_PROGRESS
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
	if asset_jobs.has(path):
		var job: AssetJob = asset_jobs[path]
		var err := OK if job.task<0 else WorkerThreadPool.wait_for_task_completion(job.task)
		asset_jobs.erase(path)
		return job.result if err == OK else null
	return ResourceLoader.load_threaded_get(path)
