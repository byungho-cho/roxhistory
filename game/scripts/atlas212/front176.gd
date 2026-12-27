extends RefCounted
# Contiguous ownership. All transitions use absolute seconds; call sync before changing state.
const NAMES=["암사동","강 건너 마을","산들 마을","강나루","바위골 마을","전곡리","들녘 마을","솔숲 마을","물안개 마을","해오름 마을","동삼동"]
const DAY=86400
const MINUTES=[0,0,0,3,5,10,10,10,10,10,30]
var d={}
func _init(source={}):
 d=source.duplicate(true) if not source.is_empty() else {"last":0,"best":0,"open":0,"due":0,"at":0,"armed":false,"alarm":"","danger":0,"seed":1}
 for key in d:
  if d[key] is float:d[key]=int(d[key])
func target():
 return d.last+1 if d.last<10 else -1
func sync(at):
 d.at=maxi(d.at,int(at))
 if d.armed and d.due>0 and d.at>=d.due:
  var defended=d.last
  d.armed=false
  d.due=0
  if d.danger<65:
   d.last-=1
   d.open=d.at
   d.alarm="lost"
  else:d.alarm="held"
  return [defended+1,defended,d.alarm]
 return []
func available(now):
 sync(now)
 return target()>0 and d.at>=d.open
func arm():
 d.armed=d.last>0 and d.last<10
 d.due=maxi(d.at,d.open)+DAY if d.armed else 0
 d.alarm=""
 d.seed=(int(d.seed)*48271)%2147483647
 d.danger=d.seed%100
func occupy(i,now):
 if not available(now) or i!=target():return false
 var first=i>d.best
 d.last=i
 d.best=maxi(d.best,i)
 d.open=d.at+(60*MINUTES[i+1] if i<10 and first else 0)
 arm()
 return true
func maintain(i,now):
 sync(now)
 if d.last!=i or i<=0 or i>=10:return false
 arm()
 return true
