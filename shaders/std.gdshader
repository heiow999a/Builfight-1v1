shader_type spatial;
// Ein Fotoscan-Material. COLOR.rgb Tönung, COLOR.a vorberechneter Himmelsanteil (Raumlicht/Kontaktschatten)
uniform sampler2D c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D n : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic; // xy Normale, z Rauheit
uniform vec2 scale = vec2(.4); uniform vec3 tint : source_color = vec3(1.); uniform float metal = 0.; uniform float nstr = 1.; uniform float sat = 1.; uniform float raum = 0.;
void fragment() {
	vec2 u = UV * scale; vec3 a = texture(c, u).rgb; vec3 k = texture(n, u).rgb;
	a = mix(vec3(dot(a, vec3(.3, .6, .1))), a, sat);
	ALBEDO = a * tint * COLOR.rgb; NORMAL_MAP = vec3(k.xy, 1.); NORMAL_MAP_DEPTH = nstr; ROUGHNESS = k.z; METALLIC = metal; SPECULAR = .4 * COLOR.a; AO = COLOR.a; AO_LIGHT_AFFECT = .3;
	EMISSION = ALBEDO * vec3(1., .985, .96) * COLOR.a * raum; // gestreutes Raumlicht, das der Himmel allein nicht liefert
}
