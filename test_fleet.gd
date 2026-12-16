extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game = load("res://yard.tscn").instantiate()
	game.journal.folder = "user://test_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	assert(DirAccess.make_dir_recursive_absolute(game.journal.folder) == OK)
	root.add_child(game)
	Engine.time_scale = 4
	game.browse(KEY_TAB)
	game.browse(KEY_LEFT)
	assert(game.cursor == 23)
	game.browse(KEY_RIGHT)
	assert(game.cursor == 0)
	var names := {}
	for i in 24:
		game.choose(i)
		assert(game.menu.visible and game.preview_eye.current)
		game.browse(KEY_ENTER)
		assert(game.eye.current and game.first+game.shift == i)
		assert(game.tires.size()==4 and game.module and not game.relic.visible)
		assert(not names.has(game.spec[0]))
		names[game.spec[0]] = true
		game.player.position = Vector3(0,0,-3.4)
		await physics_frame
		await physics_frame
		assert(game.target == 8)
		game.interact()
		assert(game.held and game.relic.visible)
		game.player.position = game.depot+Vector3(0,0,1.5)
		game.held.position = game.depot+Vector3.UP*1.7
		await physics_frame
		await physics_frame
		assert(game.target == 7)
		game.interact()
		assert(game.cash == game.spec[6] and game.sold == 1)
		if i%3 == 2:
			assert(game.fright.mode == int(i/3)%6)
			game.fright.finish()
		game.player.position = Vector3(0,0,3.4)
		await physics_frame
		await physics_frame
		assert(game.target == 9)
		game.interact()
		assert(game.found and game.spec[7] in game.note)
		await create_timer(3.7).timeout
		game.state = "end"
		game.browse(KEY_N)
		assert(game.first == (i-i%3+3)%24 and game.cash == 0)
	assert(game.collection.size() == 24)
	var check := preload("res://collection_store.gd").new()
	check.folder = game.journal.folder
	assert(check.sync() and check.items == game.collection)
	for file in check.COPIES:
		DirAccess.remove_absolute(check.folder.path_join(file))
	DirAccess.remove_absolute(check.folder)
	game.queue_free()
	await create_timer(.5).timeout
	print("PASS 24")
	quit()
