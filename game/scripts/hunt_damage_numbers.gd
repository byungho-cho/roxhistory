extends Node2D
## Transient presentation only; values come from committed before/after HP.
const LIFETIME := .66
const FONT_SIZE := 23
const TeamPalette := preload("res://scripts/battle_head_hud.gd")
const FILL_OPACITY := .90
const OUTLINE := Color("#25191d")
var entries: Array[Dictionary] = []
var clock := 0.0
# Optional minimum text top in the owning field's local coordinates.
var protected_top := -INF
var charge_rect := Rect2()

func _ready() -> void:
	set_process(false)

func show_loss(victim: int, before: int, after: int, anchor: Vector2, ally: bool, from_ring := false, large := false) -> void:
	var lost := before - after
	if lost <= 0 or not anchor.is_finite():
		return
	var lane := 0
	for ev in entries:
		if ev.victim == victim and clock - float(ev.born) < .29:
			lane = maxi(lane, int(ev.lane)+1)
	entries.append({"victim":victim, "loss":lost, "anchor":anchor, "ally":ally, "born":clock, "lane":lane, "from_ring":from_ring,"font_size":32 if large else FONT_SIZE})
	queue_redraw()
	set_process(true)

func show_heal(peer: int, before: int, after: int, feet: Vector2) -> void:
	if before <= 0 or after <= before or not feet.is_finite(): return
	entries.append({"victim":peer, "loss":after-before, "heal":true, "ally":true,
		"born":clock, "anchor":feet+Vector2(-39,-40), "lane":0, "from_ring":true})
	queue_redraw()
	set_process(true)

func clear() -> void:
	entries.clear()
	queue_redraw()
	set_process(false)

func _process(delta: float) -> void:
	clock += delta
	while not entries.is_empty() and clock - float(entries[0].born) >= LIFETIME:
		entries.pop_front()
	queue_redraw()
	if entries.is_empty():set_process(false)

func _draw() -> void:
	var font := ThemeDB.fallback_font
	for ev in entries:
		var age := clock - float(ev.born)
		var alpha := 1.0 - smoothstep(.30, LIFETIME, age)
		var caption := ("+%d" if ev.get("heal",false) else "−%d") % int(ev.loss)
		var px:=int(ev.get("font_size",FONT_SIZE))
		var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var lane := int(ev.lane)
		var dx := (20.0 + 6.0 * floori(float(lane)/2.0)) * (1.0 if lane%2==1 else -1.0) if lane>0 else 0.0
		var base: Vector2 = ev.anchor
		var at := base + Vector2(dx - width*.5, -3.0 - 31.0 * smoothstep(0.0, LIFETIME, age) - 7.0*lane)
		if ev.from_ring:
			var side := -1.0 if ev.ally else 1.0
			var t := clampf(age / LIFETIME, 0.0, 1.0)
			var rise := 1.0 - (1.0 - t) * (1.0 - t)
			at = base + Vector2(side * (4.0 + 8.0 * rise + 10.0 * lane), -38.0 * rise)
			if ev.ally: at.x -= width
		at.y = maxf(at.y, protected_top + font.get_ascent(px) + 3.0)
		# Reserve the entire rise path so the number stays on one side of the countdown.
		if charge_rect.has_area() and charge_rect.grow(4.).intersects(Rect2(Vector2(at.x,base.y-38.-px),Vector2(width,px+44.))):
			if base.x < charge_rect.get_center().x:
				at.x=charge_rect.position.x-width-5.
			else:
				at.x=charge_rect.end.x+5.
		var fill := TeamPalette.duel_team_color(bool(ev.ally))
		if ev.get("heal",false):fill=Color("83ffcb")
		fill.a = FILL_OPACITY * alpha
		var edge := OUTLINE
		edge.a = alpha
		draw_string_outline(font, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, edge)
		draw_string(font, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, px, fill)
