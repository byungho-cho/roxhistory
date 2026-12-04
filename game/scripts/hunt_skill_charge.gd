extends RefCounted
## All allies share the same cumulative charge clock. SP remains a fractional
## orb count so spending a skill preserves the remainder and HUD fill.

const MAX_SP := 3.0
const FIRST_TWO_SECONDS_PER_SP := 2.5
const LAST_SP_SECONDS := 2.0
const TWO_SP_SECONDS := 2.0 * FIRST_TWO_SECONDS_PER_SP


static func advance(sp: float, delta: float) -> float:
	var seconds := minf(sp, 2.0) * FIRST_TWO_SECONDS_PER_SP + maxf(sp - 2.0, 0.0) * LAST_SP_SECONDS
	seconds += delta
	if seconds < TWO_SP_SECONDS:
		return seconds / FIRST_TWO_SECONDS_PER_SP
	return minf(MAX_SP, 2.0 + (seconds - TWO_SP_SECONDS) / LAST_SP_SECONDS)
