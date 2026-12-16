extends "res://bay.gd"

var path=Curve3D.new()
var length_m=0.
var distance=0.
var rival_distance=0.
var rival_lane=2.
var rival_speed=0.
var speed=0.
var steer=0.
var heading=0.
var travel=0.
var elapsed=0.
var nitro=50.
var done=false
var rival=Node3D.new()
var status
var readout
var tank
var own_dot
var other_dot
var mesh_builder=SurfaceTool.new()
var flash=0.

func at(d):
	return path.sample_baked(fposmod(d,length_m),true)

func forward(d):
	return (at(d+1)-at(d-1)).normalized()

func right(d):
	return forward(d).cross(Vector3.UP)

func offset(d,lane,y=0.):
	return at(d)+right(d)*lane+Vector3.UP*y

func ribbon(a,b,x,w,y,h,c):
	var pts=[offset(a,x,y),offset(b,x,y),offset(b,x+w,y+h),offset(a,x+w,y+h)]
	for i in [0,1,2,0,2,3]:
		mesh_builder.set_color(c)
		mesh_builder.set_normal(Vector3.UP if w else right(a)*(-sign(x)))
		mesh_builder.add_vertex(pts[i])

func course():
	var points=[Vector3.ZERO,Vector3(0,0,-48),Vector3(0,0,-80),Vector3(45,0,-120),Vector3(128,0,-90),Vector3(178,0,-116),Vector3(224,0,-70),Vector3(182,0,12),Vector3(198,0,82),Vector3(142,0,119),Vector3(85,0,76),Vector3(22,0,88),Vector3(0,0,50),Vector3(0,0,28)]
	for i in points.size()+1:
		var tangent=(points[(i+1)%points.size()]-points[i-1])*.165
		path.add_point(points[i%points.size()],-tangent,tangent)
	length_m=path.get_baked_length()
	mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=ceili(length_m/2)
	var rng=RandomNumberGenerator.new()
	rng.seed=382
	for i in count:
		var a=length_m*i/count
		var b=length_m*(i+1)/count
		ribbon(a,b,-8,16,0,0,Color("41434a"))
		if i%5<2: ribbon(a,b,-.08,.16,.012,0,Color("ffd151"))
		for side in [-1,1]:
			ribbon(a,b,side*7,.18*side,.015,0,Color.WHITE)
			ribbon(a,b,side*7.2,.8*side,.018,.09,Color("e45032") if i%2 else Color.WHITE)
			ribbon(a,b,side*8,0,.08,.84,Color("434751") if i%6<3 else Color("909192"))
			ribbon(a,b,side*8,.44*side,.92,0,Color("bfb6a4"))
			if i%11==0:
				var p=offset(a,side*9)
				box(self,p+Vector3.UP*3,Vector3(.14,6,.14),ink)
				box(self,p+Vector3.UP*6,Vector3(1.7,.22,.5),Color("ffde91"),false,true)
			if i%7==0:
				for j in rng.randi_range(1,3):
					var c=[Color("a74b32"),Color("366170"),Color("c08236"),Color("6f7764")][rng.randi()%4]
					var m=box(self,offset(a,side*16,1.5+j*3),Vector3(4,2.97,11),c)
					m.look_at(m.position+forward(a))
					for k in 9:
						box(m,Vector3(-side*2,0,k*1.2-4.8),Vector3(.12,2.86,.18),c)
	for i in 32:
		var a=i*TAU/32
		var hill=MeshInstance3D.new()
		var rock=CylinderMesh.new()
		rock.radial_segments=7
		rock.bottom_radius=90
		rock.top_radius=rng.randf_range(15,48)
		rock.height=rng.randf_range(58,144)
		hill.mesh=rock
		add_child(hill)
		hill.position=Vector3(110,0,0)+Vector3(cos(a),0,sin(a))*318
		finish(hill,Color("894833"))
		hill.rotation=Vector3(.4,a,.36)
	var road=MeshInstance3D.new()
	road.mesh=mesh_builder.commit()
	var material=ShaderMaterial.new()
	material.shader=preload("res://paving.gdshader")
	road.material_override=material
	add_child(road)
	for side in [-1,1]:
		box(self,Vector3(side*8,3.1,0),Vector3(.6,6.2,.6),gold)
	box(self,Vector3(0,5.6,0),Vector3(16,1.7,.6),ink)
	sign3(self,Vector3(0,5.6,.32),"S C R A P    /    C I R C U I T",.013,Color.ORANGE)
	for i in 32:
		box(self,Vector3(i%16-7.5,.015,-floori(i/16.)),Vector3(1,.02,1),Color.WHITE if (i+i/16)%2 else ink)

func _ready():
	for unused in [player,light,hud,prompt,marker,meter]:
		unused.free()
	race_model=true
	course()
	add_child(eye)
	add_child(sun)
	sun.rotation_degrees=Vector3(-38,-42,0)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=65
	sun.light_color=Color("ffe0ae")
	sun.light_energy=1.42
	eye.environment=world
	world.background_mode=Environment.BG_SKY
	world.sky=Sky.new()
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("3277ad")
	sky.sky_horizon_color=Color("ffcf98")
	world.sky.sky_material=sky
	world.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color=Color("b1c5e0")
	world.ambient_light_energy=.64
	world.fog_enabled=true
	world.fog_density=.004
	world.fog_light_color=Color("ffcc9f")
	var mine=car
	car=rival
	add_child(car)
	build_car((game.chassis+2)%3)
	car=mine
	add_child(car)
	build_car(game.chassis)
	car.position=offset(0,-2)
	rival.position=offset(0,2)
	game.panel(26,24,330,84,game.INK)
	status=game.label("",44,30,305,70,21,game.PAPER,true)
	game.panel(26,588,284,106,game.INK)
	readout=game.label("",44,595,256,60,33,game.PAPER,true)
	game.panel(44,664,240,10,Color("545963"))
	tank=game.panel(44,664,120,10,game.GOLD)
	game.panel(1020,24,230,215,game.INK)
	var map=Line2D.new()
	game.ui.add_child(map)
	map.width=6
	map.default_color=Color("98948b")
	for i in 151: map.add_point(map_pos(at(length_m*i/150)))
	other_dot=game.panel(0,0,12,12,Color("fa5135"))
	own_dot=game.panel(0,0,12,12,game.GOLD)
	game.panel(331,640,907,54,game.INK)
	prompt=game.label("",335,640,898,54,18,game.PAPER,true,1)
	camera(1.)

func map_pos(p):
	return Vector2(1048+p.x*.77,132+p.z*.77)

func camera(dt):
	var back=Vector3.BACK.rotated(Vector3.UP,travel)
	eye.position=car.position+back*8.6+Vector3.UP*4.3
	eye.look_at(car.position-back*5+Vector3.UP*.65)
	eye.fov=lerpf(eye.fov,65.+speed*.32,minf(1.,dt*5))
	own_dot.position=map_pos(car.position)-Vector2.ONE*6
	other_dot.position=map_pos(rival.position)-Vector2.ONE*6
	tank.size.x=nitro*2.4
	readout.text="%03d km/h"%roundi(speed*3.6)
	status.text="%d / 2     %03d m     %.2f초\n최고 기록   %s"%[1 if distance>=rival_distance else 2,maxi(0,length_m-distance),elapsed,"%.2f초"%game.circuit_best if game.circuit_best else "—"]
	prompt.text="W 가속    S 브레이크    A D 조향    Space 드리프트    Shift 니트로    R 복귀    Esc 차고"
	if nitro>0 and key(KEY_SHIFT): prompt.text="NITRO    /    가속 중"
	if key(KEY_SPACE) and speed>10 and abs(steer)>.1: prompt.text="DRIFT    /    니트로 충전 중"
	if flash>0: prompt.text="가드레일 충돌    /    코너 진입 전에 감속하세요"
	if forward(distance).dot(-car.basis.z)< -.2: prompt.text="역주행    /    R 코스 복귀"

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode==KEY_ESCAPE: game.go(2)
		elif e.physical_keycode==KEY_R and not done:
			car.position=at(distance)
			heading=Vector3.FORWARD.signed_angle_to(forward(distance),Vector3.UP)
			travel=heading
			speed=0.
			steer=0.

func key(k):
	return Input.is_physical_key_pressed(k)

func _physics_process(dt):
	drive(dt,key(KEY_W),key(KEY_S),int(key(KEY_A))-int(key(KEY_D)),key(KEY_SPACE),key(KEY_SHIFT))

func drive(dt,gas,brake,turn,slide,boost):
	if done or (elapsed==0 and not gas): return
	if elapsed==0: game.motor.play()
	elapsed+=dt
	flash-=dt
	var drifting=slide and speed>10 and abs(turn)>.1
	var nos=boost and nitro>0 and not drifting and gas
	nitro=clampf(nitro+dt*(31 if drifting else -38 if nos else 0),0,100)
	var thrust=5.+game.power()*37./game.weight()
	speed=clampf(speed+dt*((thrust if gas else -2.)+(11 if nos else 0)-(19 if brake else 0)-.0048*speed*speed-(7 if drifting else 0)),0,62)
	game.motor.pitch_scale=.65+fmod(speed,13.)*.084+speed*.012
	steer=move_toward(steer,turn,dt*(4.8+game.fitted[3]*.55))
	heading+=dt*steer*minf(speed*.16,1.83)*minf(1.,(30.+game.fitted[1]*2)/maxf(speed,1.))*(1.48 if drifting else 1.)
	travel=lerp_angle(travel,heading,minf(1.,dt*(3. if drifting else 9.+game.fitted[1])))
	car.rotation.y=heading
	car.position+=Vector3.FORWARD.rotated(Vector3.UP,travel)*speed*dt
	var closest=path.get_closest_offset(car.position)
	distance+=wrapf(closest-distance,-length_m/2,length_m/2)
	var lateral=(car.position-at(distance)).dot(right(distance))
	if abs(lateral)>6.6:
		car.position=offset(distance,sign(lateral)*6.55)
		var align=Vector3.FORWARD.signed_angle_to(forward(distance),Vector3.UP)
		heading=lerp_angle(heading,align,.46)
		travel=heading
		speed*=.59
		if flash<=0: game.ping(95)
		flash=.8
	rival_speed=move_toward(rival_speed,22.+12.*forward(rival_distance).dot(forward(rival_distance+26)),dt*6.9)
	rival_distance+=dt*rival_speed
	var separation=wrapf(rival_distance-distance,-length_m/2,length_m/2)
	var lane=2*cos(rival_distance*.026)
	if abs(separation)<13:
		var direction=1 if rival_lane>=lateral else -1
		if abs(lateral+direction*2.9)>6.5: direction=-direction
		lane=clampf(lateral+direction*3.2,-5.,5.)
		if abs(separation)<4.65 and abs(rival_lane-lateral)<2.6:
			rival_lane=lateral+direction*2.6
			speed*=.96
	rival_lane=move_toward(rival_lane,lane,dt*4)
	rival.position=offset(rival_distance,rival_lane)
	rival.look_at(rival.position+forward(rival_distance))
	for i in active_wheels.size():
		active_wheels[i].rotation.x-=dt*(rival_speed if i<4 else speed)/.39
	camera(dt)
	if distance>=length_m:
		done=true
		game.motor.stop()
		var win=distance>=rival_distance
		var prize=200 if win else 75
		game.money+=prize
		if game.circuit_best==0 or elapsed<game.circuit_best: game.circuit_best=elapsed
		game.save()
		game.board(375,212,530,257)
		game.label(("우승" if win else "2위")+"    %.2f초   + $%d"%[elapsed,prize],395,244,490,74,32,game.GOLD,true,1)
		game.btn("다시 도전",406,349,220,68,game.go.bind(3),true)
		game.btn("차고로",646,349,220,68,game.go.bind(2))
		if game.save_failed: prompt.text="저장 실패"
