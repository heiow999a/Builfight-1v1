shader_type spatial;
// Eigene harte Modelle (Flugzeug, Hubschrauber): c Farbe | n Relief (rg) + Rauheit (b) | m Metall (r), Verdeckung (g)
// Feinrelief und Schmutz kommen kachelbar dazu, damit der Lack auch ganz nah scharf bleibt.
uniform sampler2D c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D n : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D m : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform sampler2D rausch : repeat_enable, filter_linear_mipmap;
uniform float korn = .10; uniform float klar = 0.; // klar: Klarlack (Spiegelung unabhängig vom Metallwert)
varying vec3 ort;
void vertex() { ort = VERTEX; }
void fragment() {
	vec3 a = texture(c, UV).rgb, k = texture(n, UV).rgb, q = texture(m, UV).rgb; vec2 u = vec2(ort.x + ort.z * .7, ort.y + ort.z * .36);
	float g = texture(rausch, u * .9).g - .5, f = texture(rausch, u * 6.).b - .5; a *= 1. + (g * .8 + f) * korn * 2.; float ao = q.g;
	ALBEDO = a; NORMAL_MAP = vec3(k.xy, 1.); ROUGHNESS = clamp(k.z + g * .10 + f * .10, .04, 1.); METALLIC = q.r; SPECULAR = mix(.5, .8, klar); AO = ao; AO_LIGHT_AFFECT = .35;
}
