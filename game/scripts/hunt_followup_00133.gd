extends RefCounted
## Battle-owned clocks; no save, skill cost, attack tempo or parry-window changes.
const SECONDS := 20.0
var source: WeakRef
var last_parry := -INF
var finished := false
var events: Array[Dictionary] = []

func _init(b):
	source = weakref(b)

static func protected_damage(amount: int) -> int:
	return amount - floori(float(amount) * .30)

func grant_protection() -> void:
	var b = source.get_ref()
	if finished or b.units[2].hp <= 0: return
	for i in b.ally_slots:
		var u: Dictionary = b.units[i]
		if u.hp > 0 and not u.get("story_dormant", false):
			u.protected_until = b.elapsed + SECONDS
	b.rally_veil.approved_mode = true
	if not is_finite(b.rally_veil.landed_at) or b.rally_veil.landed_at > b.elapsed:
		b.rally_veil.land(b.elapsed - .5)
	events.append({"event":"protection", "at":b.elapsed})

func parry_success(cast_at: float) -> void:
	var b = source.get_ref()
	if finished or absf(cast_at-last_parry) < .03: return
	last_parry = cast_at
	var caster: Dictionary = b.units[2]
	if caster.hp <= 0 or caster.get("story_dormant", false): return
	var recipients := PackedVector2Array()
	for i in b.ally_slots:
		var u: Dictionary = b.units[i]
		if u.hp <= 0 or u.get("story_dormant", false): continue
		if b.campaign_saebom != null or not b.local_melee_polish or Vector2(u.feet).distance_to(caster.feet) <= 190.:
			u.rally = b.elapsed + (5.0 if b.local_melee_polish else 4.0)
			recipients.append(u.feet)
	b.rally_veil.approved_mode = true
	# Let the linked crane animation claim the reveal before drawing the first shell.
	if not has_protection():
		b.rally_veil.land(b.elapsed if b.approved_saebom!=null else b.elapsed - .5)
	b.rally_veil.launch(recipients, caster.feet)
	events.append({"event":"parry_bonus", "at":b.elapsed, "cast":cast_at})

func has_protection() -> bool:
	var b = source.get_ref()
	for i in b.ally_slots:
		var u: Dictionary = b.units[i]
		if u.hp > 0 and float(u.get("protected_until",0.)) > b.elapsed:return true
	return false

var showing_protection := false
func sync() -> void:
	var b = source.get_ref()
	if not is_instance_valid(b.protection_layer): return
	var caster: Dictionary = b.units[2]
	var active: bool = not finished and caster.hp > 0 and float(caster.get("protected_until", 0.)) > b.elapsed and b.effect_level != 2
	# Clear the last frame once when the effect expires.
	if active or showing_protection: b.protection_layer.queue_redraw()
	showing_protection = active

func draw_protection_icon(layer: Node2D) -> void:
	var b = source.get_ref()
	var u: Dictionary = b.units[2]
	var left: float = float(u.get("protected_until", 0.)) - float(b.elapsed)
	if finished or u.hp <= 0 or left <= 0. or b.effect_level == 2: return
	var age: float = SECONDS - left
	var alpha := .58 + .42 * cos(age * TAU * .65)
	if left <= 1.5: alpha = .3 + .7 * absf(cos((1.5-left)*TAU*3.))
	var pose:Vector3=b.status_pose(u,'protection',age)
	b.protection_style.draw_round_icon(layer,Vector2(pose.x,pose.y),b.huds[2].chain_art.texture,alpha,18.*pose.z)

func range_entered() -> void:
	var b = source.get_ref()
	var u: Dictionary = b.units[2]
	if u.has("first_range_at"): return
	u.first_range_at = b.elapsed
	u.approved_drawn = true
	u.next = minf(float(u.next), b.elapsed)
	events.append({"event":"range_entered", "at":b.elapsed})

func first_attack() -> void:
	var b = source.get_ref()
	var u: Dictionary = b.units[2]
	if u.has("first_attack_at"): return
	u.first_attack_at = b.elapsed
	events.append({"event":"first_attack", "at":b.elapsed, "range_at":u.get("first_range_at",b.elapsed)})

func finish() -> void:
	if finished: return
	finished = true
	var b = source.get_ref()
	events.append({"event":"outcome", "at":b.elapsed})
	b._clear_story_entry_casts()
	if b.approved_shield_mesh != null: b.approved_shield_mesh.clear()
	for key in ["campaign_bolts", "campaign_echoes", "knife_events", "warp_departures", "heavy_events", "launch_dust_events", "group_bom_hits", "group_bom_ally_events", "uram_ground_events"]:
		b.get(key).clear()
	b.rally_silver_cast_at = -INF
	b.bom_cloud_at = -INF
	b.rally_veil.clear()
	if b.approved_saebom != null: b.approved_saebom.end_presentation()
	for u in b.units:
		u.rally = 0.
		u.protected_until = 0.
		if u.has("charge_fx"): u.charge_fx.clear()
		if u.hp <= 0 or u.get("story_dormant", false): continue
		b._play(u, "idle")
		var forward: Vector2 = b.story_team_forward
		if forward.is_zero_approx(): forward = Vector2.RIGHT
		if int(u.slot) >= b.ally_slots: forward = -forward
		u.actor.preview.pivot.rotation.y = b._ground_heading(u.actor.preview.camera, forward)
	if is_instance_valid(b.protection_layer): b.protection_layer.queue_redraw()
