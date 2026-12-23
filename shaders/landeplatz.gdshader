shader_type spatial;
// Runder Beton-Landeplatz: Plattenfugen, Randsteine, weißer Kreis und H, feine Risse. UV in Metern ab Mitte
uniform sampler2DArray c : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2DArray n : repeat_enable, filter_linear_mipmap; uniform sampler2D rausch : repeat_enable, filter_linear_mipmap;
uniform float rad = 6.2;
float strich(float d, float b, float w) { return 1. - smoothstep(b - w, b + w, abs(d)); }
void fragment() {
	vec2 p = UV; float r = length(p), w = fwidth(r) * .7 + .002; vec3 z = texture(rausch, p * .13).rgb, y = texture(rausch, p * .9 + .3).rgb; vec3 a = texture(c, vec3(p * .4, 4.)).rgb, k = texture(n, vec3(p * .4, 4.)).rgb;
	a *= vec3(.66, .645, .615) * (.80 + .36 * z.r); float ring = smoothstep(rad - .42 - w, rad - .42 + w, r); // Randsteine
	float wi = atan(p.y, p.x) * 24. / 6.2831853; float fr = strich(fract(wi) - .5 < 0. ? fract(wi) : 1. - fract(wi), .010 * 24. / (6.283 * rad) + .002, fwidth(wi) + .001) * ring * step(fwidth(wi), .4);
	vec2 g = abs(fract(p / 2.9 + .5) - .5) * 2.9; float fu = max(strich(min(g.x, g.y), .010, w) * (1. - ring), max(fr, strich(r - rad + .42, .012, w)));
	float ri = abs(texture(rausch, p * .055 + .17).g - .5 + (y.r - .5) * .05); float riss = (1. - smoothstep(.0015, .005 + w * .2, ri)) * smoothstep(.45, .62, z.b) * (1. - ring);
	float ab = smoothstep(.30, .52, y.g * .6 + z.g * .5); // abgeriebene Farbe
	float kr = strich(r - 3.85, .24, w); vec2 q = abs(p); float ha = max(strich(q.x - .95, .21, w) * step(q.y, 1.65), step(q.x, .95) * strich(q.y, .20, w)); float ma = max(kr, ha) * (.55 + .45 * ab) * (1. - riss);
	a = mix(a, a * 1.12, ring); a = mix(a, vec3(.80, .79, .75) * (.86 + .2 * y.b), ma * .9); a *= 1. - .62 * fu - .5 * riss; a *= mix(1., .72, smoothstep(.62, .8, z.g) * .8); // Flecken
	ALBEDO = a; NORMAL_MAP = vec3(k.xy, 1.); ROUGHNESS = clamp(.82 + (y.g - .5) * .2 - ma * .15, .3, 1.); SPECULAR = .35; AO = 1. - .5 * fu; AO_LIGHT_AFFECT = .3;
}
