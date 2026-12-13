extends RefCounted
## Authored action seconds only. Battle clocks, charge, buffs and idle rests
## must stay in game seconds; battle 2X is applied by the owning battle once.
const RATES := {
	"hangyeol": {"attack":1.2,"skill":1.3,"chain":1.0},
	"uram": {"attack":1.5,"skill":1.6,"chain":1.3},
	"saebom": {"attack":1.25,"skill":1.2,"chain":1.5},
	"gahui": {"attack":1.5,"skill":1.3,"chain":1.5},
	"bau": {"attack":1.44,"skill":1.0,"chain":1.0},
}
static func rate(hero:String, action:String, parry:=false)->float:
	if parry:return 1.0
	if hero=="han":hero="hangyeol"
	action={"basic":"attack","barrage":"skill","heal":"chain"}.get(action,action)
	return float(RATES.get(hero,{}).get(action,1.0))

static func seconds(hero:String,action:String,authored:float,parry:=false)->float:
	return authored/rate(hero,action,parry)

static func period(authored:float,old_period:float,tempo:float)->float:
	return authored/tempo+maxf(0.0,old_period-authored)

static func event_age(now:float,event:Dictionary)->float:
	return (now-float(event.get("at",now)))*float(event.get("tempo",1.0))
