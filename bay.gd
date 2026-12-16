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
	world.fog_density = 0.011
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
	setup_bay()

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
	var end = .48 if active and model==1 else 1.61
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
	sign3(self,depot+Vector3(0,.56,.648),"S T O R A G E",.0047,Color.AQUAMARINE)
	box(self,depot+Vector3(0,1.39,-.51),Vector3(.083,.78,.09),steel)
	box(self,depot+Vector3(0,1.68,-.51),Vector3(.85,.31,.11),teal)
	box(self,depot+Vector3(0,1.68,-.45),Vector3(.74,.21,.02),dark)
	sign3(self,depot+Vector3(0,1.68,-.42),"PARTS",.003,Color.AQUAMARINE)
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
	sign3(self,Vector3(0,3.24,-6.94),"S C R A P    K I N G",.0135,white)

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

var game
var spec: Array
var chassis_shape: BoxShape3D
var depot := Vector3(-3.7,0,3.3)
var console := Vector3(3.4,0,3)
var mounts := {}
var loose := {}
var held: RigidBody3D
var focus := -1
var effort := 0.
var pending := false
var message := ""
var ttl := 0.
var marker := Label3D.new()
var meter := ProgressBar.new()
var active_wheels := []
var demo := false
var race_model := false

func setup_bay():
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("3677b7")
	sky.sky_horizon_color=Color("f5d6aa")
	world.sky=Sky.new()
	world.sky.sky_material=sky
	world.background_mode=Environment.BG_SKY
	world.fog_light_color=Color("e8c399")
	world.ambient_light_energy=.56
	world.tonemap_exposure=.95
	sun.light_color=Color("ffdfbb")
	sun.light_energy=.91
	sun.rotation_degrees=Vector3(-42,-38,0)
	player.position=Vector3(-4.4,.03,1.25)
	player.rotation.y=-1.32
	eye.rotation.x=-.11
	add_child(marker)
	marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test=true
	marker.font=hud.get_theme_font("font")
	marker.font_size=36
	marker.pixel_size=.0033
	marker.modulate=Color("ffc854")
	hud.get_parent().add_child(meter)
	meter.position=Vector2(552,389)
	meter.size=Vector2(176,10)
	meter.show_percentage=false
	var fill := StyleBoxFlat.new()
	fill.bg_color=Color("ffae28")
	meter.add_theme_stylebox_override("fill",fill)
	meter.hide()
	build_car(game.donor)
	update_target()

func build_car(id):
	var paint = [Color("4badaa"),Color("e99227"),Color("bd2821")][id]
	spec=[0,0,[1.58,1.74,1.34][id],[1.12,.23,.43][id]]
	frame(car,paint,id)
	if id==1:
		box(car,Vector3(0,1.036,1.34),Vector3(1.77,.05,1.61),ink)
		for s in [-1,1]:
			box(car,Vector3(.912*s,1.17,1.33),Vector3(.13,.36,1.72),paint)
		box(car,Vector3(0,1.17,2.15),Vector3(1.86,.32,.11),paint)
	if id==2:
		for s in [-1,1]:
			box(car,Vector3(.63*s,1.13,1.97),Vector3(.06,.27,.17),ink)
		box(car,Vector3(0,1.27,1.97),Vector3(2.08,.06,.25),ink)
	for s in [-1,1]:
		for z in [-1.42,1.42]:
			var wheel=Node3D.new()
			car.add_child(wheel)
			wheel.position=Vector3(s*1.02,.39,z)
			rim(wheel,s)
			active_wheels.append(wheel)
			if not race_model and s==-1 and z>0:
				mounts[1]=wheel
	if race_model: return
	for id_part in [0,2,3]:
		var unit=Node3D.new()
		car.add_child(unit)
		mounts[id_part]=unit
		match id_part:
			0:
				unit.position=Vector3(0,1.06,-1.76)
				box(unit,Vector3.ZERO,Vector3(.72,.28,.53),ink)
				for s in [-1,1]:
					box(unit,Vector3(s*.25,.125,0),Vector3(.21,.14,.59),Color("ca4625")).rotation.z=-s*.28
				round_part(unit,Vector3.UP*.24,.193,.118,Color.SILVER)
				for j in 5:
					round_part(unit,Vector3((j-2)*.121,0,-.293),.046,.075,Color.GRAY).rotation.x=PI/2
			2:
				unit.position=Vector3(-1.08,.78,-.76)
				round_part(unit,Vector3.ZERO,.167,.185,Color("b2b7b5"),true)
				round_part(unit,Vector3.LEFT*.097,.12,.05,ink,true)
				for j in 7:
					box(unit,Vector3.LEFT*.13,Vector3(.017,.197,.022),Color.SILVER).rotation.x=j*PI/7
				box(unit,Vector3(0,.097,.18),Vector3(.146,.13,.25),Color("918372"))
			3:
				unit.position=Vector3(.38,1.14,1.875)
				round_part(unit,Vector3.ZERO,.059,.58,Color.GRAY).rotation.x=PI/2
				for j in 8:
					round_part(unit,Vector3(0,0,(j-4)*.061),.105,.031,Color("c42819")).rotation.x=PI/2
	for i in mounts.keys():
		if game.remaining[i]==0:
			mounts[i].free()
			mounts.erase(i)

func target_position(i):
	if loose.has(i): return loose[i].position
	if mounts.has(i): return mounts[i].global_position
	return console+Vector3.UP

func update_target():
	var nearest=99.
	var next=-1
	var p=player.position
	var title=""
	var tip=""
	var point=depot+Vector3.UP*1.24
	if pending:
		marker.hide()
		meter.hide()
		prompt.text="차체 압축 중"
		return
	if held:
		next=held.get_meta("slot")
		title="창고   %.1f m"%p.distance_to(depot)
		tip="E   창고에 보관" if p.distance_to(depot)<2.38 else "초록색 창고로 운반     /     E 놓기     우클릭 던지기"
	elif game.remaining.max()==0:
		next=4
		point=target_position(next)
		title="압축기"
		tip="E   차체 압축   + $95" if p.distance_to(console)<2.05 else "노란 조작대로 이동"
	else:
		for index in mounts.keys()+loose.keys():
			var offset=target_position(index)-eye.global_position
			var score=offset.length()*(1.25-offset.normalized().dot(-eye.global_basis.z))
			if score<nearest:
				nearest=score
				next=index
		if next<0: return
		point=target_position(next)
		title=game.TYPES[next]
		var delta_pos=point-eye.global_position
		var close=delta_pos.length()<2.65 and delta_pos.normalized().dot(-eye.global_basis.z)>.81
		if mounts.has(next) and next in [1,2] and p.x>-.95: close=false
		if mounts.has(next) and next==3 and p.z<1.24: close=false
		if mounts.has(next) and next==0 and p.z>-.9: close=false
		tip=("E   집기" if loose.has(next) else "E 길게   "+title+" 분리") if close else "WASD 이동    /    마우스로 부품 조준    /    E 길게"
		if not close: next=-1
	if not eye.is_position_in_frustum(point):
		var local=eye.to_local(point)
		tip=("◀  왼쪽으로 회전" if local.x<0 else "오른쪽으로 회전  ▶")+"    /    "+title
	if next!=focus: effort=0.
	focus=next
	marker.visible=true
	marker.position=point+Vector3.UP*.31
	marker.text=title
	hud.text="SCRAP KING    /    %s      $%d\n보관  %d / 4     ·     Tab 메뉴    R 부품 회수    F 조명"%[game.NAMES[game.donor],game.money,game.remaining.count(0)]
	prompt.text="저장 실패   /   디스크 공간 확인" if game.save_failed else (message if ttl>0 else tip)
	prompt.reset_size()
	prompt.position=Vector2((1280-prompt.size.x)/2,617)

func _input(e):
	if pending: return
	if e is InputEventMouseMotion:
		player.rotate_y(-e.relative.x*.002)
		eye.rotation.x=clampf(eye.rotation.x-e.relative.y*.002,-1.48,1.45)
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT and held:
		drop(true)
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_TAB,KEY_ESCAPE: game.go(2)
			KEY_F: light.visible=not light.visible
			KEY_R:
				if held: drop(false)
				for i in loose:
					loose[i].position=Vector3(-2.6,.7,i-1.5)
					loose[i].linear_velocity=Vector3.ZERO
					loose[i].angular_velocity=Vector3.ZERO
			KEY_E:
				if held:
					if player.position.distance_to(depot)<2.38: deposit()
					else: drop(false)
				elif loose.has(focus): grab(loose[focus])
				elif focus==4 and player.position.distance_to(console)<2.05: crush()

func _physics_process(dt):
	ttl-=dt
	if not pending:
		var walk=Vector3(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),0,int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
		player.velocity=player.basis*walk.normalized()*(3.9 if held else 5.1)+Vector3.DOWN
		player.move_and_slide()
		if held:
			var goal=eye.global_position-eye.global_basis.z*1.27+Vector3.DOWN*.32
			held.linear_velocity=((goal-held.position)*13).limit_length(10)
			held.angular_velocity*=.8
			if held.position.distance_to(goal)>2.6: drop(false)
	update_target()
	if not pending and not held and mounts.has(focus) and Input.is_physical_key_pressed(KEY_E):
		var prev=effort
		effort+=dt
		if int(prev*7)!=int(effort*7): sound(310,.1)
		if effort>=.74: remove_part(focus)
	else: effort=0
	meter.visible=effort>0
	meter.value=effort*100/.74

func remove_part(i):
	if not mounts.has(i) or held: return
	var node=mounts[i]
	var body=RigidBody3D.new()
	body.mass=[20.,12.,5.,4.][i]
	body.continuous_cd=true
	var col=CollisionShape3D.new()
	if i==1:
		col.shape=CylinderShape3D.new()
		col.shape.radius=.39
		col.shape.height=.32
		col.rotation.z=PI/2
	else:
		col.shape=BoxShape3D.new()
		col.shape.size=[Vector3(.72,.44,.56),Vector3.ONE,Vector3(.25,.32,.42),Vector3(.21,.21,.58)][i]
	body.add_child(col)
	body.position=node.global_position+Vector3.UP*.45
	if i in [1,2]: body.position.x=-1.46
	body.set_meta("slot",i)
	add_child(body)
	node.reparent(body,false)
	node.position=Vector3.ZERO
	mounts.erase(i)
	loose[i]=body
	sound(540,.25)
	effort=0.
	grab(body)

func grab(body):
	held=body
	held.add_collision_exception_with(player)
	held.gravity_scale=0
	held.sleeping=false

func drop(toss):
	held.gravity_scale=1
	held.remove_collision_exception_with(player)
	if toss: held.linear_velocity=-eye.global_basis.z*7
	held=null

func deposit():
	var i=held.get_meta("slot")
	message="%s   /   %s    ·    창고 보관 완료"%[game.TYPES[i],game.GRADES[game.remaining[i]]]
	ttl=1.6
	drop(false)
	loose[i].queue_free()
	loose.erase(i)
	game.store_part(i)
	sound(820,.33)

func crush():
	if pending or game.remaining.max()!=0: return
	pending=true
	sound(55,2.)
	var t=create_tween()
	t.tween_property(press,"position:y",2.03,.53)
	t.tween_property(press,"position:y",.45,.86)
	t.parallel().tween_property(car,"scale:y",.14,.86)
	t.tween_callback(impact)
	t.tween_interval(.65)
	await t.finished
	game.scrap()
