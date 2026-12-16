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

func box(parent, pos, size, color, solid=false, glow=false):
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
		var body := StaticBody3D.new()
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
	world.fog_density = 0.043
	add_child(sun)
	sun.rotation_degrees = Vector3(-32,-42,0)
	sun.shadow_enabled = true
	box(self,Vector3(0,-0.2,0),Vector3(30,0.4,24),Color("514b45"),true)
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
	press = box(self,Vector3(0,3.4,0),Vector3(3,0.4,5.4),ink)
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
	player.position = Vector3(0,0.05,7)
	var hit := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.8
	hit.shape = shape
	player.add_child(hit)
	hit.position.y = 0.9
	player.add_child(eye)
	eye.position.y = 1.6
	eye.rotation.x = -0.14
	eye.add_child(light)
	light.spot_range = 16
	light.spot_angle = 25
	light.light_energy = 6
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
	box(car,Vector3(0,0.68,0),Vector3(2,0.72,4.5),paint)
	box(car,Vector3(0,1.24,0),Vector3(1.82,0.56,2.42),Color("14252c"))
	box(car,Vector3(0,1.55,0),Vector3(1.9,0.1,2.5),paint)
	for s in [-1,1]:
		box(car,Vector3(s*0.7,0.83,2.26),Vector3(0.48,0.16,0.05),Color("c62110"),false,true)
		box(car,Vector3(0,0.45,s*2.27),Vector3(2.08,0.15,0.14),ink)
		for z in [-1.17,0,1.17]:
			box(car,Vector3(s*0.91,1.27,z),Vector3(0.07,0.55,0.1),paint)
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
	var sky = [Color("ea9463"),Color("815e71"),Color("172337")][shift]
	world.background_color = sky
	world.fog_light_color = sky
	world.ambient_light_energy = [0.65,0.42,0.2][shift]
	sun.light_energy = [1.1,0.5,0.08][shift]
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
	var tip := "차 옆에서 바퀴를 바라보세요   •   E 분해 및 판매"
	if sold >= 2:
		tip = "오른쪽 노란 조작대로 이동   /   남은 바퀴도 판매 가능"
	var p := player.position
	if state == "work":
		for i in tires.size():
			var wheel = tires[i]
			var offset: Vector3 = wheel.global_position-eye.global_position
			if wheel.visible and p.x*wheel.position.x > 1.15 and offset.length()<2.6 and offset.normalized().dot(-eye.global_basis.z)>0.83:
				target = i
				tip = "[ E ]   휠 분리 후 판매    + $35"
		if sold >= 2 and p.distance_to(Vector3(3.4,0,3))<2:
			target = 4
			tip = "[ E ]   압축기 가동    + $100"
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
		tires[action].hide()
		sold += 1
		cash += 35
		sound(620,0.25)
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
		sound(55,2.0)
		var tween := create_tween()
		tween.tween_property(press,"position:y",1.8,0.55)
		tween.tween_property(press,"position:y",0.44,0.85)
		tween.parallel().tween_property(car,"scale:y",0.15,0.85)
		tween.tween_property(press,"position:y",3.4,0.8)
		await tween.finished
		cash += 100
		if shift == 2:
			sound(92,0.5)
			state = "압축 완료. 이번에는 사무실 문 안쪽에서 노크가 들린다."
		else:
			shift += 1
			arrive()
