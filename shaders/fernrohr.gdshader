shader_type canvas_item;
// Zielfernrohr: runder Ausschnitt mit weichem Rand, feines Fadenkreuz mit Abstandsmarken
uniform vec2 mass = vec2(1280., 720.); uniform float mx = 640.;
void fragment() {
	vec2 p = UV * mass - vec2(mx, mass.y * .5); float R = mass.y * .485, d = length(p), px = max(fwidth(p.x), .001);
	float a = max(smoothstep(R - px * 1.5, R, d), smoothstep(R * .80, R, d) * .55);
	vec2 q = abs(p); float dick = mass.y * .0038, fein = max(mass.y * .0009, px * .6);
	float innen = step(d, R); float w = step(R * .30, max(q.x, q.y));
	float linie = max(smoothstep(px, 0., q.y - mix(fein, dick, w)), smoothstep(px, 0., q.x - mix(fein, dick, w))) * step(R * .012, d);
	float schritt = R * .06; float k = abs(fract(q.y / schritt + .5) - .5) * schritt; float marke = step(q.y, R * .28) * step(schritt * .5, q.y) * smoothstep(px, 0., k - fein) * step(q.x, R * .018);
	float k2 = abs(fract(q.x / schritt + .5) - .5) * schritt; marke = max(marke, step(q.x, R * .28) * step(schritt * .5, q.x) * smoothstep(px, 0., k2 - fein) * step(q.y, R * .018));
	float punkt = smoothstep(px, 0., d - mass.y * .0022);
	COLOR = vec4(vec3(.75, .06, .04) * punkt, max(a, max(max(linie, marke) * innen * .9, punkt)));
}
