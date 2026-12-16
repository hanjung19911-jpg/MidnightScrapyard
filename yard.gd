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

var fright := preload("res://fright.gd").new()

func _ready():
	journal.sync()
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
	var blocker = box(self,Vector3(0,0.75,0),Vector3(2.25,1.5,4.6),ink,true)
	blocker.hide()
	chassis_shape = blocker.get_child(0).get_child(0).shape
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
	setup_menu(layer,font)
	add_child(fright)
	fright.setup(self,font)
	arrive()

func arrive():
	for item in car.get_children():
		item.free()
	tires.clear()
	sold = 0
	car.scale = Vector3.ONE
	var id = first+shift
	spec = FLEET[id]
	found = false
	note_time = 0
	target = -1
	var paint = Color(spec[1])
	frame(car,paint,shift)
	equipment(id,paint)
	length_factor = {3:.81,6:.95,8:1.095,11:1.065,14:1.06,19:1.055}.get(id,1.0)
	chassis_shape.size.z = 4.6*length_factor
	for piece in car.get_children():
		piece.position.z *= length_factor
		piece.transform.basis = piece.transform.basis.scaled(Vector3(1,1,length_factor))
	build_module(id)
	price_sign.text = "$ %d   /   EA" % spec[4]
	for s in [-1,1]:
		for z in [-1.42,1.42]:
			var wheel := Node3D.new()
			car.add_child(wheel)
			wheel.position = Vector3(s*1.02,0.39,z*length_factor)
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
	if fright.key(e):
		return
	if e is InputEventKey and e.pressed and not e.echo and browse(e.physical_keycode):
		return
	if menu.visible:
		return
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
			KEY_R:
				if not journal.dirty or journal.sync():
					get_tree().reload_current_scene()
			KEY_F6: journal.sync()
			KEY_E: interact()

func _physics_process(_delta):
	if fright.mode >= 0:
		fright.tick(_delta)
		return
	if menu.visible:
		return
	note_time -= _delta
	var move := Vector3(Input.get_axis("ui_left","ui_right"),0,Input.get_axis("ui_up","ui_down"))
	move.x += int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
	move.z += int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
	player.velocity = player.basis*move.normalized()*4 + Vector3.DOWN
	player.move_and_slide()
	target = -1
	var tip := "차 옆에서 휠 분리  ·  앞쪽에서 특수 부품 분리  /  F 손전등"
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
		if module and p.distance_to(Vector3(0,0,-2.55))<1.6:
			target = 8
			tip = "[ E ]   %s 분리   $%d" % [spec[5],spec[6]]
		if relic.visible and p.distance_to(Vector3(0,0,2.5))<1.6:
			target = 9
			tip = "[ E ]   뒷면에 나타난 상자 조사"
		elif relic.visible and target == -1:
			tip = "차량 뒤에 작은 상자가 나타났다."
		for i in loose.size():
			var delta_pos = loose[i].position-eye.global_position
			if delta_pos.length()<2.8 and delta_pos.normalized().dot(-eye.global_basis.z)>.78:
				target = 10+i
				tip = "[ E ]   %s 집기" % loose[i].get_meta("title","휠")
		if held:
			var goal = eye.global_position - eye.global_basis.z*1.35 + Vector3.DOWN*.29
			held.linear_velocity = ((goal-held.position)*12).limit_length(9)
			held.angular_velocity *= .85
			target = 6
			tip = "왼쪽 초록색 매입대로 이동   /   E 놓기   /   우클릭 던지기"
			if p.distance_to(depot)<2.3 and held.position.distance_to(depot)<3.6:
				target = 7
				tip = "[ E ]   %s 판매   + $%d" % [held.get_meta("title","휠"),held.get_meta("value",spec[4])]
			elif held.position.distance_to(goal)>2.5:
				release(0)
		elif sold >= 2 and p.distance_to(Vector3(3.4,0,3))<2:
			target = 4
			tip = "[ E ]   압축기 가동    + $100"
		elif loose.size() and target == -1 and not relic.visible:
			tip = "바닥의 부품을 바라보고 E로 집으세요"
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
		tip = state+"\n근무 수입  $%d    /    N 다음 근무    ·    Tab 차량 선택    ·    R 근무 재시작" % cash
	hud.text = "%02d일차   /   %s    $ %03d    ·    Tab 차량 선택    H 심야 기록\n%s     %d / 3     ·     부품 판매 %d개 (최소 2개)" % [int(first/3)+1,["18:40","21:15","00:03"][shift],cash,spec[0],shift+1,sold]
	hud.text += "\n수집  %d / %d" % [collection.size(),FLEET.size()]
	if journal.status:
		hud.text += "\n" + journal.status
	prompt.text = note if note_time > 0 and state == "work" else tip
	prompt.reset_size()
	prompt.position = (prompt.get_parent().get_viewport().get_visible_rect().size - prompt.size)*Vector2(.5,1) - Vector2(0,40)

func interact():
	var action := target
	target = -1
	if state == "work" and action in range(4):
		detach(action)
		sound(620,0.25)
	elif action == 8 and module:
		salvage_module()
	elif action == 9 and relic.visible:
		discover()
	elif action >= 10:
		pickup(loose[action-10])
	elif action in [6,7]:
		release(2 if action == 7 else 0)
	elif action == 5 and state == "knock":
		journal.record(first+shift)
		relic.hide()
		sound(145,0.6)
		state = "%s 발견\n%s" % [spec[7],spec[8]] if first else "트렁크에 내일 날짜의 근무일지가 있다.\n마지막 줄에 내 서명이 보인다."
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
	var back = spec[3] if active else [.69,1.13,.41][model]
	var end = .48 if active and first+shift in [5,19] else 1.61
	var high = spec[2] if active else [1.47,1.58,1.36][model]
	var chrome := Color("89908c")
	var rubber := Color("10151a")
	shell(parent,[[-2.27,.78,.46,.72],[-2.18,.93,.36,.83],[-1.9,1,.31,.91],[-1.22,1.01,.29,.96],[-.65,1,.28,.97],[.8,1,.28,1],[1.42,1.015,.3,1.025],[2.07,.99,.35,1.01],[2.24,.91,.4,.93]],paint)
	var glass = shell(parent,[[-1.26,.915,.925,.959],[-.53,.824,.94,high-.045],[-.31,.816,.95,high],[back,.814,.96,high],[back+.16,.82,.96,high-.044],[end,.91,.96,1.026]],Color("15212b"))
	glass.material_override = preload("res://glass.tres")
	shell(parent,[[-.57,.747,high-.057,high-.04],[-.28,.76,high-.025,high+.022],[back-.08,.76,high-.023,high+.023],[back+.2,.74,high-.058,high-.04]],paint)
	for s in [-1,1]:
		rod(parent,Vector3(.915*s,.96,-1.26),Vector3(.758*s,high-.015,-.51),.058,paint)
		rod(parent,Vector3(.76*s,high-.035,back+.14),Vector3(.897*s,1,end-.05),.116,paint)
		rod(parent,Vector3(.91*s,.95,.18),Vector3(.79*s,high,.18),.075,rubber)
		rod(parent,Vector3(.923*s,.965,-1.23),Vector3(.92*s,1,end-.06),.028,chrome)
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
		for z in ([-.91,.19] if end<1 else [-.91,.19,.98]):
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
		cash += held.get_meta("value",spec[4])
		sound(880,.25)
	held = null
	if kind == 2 and sold == 1 and shift == 2:
		fright.start(int(first/3)%6)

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
	price_sign = sign3(self,depot+Vector3(0,1.68,-.42),"$ 35   /   EA",.003,Color.AQUAMARINE)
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
func equipment(id,paint):
	var h = spec[2]
	var ivory := Color("e3dac0")
	var red := Color("be3125")
	var chrome := Color("939d9f")
	var blue := Color("1463b9")
	var dark := Color("11171d")
	if id in [5,19]:
		box(car,Vector3(0,1.01,1.34),Vector3(1.75,.06,1.61),dark)
		for s in [-1,1]:
			box(car,Vector3(s*.913,1.13,1.35),Vector3(.13,.33,1.69),paint)
		box(car,Vector3(0,1.12,2.15),Vector3(1.83,.27,.11),paint)
	if id in [10,11,13,14,19,22]:
		var height = 2.21 if id in [10,14,19] else 1.93
		var start = .51 if id==19 else -.04
		box(car,Vector3(0,(height+1)/2,(start+2.22)/2),Vector3(1.93,height-1,2.22-start),paint)
		box(car,Vector3(0,height,1.12),Vector3(1.99,.067,2.25),chrome)
		for s in [-1,1]:
			box(car,Vector3(s*.48,1.49,2.23),Vector3(.91,.88,.042),dark if id in [11,22] else paint)
			box(car,Vector3(s*.11,1.42,2.27),Vector3(.046,.29,.038),chrome)
			if id in [11,14,22]:
				box(car,Vector3(s*.97,1.49,1.09),Vector3(.03,.58,1.86),dark)
				for j in 9:
					box(car,Vector3(s*.99,1.49,.28+j*.2),Vector3(.022,.53,.029),ivory if id==11 else chrome)
		if id==10:
			for size in [Vector3(.49,.13,.06),Vector3(.13,.49,.06)]:
				box(car,Vector3(.49,1.59,2.28),size,red)
		if id==14:
			box(car,Vector3(0,2.32,.86),Vector3(1.24,.21,.78),ivory)
		if id==19:
			for j in 5:
				box(car,Vector3(0,1.91+j*.052,.47),Vector3(1.4,.027,.09),dark)
		if id==22:
			sign3(car,Vector3(0,1.63,2.31),"X I I",.008,ivory)
	if id in [1,4,16,18]:
		for s in [-1,1]:
			box(car,Vector3(s*.61,h+.064,.34),Vector3(.052,.08,1.63),chrome)
		for z in [-.26,.94]:
			box(car,Vector3(0,h+.11,z),Vector3(1.43,.055,.071),dark)
	if id in [4,5,18]:
		for s in [-1,1]:
			box(car,Vector3(s*1.08,.31,0),Vector3(.18,.08,1.83),chrome)
			rod(car,Vector3(s*.72,.32,-2.38),Vector3(s*.72,1.01,-2.38),.063,dark)
		box(car,Vector3(0,.88,-2.38),Vector3(1.78,.08,.09),dark)
	if id==4:
		for r in [.39,.216]:
			round_part(car,Vector3(0,1.18,2.31),r,.23 if r>.3 else .26,dark if r>.3 else chrome).rotation.x=PI/2
	if id in [2,6,20]:
		for s in [-1,1]:
			box(car,Vector3(s*.6,1.134,1.97),Vector3(.04,.28,.13),dark)
		box(car,Vector3(0,1.27,1.98),Vector3(2.05,.055,.24),dark if id==6 else paint).rotation.x=.13
	if id in [6,20]:
		for s in [-1,1]:
			box(car,Vector3(s*.21,.932,-1.72),Vector3(.19,.024,.97),ivory).rotation.x=-.091
			box(car,Vector3(s*.21,h+.026,.02),Vector3(.19,.022,.69),ivory)
	if id in [7,8]:
		for j in 15:
			box(car,Vector3((j-7)*.052,.69,-2.304),Vector3(.028,.31,.042),chrome)
		round_part(car,Vector3(0,.929,-2.1),.045,.19,chrome)
		for s in [-1,1]:
			box(car,Vector3(s*1.02,.74,0),Vector3(.03,.033,4),ivory)
			if id==7:
				for z in [-1.42,1.42]:
					round_part(car,Vector3(s*1.038,.403,z),.471,.061,ivory,true)
	if id in [9,10,18,21]:
		var y = 2.325 if id==10 else h+.17
		box(car,Vector3(0,y-.08,.09),Vector3(1.37,.082,.28),dark)
		for s in [-1,1]:
			box(car,Vector3(s*.365,y,.09),Vector3(.62,.116,.26),gold if id==18 else red if s<0 else blue,false,true)
	if id in [9,10,12,13,14,16,18,20,22]:
		for s in [-1,1]:
			var stripe = {9:ivory,10:red,12:dark,13:gold,14:Color("806237"),16:Color("756451"),18:ivory,20:ivory,22:gold}[id]
			box(car,Vector3(s*1.02,.76,0),Vector3(.028,.27,1.91),stripe)
			if id==12:
				for j in 12:
					box(car,Vector3(s*1.04,.698+.128*(j%2),-.88+j*.16),Vector3(.023,.122,.152),ivory)
			if id in [9,20]:
				sign3(car,Vector3(s*1.045,.76,0),"POLICE" if id==9 else "27",.005,dark).rotation.y=s*PI/2
	if id in [3,12,13]:
		box(car,Vector3(0,h+.116,.1),Vector3(.78,.204,.28),gold if id==12 else ivory)
		sign3(car,Vector3(0,h+.116,.25),{3:"CITY",12:"TAXI",13:"EXPRESS"}[id],.0038,dark)
	if id==15:
		var fumes := CPUParticles3D.new()
		fumes.amount = 17
		fumes.lifetime = 2
		fumes.direction = Vector3.UP
		fumes.gravity = Vector3(.1,.47,0)
		fumes.initial_velocity_min = .32
		fumes.initial_velocity_max = .67
		fumes.spread = 18
		var puff := SphereMesh.new()
		puff.radial_segments = 8
		puff.rings = 4
		var soot := StandardMaterial3D.new()
		soot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		soot.albedo_color = Color(.08,.079,.07,.22)
		puff.material = soot
		fumes.mesh = puff
		fumes.scale_amount_min = .26
		fumes.scale_amount_max = .56
		fumes.preprocess = 2
		car.add_child(fumes)
		fumes.position = Vector3(0,1,-1.65)
		for j in 7:
			box(car,Vector3((j-3)*.22,1.218,-.84),Vector3(.046,.66,.06),dark).rotation.x=.95
	if id==16:
		for j in 5:
			box(car,Vector3(0,.6+j*.072,2.273),Vector3(1.78,.026,.013),Color("564939"))
	if id==17:
		for j in 6:
			box(car,Vector3((j-3)*.23,.99,-1.69),Vector3(.228,.106,.94),paint).rotation.x=.73*sin(j*2.)
	if id==21:
		round_part(car,Vector3(0,2.08,.97),.04,.58,chrome)
		round_part(car,Vector3(0,2.4,.97),.47,.098,ivory).rotation.x=.84
	if id==23:
		for j in 4:
			box(car,Vector3(0,1.042+j*.069,1.61-j*.134),Vector3(1.69,.028,.06),Color("18b6b9"),false,true)
		box(car,Vector3(0,.74,2.31),Vector3(.58,.21,.04),dark)
		sign3(car,Vector3(0,.74,2.34),"00 : 00",.003,Color.CYAN)
	for s in [-1,1]:
		if id in [10,13,19]:
			var label = {10:"EMS  04",13:"PARCEL   /   24",19:"−18 °C"}[id]
			sign3(car,Vector3(s*.983,1.48,1.25),label,.0055,red if id==10 else ivory if id==13 else blue).rotation.y = s*PI/2
			if id==10:
				for size in [Vector3(.032,.4,.126),Vector3(.032,.126,.4)]:
					box(car,Vector3(s*.984,1.51,.42),size,red)
			if id==19:
				for j in 7:
					box(car,Vector3(s*.979,1.937,.65+j*.217),Vector3(.03,.25,.083),blue)
		if id==8:
			for z in [-.45,.75]:
				rod(car,Vector3(s*.91,.97,z),Vector3(s*.8,1.51,z),.072,chrome)
		if id==15:
			for j in 7:
				var ember = Color("ac4312") if j%3==0 else dark
				box(car,Vector3(s*1.028,.57+j*.038,-.5+j*.163),Vector3(.032,.24,.075),ember,false,j%3==0).rotation.x=.73
		if id==16:
			for j in 19:
				var height = .1+abs(sin(j*1.75))*.26
				box(car,Vector3(s*1.047,.85-height*.5,j*.098-.89),Vector3(.024,height,.098),Color("897351"))
		if id==17:
			for j in 6:
				box(car,Vector3(s*1.044,.59+j*.04,-.57),Vector3(.046,.035,.54),chrome).rotation.x=.12+j*.041
			rod(car,Vector3(s*.88,1.035,-.7),Vector3(s*.77,1.3,-.4),.026,ivory)
		if id==23:
			sign3(car,Vector3(s*1.037,.715,0),"0 0   /   0 0",.005,Color.CYAN).rotation.y=s*PI/2

const FLEET = preload("res://fleet.gd").CARS
var first := 0
var chassis_shape: BoxShape3D
var length_factor := 1.0
var spec: Array
var module: Node3D
var relic: Node3D
var found := false
var journal := preload("res://collection_store.gd").new()
var collection := journal.items
var note := ""
var note_time := 0.0
var menu := Label.new()
var cursor := 0
var preview_eye := Camera3D.new()
var price_sign: Label3D

func build_module(id):
	module = Node3D.new()
	car.add_child(module)
	module.position = Vector3(0,.735,-2.39*length_factor)
	var alloy := Color("73817f")
	var copper := Color("b06634")
	box(module,Vector3.ZERO,Vector3(.65,.33,.22),ink)
	var kind = id%6
	for j in range(1+id/6):
		box(module,Vector3(-.246+.155*j,.188,0),Vector3(.058,.056,.085),copper)
	match kind:
		0,1:
			round_part(module,Vector3(0,0,-.13),.161,.09,alloy).rotation.x=PI/2
			for j in 4:
				box(module,Vector3(0,0,-.19),Vector3(.27,.037,.033),ink if kind==1 else copper).rotation.z=PI*j/4
		2,3:
			for j in 3:
				round_part(module,Vector3(-.19+j*.19,0,-.125),.084,.14,copper if kind==2 else alloy).rotation.x=PI/2
		4:
			for j in 2:
				box(module,Vector3(-.15+j*.3,0,-.133),Vector3(.228,.16,.049),gold,false,true)
		5:
			for j in 9:
				box(module,Vector3(-.24+j*.06,0,-.135),Vector3(.032,.258,.056),alloy)
	relic = Node3D.new()
	car.add_child(relic)
	relic.position = Vector3(0,1.19,2.36*length_factor)
	box(relic,Vector3.ZERO,Vector3(.36,.21,.18),Color("996a38"))
	box(relic,Vector3.UP*.091,Vector3(.38,.04,.19),gold,false,true)
	box(relic,Vector3(0,0,.096),Vector3(.05,.08,.025),ink)
	relic.hide()

func salvage_module():
	var part := RigidBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(.67,.4,.35)
	col.shape = shape
	part.add_child(col)
	part.mass = 5
	part.position = Vector3(0,1,-2.76*length_factor)
	part.set_meta("value",spec[6])
	part.set_meta("title",spec[5])
	add_child(part)
	module.reparent(part,false)
	module.position = Vector3.ZERO
	module = null
	loose.append(part)
	pickup(part)
	relic.show()
	sound(460,.2)

func discover():
	found = true
	journal.record(first+shift)
	relic.hide()
	note = "발견  ·  %s\n%s" % [spec[7],spec[8]]
	note_time = 5
	var id = first+shift
	var effect := create_tween()
	for i in range(2+id%3):
		effect.tween_callback(sound.bind(52+id*7,.31))
		effect.tween_property(eye,"fov",68.0-id%5,.12)
		effect.tween_property(eye,"fov",75.0,.22)
		effect.tween_interval(.1)
	if id%3==0:
		effect.parallel().tween_property(world,"fog_density",.17,.58)
		effect.tween_property(world,"fog_density",.023,1.2)
	elif id%3==1:
		effect.parallel().tween_property(world,"tonemap_exposure",.18,.12)
		effect.tween_property(world,"tonemap_exposure",[.91,1.05,1.18][shift],.71)
	else:
		effect.parallel().tween_property(eye,"rotation:z",.058,.35)
		effect.tween_property(eye,"rotation:z",0.0,.7)

func setup_menu(layer,font):
	add_child(preview_eye)
	preview_eye.position = Vector3(4.28,1.53,1.05)
	preview_eye.look_at(Vector3(0,.92,0))
	layer.add_child(menu)
	menu.add_theme_font_override("font",font)
	menu.add_theme_font_size_override("font_size",19)
	menu.add_theme_stylebox_override("normal",hud.get_theme_stylebox("normal"))
	menu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.hide()

func choose(id):
	cursor = posmod(id,FLEET.size())
	first = cursor - cursor%3
	shift = cursor%3
	arrive()
	menu.show()
	preview_eye.current = true
	hud.hide()
	prompt.hide()
	hud.get_parent().get_node("Aim").hide()
	menu.text = "◀    %02d / 24    %s     ·     %d일차     ·     휠 $%d    /    %s $%d    ▶\n← → 차량     ↑ ↓ 근무일     Enter 선택 차량부터 시작     Tab 첫 차량으로 복귀" % [cursor+1,spec[0],1+int(first/3),spec[4],spec[5],spec[6]]
	menu.text += "\n수집 %d / 24    ·    %s" % [collection.size(),collection.get(cursor,"미발견")]
	if journal.status:
		menu.text += "\n" + journal.status
	menu.reset_size()
	menu.position = Vector2((1280-menu.size.x)/2,568)

func begin(id):
	first = id-id%3
	shift = id%3
	cash = 0
	menu.hide()
	hud.show()
	prompt.show()
	hud.get_parent().get_node("Aim").show()
	eye.current = true
	player.position = Vector3(1.45,.05,7)
	player.rotation.y = .22
	eye.rotation.x = -.065
	arrive()

func browse(key):
	if menu.visible:
		match key:
			KEY_F6:
				journal.sync()
				choose(cursor)
			KEY_LEFT: choose(cursor-1)
			KEY_RIGHT: choose(cursor+1)
			KEY_UP: choose(cursor-3)
			KEY_DOWN: choose(cursor+3)
			KEY_ENTER, KEY_KP_ENTER: begin(cursor)
			KEY_ESCAPE, KEY_TAB: begin(0)
		return true
	var ended = state not in ["busy","work","knock"]
	if key == KEY_N and ended:
		begin((first+3)%24)
		return true
	if key == KEY_TAB:
		if ended or (state=="work" and cash==0 and loose.is_empty() and module and sold==0):
			choose(first+shift)
		else:
			note = "차량 선택은 근무 시작 전이나 종료 후에 가능합니다.  R  처음부터"
			note_time = 2
		return true
	return false
