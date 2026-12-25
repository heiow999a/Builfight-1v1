shader_type spatial;
//KLEIN
uniform sampler2D karte : repeat_disable, filter_linear; // r Asphalt, g Erdweg, b Waldboden, a Himmelsanteil
uniform sampler2D gc : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D gn : repeat_enable, filter_linear_mipmap;
uniform sampler2D wc : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D wn : repeat_enable, filter_linear_mipmap;
uniform sampler2D ec : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D en : repeat_enable, filter_linear_mipmap;
uniform sampler2D tc : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D tn : repeat_enable, filter_linear_mipmap;
uniform sampler2DArray fl : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Lage 14: Kies
uniform sampler2D rausch : repeat_enable, filter_linear_mipmap; uniform float groesse = 1024.; uniform vec2 versatz = vec2(0.); // versatz: Mitte der Bodenkarte (Spawninsel)
varying vec3 w; varying float steil;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; UV = (w.xz - versatz) / groesse + .5; steil = NORMAL.y; }
#ifdef KLEIN
// Beläge mischen sich nach ihrer Höhe (Verfahren aus Terrain3D, MIT, TokisanGames): Halme und Steine ragen durch, statt dass beide Bilder verschwimmen
float lage(float q, float h) { return q * exp2(15. * (q + h)); }
void fragment() { // sparsame Fassung: neun Bildzugriffe statt fünfzehn
	vec4 s = texture(karte, UV); vec2 p = w.xz; vec3 z = texture(rausch, p * .045).rgb; float gr = texture(rausch, p.yx * .0085).r; // gr: große Farbinseln, brechen die Wiederholung
	float bruch = (z.r - .5) * .35 + (z.g - .5) * .35, d = -VERTEX.z, fern = smoothstep(18., 90., d);
	float as = smoothstep(.44, .54, s.r + bruch * .10), er = smoothstep(.22, .78, s.g + bruch * .7), wa = smoothstep(.35, .75, (gr - .5) * .9 + bruch * .5 + smoothstep(.86, .74, steil) * .9); er = max(er, smoothstep(.62, .80, gr * .75 + z.r * .30) * .42);
	vec3 gx = texture(gc, p * .24).rgb, wx = texture(wc, p * .27).rgb, ex = texture(ec, p * .31).rgb, ks = texture(fl, vec3(p * .8, 14.)).rgb, ax = texture(tc, p * .185).rgb;
	float ki = smoothstep(.55, .95, s.g) * (1. - as) * .55; // Kies in der Wegmitte
	float vg = lage(max(1. - er - wa * .8, .02), gx.g * .55 + .10), vw = lage(wa * (1. - er) + .001, wx.g * 1.2), ve = lage(er * (1. - ki) + .001, ex.g * .8), vk = lage(ki + .001, ks.g * .75); float su = vg + vw + ve + vk;
	vec3 g = gx * mix(vec3(.37, .56, .33), vec3(.54, .655, .43), gr) * mix(.70, .82, z.b);
	vec3 c = (g * vg + wx * vec3(.86, .88, .82) * vw + ex * vec3(.90, .87, .82) * mix(.86, 1.06, gr) * ve + ks * vec3(.80, .75, .68) * vk) / su;
	{ float fd = smoothstep(.25, .45, s.b); float re = .5 + .5 * sin(p.x * 6.2831853 / (s.b > .8 ? .85 : .5)); vec3 fc = (s.b > .8 ? vec3(.12, .17, .055) : vec3(.42, .30, .12)) * (.62 + .5 * re * smoothstep(60., 15., d) + .3 * z.g); c = mix(c, fc, fd * .9); }
	float rn = as * (1. - as) * 4.; c = mix(c, mix(vec3(dot(ax, vec3(.33))), ax, .35) * mix(.84, 1.10, z.r) * mix(.92, 1.06, gr), as);
	vec3 n = texture(en, p * .31).rgb; float erdig = (ve + vk) / su; ALBEDO = c * (1. - .3 * rn); NORMAL_MAP = vec3(n.xy, 1.); NORMAL_MAP_DEPTH = mix(.55 + .75 * erdig, .15, fern) * (1. - as * .6); ROUGHNESS = .92; SPECULAR = .06; AO = s.a; AO_LIGHT_AFFECT = .3;
}
#else
void fragment() {
	vec4 s = texture(karte, UV); vec2 p = w.xz; float r1 = texture(rausch, p * .021).r, r2 = texture(rausch, p * .13).g, r3 = texture(rausch, p * .55).b; float bruch = (r1 - .5) * .5 + (r2 - .5) * .7 + (r3 - .5) * .35;
	float as = smoothstep(.44, .54, s.r + bruch * .16), er = smoothstep(.3, .62, s.g + bruch * .9) , wa = smoothstep(.3, .7, bruch * .8 + smoothstep(.86, .74, steil) * .9);
	// kahle Stellen in der Wiese
	er = max(er, smoothstep(.68, .8, r1 * .6 + r2 * .45) * .75);
	float d = -VERTEX.z; float fern = smoothstep(18., 90., d);
	vec3 g = mix(texture(gc, p * .30).rgb, texture(gc, p * .047).rgb, .35 + .4 * fern); g *= mix(vec3(.40, .60, .37), vec3(.52, .655, .43), r1) * .76;
	vec3 e = mix(texture(ec, p * .33).rgb, texture(ec, p * .06).rgb, .3 + .4 * fern) * vec3(1.0, .97, .92) * .92; vec3 f = texture(wc, p * .27).rgb * vec3(.80, .86, .82);
	vec2 at = p * .185; vec3 a = texture(tc, at).rgb; float grau = dot(a, vec3(.33)); a = mix(vec3(grau), a, .35) * vec3(1.0, .99, .97) * mix(.82, 1.12, r1); a *= mix(1., .8, smoothstep(.55, .75, r2));
	vec3 c = mix(g, f, wa); vec3 n = mix(texture(gn, p * .30).rgb, texture(wn, p * .27).rgb, wa); c = mix(c, e, er); n = mix(n, texture(en, p * .33).rgb, er); vec3 ks = texture(fl, vec3(p * .8, 14.)).rgb; c = mix(c, ks * vec3(.80, .74, .66), smoothstep(.50, .85, s.g) * smoothstep(.40, .60, r2) * .8); { float fd = smoothstep(.25, .45, s.b); float re = .5 + .5 * sin(p.x * 6.2831853 / (s.b > .8 ? .85 : .5)); vec3 fc = (s.b > .8 ? vec3(.12, .17, .055) : vec3(.42, .30, .12)) * (.62 + .5 * re * smoothstep(60., 15., -VERTEX.z) + .3 * r2); c = mix(c, fc, fd * .9); } float ran = as * (1. - as) * 4.; c = mix(c, a, as); n = mix(n, texture(tn, at).rgb, as);
	ALBEDO = c * (1. - .3 * ran); NORMAL_MAP = vec3(n.xy, 1.); NORMAL_MAP_DEPTH = mix(1.1, .3, fern); ROUGHNESS = max(n.z, .72); SPECULAR = .1; AO = s.a; AO_LIGHT_AFFECT = .3;
}
#endif
