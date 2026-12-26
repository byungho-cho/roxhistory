extends RefCounted

const ATTACK_LENGTH := 1.63
const FIRST_CONTACT := .333
const BASIC_RECOVERY := .40
const ActionTempo := preload("res://scripts/combat_action_tempo.gd")

static func attack_rate() -> float:
 return ActionTempo.rate("hangyeol","attack") * 1.2

static func sample(age:float)->float:
 # Attack clock advances 1.2 per second. Keep the recoil alive for 30 frames.
 if age<=.43:return age
 if age>=1.03:return .735+age-1.03
 var x=(age-.43)/.60
 return lerpf(.43,.735,x+.12*sin(TAU*x))
