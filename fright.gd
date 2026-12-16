extends Node3D

const Visitor = preload("res://visitor.gd")
var yard
var mode := -1
var time := 0.0
var stage := 0
var actor
var cam: Camera3D
var set_root: Node3D
var ui := CanvasLayer.new()
var caption := Label.new()
var shade := ColorRect.new()
var bars := []
var saved := {}
var palms := []
var rails := []
var result := ""
var hunter: CharacterBody3D
var hiding := false
var silhouette: Node3D
var lights := []
var beam: OmniLight3D
var voice := {}
var screen := ColorRect.new()

func setup(game,font):
	yard = game
	add_child(ui)
	ui.layer = 8
	ui.hide()
	for i in 4:
		var bar := ColorRect.new()
		ui.add_child(bar)
		bar.color = Color("07090c")
		bars.append(bar)
	ui.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var film := ShaderMaterial.new()
	film.shader = preload("res://signal.gdshader")
	screen.material = film
	screen.hide()
	ui.add_child(caption)
	caption.add_theme_font_override("font",font)
	caption.add_theme_font_size_override("font_size",21)
	caption.add_theme_constant_override("outline_size",6)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE

func mask(w,h):
	var width = ui.get_viewport().get_visible_rect().size
	var margin = width*Vector2(w,h)
	for i in 4:
		bars[i].size = Vector2(width.x,margin.y) if i<2 else Vector2(margin.x,width.y)
		bars[i].position = [Vector2.ZERO,Vector2(0,width.y-margin.y),Vector2.ZERO,Vector2(width.x-margin.x,0)][i]

func say(line):
	caption.text = line
	caption.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	caption.offset_bottom = -38

func key(e):
	var pressed = e is InputEventKey and e.pressed and not e.echo
	if mode == -1:
		if pressed and e.physical_keycode == KEY_H and yard.state=="work" and not yard.held and not yard.menu.visible:
			mode = 6
			ui.show()
			mask(0,0)
			shade.color = Color("050a11eb")
			caption.offset_bottom = 0
			caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			caption.text = "심 야 기 록     /     장면 다시보기\n\n1    백미러 속 여자           2    리프트 아래\n3    사무실 창문               4    압축기 속 손\n5    정전 추격전               6    CCTV  03\n\n숫자 키로 선택     ·     Esc 복귀\n갑작스러운 소리와 얼굴 근접 연출이 있습니다"
			return true
		return false
	if pressed:
		if e.physical_keycode==KEY_ESCAPE:
			finish()
		elif mode==6 and e.physical_keycode in range(KEY_1,KEY_6+1):
			start(e.physical_keycode-KEY_1)
		elif e.physical_keycode==KEY_E:
			if mode==4 and stage==1:
				if near_shelter():
					hiding = not hiding
			elif mode in [0,1,2,3,5] and stage==0:
				advance()
		elif mode==4 and e.physical_keycode==KEY_F:
			yard.light.visible = not yard.light.visible
	if mode==4 and stage==1 and e is InputEventMouseMotion:
		yard.player.rotate_y(-e.relative.x*.002)
		yard.eye.rotation.x = clampf(yard.eye.rotation.x-e.relative.y*.002,-1.35,1.35)
	return true

func cue(pos,kind=0):
	if not voice.has(kind):
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = 22050
		var buf := PackedByteArray()
		var n = [6000,22050,33075][kind]
		buf.resize(n*2)
		var phase := 0.0
		var rng := RandomNumberGenerator.new()
		for i in n:
			var t = float(i)/n
			phase += TAU*[93+80*exp(-30*t),520+255*sin(t*PI)+24*sin(60*t),57+14*t][kind]/22050
			var amp = exp(-9*t) if kind==0 else sin(t*PI)
			var sample = sin(phase)+.37*sin(phase*2.04)+.18*sin(phase*4.1)+rng.randf_range(-.22,.22)
			buf.encode_s16(2*i,int(sample*amp*9900))
		wav.data = buf
		voice[kind]=wav
	var audio := AudioStreamPlayer3D.new()
	set_root.add_child(audio)
	audio.global_position = pos
	audio.stream = voice[kind]
	audio.volume_db = -5
	audio.finished.connect(audio.queue_free)
	audio.play()

func start(which):
	mode = which
	screen.show()
	screen.material.set_shader_parameter("monitor",mode==5)
	screen.material.set_shader_parameter("mirror",mode==0)
	stage = 0
	time = 0
	result = ""
	hiding = false
	yard.target = -1
	saved = {"pos":yard.player.transform,"eye":yard.eye.transform,"car":yard.car.transform,"press":yard.press.transform,"lamp":yard.light.visible,"sky":yard.world.background_mode,"fog":yard.world.fog_light_color,"ambient":yard.world.ambient_light_energy,"mouse":Input.mouse_mode}
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	yard.light.hide()
	yard.hud.get_parent().hide()
	ui.show()
	mask(0,.12)
	shade.color = Color(0,0,0,.08)
	set_root = Node3D.new()
	add_child(set_root)
	cam = Camera3D.new()
	set_root.add_child(cam)
	cam.current = true
	cam.fov = 56
	actor = Visitor.new()
	set_root.add_child(actor)
	actor.hide()
	beam = OmniLight3D.new()
	set_root.add_child(beam)
	beam.light_color = Color("aad4ea")
	beam.omni_range = 4
	beam.light_energy = 2.3
	yard.world.background_mode = Environment.BG_COLOR
	yard.world.fog_light_color = Color("121c2a")
	yard.world.ambient_light_energy = .15
	match mode:
		0:
			mask(.1,.31)
			shade.color = Color(.08,.19,.22,.18)
			view(Vector3(3,1.5,-.9),Vector3(3,1.5,3))
			actor.position = Vector3(3,0,2.55)
			actor.rotation.y = PI
			actor.show()
			say("REAR VIEW     /     E   뒤돌아보기")
		1:
			for side in [-1,1]:
				rails.append(yard.box(set_root,Vector3(side*.81,.1,0),Vector3(.24,.2,3.41),Color("7d5727")))
			view(Vector3(.1,.73,4.88),Vector3(0,.52,1.35))
			say("리프트 아래에서 긁는 소리가 난다     /     E   차체 올리기")
		2:
			office()
			say("정산 중     /     E   고개 들기")
		3:
			view(Vector3(3.22,1.3,0),Vector3(0,1.2,0))
			var van = yard.first+yard.shift in [5,10,11,13,14,19,22]
			if van:
				view(Vector3(3.05,1.46,-.52),Vector3(0,1.29,-.52))
			for s in [-1,1]:
				for j in 7:
					var palm = actor.hand(set_root,Vector3(s*.84,1.13+.09*(j%2),(-.78+j*.112 if van else -.63+j*.216)*yard.length_factor),s)
					palm.rotation = Vector3(0,s*PI/2,sin(j)*.48)
					palm.scale *= .93
					palm.hide()
					palms.append(palm)
			say("빈 차다. 확실히 확인했다.     /     E   압축")
		4:
			chase()
		5:
			mask(.075,.12)
			view(Vector3(-5.9,4.45,6.3),Vector3(-3.14,1.12,.2))
			actor.position = Vector3(-3.14,0,.2)
			actor.rotation.y = -.4
			actor.show()
			shade.color = Color(.03,.24,.16,.25)
			say("● REC     CAM 03     03:33:00     /     E   확대")
	beam.position = cam.position+Vector3.UP*.32
	cue(actor.position if actor.visible else cam.position,2)

func view(pos,aim):
	cam.position = pos
	cam.look_at(aim)

func office():
	view(Vector3(0,1.5,-8.94),Vector3(0,.92,-7.58))
	var wood := Color("473429")
	yard.box(set_root,Vector3(0,.83,-7.52),Vector3(3,.13,.99),wood)
	yard.box(set_root,Vector3(0,.905,-7.63),Vector3(.47,.01,.58),Color.WHEAT)
	for i in 9:
		yard.box(set_root,Vector3(0,.913,-7.84+i*.047),Vector3(.32,.004,.007),wood)
	for s in [-1,1]:
		yard.box(set_root,Vector3(.69*s,1.58,-7.03),Vector3(.12,2,.13),wood)
		yard.box(set_root,Vector3(0,1.73+s*.59,-7.03),Vector3(2,.12,.13),wood)
	yard.box(set_root,Vector3(0,1.68,-7.016),Vector3(3,2,.02),Color("0c1722"))
	actor.position = Vector3(0,0,-7.14)
	actor.rotation.y = PI

var trail := PackedVector3Array()
func chase():
	yard.player.position = Vector3(4.6,.06,7.45)
	yard.player.rotation.y = 0
	yard.eye.rotation = Vector3.ZERO
	for node in yard.find_children("*","Light3D",true,false):
		if node != beam and node != yard.light and node.visible:
			lights.append(node)
			node.hide()
	yard.world.ambient_light_energy = .06
	beam.light_energy = 0
	hunter = CharacterBody3D.new()
	set_root.add_child(hunter)
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = .24
	shape.height = 2
	collider.shape = shape
	collider.position.y = 1
	hunter.add_child(collider)
	hunter.add_collision_exception_with(yard.player)
	yard.player.add_collision_exception_with(hunter)
	hunter.position = Vector3(4.6,.03,10.65)
	actor.reparent(hunter,false)
	actor.scale *= 1.47
	actor.rotation.y = PI
	actor.show()
	view(Vector3(4.6,1.58,7.45),Vector3(4.6,2.13,10.65))
	trail = PackedVector3Array([yard.player.position])
	var door := OmniLight3D.new()
	set_root.add_child(door)
	door.position = Vector3(0,2,-5.86)
	door.light_color = Color.AQUAMARINE
	door.light_energy = 4
	door.omni_range = 5
	yard.sign3(set_root,Vector3(0,2.46,-6.5),"SAFE   /   OFFICE",.006,Color.AQUAMARINE)
	yard.sign3(set_root,Vector3(5.92,1.67,.96),"HIDE",.006,Color.WHEAT)
	say("전원이 끊겼다.     사무실의 초록 불빛까지 달려라.")

func near_shelter():
	return yard.player.position.distance_to(Vector3(5.64,0,1))<1.64

func run_chase(dt):
	var p = yard.player
	if stage==0:
		beam.light_energy = 1.6
		if time>1.85:
			yard.eye.current = true
			yard.light.show()
			beam.light_energy = 0
			stage=1
			time=0
		return
	if stage==2:
		if time>2.1:
			finish()
		return
	var move := Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	var speed := 5.7 if Input.is_physical_key_pressed(KEY_SHIFT) else 4.0
	p.velocity = p.basis*move.normalized()*(0 if hiding else speed)+Vector3.DOWN
	p.move_and_slide()
	if p.position.distance_to(trail[trail.size()-1])>.42:
		trail.append(p.position)
	var gap = p.position.distance_to(hunter.position)
	if hiding:
		shade.color.a = .69
		hunter.velocity = Vector3(0,-1,2.1)
		hunter.move_and_slide()
		trail = PackedVector3Array([Vector3(4.6,0,hunter.position.z),Vector3(4.6,0,1),p.position])
		say("숨을 죽인다     /     E   다시 달리기")
	else:
		shade.color.a = .07
		while trail.size()>1 and hunter.position.distance_to(trail[0])<.42:
			trail.remove_at(0)
		var delta_pos = trail[0]-hunter.position
		delta_pos.y=0
		hunter.velocity=delta_pos.normalized()*4.28+Vector3.DOWN
		hunter.move_and_slide()
		if delta_pos.length()>.01:
			hunter.rotation.y=atan2(delta_pos.x,delta_pos.z)
		if int(time*3)!=int((time-dt)*3):
			cue(hunter.position)
		say("E   타이어 뒤에 숨기" if near_shelter() else "초록색 사무실 문으로     /     Shift 달리기     F 손전등     ·     %dm" % int(gap))
	if p.position.distance_to(Vector3(0,0,-6.16))<1.34:
		resolve("문을 잠갔다. 발소리가 멈췄다.")
	elif gap<1.05 and not hiding:
		resolve("등 뒤에서 내 이름을 불렀다.")
	elif time>36:
		resolve("불이 돌아왔다. 어디로 사라진 걸까.")

func resolve(line):
	result=line
	stage=2
	time=0
	say(line)
	if "등 뒤" in line:
		cam.current=true
		actor.reparent(set_root,false)
		actor.scale=Vector3.ONE
		portrait()
	else:
		shade.color=Color(.01,.04,.05,.86)
		cue(yard.player.position)

func advance():
	stage=1
	time=0
	match mode:
		0:
			actor.hide()
			screen.material.set_shader_parameter("mirror",false)
			mask(0,.12)
			say("아무도 없다.")
		1:
			cue(Vector3.ZERO,2)
			actor.show()
			actor.rotation.x=PI/2
			say("무언가 매달려 있다.")
		2:
			say("톡. 톡. 톡.")
		3:
			cue(Vector3.ZERO,2)
			say("압축 중")
		5:
			say("● REC     CAM 03     /     ×4")

func portrait():
	var pos = Vector3(0,10,0)
	view(pos,pos+Vector3.FORWARD)
	cam.fov=56
	actor.show()
	actor.rotation=Vector3.ZERO
	actor.position=pos+Vector3(0,-1.74,-.68)
	beam.position=pos+Vector3(.31,-.22,-.14)
	beam.light_energy=.26
	shade.color=Color(.06,.01,.01,.1)
	cue(actor.position+Vector3.UP*1.74,1)

func tick(dt):
	if mode<0 or mode==6:
		return
	var before = time
	time+=dt
	if actor.visible or mode==3:
		actor.pose(time,yard.eye.global_position if mode==4 and stage==1 else cam.position,mode==1,stage>=2)
		if mode==2 and stage==2:
			actor.at_window(time)
	if mode==4:
		run_chase(dt)
		return
	if stage==0:
		if mode==2 and int(time*2)!=int(before*2) and time<1.8:
			cue(Vector3(0,1.6,-7.3))
		if time>4.2:
			advance()
		return
	match mode:
		0:
			if stage==1 and time>1.25:
				mask(.1,.31)
				screen.material.set_shader_parameter("mirror",true)
				portrait()
				stage=2
				say("거울 안에만 있다.")
		1:
			var lift = smoothstep(0.0,1.3,time)
			yard.car.position.y=lift*(.78 if yard.first+yard.shift in [10,14,19] else 1.15)
			for rail in rails:
				rail.position.y = yard.car.position.y+.1
			actor.position = Vector3(0,lerpf(yard.car.position.y-.08,.4,smoothstep(1.36,1.81,time)),-.2+2.81*smoothstep(2.,3.32,time))
			actor.position.y=maxf(.25,actor.position.y)
			cam.look_at(Vector3(0,actor.position.y,actor.position.z+1.74))
			actor.visible = time>.67
			if time>1.65 and stage==1:
				cue(actor.position)
				stage=2
				say("도망쳐.")
			if time>2.55 and stage==2:
				stage=3
				cue(actor.position,1)
		2:
			cam.look_at(Vector3(0,lerpf(.92,1.68,smoothstep(0.,1.,time)),-7.54))
			if stage==1 and time>1.19:
				actor.show()
				cue(actor.position,1)
				stage=2
				say("창문은 안쪽에서 잠겨 있다.")
			cam.fov=56-15*smoothstep(1.19,1.58,time)
		3:
			yard.press.position.y=3.4-.8*smoothstep(0.,1.2,time)
			if stage==1 and time>1.16:
				cue(Vector3.ZERO,1)
				stage=2
				say("안에서 누가 두드린다.")
			for i in palms.size():
				palms[i].visible = time>1.15+.046*i and time<3.15
				palms[i].position.x=signf(palms[i].position.x)*(.912+.034*sin(time*23+i))
			if time>3.15:
				yard.press.position.y=2.6+.8*smoothstep(3.15,3.94,time)
				say("정지. 안에는 아무도 없다.")
		5:
			if stage==1:
				cam.fov=56-42*smoothstep(0.,1.18,time)
				if time>1.33:
					stage=2
					shade.color=Color.BLACK
					say("NO SIGNAL")
			elif stage==2 and time>1.73:
				stage=3
				portrait()
				shade.color=Color(.01,.05,.08,.46)
				actor.position.z=-1.15
				yard.box(set_root,Vector3(0,10,-1.44),Vector3(5,4,.02),Color("0b1018"))
				actor.position.x=.18
				silhouette = Node3D.new()
				set_root.add_child(silhouette)
				actor.oval(silhouette,Vector3(-.136,9.91,-.72),Vector3(.124,.16,.128),Color("11171f"))
				actor.oval(silhouette,Vector3(-.136,9.66,-.72),Vector3(.32,.155,.16),Color("252a39"))
				say("반사된 화면 속 내 뒤에 누가 있다.")
			elif stage==3 and time>2.63:
				stage=4
				silhouette.hide()
				portrait()
				say("")
	if time>[2.7,3.62,3.36,4.25,0,3.73][mode]:
		finish()

func finish():
	screen.hide()
	ui.hide()
	if mode in range(6):
		yard.player.transform=saved.pos
		yard.eye.transform=saved.eye
		yard.eye.current=true
		yard.car.transform=saved.car
		yard.press.transform=saved.press
		yard.light.visible=saved.lamp
		yard.world.background_mode=saved.sky
		yard.world.fog_light_color=saved.fog
		yard.world.ambient_light_energy=saved.ambient
		Input.mouse_mode=saved.mouse
		yard.hud.get_parent().show()
		for lamp in lights:
			lamp.show()
		lights.clear()
		palms.clear()
		rails.clear()
		if mode==4:
			yard.player.remove_collision_exception_with(hunter)
		set_root.hide()
		set_root.queue_free()
	mode=-1
