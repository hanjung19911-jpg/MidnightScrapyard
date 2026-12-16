extends Node3D

const HAIR = Color("0b0b11")
const SKIN = Color("bdb6a4")
const CLOTH = Color("23232a")
var skull := Node3D.new()
var joints := []
var pupils := []
var jaw: MeshInstance3D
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

func _ready():
	add_child(skull)
	skull.position.y = 1.74
	oval(skull,Vector3(0,.021,-.048),Vector3(.185,.244,.188),HAIR)
	oval(skull,Vector3.ZERO,Vector3(.151,.204,.155),SKIN)
	oval(skull,Vector3(0,-.024,.15),Vector3(.016,.044,.023),Color("857c70"))
	jaw = oval(skull,Vector3(0,-.098,.137),Vector3(.061,.024,.021),Color("210e15"))
	for i in 13:
		var x = (i-6)*.014
		oval(skull,Vector3(x,-.09+x*x*5,.15-x*x*2),Vector3(.006,.009,.006),Color("d0c4a6"))
	for s in [-1,1]:
		oval(skull,Vector3(s*.062,.022,.134),Vector3(.052,.038,.025),HAIR).rotation.z=s*.13
		pupils.append(oval(skull,Vector3(s*.062,.023,.159),Vector3(.009,.012,.007),Color("ffde9a"),true))
		for j in 3:
			oval(skull,Vector3(s*(.046+j*.019),-.024,.144-j*.007),Vector3(.004,.043-j*.006,.005),Color("38282b"))
		for i in 12:
			var t = i/11.0
			var lock = oval(skull,Vector3(s*(.143+.04*sin(t*PI)),-.235-.055*cos(i*4),.123-t*.29),Vector3(.032,.43+.075*sin(i*8),.053),HAIR)
			lock.rotation.z = s*(.08+.08*sin(i))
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
	oval(self,Vector3.UP*1.52,Vector3(.08,.18,.075),SKIN)
	oval(self,Vector3.UP*1.21,Vector3(.239,.337,.142),CLOTH)
	robe = oval(self,Vector3.UP*.865,Vector3(.239,.36,.176),CLOTH)

func pose(time, gaze, crawl=false, scare=false):
	var local = to_local(gaze)-skull.position
	skull.rotation.y = clampf(atan2(local.x,local.z),-.74,.74)
	skull.rotation.z = .12*sin(time*2)+(.39 if scare else 0.)
	skull.rotation.x = (-1.79 if crawl else 0.0)+.06*cos(time*5)
	jaw.scale.y = .129 if scare else .046
	for i in 2:
		var beat = sin(time*9+i*PI)
		var limb = joints[i]
		limb[0].rotation = Vector3(-1.45 if scare else (-1.24+.54*beat if crawl else .52*beat),0,(i*2-1)*(.72 if crawl else .14))
		limb[1].rotation.x = -.62-.4*beat
		limb[2].rotation.x = -1.95-.53*beat if crawl else -.55*beat
		limb[3].rotation.x = 1.4 if crawl else maxf(.0,beat*.68)
		pupils[i].position.x = (i*2-1)*.062+skull.rotation.y*.012
