extends Node2D
const KEYFRAMES="res://data/combat-opening-00119.json"
var age=0.
var hunt
var rows=[]
var keyframes={}
var selected_cell=-1
func _ready():
 selected_cell=hunt.assigned_cells[hunt.selected_hunter]
 var data=JSON.parse_string(FileAccess.get_file_as_string(KEYFRAMES))
 for item in data:keyframes[item.id]=item.tracks
 # Native indices for the source Figma front3 -> middle2 -> back1 topology.
 var indices=[[3,1,4,0,2,5],[3,1,0,4,2,5]]
 var targets={3:1,4:2,5:2,1:0,2:0,0:0}
 for side in 2:
  var ally=side==0
  for j in 6:
   var index=indices[side][j];var source=hunt.prep_cell_center(index,ally);var goal=hunt.prep_cell_center(targets[index],ally)
   var shape=hunt._prep_cell_polygon(source);var local=PackedVector2Array()
   for corner in shape:local.append(corner-source)
   rows.append({"side":side,"index":index,"source":source,"goal":goal,"shape":local,"id":"5596:%d"%(2313+side*6+j)})
func curve(x,e):
 if not e is Dictionary:return x
 var lo=0.;var hi=1.
 for i in 16:
  var t=(lo+hi)*.5;var u=1.-t;var px=3.*u*u*t*e.x1+3.*u*t*t*e.x2+t*t*t
  if px<x:lo=t
  else:hi=t
 var t=(lo+hi)*.5;var u=1.-t
 return 3.*u*u*t*e.y1+3.*u*t*t*e.y2+t*t*t
func value(track,time):
 if time<=track[0].t:return float(track[0].v)
 for i in range(1,track.size()):
  if time<=track[i].t:
   var a=track[i-1];var b=track[i];return lerpf(float(a.v),float(b.v),curve(clampf((time-a.t)/(b.t-a.t),0,1),b.e))
 return float(track[-1].v)
func state(row):
 var tracks=keyframes[row.id];var alpha=value(tracks.OPACITY,age);var size=value(tracks.SCALE_X,age);var progress=0.
 if tracks.has("TRANSLATION_X"):
  var track=tracks.TRANSLATION_X;progress=value(track,age)/float(track[-1].v)
 return {"alpha":alpha,"scale":size,"center":row.source.lerp(row.goal,progress)}
func set_age(t):age=t;queue_redraw()
func footer_alpha():return value(keyframes["5596:2364"].OPACITY,age)
func snapshot():
 var result=[]
 for row in rows:
  var s=state(row);result.append({"side":row.side,"index":row.index,"figma":row.id,"alpha":s.alpha,"scale":s.scale,"center":str(s.center),"source":str(row.source),"goal":str(row.goal)})
 return {"t":age,"cells":result,"footer_alpha":footer_alpha()}
func _draw():
 for row in rows:
  var s=state(row)
  if s.alpha<.001:continue
  var polygon=PackedVector2Array()
  for corner in row.shape:polygon.append(s.center+corner*s.scale)
  var c=Color(.18,.39,.60,.09*s.alpha) if row.side==0 else Color(.71,.23,.14,.09*s.alpha)
  draw_colored_polygon(polygon,c);polygon.append(polygon[0])
  draw_polyline(polygon,Color(.26,.62,.79,.65*s.alpha) if row.side==0 else Color(.81,.39,.24,.65*s.alpha),1.1*maxf(s.scale,.3),true)
  if row.side==0 and row.index==selected_cell:
   var fill=polygon.duplicate();fill.resize(fill.size()-1);draw_colored_polygon(fill,Color(.1,.55,1.,.35*s.alpha))
   draw_polyline(polygon,Color(.32,.78,1.,s.alpha),2.*maxf(s.scale,.3),true)
