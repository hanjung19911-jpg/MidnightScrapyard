extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var game = load("res://yard.tscn").instantiate()
	game.journal.folder = "user://test_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	assert(DirAccess.make_dir_recursive_absolute(game.journal.folder) == OK)
	root.add_child(game)
	for i in 3:
		for z in [-1.42,1.42]:
			game.player.position = Vector3(2.6,0,z)
			game.eye.look_at(Vector3(1.02,0.39,z))
			await physics_frame
			await physics_frame
			assert(game.target in range(4))
			game.interact()
			await create_timer(.52).timeout
			var wheel = game.loose[0]
			assert(wheel.position.y < .54)
			game.eye.look_at(wheel.position)
			await physics_frame
			await physics_frame
			assert(game.target == 10)
			game.interact()
			assert(game.held == wheel)
			game.player.position = game.depot + Vector3(0,0,1.5)
			wheel.position = game.player.position + Vector3.UP
			game.eye.look_at(game.depot+Vector3.UP)
			await physics_frame
			await physics_frame
			assert(game.target == 7)
			game.interact()
			if game.fright.mode>=0:
				game.fright.finish()
		assert(game.sold == 2)
		game.player.position = Vector3(3.4,0,4.3)
		await physics_frame
		await physics_frame
		assert(game.target == 4)
		game.interact()
		while game.state == "busy":
			await process_frame
	assert(game.cash == 410 and game.state == "knock")
	game.player.position = Vector3(0,0,3.3)
	await physics_frame
	await physics_frame
	game.interact()
	assert("서명" in game.state and game.collection.has(2))
	game.state = "knock"
	game.player.position = Vector3(3.4,0,4.3)
	await physics_frame
	await physics_frame
	game.interact()
	while game.state == "busy":
		await process_frame
	assert(game.cash == 510 and "압축 완료" in game.state)
	await create_timer(0.75).timeout
	var check := preload("res://collection_store.gd").new()
	check.folder = game.journal.folder
	assert(check.sync() and check.items == game.collection)
	for file in check.COPIES:
		DirAccess.remove_absolute(check.folder.path_join(file))
	DirAccess.remove_absolute(check.folder)
	game.queue_free()
	await create_timer(.25).timeout
	print("PASS")
	quit()
