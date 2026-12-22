class_name Licht
# Sonne, Himmelsfoto, Dunst, Farbabstimmung
static func aufbauen(p: Node3D) -> Array:
	var we := WorldEnvironment.new(); var e := Environment.new(); var sk := Sky.new(); var pm := PanoramaSkyMaterial.new(); pm.panorama = load("res://himmel/himmel.hdr"); pm.energy_multiplier = 1.0; sk.sky_material = pm; sk.radiance_size = Sky.RADIANCE_SIZE_128
	e.background_mode = Environment.BG_SKY; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 1.95; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.background_energy_multiplier = .84
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = .92; e.tonemap_white = 6.0
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_EXPONENTIAL; e.fog_light_color = Color(.56, .62, .68); e.fog_density = .0014; e.fog_sky_affect = .12; e.fog_aerial_perspective = .25; e.fog_sun_scatter = .08
	e.adjustment_enabled = true; e.adjustment_contrast = 1.08; e.adjustment_saturation = .80
	e.glow_enabled = G.qual == 2; e.glow_intensity = .35; e.glow_strength = .9; e.glow_bloom = .02; e.glow_hdr_threshold = 1.1; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT # dezent, nur Quality
	var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0, .12, .30, .55, .80, 1]); gr.colors = PackedColorArray([Color(.062, .057, .050), Color(.165, .158, .145), Color(.335, .328, .310), Color(.560, .555, .535), Color(.775, .775, .765), Color(.955, .960, .965)]); var gt := GradientTexture1D.new(); gt.gradient = gr; gt.width = 256; e.adjustment_color_correction = gt # Tiefen angehoben und leicht warm, Lichter weich
	we.environment = e; p.add_child(we)
	var s := DirectionalLight3D.new(); s.light_color = Color(1.0, .925, .80); s.light_energy = 1.25; s.shadow_enabled = true; s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if G.qual > 0 else DirectionalLight3D.SHADOW_ORTHOGONAL; s.directional_shadow_max_distance = [45.0, 80.0, 120.0][G.qual]; s.directional_shadow_split_1 = .22; s.directional_shadow_blend_splits = true; s.shadow_bias = .04; s.shadow_normal_bias = 1.2; s.shadow_blur = 1.4; s.light_angular_distance = 0.0
	# Sonne steht dort, wo der helle Fleck im Himmelsfoto liegt
	s.rotation = Vector3(deg_to_rad(-38), deg_to_rad(float(G.args.get("sonne", "35"))), 0); p.add_child(s); return [e, s]
