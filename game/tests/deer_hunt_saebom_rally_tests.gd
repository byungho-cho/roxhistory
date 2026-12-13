extends SceneTree

const Rules := preload("res://scripts/deer_hunt_rules.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(reason)


func _close(actual: float, expected: float) -> bool:
	return absf(actual - expected) < .0001


func _rules_suite() -> void:
	var rules := Rules.new()
	var positions: Array[Vector2] = [Vector2(70, 0), Vector2(191, 0), Vector2.ZERO]
	rules.charges[Rules.SAEBOM] = 2.99
	_check(not rules.start_rally(),"Saebom cannot cast before all three orbs")
	rules.charges[Rules.SAEBOM] = 3.0
	_check(rules.start_rally() and rules.charges[Rules.SAEBOM] == 0.0,"Rally spends exactly three orbs")
	_check(rules.deer_hp == 100 and rules.pending_damage == 0 and rules.rally_remaining[Rules.SAEBOM] == 0.0,"No damage or buff before release")
	_check(not rules.start_rally(),"Re-entrance cannot spend or stack while pending")
	_check(rules.apply_rally(positions),"Rally releases once")
	_check(not rules.apply_rally(positions),"Rally does not trigger twice")
	_check(rules.rally_remaining == [5.0, 0.0, 5.0],"Only caster and close living friendly receive five seconds")
	for slot in [0,1,2]:
		var before := rules.deer_hp
		for i in 5:
			rules.queue_attack(1,slot)
			rules.resolve_attack()
		_check(before - rules.deer_hp == (5 if slot == 1 else 6),"Five basic hits include per-friendly fifth accumulation: slot "+str(slot))
	rules.advance(.6)
	var first_before := rules.rally_remaining[0]
	rules.orb_lock = 0.0
	rules.charges[Rules.SAEBOM] = 3.0
	_check(rules.start_rally(),"Rally may refresh after action/cooldown")
	positions[0] = Vector2(300, 0)
	positions[1] = Vector2(80, 0)
	_check(rules.apply_rally(positions),"Refresh reaches the new in-range friendly")
	_check(rules.rally_remaining == [first_before,5.,5.],"Refresh does not stack or shorten out-of-range existing buff")
	rules.exchange_clock = -100.0
	rules.advance(4.99)
	_check(rules.rally_remaining[Rules.SAEBOM] > 0.0,"Boost stays active before five seconds")
	rules.advance(.01)
	_check(rules.rally_remaining == [0.0,0.0,0.0],"Each active status expires precisely")
	var baseline := rules.deer_hp
	rules.queue_attack(10,Rules.SAEBOM)
	rules.resolve_attack()
	_check(baseline - rules.deer_hp == 10,"Damage returns to unchanged baseline on expiry")
	rules.party_hp[0]=0
	rules.party_hp[1]=0
	rules.charges[Rules.SAEBOM]=3.
	_check(not rules.can_use("team") and rules.start_rally(),"Rally still works when only Saebom is alive; legacy team skill remains blocked")
	_check(rules.apply_rally(positions) and rules.rally_remaining == [0.,0.,5.],"Dead friendlies cannot receive the aura")
	var legacy := Rules.new()
	legacy.charges[Rules.SAEBOM]=2.
	_check(legacy.use_skill("team") and legacy.pending_damage == 58 and legacy.charges[Rules.SAEBOM] == 0.0,"Legacy 2SP team damage and cost preserved")
	_check(legacy.next_auto_skill() in ["strike","team"],"Legacy auto selector does not auto-cast Rally")
	var repeated := Rules.new()
	repeated.exchange_clock = -100.0
	var total := 0
	for cast in 5:
		repeated.charges[Rules.SAEBOM] = 3.0
		if not repeated.start_rally() or not repeated.apply_rally(positions):
			_check(false,"Each later boosted window starts from an ordinary 3SP cast")
			break
		var before := repeated.deer_hp
		repeated.queue_attack(1,Rules.SAEBOM)
		repeated.resolve_attack()
		total += before - repeated.deer_hp
		repeated.advance(5.0)
		before = repeated.deer_hp
		repeated.queue_attack(1,Rules.SAEBOM)
		repeated.resolve_attack()
		_check(before - repeated.deer_hp == 1,"Stored fractions never boost an unbuffed strike")
	_check(total == 6,"Five separate single-hit buff windows still award exactly 20% total")


func _run() -> void:
	_rules_suite()
	print("Production hunt Saebom Rally: ", checks, " checks; ", failures, " failures")
	quit(1 if failures else 0)
