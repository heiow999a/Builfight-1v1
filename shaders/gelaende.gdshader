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
void fragment() { // sparsame Fassung: ein Rauschzugriff, je Belag ein Farbbild, ein gemeinsames Relief
	vec4 s = texture(karte, UV); vec2 p = w.xz; vec3 z = texture(rausch, p * .045).rgb; float bruch = (z.r - .5) * .7 + (z.g - .5) * .6 + (z.b - .5) * .35;
	float as = smoothstep(.44, .54, s.r + bruch * .16), er = smoothstep(.3, .62, s.g + bruch * .9), wa = smoothstep(.3, .7, bruch * .8 + smoothstep(.86, .74, steil) * .9); er = max(er, smoothstep(.66, .78, z.r * .6 + z.g * .45) * .55);
	float fern = smoothstep(18., 90., -VERTEX.z); vec3 g = texture(gc, p * mix(.27, .20, .5)).rgb * mix(vec3(.45, .575, .37), vec3(.60, .655, .45), z.r) * .76;
	vec3 c = mix(mix(g, texture(wc, p * .27).rgb * vec3(.80, .86, .82), wa), texture(ec, p * .31).rgb * vec3(.92, .89, .85), er); vec3 ks = texture(fl, vec3(p * .8, 14.)).rgb; c = mix(c, ks * vec3(.80, .74, .66), smoothstep(.50, .85, s.g) * smoothstep(.42, .60, z.g) * (1. - as) * .8); { float fd = smoothstep(.25, .45, s.b); float re = .5 + .5 * sin(p.x * 6.2831853 / (s.b > .8 ? .85 : .5)); vec3 fc = (s.b > .8 ? vec3(.12, .17, .055) : vec3(.42, .30, .12)) * (.62 + .5 * re * smoothstep(60., 15., -VERTEX.z) + .3 * z.g); c = mix(c, fc, fd * .9); } vec3 a = texture(tc, p * .185).rgb; float ran = as * (1. - as) * 4.; c = mix(c, mix(vec3(dot(a, vec3(.33))), a, .35) * mix(.82, 1.12, z.r), as);
	vec3 n = texture(en, p * .31).rgb; c = mix(vec3(dot(c, vec3(.3, .6, .1))), c, .95); ALBEDO = c * (1. - .3 * ran); NORMAL_MAP = vec3(n.xy, 1.); NORMAL_MAP_DEPTH = mix(.8, .15, fern) * (1. - as * .6); ROUGHNESS = .92; SPECULAR = .2; AO = s.a; AO_LIGHT_AFFECT = .3;
}
#else
void fragment() {
	vec4 s = texture(karte, UV); vec2 p = w.xz; float r1 = texture(rausch, p * .021).r, r2 = texture(rausch, p * .13).g, r3 = texture(rausch, p * .55).b; float bruch = (r1 - .5) * .5 + (r2 - .5) * .7 + (r3 - .5) * .35;
	float as = smoothstep(.44, .54, s.r + bruch * .16), er = smoothstep(.3, .62, s.g + bruch * .9) , wa = smoothstep(.3, .7, bruch * .8 + smoothstep(.86, .74, steil) * .9);
	// kahle Stellen in der Wiese
	er = max(er, smoothstep(.68, .8, r1 * .6 + r2 * .45) * .75);
	float d = -VERTEX.z; float fern = smoothstep(18., 90., d);
	vec3 g = mix(texture(gc, p * .30).rgb, texture(gc, p * .047).rgb, .35 + .4 * fern); g *= mix(vec3(.45, .575, .37), vec3(.60, .655, .45), r1) * .76;
	vec3 e = mix(texture(ec, p * .33).rgb, texture(ec, p * .06).rgb, .3 + .4 * fern) * vec3(1.0, .97, .92) * .92; vec3 f = texture(wc, p * .27).rgb * vec3(.80, .86, .82);
	vec2 at = p * .185; vec3 a = texture(tc, at).rgb; float grau = dot(a, vec3(.33)); a = mix(vec3(grau), a, .35) * vec3(1.0, .99, .97) * mix(.82, 1.12, r1); a *= mix(1., .8, smoothstep(.55, .75, r2));
	vec3 c = mix(g, f, wa); vec3 n = mix(texture(gn, p * .30).rgb, texture(wn, p * .27).rgb, wa); c = mix(c, e, er); n = mix(n, texture(en, p * .33).rgb, er); vec3 ks = texture(fl, vec3(p * .8, 14.)).rgb; c = mix(c, ks * vec3(.80, .74, .66), smoothstep(.50, .85, s.g) * smoothstep(.40, .60, r2) * .8); { float fd = smoothstep(.25, .45, s.b); float re = .5 + .5 * sin(p.x * 6.2831853 / (s.b > .8 ? .85 : .5)); vec3 fc = (s.b > .8 ? vec3(.12, .17, .055) : vec3(.42, .30, .12)) * (.62 + .5 * re * smoothstep(60., 15., -VERTEX.z) + .3 * r2); c = mix(c, fc, fd * .9); } float ran = as * (1. - as) * 4.; c = mix(c, a, as); n = mix(n, texture(tn, at).rgb, as);
	ALBEDO = c * (1. - .3 * ran); NORMAL_MAP = vec3(n.xy, 1.); NORMAL_MAP_DEPTH = mix(1.1, .3, fern); ROUGHNESS = max(n.z, .72); SPECULAR = .25; AO = s.a; AO_LIGHT_AFFECT = .3;
}
#endif
