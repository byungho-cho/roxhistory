extends SceneTree

const Registry = preload("res://scripts/yeol203/link_book.gd")
func _initialize():
	var catalog = Registry.new()
	var ids = ["uram", "saebom", "hangyeol"]
	var count = 0
	for i in 3:
		for j in 3:
			if i == j: continue
			var found = catalog.choose([ids[i], ids[j], ids[3-i-j]], [])
			if found.get("bond") != "수호삼결" or found.get("name") != "삼혼일격" or found.get("trigger") != "parry" or found.get("members") != ids or found.get("parts") != ["shield","wing","edge"] or found.get("contact") != 210 or found.get("rate") != 60:
				quit(2)
				return
			count += 1
	var invalid = [[], ["uram","saebom"], ["uram","saebom","saebom"], ["uram","saebom",""], ["uram","gahui","hangyeol"], ["bau","saebom","hangyeol"]]
	for input in invalid:
		if not catalog.choose(input, []).is_empty():
			quit(3)
			return
	print("PASS: special catalog only | valid permutations=", count, " | rejected=",invalid.size())
	quit(0)
