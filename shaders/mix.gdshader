shader_type spatial;
//KLEIN
// Zwei Fotoscans, über Rauschen gemischt: Putz bricht auf und legt Ziegel frei, Dielen tragen Schutt. COLOR.r = Schaden, COLOR.a = Himmelsanteil
uniform sampler2D ac : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D an : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bc : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bn : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rausch : repeat_enable, filter_linear_mipmap;
uniform vec2 sa = vec2(.35); uniform vec2 sb = vec2(.5); uniform vec3 ta : source_color = vec3(1.); uniform vec3 tb : source_color = vec3(1.);
uniform float grenze = .62; uniform float kante = .018; uniform float relief = 1.; uniform float satt = 1.; uniform float sattb = 1.; uniform float raum = 0.;
varying float seed;
void vertex() { seed = COLOR.g * 37.; }
float feld(vec2 u) { return texture(rausch, u * .085 + seed).r * .62 + texture(rausch, u * .31 + seed * 1.7).g * .26 + texture(rausch, u * 1.3).b * .12; }
void fragment() {
	vec2 u = UV;
#ifdef KLEIN
	vec3 z1 = texture(rausch, u * .085 + seed).rgb, z2 = texture(rausch, u * .37 + seed * 1.7).rgb; float f = z1.r * .62 + z2.g * .26 + z2.b * .12 + (COLOR.r - .5) * .34;
#else
	float f = feld(u) + (COLOR.r - .5) * .34;
#endif
	 float m = smoothstep(grenze - kante, grenze + kante, f);
	vec3 a = texture(ac, u * sa).rgb, b = texture(bc, u * sb).rgb, k = texture(an, u * sa).rgb, l = texture(bn, u * sb).rgb;
	// Bruchkante des Putzes: Normale kippt, darunter Schattenfuge
#ifdef KLEIN
	vec2 g = vec2(0.); float dz = z2.r;
#else
	float e = .012; vec2 g = vec2(feld(u + vec2(e, 0.)) - feld(u - vec2(e, 0.)), feld(u + vec2(0., e)) - feld(u - vec2(0., e))) / e; float dz = texture(rausch, u * vec2(.5, .07) + seed).g;
#endif
	float rand = smoothstep(grenze - kante * 3., grenze, f) * (1. - smoothstep(grenze, grenze + kante * 4., f));
	vec3 dreck = mix(vec3(1.), vec3(.66, .64, .60), smoothstep(.50, .82, dz) * .45);
	a = mix(vec3(dot(a, vec3(.3, .6, .1))), a, satt); b = mix(vec3(dot(b, vec3(.3, .6, .1))), b, sattb);
	ALBEDO = mix(a * ta * dreck, b * tb, m) * (1. - .45 * rand * relief * step(grenze, f)) * mix(1., COLOR.b * 2., .5);
	vec2 q = mix(k.xy, l.xy, m) * 2. - 1.; q += vec2(-g.x, g.y) * .22 * rand * relief;
	NORMAL_MAP = vec3(clamp(q, -1., 1.) * .5 + .5, 1.); ROUGHNESS = mix(k.z, l.z, m); SPECULAR = .35 * COLOR.a; AO = COLOR.a * (1. - .35 * rand * relief * step(grenze, f)); AO_LIGHT_AFFECT = .3;
	EMISSION = ALBEDO * vec3(1., .985, .96) * COLOR.a * raum; // gestreutes Raumlicht, das der Himmel allein nicht liefert
}
