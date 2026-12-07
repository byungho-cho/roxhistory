extends RefCounted
## Recruitment grants are computed, never written into campaign progress.
const HEROES := ["han", "uram", "saebom", "gahui", "bau"]
const LIMIT := 3

static func review_enabled() -> bool:
	return OS.has_feature("formation_review") or (OS.is_debug_build() and "--formation-review" in OS.get_cmdline_user_args())

static func free_selection(number: int, completed: Dictionary) -> bool:
	return number in range(1,11) and (completed.get("ch1-%02d" % number,false) == true or (number >= 5 and completed.get("ch1-04",false) == true))

static func roster(actual: Array, completed: Dictionary, review := false) -> Array[String]:
	var result: Array[String] = []
	for id: String in HEROES:
		if id in actual or (review and completed.get("ch1-04",false) == true and id in ["gahui","bau"]): result.append(id)
	return result

static func valid(party: Array, available: Array) -> bool:
	if party.is_empty() or party.size() > LIMIT: return false
	var seen := {}
	for id in party:
		if not id is String or id not in HEROES or id not in available or seen.has(id): return false
		seen[id] = true
	return true
