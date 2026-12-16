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
var gold := Color("eb972e")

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
	add_child(sun)
	sun.rotation_degrees = Vector3(-32,-42,0)
	sun.shadow_enabled = true
	finish(box(self,Vector3(0,-0.2,0),Vector3(30,0.4,24),Color("514b45"),true),Color("554f4b"),true)
	wind()
	box(self,depot+Vector3.UP*.48,Vector3(2,.96,1.2),Color("216359"),true)
	box(self,depot+Vector3.UP,Vector3(2.1,.08,1.3),ink)
	sign3(self,depot+Vector3.UP*1.42,"$   BUYBACK   $",.005,Color.AQUAMARINE).billboard = BaseMaterial3D.BILLBOARD_ENABLED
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
	box(self,Vector3(0,3.97,3.02),Vector3(3,0.1,0.05),Color("ffe3ab"),false,true)
	press = box(self,Vector3(0,3.4,0),Vector3(3,0.4,5.4),ink,true,false,true)
	yard()
	var lamp := OmniLight3D.new()
	add_child(lamp)
	lamp.position = Vector3(0,3,2.9)
	lamp.light_color = Color("ffc589")
	lamp.omni_range = 7
	lamp.light_energy = 3
	box(self,Vector3(3.4,0.65,3),Vector3(0.8,1.3,0.7),gold,true)
	box(self,Vector3(3.4,1.15,3.37),Vector3(0.5,0.17,0.07),Color.RED,false,true)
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
	eye.rotation.x = -0.14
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
	hud.position = Vector2(32,26)
	hud.modulate = Color("ffd390")
	prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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
			for r in [0.39,0.22,0.08]:
				var part := MeshInstance3D.new()
				var cyl := CylinderMesh.new()
				cyl.top_radius = r
				cyl.bottom_radius = r
				cyl.height = 0.36-r*0.2
				part.mesh = cyl
				part.rotation.z = PI/2
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color("b6afa1") if r == 0.22 else Color("101113")
				part.material_override = mat
				wheel.add_child(part)
			for j in 6:
				var a = TAU*j/6
				box(wheel,Vector3(s*.162,.147*sin(a),.147*cos(a)),Vector3(.025,.06,.06),ink)
	var sky = [Color("ea9463"),Color("815e71"),Color("172337")][shift]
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
	hud.text = "심야 폐차장    /    %s      %d · 3      $%d\n휠  %d / 4    ·    2개 이상 판매 후 압축" % [["18:40","21:15","00:03"][shift],shift+1,cash,sold]
	prompt.text = "\n\n\n·\n\n\n"+tip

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

func frame(parent,paint,model):
	var back = [0.83,1.48,0.55][model]
	var high = [1.55,1.72,1.38][model]
	shell(parent,[[-2.24,.86,.4,.81],[-1.98,1,.32,.96],[-.65,1,.32,1.04],[1.83,1,.32,1.02],[2.24,.94,.4,.96]],paint)
	shell(parent,[[-1.28,.93,.94,1.02],[-.56,.84,.94,high],[back,.84,.94,high],[1.62,.93,.94,1.02]],Color("233846"))
	finish(box(parent,Vector3(0,high, (back-.56)/2),Vector3(1.56,.065,back+.6),paint),paint)
	for s in [-1,1]:
		box(parent,Vector3(s*.87,(high+1)/2,.18),Vector3(.08,high-1,.1),paint)
		box(parent,Vector3(s*1.01,1.06,-.83),Vector3(.33,.13,.19),ink)
		box(parent,Vector3(s*1.005,.56,0),Vector3(.04,.07,3.92),ink)
		for z in [.08,1.02]:
			box(parent,Vector3(s*1.01,.92,z),Vector3(.045,.055,.21),Color.SILVER)
		box(parent,Vector3(0,.44,s*2.25),Vector3(2,.18,.15),ink)
		box(parent,Vector3(0,.5,s*2.33),Vector3(1.91,.033,.02),Color.SILVER)
		box(parent,Vector3(s*.68,.73,-2.25),Vector3(.4,.15,.04),Color.BISQUE)
		for j in 4:
			box(parent,Vector3(s*(.5+j*.118),.79,2.25),Vector3(.104,.15,.04),Color("bf2009") if j<3 else gold,false,true)
	for j in 4:
		box(parent,Vector3(0,.62+j*.056,-2.26),Vector3(.86,.035,.05),ink)
	box(parent,Vector3(0,.74,2.26),Vector3(.52,.18,.04),Color.WHEAT)
	sign3(parent,Vector3(0,.74,2.29),"OR  •  7"+str(model)+"B",.002,ink)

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
			for j in 2:
				var wreck := Node3D.new()
				add_child(wreck)
				wreck.position = Vector3(side*10,2.32+j*1.26,z)
				wreck.rotation = Vector3(rng.randf_range(-.12,.12),1.57+rng.randf_range(-.24,.24),.04)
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
	sign3(self,Vector3(0,4.14,3.04),"M I D N I G H T    /    SALVAGE     •     07",.0034,ink)
	for i in 80:
		var a = rng.randf_range(0,TAU)
		var pos = Vector3(sin(a),0,cos(a))*rng.randf_range(18,32)
		var tree := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0
		cone.bottom_radius = rng.randf_range(1,3)
		cone.height = rng.randf_range(5,13)
		cone.radial_segments = 6
		tree.mesh = cone
		add_child(tree)
		tree.position = pos + Vector3.UP*cone.height*.5
		finish(tree,Color("101e21"))
		for tier in [1,2]:
			var top = tree.duplicate()
			add_child(top)
			top.scale = Vector3.ONE*(1.0-tier*.19)
			top.position.y += cone.height*tier*.18
	box(self,Vector3(0,1.82,-9),Vector3(11,3.64,4),Color("465b5b"),true)
	box(self,Vector3(0,3.75,-9),Vector3(11.5,.28,4.6),ink)
	for i in 9:
		box(self,Vector3(i-4,2,-6.98),Vector3(.89,1,.03),Color("ffba69"),false,true)
	sign3(self,Vector3(0,3.1,-6.94),"O F F I C E    •    24 H",.012,Color.WHEAT)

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
