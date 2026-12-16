extends Node3D

var player := CharacterBody3D.new()
var eye := Camera3D.new()
var light := SpotLight3D.new()
var sun := DirectionalLight3D.new()
var world := Environment.new()
var hud := Label.new()
var prompt := Label.new()
var car := Node3D.new()
var press: MeshInstance3D
var tires := []
var shift := 0
var sold := 0
var cash := 0
var state := "work"
var target := -1
var ink := Color("20272b")
var gold := Color("b47632")

func box(parent, pos, size, color, solid=false, glow=false, moving=false):
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if glow:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2
	m.material_override = mat
	if not glow and color != ink:
		finish(m,color)
	parent.add_child(m)
	m.position = pos
	if solid:
		var body := AnimatableBody3D.new() if moving else StaticBody3D.new()
		if body is AnimatableBody3D:
			body.sync_to_physics = false
		var hit := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		hit.shape = shape
		body.add_child(hit)
		m.add_child(body)
	return m

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var env := WorldEnvironment.new()
	env.environment = world
	add_child(env)
	world.background_mode = Environment.BG_COLOR
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color("aec9eb")
	world.fog_enabled = true
	world.fog_density = 0.023
	world.fog_sky_affect = .15
	world.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(sun)
	sun.rotation_degrees = Vector3(-32,-42,0)
	sun.shadow_enabled = true
	finish(box(self,Vector3(0,-0.2,0),Vector3(30,0.4,24),Color("514b45"),true),Color("554f4b"),true)
	wind()
	box(self,depot+Vector3.UP*.48,Vector3(2,.96,1.2),Color("216359"),true)
	box(self,depot+Vector3.UP,Vector3(2.1,.08,1.3),ink)
	workshop()
	for side in [-1,1]:
		box(self,Vector3(0,1.5,side*12),Vector3(30,3,0.2),ink,true)
		box(self,Vector3(side*15,1.5,0),Vector3(0.2,3,24),ink,true)
		for i in range(-14,15):
			box(self,Vector3(i,1.55,side*11.85),Vector3(0.1,3.1,0.1),Color("67463b"))
		for i in 5:
			var p := Vector3(side*10,1.3,i*4-8)
			box(self,p,Vector3(6,2.6,3.6),[Color("883c28"),Color("33555b")][i%2],true)
			for j in 12:
				box(self,p+Vector3(-side*3,0,j*0.29-1.6),Vector3(0.1,2.55,0.09),ink)
		for z in [-2.6,2.6]:
			box(self,Vector3(side*1.8,2,z),Vector3(0.4,4,0.4),gold,true)
			for i in 4:
				box(self,Vector3(side*1.8,0.25+i*0.42,z),Vector3(0.42,0.19,0.42),ink)
		for j in 12:
			box(self,Vector3(side*2.3,0.01,j*0.55-3),Vector3(0.28,0.02,0.13),gold)
	box(self,Vector3(0,4,0),Vector3(4.2,0.5,6),gold,true)
	press = box(self,Vector3(0,3.4,0),Vector3(3,0.4,5.4),ink,true,false,true)
	yard()
	var lamp := OmniLight3D.new()
	add_child(lamp)
	lamp.position = Vector3(0,3,2.9)
	lamp.light_color = Color("ffc589")
	lamp.omni_range = 7
	lamp.light_energy = 1.65
	box(self,Vector3(0,0.75,0),Vector3(2.25,1.5,4.6),ink,true).visible = false
	add_child(car)
	add_child(player)
	player.position = Vector3(1.45,0.05,7)
	var hit := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.8
	hit.shape = shape
	player.add_child(hit)
	player.rotation.y = .22
	hit.position.y = 0.9
	player.add_child(eye)
	eye.position.y = 1.6
	eye.rotation.x = -.065
	eye.add_child(light)
	light.spot_range = 16
	light.spot_angle = 25
	light.light_energy = 3
	light.visible = false
	var layer := CanvasLayer.new()
	add_child(layer)
	var font := SystemFont.new()
	font.font_names = ["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo"]
	for label in [hud,prompt]:
		layer.add_child(label)
		label.add_theme_font_override("font",font)
		label.add_theme_font_size_override("font_size",22)
		label.add_theme_color_override("font_outline_color",Color.BLACK)
		label.add_theme_constant_override("outline_size",6)
	overlay(layer)
	arrive()

func arrive():
	for item in car.get_children():
		item.free()
	tires.clear()
	sold = 0
	car.scale = Vector3.ONE
	var paint = [Color("a74128"),Color("287078"),Color("ded2b5")][shift]
	frame(car,paint,shift)
	for s in [-1,1]:
		for z in [-1.42,1.42]:
			var wheel := Node3D.new()
			car.add_child(wheel)
			wheel.position = Vector3(s*1.02,0.39,z)
			tires.append(wheel)
			rim(wheel,s)
	var sky = [Color("bc886d"),Color("815e71"),Color("172337")][shift]
	var gradient := ProceduralSkyMaterial.new()
	gradient.sky_top_color = Color("17283e")
	gradient.sky_horizon_color = sky
	gradient.ground_horizon_color = sky
	gradient.sky_curve = .28
	if not world.sky:
		world.sky = Sky.new()
	world.sky.sky_material = gradient
	world.background_mode = Environment.BG_SKY
	world.fog_light_color = sky
	world.fog_light_energy = [.46,.68,1.0][shift]
	world.tonemap_exposure = [.91,1.05,1.18][shift]
	world.ambient_light_energy = [0.45,.33,.2][shift]
	sun.light_energy = [.6,.35,.08][shift]
	state = "work"

func sound(freq, duration):
	var audio := AudioStreamPlayer.new()
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	var n := int(duration*22050)
	data.resize(n*2)
	for i in n:
		var t := float(i)/n
		data.encode_s16(i*2,int((sin(TAU*freq*i/22050.0)+randf_range(-0.3,0.3))*15000*pow(1-t,3)))
	wav.data = data
	audio.stream = wav
	add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()

func _input(e):
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.rotate_y(-e.relative.x*0.002)
		eye.rotation.x = clampf(eye.rotation.x-e.relative.y*0.002,-1.45,1.45)
	if e is InputEventMouseButton and e.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		release(1)
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_F: light.visible = not light.visible
			KEY_R: get_tree().reload_current_scene()
			KEY_E: interact()

func _physics_process(_delta):
	var move := Vector3(Input.get_axis("ui_left","ui_right"),0,Input.get_axis("ui_up","ui_down"))
	move.x += int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
	move.z += int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
	player.velocity = player.basis*move.normalized()*4 + Vector3.DOWN
	player.move_and_slide()
	target = -1
	var tip := "차 옆에서 바퀴를 바라보세요   •   E 분리   /   F 손전등"
	if sold >= 2:
		tip = "오른쪽 노란 조작대로 이동   /   남은 바퀴도 판매 가능"
	var p := player.position
	if state == "work":
		for i in tires.size():
			var wheel = tires[i]
			if not wheel:
				continue
			var offset: Vector3 = wheel.global_position-eye.global_position
			if wheel.visible and p.x*wheel.position.x > 1.15 and offset.length()<2.6 and offset.normalized().dot(-eye.global_basis.z)>0.83:
				target = i
				tip = "[ E ]   휠 분리"
		for i in loose.size():
			var delta_pos = loose[i].position-eye.global_position
			if delta_pos.length()<2.8 and delta_pos.normalized().dot(-eye.global_basis.z)>.78:
				target = 10+i
				tip = "[ E ]   휠 집기"
		if held:
			var goal = eye.global_position - eye.global_basis.z*1.35 + Vector3.DOWN*.29
			held.linear_velocity = ((goal-held.position)*12).limit_length(9)
			held.angular_velocity *= .85
			target = 6
			tip = "왼쪽 초록색 매입대로 이동   /   E 놓기   /   우클릭 던지기"
			if p.distance_to(depot)<2.3 and held.position.distance_to(depot)<3.6:
				target = 7
				tip = "[ E ]   매입대에 판매   + $35"
			elif held.position.distance_to(goal)>2.5:
				release(0)
		elif sold >= 2 and p.distance_to(Vector3(3.4,0,3))<2:
			target = 4
			tip = "[ E ]   압축기 가동    + $100"
	elif sold<2 and loose.size() and target == -1:
			tip = "바닥의 휠을 바라보고 E로 집으세요"
	elif state == "knock":
		tip = "트렁크 안에서 세 번의 노크가 들렸다.\n뒤 번호판 쪽으로 가서 확인하거나 조작대에서 압축하세요."
		if p.distance_to(Vector3(0,0,2.4))<1.55:
			target = 5
			tip = "[ E ]   트렁크 열기"
		elif p.distance_to(Vector3(3.4,0,3))<2:
			target = 4
			tip += "\n[ E ]   그대로 압축"
	elif state == "busy":
		tip = "…"
	else:
		tip = state+"\n근무 수입  $%d     /     R  다시 시작" % cash
	hud.text = "심야 폐차장     /     %s       $ %03d\n차량  %d / 3     ·     휠 판매  %d개  (최소 2개)" % [["18:40","21:15","00:03"][shift],cash,shift+1,sold]
	prompt.text = tip
	prompt.reset_size()
	prompt.position = (prompt.get_parent().get_viewport().get_visible_rect().size - prompt.size)*Vector2(.5,1) - Vector2(0,40)

func interact():
	var action := target
	target = -1
	if state == "work" and action in range(4):
		detach(action)
		sound(620,0.25)
	elif action >= 10:
		pickup(loose[action-10])
	elif action in [6,7]:
		release(2 if action == 7 else 0)
	elif action == 5 and state == "knock":
		sound(145,0.6)
		state = "트렁크에 내일 날짜의 근무일지가 있다.\n마지막 줄에 내 서명이 보인다."
	elif action == 4 and state in ["work","knock"]:
		var warn := shift == 2 and state == "work"
		state = "busy"
		if warn:
			for i in 3:
				sound(92,0.35)
				await get_tree().create_timer(0.48).timeout
			state = "knock"
			return
		for body in loose:
			body.queue_free()
		loose.clear()
		sound(55,2.0)
		var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tween.tween_property(press,"position:y",1.8,0.55)
		tween.tween_property(press,"position:y",0.44,0.85)
		tween.parallel().tween_property(car,"scale:y",0.15,0.85)
		tween.tween_callback(impact)
		tween.tween_property(press,"position:y",3.4,0.8)
		await tween.finished
		cash += 100
		if shift == 2:
			sound(92,0.5)
			state = "압축 완료. 이번에는 사무실 문 안쪽에서 노크가 들린다."
		else:
			shift += 1
			arrive()
var alloys := {}
func finish(m, color, road=false):
	if not alloys.has(color):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://metal.gdshader")
		mat.set_shader_parameter("tint",color)
		mat.set_shader_parameter("asphalt",road)
		alloys[color] = mat
	m.material_override = alloys[color]

func shell(parent, sections, color):
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last = []
	for row in sections:
		var ring = []
		for point in [[-1,0],[1,0],[1,0.7],[0.91,1],[-0.91,1],[-1,0.7]]:
			ring.append(Vector3(point[0]*row[1],lerpf(row[2],row[3],point[1]),row[0]))
		for j in 6:
			var k = (j+1)%6
			if last:
				for v in [last[j],ring[j],ring[k],last[j],ring[k],last[k]]:
					st.add_vertex(v)
			if row == sections.front() or row == sections.back():
				st.add_vertex(Vector3(0,(row[2]+row[3])/2,row[0]))
				st.add_vertex(ring[j])
				st.add_vertex(ring[k])
		last = ring
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	parent.add_child(m)
	finish(m,color)
	return m

func rod(parent,a,b,width,color):
	var piece = box(parent,(a+b)*.5,Vector3(width,width,a.distance_to(b)),color)
	piece.look_at(b,Vector3.RIGHT if abs((b-a).normalized().y)>.98 else Vector3.UP)
	return piece

func round_part(parent,pos,r,h,color,axle=false):
	var m := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.radial_segments = 32
	shape.rings = 1
	shape.top_radius = r
	shape.bottom_radius = r
	shape.height = h
	m.mesh = shape
	parent.add_child(m)
	m.position = pos
	if axle:
		m.rotation.z = PI/2
	finish(m,color)
	return m

func rim(wheel,s):
	for pair in [[.385,.28],[.364,.3],[.331,.306],[.269,.314],[.246,.32],[.209,.325],[.169,.33],[.088,.37]]:
		var chrome = pair[0] in [.246,.209,.088]
		round_part(wheel,Vector3.ZERO,pair[0],pair[1],Color("a5a7a1") if chrome else Color("191b1c"),true)
	for j in 10:
		var a = TAU*j/10
		var d := Vector3(0,sin(a),cos(a))
		box(wheel,Vector3(s*.17,0,0)+d*.15,Vector3(.02,.043,.132),Color("939797")).rotation.x = -a
		if j%2==0:
			round_part(wheel,Vector3(s*.19,0,0)+d*.056,.013,.024,ink,true)
	for j in 44:
		var a = TAU*j/44
		box(wheel,Vector3(0,sin(a),cos(a))*.38,Vector3(.264,.041,.019),Color("202124")).rotation.x = -a

func frame(parent,paint,model):
	var active = parent == car
	var back = [.69,1.13,.41][model]
	var high = [1.47,1.58,1.36][model]
	var chrome := Color("89908c")
	var rubber := Color("10151a")
	shell(parent,[[-2.27,.78,.46,.72],[-2.18,.93,.36,.83],[-1.9,1,.31,.91],[-1.22,1.01,.29,.96],[-.65,1,.28,.97],[.8,1,.28,1],[1.42,1.015,.3,1.025],[2.07,.99,.35,1.01],[2.24,.91,.4,.93]],paint)
	var glass = shell(parent,[[-1.26,.915,.925,.959],[-.53,.824,.94,high-.045],[-.31,.816,.95,high],[back,.814,.96,high],[back+.16,.82,.96,high-.044],[1.61,.91,.96,1.026]],Color("15212b"))
	glass.material_override = preload("res://glass.tres")
	shell(parent,[[-.57,.747,high-.057,high-.04],[-.28,.76,high-.025,high+.022],[back-.08,.76,high-.023,high+.023],[back+.2,.74,high-.058,high-.04]],paint)
	for s in [-1,1]:
		rod(parent,Vector3(.915*s,.96,-1.26),Vector3(.758*s,high-.015,-.51),.058,paint)
		rod(parent,Vector3(.76*s,high-.035,back+.14),Vector3(.897*s,1,1.56),.116,paint)
		rod(parent,Vector3(.91*s,.95,.18),Vector3(.79*s,high,.18),.075,rubber)
		rod(parent,Vector3(.923*s,.965,-1.23),Vector3(.92*s,1,1.55),.028,chrome)
		box(parent,Vector3(s*1.006,.521,0),Vector3(.026,.052,1.94),rubber)
		box(parent,Vector3(s*.977,.319,0),Vector3(.093,.084,1.97),rubber)
		for z in [.08,.91]:
			box(parent,Vector3(s*1.013,.86,z),Vector3(.042,.038,.174),chrome)
		for z in [-1.42,1.42]:
			round_part(parent,Vector3(s*1.007,.39,z),.426,.044,rubber,true)
			if not active:
				round_part(parent,Vector3(s*1.016,.39,z),.37,.22,rubber,true)
			else:
				round_part(parent,Vector3(s*1.045,.39,z),.184,.055,chrome,true)
				for j in 16:
					var a = PI*j/16
					var b = PI*(j+1)/16
					var center = Vector3(s*1.036,.39,z)
					rod(parent,center+Vector3(0,sin(a),cos(a))*.446,center+Vector3(0,sin(b),cos(b))*.446,.045,paint)
		for z in [s*2.246]:
			box(parent,Vector3(0,.465,z),Vector3(1.91,.146,.118),rubber)
			box(parent,Vector3(0,.527,z),Vector3(1.91,.022,.13),chrome)
		box(parent,Vector3(s*.624,.708,-2.258),Vector3(.39,.106,.038),Color("ead7a4"))
		box(parent,Vector3(s*.617,.776,2.243),Vector3(.556,.191,.037),rubber)
		box(parent,Vector3(s*.62,.786,2.267),Vector3(.511,.101,.024),Color("631819"),false,active)
		if not active:
			continue
		for z in [-.91,.19,.98]:
			rod(parent,Vector3(s*1.014,.35,z),Vector3(s*1.015,.906,z),.013,rubber)
		rod(parent,Vector3(.89*s,1,-.88),Vector3(1.09*s,1.065,-.88),.045,rubber)
		box(parent,Vector3(1.12*s,1.081,-.88),Vector3(.196,.107,.123),paint).rotation.y = s*.21
		box(parent,Vector3(1.12*s,1.081,-.814),Vector3(.17,.083,.01),chrome).rotation.y = s*.21
		for j in 8:
			box(parent,Vector3(s*(.41+j*.06),.79,2.29),Vector3(.045,.062,.01),Color("ec3015") if j<6 else gold,false,true)
		round_part(parent,Vector3(.68*s,.325,2.221),.052,.2,rubber).rotation.x = PI/2
	if active:
		for j in 5:
			box(parent,Vector3(0,.591+j*.035,-2.27),Vector3(.802,.024,.04),ink)
		box(parent,Vector3(0,.74,2.26),Vector3(.52,.18,.04),Color.WHEAT)
		sign3(parent,Vector3(0,.74,2.29),"OR  •  7"+str(model)+"B",.002,ink)
		box(parent,Vector3(0,.94,2.237),Vector3(1.78,.028,.08),chrome)
		rod(parent,Vector3(-.68,1,1.77),Vector3(-.71,1.73,1.9),.012,ink)

func sign3(parent,pos,caption,px,tint):
	var l := Label3D.new()
	l.text = caption
	l.font_size = 44
	l.pixel_size = px
	l.modulate = tint
	l.outline_size = 0
	parent.add_child(l)
	l.position = pos
	return l

func yard():
	var rng := RandomNumberGenerator.new()
	rng.seed = 83
	for side in [-1,1]:
		for z in [-7,-2,4,9]:
			for j in rng.randi_range(1,2):
				var wreck := Node3D.new()
				add_child(wreck)
				wreck.position = Vector3(side*10,2.32+j*1.26,z)
				wreck.rotation = Vector3(rng.randf_range(-.12,.12),rng.randf_range(-.45,.45)+rng.randi_range(0,1)*PI,.04)
				frame(wreck,[Color("a35432"),Color("657672"),Color("bab49f")][rng.randi_range(0,2)],j)
		for z in [-8,7]:
			var pole := Vector3(side*6,0,z)
			box(self,pole+Vector3.UP*3,Vector3(.17,6,.17),ink,true)
			box(self,pole+Vector3.UP*6,Vector3(1.7,.2,.28),ink)
			box(self,pole+Vector3.UP*5.86,Vector3(1.5,.09,.24),Color.LIGHT_CYAN,false,true)
			var bulb := OmniLight3D.new()
			add_child(bulb)
			bulb.position = pole+Vector3.UP*5.5
			bulb.light_color = Color("85d8ff")
			bulb.omni_range = 10
			bulb.light_energy = 3
		for z in [-2.6,2.6]:
			box(self,Vector3(side*1.8,2.45,z),Vector3(.44,1.46,.44),ink)
			box(self,Vector3(side*1.8,2.45,z),Vector3(.46,1.26,.28),Color.SLATE_GRAY)
			box(press,Vector3(side*.92,.66,z*.6),Vector3(.24,1.16,.24),Color.SILVER)
	for j in 21:
		box(press,Vector3(j*.14-1.4,0,2.71),Vector3(.08,.42,.025),gold).rotation.z = -.4
	add_child(preload("res://forest.gd").new())
	for side in [-1,1]:
		var task := OmniLight3D.new()
		add_child(task)
		task.position = Vector3(side*2.2,2.61,.32)
		task.omni_range = 3.7
		task.light_energy = 1.28
		task.light_color = Color("adcbe4")
		box(self,Vector3(side*1.61,3.52,0),Vector3(.065,.065,2.8),Color("c9eaff"),false,true)
	box(self,Vector3(0,1.82,-9),Vector3(11,3.64,4),Color("465b5b"),true)
	box(self,Vector3(0,3.75,-9),Vector3(11.5,.28,4.6),ink)

var loose := []
var held: RigidBody3D
var depot := Vector3(-3.7,0,3.3)
func detach(index):
	var wheel = tires[index]
	tires[index] = null
	var body := RigidBody3D.new()
	body.mass = 12
	body.continuous_cd = true
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.bounce = .26
	body.physics_material_override.friction = .92
	var shape := CylinderShape3D.new()
	shape.height = .32
	shape.radius = .39
	var hit := CollisionShape3D.new()
	hit.shape = shape
	hit.rotation.z = PI/2
	body.add_child(hit)
	var side = signf(wheel.position.x)
	body.position = wheel.global_position + Vector3(side*.38,.19,0)
	add_child(body)
	wheel.reparent(body,false)
	wheel.position = Vector3.ZERO
	loose.append(body)
	body.linear_velocity = Vector3(side*.55,.25,.45)
	body.angular_velocity = Vector3(1,0,-side*1.5)
	body.contact_monitor = true
	body.max_contacts_reported = 3
	body.body_entered.connect(func(_other):
		if body.linear_velocity.length()>1.2:
			sound(80,.16))

func pickup(body):
	held = body
	body.gravity_scale = 0
	body.add_collision_exception_with(player)
	body.sleeping = false

func release(kind):
	if not held:
		return
	held.gravity_scale = 1
	held.remove_collision_exception_with(player)
	if kind == 1:
		held.linear_velocity = -eye.global_basis.z*7
	elif kind == 2:
		loose.erase(held)
		held.queue_free()
		sold += 1
		cash += 35
		sound(880,.25)
	held = null

func wind():
	var audio := AudioStreamPlayer.new()
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	var n := 22050*8
	data.resize(n*2)
	var low := 0.0
	for i in n:
		low = lerpf(low,randf_range(-1,1),.034)
		var t := i/22050.0
		data.encode_s16(i*2,int(low*(2900+1200*sin(t*PI*.5))+300*sin(TAU*t*60)))
	wav.data = data
	wav.loop_end = n
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	audio.stream = wav
	add_child(audio)
	audio.play()

func impact():
	sound(75,.65)
	var sparks := CPUParticles3D.new()
	sparks.amount = 68
	sparks.lifetime = .56
	sparks.explosiveness = 1
	sparks.one_shot = true
	sparks.direction = Vector3.UP
	sparks.spread = 86
	sparks.initial_velocity_min = 2
	sparks.initial_velocity_max = 6
	sparks.gravity = Vector3.DOWN*13
	var mesh := BoxMesh.new()
	mesh.size = Vector3(.021,.062,.021)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffb33c")
	mesh.material = mat
	sparks.mesh = mesh
	add_child(sparks)
	sparks.position = Vector3(0,.25,2.35)
	sparks.finished.connect(sparks.queue_free)
	sparks.emitting = true
func workshop():
	var steel := Color("485356")
	var dark := Color("141c20")
	var red := Color("983c28")
	var teal := Color("28675d")
	var white := Color("f6ddad")
	for s in [-1,1]:
		for z in [-2.6,2.6]:
			var foot = Vector3(1.8*s,0,z)
			box(self,foot+Vector3.UP*.1,Vector3(.61,.2,.61),steel)
			box(self,foot+Vector3.UP*1.84,Vector3(.48,.09,.48),dark)
			for x in [-.14,.14]:
				box(self,foot+Vector3(x,2.49,.225),Vector3(.041,1.16,.05),steel)
				for h in [.25,.89,1.55,1.95,3.1]:
					round_part(self,foot+Vector3(x,h,.24),.026,.049,Color.GRAY).rotation.x=PI/2
			round_part(self,foot+Vector3(.256*s,2.06,0),.05,3.72,steel)
			rod(self,foot+Vector3(0,3.08,0),foot+Vector3(-s*.71,3.86,0),.186,steel)
		var hub = Vector3(s*6,5.9,-8)
		for k in 2:
			var prev = hub + Vector3.UP*k*.26
			for j in range(1,17):
				var t = j/16.0
				var pt = hub+Vector3(0,k*.26-sin(t*PI)*(.83+k*.48),15*t)
				rod(self,prev,pt,.028,dark)
				prev=pt
		for i in 4:
			var base = Vector3(s*(5.63+.47*(i%2)),0,-3.7+i*2.33)
			var h = 2+i%3
			box(self,base+Vector3.UP*.124*h,Vector3(.83,.248*h,.83),dark,true).hide()
			for j in h:
				var pos = base+Vector3(.04*sin(j*2),.125+j*.25,0)
				round_part(self,pos,.42,.235,Color("202327"))
				round_part(self,pos+Vector3.UP*.119,.265,.01,Color("090f11"))
				for y in [-.05,.05]:
					round_part(self,pos+Vector3.UP*y,.426,.025,dark)
		for i in 3:
			var p = Vector3(s*(4.66+.74*(i%2)),.46,5.31+i*.49)
			round_part(self,p,.32,.92,red if i!=1 else steel)
			box(self,p,Vector3(.55,.92,.55),dark,true).hide()
			for y in [-.44,-.2,.2,.44]:
				round_part(self,p+Vector3.UP*y,.337,.031,dark)
			round_part(self,p,.324,.22,Color("b5aa88"))
		for i in 3:
			box(self,Vector3(s*4.71,1.6+i*.56,-6.92),Vector3(1.15,.075,.16),dark)
		for i in 5:
			var p = Vector3(s*(3.43+i*.54),0,-5.51)
			for j in (2+i%3):
				box(self,p+Vector3.UP*(.079+j*.16),Vector3(.503,.137,1.35),Color("71543f")).rotation.y=sin(i+j)*.095
	box(self,Vector3(0,3.72,3),Vector3(4.31,.12,.27),dark)
	for i in 12:
		box(self,Vector3(i*.34-1.88,3.71,0),Vector3(.04,.065,5.83),steel)
	for i in 3:
		box(self,Vector3(0,3.94+i*.082,3.029),Vector3(3.57,.028,.043),dark)
	sign3(self,Vector3(0,3.56,2.754),"D A N G E R     /     KEEP    CLEAR",.0039,white)
	for s in [-1,1]:
		box(self,Vector3(s*.95,3.82,3.15),Vector3(1.35,.052,.042),white,false,true)
		box(self,Vector3(s*1.8,1.32,2.831),Vector3(.28,.28,.02),dark)
		sign3(self,Vector3(s*1.8,1.32,2.849),"07",.0046,white)
	# Weigh station and hydraulic controls
	for i in 9:
		box(self,depot+Vector3(i*.226-.905,1.056,0),Vector3(.056,.06,1.16),steel)
	for x in [-.91,.91]:
		box(self,depot+Vector3(x,.52,0),Vector3(.09,1.03,1.28),dark)
	box(self,depot+Vector3(0,.56,.613),Vector3(1.52,.4,.044),dark)
	sign3(self,depot+Vector3(0,.56,.648),"$   B U Y B A C K",.0047,Color.AQUAMARINE)
	box(self,depot+Vector3(0,1.39,-.51),Vector3(.083,.78,.09),steel)
	box(self,depot+Vector3(0,1.68,-.51),Vector3(.85,.31,.11),teal)
	box(self,depot+Vector3(0,1.68,-.45),Vector3(.74,.21,.02),dark)
	sign3(self,depot+Vector3(0,1.68,-.42),"$ 35   /   EA",.003,Color.AQUAMARINE)
	var c = Vector3(3.4,0,3)
	box(self,c+Vector3.UP*.12,Vector3(.88,.24,.76),dark)
	box(self,c+Vector3.UP*.46,Vector3(.52,.76,.51),steel,true)
	box(self,c+Vector3.UP*1.09,Vector3(.82,.64,.72),gold,true)
	box(self,c+Vector3(0,1.1,.365),Vector3(.71,.5,.027),dark)
	sign3(self,c+Vector3(0,1.26,.387),"H Y D R A U L I C",.00156,white)
	for i in 5:
		box(self,c+Vector3(-.178,.956+i*.044,.39),Vector3(.172,.018,.015),steel)
	for r in [.14,.11,.082]:
		var button = round_part(self,c+Vector3(.135,1.05,.51-r),r,.077,gold if r>.12 else dark if r>.09 else Color("da2717"))
		button.rotation.x=PI/2
	box(self,c+Vector3(0,1.418,0),Vector3(.86,.039,.745),steel)
	round_part(self,c+Vector3.UP*1.51,.084,.16,red)
	box(self,c+Vector3.UP*1.556,Vector3(.105,.023,.154),Color.ORANGE,false,true)
	# Office facade
	box(self,Vector3(0,2.77,-6.47),Vector3(11.4,.116,1.45),steel).rotation.x=.11
	for x in [-5,-2.6,2.6,5]:
		box(self,Vector3(x,1.35,-5.92),Vector3(.09,2.7,.09),dark,true)
	for i in range(-4,5):
		if i == 0:
			continue
		box(self,Vector3(i,2,-6.97),Vector3(.85,.96,.052),Color("754623") if i%3 else dark,false,i%3!=0)
		box(self,Vector3(i,2,-6.92),Vector3(.04,1,.055),dark)
		for j in 4:
			box(self,Vector3(i,1.7+j*.2,-6.922),Vector3(.9,.04,.043),dark)
	box(self,Vector3(0,1.23,-6.94),Vector3(1.07,2.46,.12),dark)
	box(self,Vector3(0,1.23,-6.861),Vector3(.94,2.31,.059),teal)
	box(self,Vector3(0,1.75,-6.821),Vector3(.63,.73,.03),white,false,true)
	sign3(self,Vector3(0,3.24,-6.94),"M I D N I G H T     •     S A L V A G E",.0135,white)

func overlay(layer):
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("10191ee1")
	plate.border_color = Color("db994e")
	plate.border_width_left = 3
	plate.content_margin_left = 19
	plate.content_margin_right = 19
	plate.content_margin_top = 12
	plate.content_margin_bottom = 12
	for l in [hud,prompt]:
		l.add_theme_stylebox_override("normal",plate)
		l.add_theme_constant_override("outline_size",0)
		l.add_theme_font_size_override("font_size",17)
	hud.position = Vector2(26,26)
	hud.modulate = Color("ffe1a9")
	hud.add_theme_constant_override("line_spacing",6)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prompt.offset_bottom = -42
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var dot := ColorRect.new()
	layer.add_child(dot)
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dot.position -= Vector2(2,2)
	dot.size = Vector2(4,4)
	dot.color = Color.WHITE
	dot.name = "Aim"
