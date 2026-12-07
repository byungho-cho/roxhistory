extends RefCounted

const MAX_PARTY := 3

## Pure plan: preserve valid manual positions; fill selected reserves before candidates.
static func plan(party: Array, eligible: Array, cells: Dictionary, slots: int, limit := MAX_PARTY) -> Dictionary:
	var cap := mini(MAX_PARTY, mini(limit, slots))
	var result := cells.duplicate()
	var selected := party.duplicate()
	var occupied: Array = []
	var missing: Array = []
	for hero in selected:
		var cell := int(result.get(hero, -1))
		if hero in eligible and cell >= 0 and cell < slots and cell not in occupied:
			occupied.append(cell)
		else:
			missing.append(hero)
	var can_fill := occupied.size() < cap and (not missing.is_empty() or eligible.size() >= MAX_PARTY)
	if can_fill:
		var queue := missing.duplicate()
		if eligible.size() >= MAX_PARTY:
			for hero in eligible:
				if hero not in selected: queue.append(hero)
		for hero in queue:
			if occupied.size() >= cap: break
			if hero not in eligible: continue
			for cell in slots:
				if cell in occupied: continue
				result[hero] = cell
				occupied.append(cell)
				if hero not in selected: selected.append(hero)
				break
	return {"party": selected, "cells": result, "enabled": can_fill and (result != cells or selected != party)}
