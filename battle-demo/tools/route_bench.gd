extends SceneTree

func _initialize() -> void:
	var graph := preload("res://scripts/forest_random_generator.gd").generate_floor1_grid()
	var times := []
	var checksum := 0
	for trial in 6:
		var start := Time.get_ticks_usec()
		checksum = 0
		for origin in ["B4", "C2", "H6", "I6"]:
			for target in graph.nodes:
				checksum += graph.shortest_path(origin, target).size()
				checksum += graph.distance_between(origin, target)
		if trial > 0:
			times.append(Time.get_ticks_usec() - start)
	times.sort()
	print("ROUTE median_us=", times[2], " samples=", times, " checksum=", checksum)
	quit()
