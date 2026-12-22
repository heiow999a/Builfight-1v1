class_name Licht
# Sonne, Himmelsfoto, Dunst, Farbabstimmung
const HOEHE := -48.0; const AZIMUT := 35.0; const DREH := -.308
static func aufbauen(p: Node3D) -> Array:
	var we := WorldEnvironment.new(); var e := Environment.new(); var sk := Sky.new(); var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/himmel.gdshader"); pm.set_shader_parameter("b", load("res://himmel/himmel.png")); pm.set_shader_parameter("dreh", DREH); sk.sky_material = pm; sk.radiance_size = Sky.RADIANCE_SIZE_128 if G.qual else Sky.RADIANCE_SIZE_64; sk.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 2.15; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.background_energy_multiplier = .92
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = .76; e.tonemap_white = 7.0
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_EXPONENTIAL; e.fog_light_color = Color(.60, .68, .76); e.fog_density = .0011; e.fog_sky_affect = 0.0; e.fog_aerial_perspective = .2; e.fog_sun_scatter = .06
	e.adjustment_enabled = true; e.adjustment_contrast = .97; e.adjustment_saturation = .88
	e.glow_enabled = G.qual == 2; e.glow_intensity = .35; e.glow_strength = .9; e.glow_bloom = .02; e.glow_hdr_threshold = 1.1; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT # dezent, nur Quality
	we.environment = e; p.add_child(we)
	var s := DirectionalLight3D.new(); s.light_color = Color(1.0, .955, .87); s.light_energy = 1.2; s.shadow_enabled = true; s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if G.qual > 0 else DirectionalLight3D.SHADOW_ORTHOGONAL; s.directional_shadow_max_distance = [45.0, 80.0, 120.0][G.qual]; s.directional_shadow_split_1 = .22; s.directional_shadow_blend_splits = true; s.shadow_bias = .06; s.shadow_normal_bias = 2.6; s.shadow_blur = 1.4; s.light_angular_distance = 0.0
	# Sonne steht dort, wo der helle Fleck im Himmelsfoto liegt
	s.rotation = Vector3(deg_to_rad(HOEHE), deg_to_rad(float(G.args.get("sonne", str(AZIMUT)))), 0); p.add_child(s); return [e, s]
