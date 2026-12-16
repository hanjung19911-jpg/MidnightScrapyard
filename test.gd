extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var game = load("res://yard.tscn").instantiate()
	root.add_child(game)
	for i in 3:
		for z in [-1.42,1.42]:
			game.player.position = Vector3(2.6,0,z)
			game.eye.look_at(Vector3(1.02,0.39,z))
			await physics_frame
			await physics_frame
			assert(game.target in range(4))
			game.interact()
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
	assert("서명" in game.state)
	game.state = "knock"
	game.player.position = Vector3(3.4,0,4.3)
	await physics_frame
	await physics_frame
	game.interact()
	while game.state == "busy":
		await process_frame
	assert(game.cash == 510 and "압축 완료" in game.state)
	await create_timer(0.75).timeout
	print("PASS")
	quit()
