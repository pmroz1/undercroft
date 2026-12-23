class_name Ambience
extends RefCounted

const SKY := preload("res://src/art/sky.gdshader")
const RIFT := preload("res://src/art/rift.gdshader")


static func set_lighting(parent: Node3D, town: bool, tint: Color) -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	world.environment = env
	parent.add_child(world)
	if town:
		var sky := Sky.new()
		var shader := ShaderMaterial.new()
		shader.shader = SKY
		sky.sky_material = shader
		sky.radiance_size = Sky.RADIANCE_SIZE_64
		env.sky = sky
		env.background_mode = Environment.BG_SKY
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("101829")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b4d2ff") if town else Color("96b6da")
	env.ambient_light_energy = 0.25 if town else 0.27
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.91
	env.ssao_enabled = true
	env.ssao_radius = 1.3
	env.ssao_intensity = 3.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.87
	env.glow_bloom = 0.065
	env.fog_enabled = true
	env.fog_light_color = Color("7291b6") if town else tint.lerp(Color("445179"), 0.72)
	env.fog_light_energy = 0.32 if town else 0.16
	env.fog_density = 0.012 if town else 0.041
	env.fog_sky_affect = 0.12
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-49, -32, 0)
	sun.light_color = Color("bad9ff")
	sun.light_energy = 0.42 if town else 0.12
	sun.shadow_enabled = town
	sun.directional_shadow_max_distance = 42.0
	parent.add_child(sun)
	if town:
		motes(
			parent, Vector3(0, 10, 0), Vector3(15, 0, 15), Color("e2f5ff"), 1450, -1.6, 8.0, 0.029
		)


static func lamp(
	parent: Node3D, at: Vector3, color: Color, power: float, distance: float
) -> OmniLight3D:
	var light := OmniLight3D.new()
	parent.add_child(light)
	light.position = at
	light.light_color = color
	light.light_energy = power
	light.omni_range = distance
	light.omni_attenuation = 1.52
	light.light_specular = 0.48
	return light


static func motes(
	parent: Node3D,
	at: Vector3,
	extent: Vector3,
	color: Color,
	count: int,
	speed: float,
	life: float,
	width: float
) -> void:
	var dust := CPUParticles3D.new()
	dust.amount = count
	dust.lifetime = life
	dust.preprocess = life
	dust.local_coords = true
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = extent
	dust.direction = Vector3(0.08, signf(speed), 0)
	dust.spread = 14
	dust.initial_velocity_min = absf(speed) * 0.76
	dust.initial_velocity_max = absf(speed) * 1.3
	dust.gravity = Vector3.ZERO
	dust.scale_amount_min = 0.37
	dust.scale_amount_max = 1.33
	var mesh := QuadMesh.new()
	mesh.size = Vector2(width, width * 1.25)
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.25
	mesh.material = mat
	dust.mesh = mesh
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(dust)
	dust.position = at


static func rift(parent: Node3D, at: Vector3, tint: Color, width: float, height: float) -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(width, height)
	var mat := ShaderMaterial.new()
	mat.shader = RIFT
	mat.set_shader_parameter("tint", tint)
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	parent.add_child(node)
	node.position = at + Vector3.UP * height * 0.5
	lamp(parent, at + Vector3(0, 1.7, 0.72), tint, 4.3, 5)
	motes(
		parent,
		at + Vector3(0, 0.2, 0.36),
		Vector3(width * 0.42, 0.18, 0.47),
		tint,
		75,
		0.84,
		3.3,
		0.032
	)
