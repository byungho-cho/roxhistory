extends RefCounted
## Only the original0..1.92 authored windup is compressed. Game/buff clocks stay unchanged.
const WINDUP=1.28
const SAVED=.64
static func source_age(age:float)->float:
 return age*1.5 if age<=WINDUP else age+SAVED
static func action_age(original:float)->float:
 return original/1.5 if original<=1.92 else original-SAVED
