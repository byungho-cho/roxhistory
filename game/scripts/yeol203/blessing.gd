extends RefCounted

# Duration and lethal saves belong to the independent hero's combat data.
static func grant(units: Array, limit: int, now: float, policy: Dictionary) -> void:
	var duration := float(policy.get("duration",0.))
	if duration <= 0.: return
	for i in mini(limit,units.size()):
		var u: Dictionary = units[i]
		if u.hp <= 0 or u.get("story_dormant",false): continue
		u.grace_until = now+duration
		u.grace_reduction = clampf(policy.get("reduction",0.),0.,1.)
		u.grace_saves = maxi(0,policy.get("saves",0))

static func damage(u: Dictionary, now: float, raw: int, protected_amount: int) -> int:
	if u.hp <= 0 or now >= float(u.get("grace_until",0.)): return protected_amount
	var amount := mini(protected_amount,raw-floori(raw*u.grace_reduction))
	if amount >= u.hp and u.grace_saves > 0:
		u.grace_saves -= 1
		return u.hp-1
	return amount
