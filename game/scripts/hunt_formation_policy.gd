extends RefCounted
## Recruitment grants are computed, never written into campaign progress.
const HEROES := ["han", "uram", "saebom", "gahui", "bau"]
const LIMIT := 3
const SAVE_KEY := "hunt_party_selection"
static var test_recruits: Array[String] = []
static var test_recruit_locks: Array[String] = []

static func test_recruitment_enabled() -> bool:
	return OS.is_debug_build() or OS.has_feature("formation_review")

static func recruit_for_test(id: String) -> bool:
	if not test_recruitment_enabled() or id not in ["gahui", "bau"]: return false
	test_recruit_locks.erase(id)
	if id not in test_recruits: test_recruits.append(id)
	return true

static func disable_test_recruit(id: String) -> void:
	if not test_recruitment_enabled() or id not in ["gahui", "bau"]: return
	test_recruits.erase(id)
	if id not in test_recruit_locks: test_recruit_locks.append(id)

static func review_enabled() -> bool:
	return OS.has_feature("formation_review") or (OS.is_debug_build() and "--formation-review" in OS.get_cmdline_user_args())

static func free_selection(number: int, completed: Dictionary) -> bool:
	if number in range(11,51):return true
	return number in range(1,11) and (completed.get("ch1-%02d" % number,false) == true or (number >= 6 and completed.get("ch1-05",false) == true))

static func roster(actual: Array, completed: Dictionary, review := false) -> Array[String]:
	var result: Array[String] = []
	for id: String in HEROES:
		if id in actual or (test_recruitment_enabled() and id in test_recruits) or (review and id not in test_recruit_locks and completed.get("ch1-04",false) == true and id in ["gahui","bau"]): result.append(id)
	return result

static func valid(party: Array, available: Array) -> bool:
	if party.is_empty() or party.size() > LIMIT: return false
	var seen := {}
	for id in party:
		if not id is String or id not in HEROES or id not in available or seen.has(id): return false
		seen[id] = true
	return true

static func active_party(state: Dictionary, available: Array) -> Array[String]:
	var saved: Variant = state.get(SAVE_KEY)
	var result: Array[String] = []
	if saved is Array and valid(saved, available):
		result.assign(saved)
	else:
		for id: String in available:
			if id not in result and id in HEROES and result.size() < LIMIT: result.append(id)
	return result
