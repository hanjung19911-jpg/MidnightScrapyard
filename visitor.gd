extends Node3D

const HAIR = Color("0b0b11")
var skull := Node3D.new()
var joints := []
var robe: MeshInstance3D

func oval(parent, pos, size, color, glow=false):
	var m := MeshInstance3D.new()
	var geom := SphereMesh.new()
	geom.radial_segments = 14
	geom.rings = 8
	m.mesh = geom
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = .9
	if glow:
		mat.emission_enabled = true
		mat.emission = color
	m.material_override = mat
	parent.add_child(m)
	m.position = pos
	m.scale = size*2
	return m

var fabrics := {}
var fingers := []

# Rings run from top to bottom. Each row gives height, transverse and sagittal radii.
func surface(parent, rows, cloth=false, ragged=false, sides=18):
	if not fabrics.has(cloth):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = preload("res://linen.png")
		mat.albedo_color = Color("9c9e9f") if cloth else Color("bfbfc1")
		mat.metallic_specular = .12
		mat.roughness = .95
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		fabrics[cloth] = mat
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size():
		var row = rows[i]
		var v = float(i)/(rows.size()-1)
		for j in range(sides+1):
			var u = float(j)/sides
			var a = u*TAU
			var pleat = 1.0
			if cloth:
				pleat += (.022+.047*v)*sin(a*11+v)+.023*cos(7*a)
			var y = row[0]
			if ragged and i==rows.size()-1:
				y += (.04*sin(7*a)+.047*sin(19*a)+.022*cos(31*a))*(1.0 if sides>40 else .24)
			st.set_uv(Vector2((.01 if cloth else .51)+.48*u,.015+v*.97))
			st.add_vertex(Vector3(sin(a)*row[1]*pleat,y,-cos(a)*row[2]*pleat))
			if i and j:
				var k = i*(sides+1)+j
				for idx in [k-sides-2,k-sides-1,k,k-sides-2,k,k-1]:
					st.add_index(idx)
	st.generate_normals()
	var piece := MeshInstance3D.new()
	piece.mesh = st.commit()
	piece.material_override = fabrics[cloth]
	parent.add_child(piece)
	return piece

func hand(parent,pos,side):
	var palm := Node3D.new()
	parent.add_child(palm)
	palm.position = pos
	surface(palm,[[.058,.002,.002],[.05,.044,.015],[.027,.053,.022],[-.016,.046,.024],[-.05,.033,.019],[-.075,.028,.021],[-.081,.001,.001]])
	for j in 5:
		var thumb = j==4
		var root := Node3D.new()
		palm.add_child(root)
		root.position = Vector3(side*[-.035,-.011,.013,.035,-.039][j],[.041,.046,.043,.033,-.021][j],.003)
		root.rotation.z = side*[.21,.052,-.134,-.34,.91][j]
		var length = [.132,.145,.136,.106,.094][j]
		var radius = [.011,.0116,.0108,.009,.014][j]
		var joint = root
		var chain := []
		for k in (2 if thumb else 3):
			var r = radius*(1-.116*k)
			var span = length*(.52 if thumb else [.44,.32,.24][k])
			var last = k==(1 if thumb else 2)
			surface(joint,[[span+.003,.0008,.0008],[span,r*.79,r*.85],[span*.76,r*.91,r*.88],[span*.33,r*.87,r*.85],[.001,r*1.1,r],[-.005,r*.72,r*.72]],false,false,9)
			if last:
				var nail = oval(joint,Vector3(0,span*.83,-r*.82),Vector3(r*.68,.016,.0035),Color("211d20"))
				nail.rotation.x = -.13
			chain.append(joint)
			if not last:
				var next := Node3D.new()
				joint.add_child(next)
				next.position.y = span
				joint = next
		fingers.append([chain,j,not is_ancestor_of(parent)])
	return palm

func outfit():
	surface(self,[[1.68,.066,.06],[1.49,.069,.06],[1.4,.094,.08]])
	surface(self,[[1.527,.084,.084],[1.478,.105,.103],[1.447,.207,.111],[1.36,.215,.143],[1.245,.198,.141],[1.075,.152,.119],[1.022,.166,.135]],true,false,44)
	robe = surface(self,[[1.055,.166,.137],[.96,.191,.152],[.808,.216,.167],[.64,.239,.199],[.5,.262,.223],[.35,.288,.252],[.255,.301,.277]],true,true,76)
	surface(self,[[1.08,.16,.13],[1.061,.174,.142],[1.026,.172,.142],[1.01,.166,.139]],true)
	for i in 6:
		oval(self,Vector3(0,1.422-i*.066,[.117,.145,.15,.14,.135,.121][i]),Vector3(.009,.009,.005),Color("2b2924"))
	for s in [-1,1]:
		var shoulder := Node3D.new()
		add_child(shoulder)
		shoulder.position = Vector3(.212*s,1.375,0)
		surface(shoulder,[[.078,.014,.014],[.059,.056,.058],[.006,.082,.079],[-.108,.072,.07],[-.245,.064,.067],[-.32,.077,.081],[-.337,.071,.079]],true,true,32)
		surface(shoulder,[[-.22,.039,.039],[-.322,.048,.049],[-.398,.038,.041],[-.435,.032,.032]])
		var elbow := Node3D.new()
		shoulder.add_child(elbow)
		elbow.position.y = -.41
		surface(elbow,[[.029,.019,.019],[.006,.04,.041],[-.092,.046,.046],[-.214,.037,.039],[-.358,.025,.026],[-.405,.031,.027],[-.432,.023,.021]])
		var wrist = hand(elbow,Vector3.DOWN*.475,s)
		wrist.rotation.z = PI
		var hip := Node3D.new()
		add_child(hip)
		hip.position = Vector3(.102*s,.86,0)
		surface(hip,[[.05,.073,.08],[-.14,.079,.085],[-.304,.06,.064],[-.426,.049,.053]],true)
		var knee := Node3D.new()
		hip.add_child(knee)
		knee.position.y = -.406
		surface(knee,[[.034,.045,.049],[-.015,.052,.056],[-.134,.061,.064],[-.29,.036,.039],[-.376,.029,.034],[-.426,.031,.031]])
		var foot = surface(knee,[[.055,.013,.018],[.01,.042,.044],[-.082,.054,.034],[-.14,.054,.023],[-.158,.043,.016]])
		foot.position.y = -.417
		foot.rotation.x = -PI/2
		for j in 5:
			var toe = surface(knee,[[.021,.003,.004],[.016,.011,.012],[-.024,.011,.011]],false,false,9)
			toe.position = Vector3(s*(j-2)*.021,-.429,.166-.006*j)
			toe.rotation.x=PI/2
		joints.append([shoulder,elbow,hip,knee,wrist])

# UVs follow the portrait. The hair falls behind the jaw and the bridge projects forward.
func make_head():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 72:
		for i in 48:
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var u = (i+corner.x)/48.0
				var v = (j+corner.y)/72.0
				var x = (u-.51)*.51
				var y = (.314-v)*.765
				var d = pow(x/.219,2)+pow(y/.265,2)
				var z = .172*sqrt(maxf(0,1-d))-.041
				z += .042*exp(-pow(x/.035,2)-pow((y+.062)/.06,2))
				z -= .024*exp(-pow((x-.066)/.04,2)-pow(y/.023,2))
				z += .172*smoothstep(.49,.69,v)
				st.set_uv(Vector2(u,v))
				st.add_vertex(Vector3(x,y,z))
	st.generate_normals()
	var head := MeshInstance3D.new()
	head.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = preload("res://visitor.png")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(.74,.8,.85)
	mat.alpha_scissor_threshold = .68
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	head.material_override = mat
	skull.add_child(head)
	oval(skull,Vector3(0,.018,-.064),Vector3(.153,.207,.097),HAIR)
	oval(skull,Vector3(0,-.186,-.109),Vector3(.164,.283,.081),HAIR)

func _ready():
	add_child(skull)
	skull.position.y = 1.74
	make_head()
	outfit()

func pose(time, gaze, crawl=false, scare=false):
	if (skull.global_position-gaze).cross(Vector3.UP).length() > .01:
		skull.look_at(gaze,Vector3.UP,true)
		skull.rotate_object_local(Vector3.BACK,.07*sin(time*2)+(.125 if scare else 0.))
	robe.rotation.z = .052*sin(time*4)
	robe.rotation.x = 0.0 if crawl else -.034+.035*sin(time*6)
	for digit in fingers:
		var curl = .5+.5*sin(time*4.1+digit[1]*.82)
		for k in digit[0].size():
			digit[0][k].rotation.x = (.022 if digit[2] else .155)*(k+1)*curl
	for i in 2:
		var beat = sin(time*9+i*PI)
		var limb = joints[i]
		limb[0].rotation = Vector3(-1.02+.49*beat if crawl else (-.4 if scare else .48*beat),0,(i*2-1)*(.72 if crawl else .14))
		limb[1].rotation.x = -.43-.27*beat
		limb[4].rotation = Vector3(.16*sin(time*4+i),(i*2-1)*.95,PI)
		if crawl:
			limb[0].rotation = Vector3(-.61+.28*beat,0,(i*2-1)*.91)
			limb[1].rotation.x = .29-.56*beat
			limb[4].rotation = Vector3(.27,0,PI)
		limb[2].rotation.x = -1.95-.53*beat if crawl else -.55*beat
		limb[3].rotation.x = 1.4 if crawl else maxf(.0,beat*.68)

func at_window(time):
	for i in 2:
		var limb = joints[i]
		var side = i*2-1
		limb[0].rotation = Vector3(-1.3+.89*i,0,side*(.67+.3*i))
		limb[1].rotation.x = -1.86-.12*i+.07*sin(time*6+i)
		limb[4].global_basis = Basis(Vector3.UP,PI)*Basis(Vector3.BACK,side*(.14+.51*i))
