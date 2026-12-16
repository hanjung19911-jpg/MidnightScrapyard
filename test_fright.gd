extends SceneTree

func _initialize():
	go.call_deferred()

func key(code):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event

func go():
	var g=load("res://yard.tscn").instantiate()
	g.journal.folder="user://fright_test"
	root.add_child(g)
	await physics_frame
	g.set_physics_process(false)
	var h=g.fright
	var pos = g.player.transform
	for i in 6:
		g._input(key(KEY_H))
		assert(h.mode==6)
		g._input(key(KEY_1+i))
		assert(h.mode==i and h.cam.current)
		assert(h.actor.fingers.size()==(80 if i==3 else 10))
		for digit in h.actor.fingers:
			assert(digit[0].size()==(2 if digit[1]==4 else 3))
		assert(h.actor.robe.material_override.albedo_texture != null)
		g._input(key(KEY_E))
		for k in 210:
			h.tick(.05)
			if h.mode<0:
				break
		assert(h.mode==-1 and g.eye.current)
		assert(g.player.transform.is_equal_approx(pos))
		assert(g.car.position.y==0 and is_equal_approx(g.press.position.y,3.4))
		assert(g.cash==0 and g.sold==0 and g.state=="work")
		await process_frame
	h.start(4)
	h.tick(2.)
	g.player.position=Vector3(5.5,0,1)
	g._input(key(KEY_E))
	assert(h.hiding)
	g._input(key(KEY_E))
	g.player.position=Vector3(0,0,-6)
	h.tick(.05)
	assert("잠갔다" in h.result)
	h.finish()
	await process_frame
	h.start(4)
	h.tick(2.)
	h.hunter.position=g.player.position
	h.tick(.05)
	assert("등 뒤" in h.result)
	g._input(key(KEY_ESCAPE))
	assert(h.mode==-1 and g.eye.current)
	g.queue_free()
	await create_timer(.5).timeout
	print("PASS fright")
	quit()
