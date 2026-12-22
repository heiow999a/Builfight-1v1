shader_type spatial;
// Eigene Modelle: c Farbe, n Relief + Rauheit (blau), m Metall (rot) + Leuchten (grün); licht = Raumlicht, kante = Seltenheitsschimmer
uniform sampler2D c : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D n : hint_default_white, filter_linear_mipmap_anisotropic; uniform sampler2D m : hint_default_black, filter_linear_mipmap;
uniform float licht = 1.; uniform vec4 kante : source_color = vec4(0.);
void fragment() {
	vec3 a = texture(c, UV).rgb, k = texture(n, UV).rgb; vec2 q = texture(m, UV).rg; float f = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.);
	ALBEDO = a * licht; NORMAL_MAP = vec3(k.xy, 1.); ROUGHNESS = k.z; METALLIC = q.r * .85; SPECULAR = .32; EMISSION = a * q.g * 1.9 + kante.rgb * kante.a * f;
}
