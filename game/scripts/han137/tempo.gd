extends RefCounted
static func sample(age:float)->float:
 # Attack clock advances 1.2 per second. Keep the recoil alive for 30 frames.
 if age<=.43:return age
 if age>=1.03:return .735+age-1.03
 var x=(age-.43)/.60
 return lerpf(.43,.735,x+.12*sin(TAU*x))
