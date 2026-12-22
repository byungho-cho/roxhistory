extends RefCounted
const COST=3
const BONUS=1.08
# New heroes use one family, their regular level-up art and an optional tint or flourish.
const TYPES={
 "무예":{"art":2,"motif":"blade","color":"8ee4ff","tone":1.0},
 "수호":{"art":1,"motif":"guard","color":"ffb561","tone":.80},
 "지혜":{"art":3,"motif":"lotus","color":"62f5d8","tone":1.19},
 "술법":{"art":4,"motif":"spell","color":"ce97ff","tone":.90}}
const MEMBERS={
 "han":{"book":"무예"},
 "uram":{"book":"수호","stat":"counter"},
 "saebom":{"book":"무예","accent":"ffe084","flourish":"plume","pitch":1.12},
 "gahui":{"book":"지혜","stat":"heal"},
 "bau":{"book":"술법"}}
static func eligible(id)->bool:return TYPES.has(key(id))
static func key(id)->String:return MEMBERS.get(id,{}).get("book","")
static func theme(entry:Dictionary)->Dictionary:
 var k=entry.get("book","")
 if not TYPES.has(k):return {}
 var family=TYPES[k]
 return {"name":k,"art":family.art,"shape":family.motif,"tint":Color(entry.get("accent",family.color)),"pitch":entry.get("pitch",family.tone),"flourish":entry.get("flourish",""),"stat":entry.get("stat","skill")}
