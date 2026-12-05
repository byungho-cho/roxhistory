extends RefCounted
## Runtime plans never survive an app restart. Only successful admissions are stored.

enum Mode { ADVANCE, REPEAT }

const ENTRY_GRAIN := 10
const DAILY_LIMIT := 10
const MAX_RUNS := 10
const REPEAT_AFTER_LOSS := false
const SAVE_KEY := "hunt_auto_daily"

var mode := Mode.ADVANCE
var remaining := 0
var pending_stage := -1
var handled_battle := 0
var locked := false
var status := ""


static func day_key() -> String:
	return Time.get_date_string_from_system()


static func remaining_today(state: Dictionary, stage_key: String, today := "") -> int:
	var day := day_key() if today.is_empty() else today
	var record: Variant = state.get(SAVE_KEY, {})
	if not record is Dictionary or str(record.get("day", "")) < day:
		return DAILY_LIMIT
	var entries: Variant = record.get("entries", {})
	if not entries is Dictionary:
		return DAILY_LIMIT
	return DAILY_LIMIT - clampi(int(entries.get(stage_key, 0)), 0, DAILY_LIMIT)


static func admission_issue(state: Dictionary, stage_key: String) -> String:
	if stage_key.is_empty():
		return "자동 입장 가능한 사냥터가 없습니다."
	if remaining_today(state, stage_key) <= 0:
		return "이 사냥터의 오늘 자동 입장 횟수를 모두 사용했습니다."
	if int(state.get("grain", 0)) < ENTRY_GRAIN:
		return "곡식이 부족합니다."
	return ""


static func debit_entry(next: Dictionary, stage_key: String) -> void:
	var day := day_key()
	var previous: Variant = next.get(SAVE_KEY, {})
	var entries := {}
	if previous is Dictionary and str(previous.get("day", "")) >= day:
		day = str(previous.day)
		if previous.get("entries") is Dictionary:
			entries = previous.entries.duplicate()
	entries[stage_key] = clampi(int(entries.get(stage_key, 0)), 0, DAILY_LIMIT - 1) + 1
	next[SAVE_KEY] = {"day": day, "entries": entries}
	next.grain = int(next.get("grain", 0)) - ENTRY_GRAIN


func begin(next_mode: int, count: int) -> void:
	mode = next_mode
	remaining = clampi(count, 1, MAX_RUNS)
	pending_stage = -1
	handled_battle = 0
	locked = true
	status = ""


func stop(reason := "") -> void:
	remaining = 0
	pending_stage = -1
	status = reason
