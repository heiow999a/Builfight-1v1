class_name Licht
# Sonne, Himmelsfoto, Dunst, Farbabstimmung
const HOEHE := -48.0; const AZIMUT := 35.0; const DREH := -.308
static func aufbauen(p: Node3D) -> Array:
	var we := WorldEnvironment.new(); var e := Environment.new(); var sk := Sky.new(); var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/himmel.gdshader"); pm.set_shader_parameter("b", load("res://himmel/himmel.jpg")); pm.set_shader_parameter("dreh", DREH); sk.sky_material = pm; sk.radiance_size = Sky.RADIANCE_SIZE_128 if G.qual else Sky.RADIANCE_SIZE_64; sk.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 2.9; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.background_energy_multiplier = .92
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = .80; e.tonemap_white = 7.0
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_EXPONENTIAL; e.fog_light_color = Color(.60, .68, .76); e.fog_density = .0011; e.fog_light_energy = .82; e.fog_sky_affect = 0.0; e.fog_aerial_perspective = .2; e.fog_sun_scatter = .06
	e.adjustment_enabled = true; e.adjustment_contrast = 1.03; e.adjustment_saturation = .96
	e.glow_enabled = G.qual == 2; e.glow_intensity = .35; e.glow_strength = .9; e.glow_bloom = .02; e.glow_hdr_threshold = 1.1; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT # dezent, nur Quality
	we.environment = e; p.add_child(we)
	var s := DirectionalLight3D.new(); s.light_color = Color(1.0, .94, .83); s.light_energy = 1.3; s.shadow_enabled = true; s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if G.qual > 0 else DirectionalLight3D.SHADOW_ORTHOGONAL; s.directional_shadow_max_distance = [45.0, 80.0, 120.0][G.qual]; s.directional_shadow_split_1 = .22; s.directional_shadow_blend_splits = true; s.shadow_bias = .06; s.shadow_normal_bias = 2.6; s.shadow_blur = 1.4; s.light_angular_distance = 0.0
	# Sonne steht dort, wo der helle Fleck im Himmelsfoto liegt
	s.rotation = Vector3(deg_to_rad(HOEHE), deg_to_rad(float(G.args.get("sonne", str(AZIMUT)))), 0); p.add_child(s); return [e, s]
static func modern() -> bool: return RenderingServer.get_current_rendering_method() != "gl_compatibility"
static func hoch(e: Environment, s: DirectionalLight3D, vp: Viewport) -> void: # Vulkan: Umgebungsverdeckung, weiche Schatten; indirektes Licht und Spiegelungen nur mit "Ultra-Effekte"
	if not modern(): return
	var an := G.qual == 2; var ultra: bool = G.E.get("ultra", false) and G.sparen == 0
	e.ssao_enabled = G.qual > 0 and G.sparen < 2; e.ssao_radius = 1.2; e.ssao_intensity = 1.5; e.ssao_power = 1.4; e.ssao_detail = .5; e.ssao_light_affect = .12
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM if ultra else RenderingServer.ENV_SSAO_QUALITY_LOW, not ultra, .5, 2, 50, 300)
	e.ssil_enabled = ultra; e.ssil_radius = 4.0; e.ssil_intensity = .6; e.ssr_enabled = ultra; e.ssr_max_steps = 40; e.ssr_fade_in = .15; e.ssr_fade_out = 2.0
	e.volumetric_fog_enabled = false; e.sdfgi_enabled = false; e.glow_enabled = G.qual > 0; e.glow_intensity = .28; e.glow_bloom = .015
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = .90; e.tonemap_white = 7.0; e.ambient_light_energy = 2.75; e.adjustment_saturation = .97; e.adjustment_contrast = 1.04; s.shadow_opacity = .86; e.fog_density = .0013
	s.light_energy = 1.95; s.light_color = Color(1.0, .945, .85); s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if an and G.sparen < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; s.light_angular_distance = .25 if ultra else 0.0; s.shadow_blur = 1.1; s.shadow_bias = .03; s.shadow_normal_bias = 1.3; s.directional_shadow_split_1 = .06; s.directional_shadow_split_2 = .17; s.directional_shadow_split_3 = .42
	vp.use_debanding = true; vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if vp.scaling_3d_scale < .995 else Viewport.SCALING_3D_MODE_BILINEAR; vp.fsr_sharpness = .3; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if G.mobil and G.sparen < 3 and not ultra else Viewport.SCREEN_SPACE_AA_FXAA if not ultra else Viewport.SCREEN_SPACE_AA_SMAA
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if ultra else (RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if an and not G.mobil else RenderingServer.SHADOW_QUALITY_SOFT_LOW))
