extends SceneTree
var dependencies:Dictionary={}
func _initialize():run.call_deferred()
func walk(path:String)->void:
	var dir=DirAccess.open(path)
	if dir==null:return
	for folder in dir.get_directories():
		if folder in [".godot",".git","android","tests"]:continue
		walk(path.path_join(folder))
	for file in dir.get_files():
		if file.get_extension() not in ["gd","tscn","tres","scn","res","glb","gltf","godot"]:continue
		var full=path.path_join(file)
		dependencies[full]=Array(ResourceLoader.get_dependencies(full))
func run():
	walk("res://")
	var file=FileAccess.open("E:/RoxHistory/Scratch/Cleanup452/godot-dependencies.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(dependencies));file.close()
	print("AUDIT dependency resources ",dependencies.size())
	quit(0)
