shader_type canvas_item;
// Große Karte: Luftbild aus Höhen (Schattierung, Höhenlinien), Bodenkarte (Höfe, Wege, Ufer) und Wasser
uniform sampler2D hoehe : repeat_disable, filter_linear; uniform sampler2D karte : repeat_disable, filter_linear; uniform sampler2D rausch : repeat_enable, filter_linear_mipmap;
uniform float groesse = 1920.; uniform float punkte = 481.; uniform vec2 mitte; uniform float weite = 632.;
float h(vec2 w) { return texture(hoehe, (w + groesse * .5) / 4. / punkte + .5 / punkte).r; }
void fragment() {
	vec2 w = mitte + (UV - .5) * 2. * weite; float e = 3.; float c = h(w); vec2 g = vec2(h(w + vec2(e, 0.)) - h(w - vec2(e, 0.)), h(w + vec2(0., e)) - h(w - vec2(0., e))) / (2. * e);
	float s = dot(normalize(vec3(-g.x * 2.2, 1., -g.y * 2.2)), normalize(vec3(-.55, .75, -.55))); vec4 k = texture(karte, w / groesse + .5); vec3 r = texture(rausch, w * .012).rgb; float fein = texture(rausch, w * .09).g;
	vec3 a = mix(vec3(.155, .215, .125), vec3(.27, .33, .175), smoothstep(.35, .65, r.r)); a = mix(a, vec3(.36, .36, .20), smoothstep(.56, .74, r.g) * .55); a *= (.55 + .62 * s) * (.86 + .28 * fein);
	a = mix(a, vec3(.40, .36, .32) * (.5 + .6 * s), smoothstep(.55, .95, length(g)));
	a = mix(a, vec3(.42, .37, .27) * (.7 + .4 * fein), clamp(k.g, 0., 1.) * .7);
	float l = abs(fract(c / 5.) - .5) / max(fwidth(c / 5.), .0001); a *= mix(.86, 1., smoothstep(.0, 1.1, .5 / max(fwidth(c / 5.), .0001) - l)); // Höhenlinien
	a = mix(a, vec3(.30, .33, .20) * (.7 + .4 * fein), smoothstep(-.6, -3., c) * .5); // feuchte Senken
	COLOR = vec4(a, 1.);
}
