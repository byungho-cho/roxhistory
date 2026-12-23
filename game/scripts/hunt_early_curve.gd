extends RefCounted

# Stages use encounter numbers (not the legacy route id). Apply to final enemy
# stats only. Keep scripted joins and tutorials at the original HP.
const HP := [.84, .86, .88]
const BASIC := [.64, .65, .67]
const SPECIAL := [.60, .62, .65]
const BOSSES := [5, 10, 15, 20, 25, 30]
# Higher guard throughput offsets each boss HP budget outside the break.
const BOSS_HP := {5:1060, 10:2150, 15:2820, 20:5370, 25:7950, 30:15000}
const GUARD := {5:0.78, 10:0.74, 15:0.69, 20:0.69, 25:0.65, 30:0.69}
const RETRY := [13., 14., 15.]
const BRACE := 2.
const PARTIAL := 5.
const WEAKEN := .60

static func tune(n:int, raw:Dictionary)->Dictionary:
	if n<1 or n>30 or raw.is_empty(): return raw
	var chapter:=floori((n-1)/10.)
	var stats:=raw.duplicate()
	if n in BOSS_HP: stats.hp=BOSS_HP[n]
	elif n>4:
		var budget:=.73 if n in [18,19] else float(HP[chapter])
		stats.hp=maxi(1,roundi(raw.hp*budget))
	stats.attack=maxi(1,mini(floori(raw.attack*.70),roundi(raw.attack*BASIC[chapter])))
	stats.skill=maxi(1,mini(floori(raw.skill*.70),roundi(raw.skill*(.50 if n==5 else SPECIAL[chapter]))))
	if n in [25,30]:
		stats.attack=16 if n==25 else 22
		stats.skill=119 if n==25 else 164
	if n>10:
		if raw.skill==raw.attack:stats.skill=stats.attack
		stats.power=stats.hp+10*stats.attack
	else:
		stats.power=maxi(1,roundi(raw.power*(float(stats.hp)/raw.hp)*(float(stats.attack)/raw.attack)))
	return stats
