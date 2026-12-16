extends SceneTree
func _initialize():
	go.call_deferred()

func play(g):
	g.go(3)
	for i in 3000:
		if g.speed>=g.limit()*.87:
			g.shift_up()
		g.drive(1./60,true,false)
		if g.meters>=400: break
	assert(g.meters>=400)
	return g.elapsed

func go():
	var path="user://test_%d.cfg"%Time.get_ticks_usec()
	var g=load("res://king.tscn").instantiate()
	g.storage=path
	root.add_child(g)
	var slow=play(g)
	g.money=500
	g.select_lot(1)
	g.offers[1]=[170,190,2,false]
	g.bid()
	assert(g.money==500 and g.donor<0)
	g.bid()
	assert(g.money==310 and g.donor==1)
	g.bay.remove_part(2)
	g.bay.deposit()
	g.store_part(2)
	assert(g.stock[2].size()==1 and g.stock[2][0]>=3)
	g.free()
	g=load("res://king.tscn").instantiate()
	g.storage=path
	root.add_child(g)
	assert(g.money==310 and g.donor==1 and g.remaining[2]==0)
	g.go(1)
	assert(not g.bay.mounts.has(2))
	for j in [0,1,3]:
		g.bay.remove_part(j)
		g.bay.deposit()
	g.bay.crush()
	await create_timer(2.4).timeout
	assert(g.money==405 and g.day==2 and g.donor<0)
	g.select_part(2)
	g.equip()
	assert(g.fitted[2]>=3 and g.stock[2]==[1])
	g.sell()
	assert(g.money==421)
	g.cycle()
	assert(g.chassis==1)
	g.cycle()
	g.fitted=[5,5,5,5]
	var fast=play(g)
	print("base ",slow," upgraded ",fast)
	assert(fast<slow and fast<=14)
	assert(g.money==621 and g.best==fast)
	g.drive(.1,true,false)
	assert(g.money==621)
	DirAccess.remove_absolute(path)
	g.queue_free()
	await create_timer(.3).timeout
	print("PASS")
	quit()
