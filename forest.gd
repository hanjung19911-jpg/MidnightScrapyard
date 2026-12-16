extends MeshInstance3D

# One static mesh for the entire distant tree line.
func _init():
	var rng := RandomNumberGenerator.new()
	rng.seed = 864
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 170:
		var angle := rng.randf_range(0,TAU)
		var base := Vector3(sin(angle),0,cos(angle))*rng.randf_range(20,42)
		var height := rng.randf_range(6,15)
		var axis := Vector3(rng.randf_range(-.085,.085),1,rng.randf_range(-.085,.085))
		for level in 16:
			var t := level/16.0
			var center := base+axis*height*(.24+.75*t)
			var width := (.14-.13*t)*height
			var color := Color("162724").lightened(rng.randf_range(0,.043))
			st.set_color(color)
			for j in 13:
				var a := (j+level*.43)*TAU/13
				var dir := Vector3(sin(a),0,cos(a))
				var end := center+dir*width*rng.randf_range(.73,1.36)
				var wing := Vector3(-dir.z,0,dir.x)*width*.47
				var tip := center+Vector3.UP*height*(.16-.1*t)
				st.add_vertex(tip)
				st.add_vertex(center+dir*.54*width-wing)
				st.add_vertex(end-Vector3.UP*width*rng.randf_range(.02,.38))
				st.add_vertex(tip)
				st.add_vertex(end-Vector3.UP*width*.18)
				st.add_vertex(center+dir*.54*width+wing)
	st.generate_normals()
	mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
