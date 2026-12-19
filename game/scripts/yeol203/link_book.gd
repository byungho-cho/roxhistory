extends RefCounted

# Only index authored combinations. Generic group lookup never enumerates hero parties.
var signatures={}
var catalog=preload("res://data/yeol203_links.json").data
func key(items):
 var sorted=Array(items).duplicate()
 sorted.sort()
 return "|".join(sorted)
func _init():
 for item in catalog.special:
  var id=key(item.members)
  assert(not signatures.has(id))
  signatures[id]=item
func choose(party:Array, _party_roles:Array=[]):
 if party.size()!=3:return {}
 return signatures.get(key(party),{})
