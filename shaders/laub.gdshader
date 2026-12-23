shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Pflanzenkarten aus Fotoscans: Wind, Alphatest mit Entfernungsausgleich, Durchlicht
uniform sampler2D c : source_color, repeat_disable, filter_linear_mipmap_anisotropic; uniform float wind = 1.; uniform float durch = .35; uniform float hell = 1.; uniform float schnitt = .42; uniform float von = 0.; uniform float schein = .75; uniform float bild = 0.; uniform float art = 0.; uniform vec3 ton : source_color = vec3(1.);
varying float ao;
void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz; if (von > 0. && distance(w.xz, CAMERA_POSITION_WORLD.xz) < von) VERTEX = vec3(0.);
	if (art > 0.) UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw; // Fernbäume: alle Arten in einem Netz
	if (bild > 0.) { mat3 im = inverse(mat3(MODEL_MATRIX)); vec3 r = normalize(im * INV_VIEW_MATRIX[0].xyz), u = normalize(im * INV_VIEW_MATRIX[1].xyz); u = normalize(mix(u, vec3(0., 1., 0.), .5)); VERTEX += r * CUSTOM0.x + u * CUSTOM0.y; }
	float t = TIME * 1.1 + w.x * .13 + w.z * .17; float k = UV2.x * wind;
	VERTEX.x += (sin(t) * .6 + sin(t * 2.7 + VERTEX.y * 1.3 + VERTEX.z) * .35) * k; VERTEX.z += (cos(t * .83) * .5 + sin(t * 3.1 + VERTEX.x) * .3) * k; ao = UV2.y;
}
void fragment() {
	vec4 a = texture(c, UV); vec2 g = fwidth(UV) * vec2(textureSize(c, 0)); float l = max(0., .5 * log2(max(dot(g, g), 1e-6))); float al = a.a * (1. + l * .28); if (al < schnitt) discard;
	ALBEDO = a.rgb * COLOR.rgb * ton * hell * 1.15; ROUGHNESS = .85; SPECULAR = .04; AO = ao; AO_LIGHT_AFFECT = .5; BACKLIGHT = a.rgb * COLOR.rgb * ton * durch * ao; EMISSION = ALBEDO * schein * (.4 + .6 * ao); if (!FRONT_FACING) NORMAL = -NORMAL;
}
