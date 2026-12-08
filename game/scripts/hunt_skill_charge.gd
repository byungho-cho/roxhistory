extends RefCounted
## All allies share the same cumulative charge clock. SP remains a fractional
## orb count so spending a skill preserves the remainder and HUD fill.

const MAX_SP := 3.0
const FIRST_TWO_SECONDS_PER_SP := 4.0
const LAST_SP_SECONDS := 3.0
const TWO_SP_SECONDS := 2.0 * FIRST_TWO_SECONDS_PER_SP

static func remaining_seconds(sp: float, required_sp: float) -> float:
	# Read-only HUD projection of the same cumulative 4/4/3 clock.
	var current := clampf(sp, 0.0, MAX_SP)
	var target := clampf(required_sp, 0.0, MAX_SP)
	var current_time := minf(current, 2.0) * FIRST_TWO_SECONDS_PER_SP + maxf(current - 2.0, 0.0) * LAST_SP_SECONDS
	var target_time := minf(target, 2.0) * FIRST_TWO_SECONDS_PER_SP + maxf(target - 2.0, 0.0) * LAST_SP_SECONDS
	return maxf(0.0, target_time - current_time)


static func advance(sp: float, delta: float) -> float:
	var seconds := minf(sp, 2.0) * FIRST_TWO_SECONDS_PER_SP + maxf(sp - 2.0, 0.0) * LAST_SP_SECONDS
	seconds += delta
	if seconds < TWO_SP_SECONDS:
		return seconds / FIRST_TWO_SECONDS_PER_SP
	return minf(MAX_SP, 2.0 + (seconds - TWO_SP_SECONDS) / LAST_SP_SECONDS)
