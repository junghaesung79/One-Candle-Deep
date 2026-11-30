extends SceneTree
func _init():
	var m = load("res://ui/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	print("scene: ", m.scene_name())
	m.start_new_run(true)
	await process_frame
	print("phase: ", m.run.phase, " scene: ", m.scene_name())
	quit()
