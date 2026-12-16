extends SceneTree
func _initialize():
	run.call_deferred()

func key(down):
	var e=InputEventKey.new()
	e.physical_keycode=KEY_E
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func run():
	var g=load("res://king.tscn").instantiate()
	g.storage="user://controls_%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	g.offers[0][1]=g.offers[0][0]
	g.bid()
	var b=g.bay
	for i in 4:
		b.player.position=[Vector3(0,.01,-3.5),Vector3(-2.75,.01,1.42),Vector3(-2.75,.01,-.76),Vector3(.38,.01,3.55)][i]
		b.eye.look_at(b.target_position(i))
		await physics_frame
		await physics_frame
		assert(b.focus==i)
		key(true)
		for n in 50: await physics_frame
		key(false)
		assert(b.held!=null)
		b.player.position=b.depot+Vector3.FORWARD*1.6
		key(true)
		key(false)
		assert(g.remaining[i]==0)
	b.player.position=b.console+Vector3.BACK*1.6
	await physics_frame
	await physics_frame
	key(true)
	key(false)
	await create_timer(2.4).timeout
	assert(g.page==2 and g.donor==-1)
	DirAccess.remove_absolute(g.storage)
	print("CONTROLS PASS")
	quit()
