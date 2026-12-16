extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var g=load("res://king.tscn").instantiate()
	g.storage="user://race_%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	g.best=13.7
	g.circuit_best=30.
	g.save()
	g.go(3)
	var r=g.bay
	for j in 120: r.drive(1./60,true,false,0,false,false)
	for j in 20: r.drive(1./60,true,false,1,true,false)
	assert(r.nitro>50 and r.heading>0)
	var initial=r.nitro
	for j in 30: r.drive(1./60,true,false,0,false,true)
	assert(r.nitro<initial)
	var e=InputEventKey.new()
	e.physical_keycode=KEY_R
	e.pressed=true
	r._input(e)
	assert(r.speed==0 and r.car.position.distance_to(r.at(r.distance))<.01)
	for j in 900: r.drive(1./60,true,false,0,false,false)
	assert(not r.done)
	g.go(2)
	g.best=0.
	g.circuit_best=0.
	assert(g.restore() and g.best==13.7 and g.circuit_best==30.)
	DirAccess.remove_absolute(g.storage)
	g.queue_free()
	await create_timer(.4).timeout
	print("CIRCUIT PASS")
	quit()
