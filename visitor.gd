extends Node3D

const HAIR = Color("0b0b11")
const SKIN = Color("665e58")
const CLOTH = Color("15151a")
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

func hand(parent, pos, side):
	var palm := Node3D.new()
	parent.add_child(palm)
	palm.position = pos
	oval(palm,Vector3.ZERO,Vector3(.054,.078,.021),SKIN)
	for j in 5:
		var x = (j-2)*.025
		var digit = oval(palm,Vector3(side*x*1.46,.086-abs(x)*.7,0),Vector3(.011,.089-abs(x)*.72,.013),SKIN)
		digit.rotation.z = -side*x*8
	return palm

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
	for s in [-1,1]:
		var shoulder := Node3D.new()
		add_child(shoulder)
		shoulder.position = Vector3(.205*s,1.39,0)
		oval(shoulder,Vector3.DOWN*.218,Vector3(.066,.27,.071),CLOTH)
		var elbow := Node3D.new()
		shoulder.add_child(elbow)
		elbow.position.y = -.43
		oval(elbow,Vector3.DOWN*.24,Vector3(.042,.27,.047),SKIN)
		hand(elbow,Vector3.DOWN*.54,s).rotation.z = PI
		var hip := Node3D.new()
		add_child(hip)
		hip.position = Vector3(.102*s,.86,0)
		oval(hip,Vector3.DOWN*.215,Vector3(.08,.24,.082),CLOTH)
		var knee := Node3D.new()
		hip.add_child(knee)
		knee.position.y = -.406
		oval(knee,Vector3.DOWN*.217,Vector3(.047,.234,.054),SKIN)
		oval(knee,Vector3(0,-.418,.06),Vector3(.052,.04,.122),HAIR)
		joints.append([shoulder,elbow,hip,knee])
	oval(self,Vector3(0,1.49,-.085),Vector3(.075,.148,.065),CLOTH)
	oval(self,Vector3.UP*1.21,Vector3(.239,.337,.142),CLOTH)
	robe = oval(self,Vector3.UP*.865,Vector3(.239,.36,.176),CLOTH)

func pose(time, gaze, crawl=false, scare=false):
	if (skull.global_position-gaze).cross(Vector3.UP).length() > .01:
		skull.look_at(gaze,Vector3.UP,true)
		skull.rotate_object_local(Vector3.BACK,.07*sin(time*2)+(.125 if scare else 0.))
	for i in 2:
		var beat = sin(time*9+i*PI)
		var limb = joints[i]
		limb[0].rotation = Vector3(-.29 if scare else (-1.24+.54*beat if crawl else .52*beat),0,(i*2-1)*(.72 if crawl else .14))
		limb[1].rotation.x = -.34-.26*beat
		limb[2].rotation.x = -1.95-.53*beat if crawl else -.55*beat
		limb[3].rotation.x = 1.4 if crawl else maxf(.0,beat*.68)
