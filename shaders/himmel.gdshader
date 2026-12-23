shader_type sky;
// Himmelsfoto (nur obere Hälfte gespeichert), darunter Dunst und Bodenfarbe
uniform sampler2D b : source_color, repeat_enable, filter_linear; uniform float dreh = 0.; uniform vec3 boden : source_color = vec3(.33, .33, .27); uniform float kraft = 1.;
float kamm(float a, float s) { return .5 + .22 * sin(a * 3. + s) + .16 * sin(a * 7. + s * 2.3) + .09 * sin(a * 17. + s * 4.1) + .05 * sin(a * 41. + s * 1.7); } // geschlossene Hügellinie rund um den Horizont
float wipfel(float a, float n) { float x = a * n / 6.2831853; float f = fract(x), i = mod(floor(x), n); float z = fract(sin(i * 12.9898) * 43758.5453); return (1. - abs(f - .5) * 2.) * (.35 + .65 * z); } // Baumspitzen
void sky() {
	float h = asin(clamp(EYEDIR.y, -1., 1.)) / PI; float u = atan(EYEDIR.x, -EYEDIR.z) / TAU + .5 + dreh; float v = (.5 - h) / .53;
	vec3 a = textureLod(b, vec2(u, clamp(v, .001, .94)), 0.).rgb; a = a / max(1. - a, vec3(.12));
	float gl = dot(a, vec3(.3, .5, .2)); a = mix(a, vec3(gl) * vec3(.94, 1., 1.05), .34) * 1.12 + vec3(.035, .045, .055); // weniger sattes Blau, leichter Dunst
	if (!AT_CUBEMAP_PASS) { a *= .82; a = a / (1. + max(a - .55, vec3(0.)) * .75); } vec3 dunst = vec3(.56, .64, .72); a = mix(a, dunst, smoothstep(.075, .0, h) * .75); if (!AT_CUBEMAP_PASS) { // zwei bewaldete Hügelketten im Dunst
		float el = h * PI, az = atan(EYEDIR.x, -EYEDIR.z); float k1 = .045 + .085 * kamm(az, 1.3) + .0022 * wipfel(az, 900.), k2 = .022 + .055 * kamm(az, 4.7) + .0045 * wipfel(az, 620.);
		a = mix(a, vec3(.47, .555, .62), smoothstep(k1 + .0010, k1 - .0010, el) * .93); a = mix(a, vec3(.375, .455, .475) * (.92 + .16 * wipfel(az, 210.)), smoothstep(k2 + .0008, k2 - .0008, el) * .95); a = mix(a, dunst, smoothstep(.030, -.004, el) * .55);
	}
	COLOR = mix(a, AT_CUBEMAP_PASS ? boden * 1.7 : dunst * vec3(.80, .84, .86), smoothstep(.0, -.03, h)) * kraft; // unter dem Horizont Dunst statt Boden, sonst liegt beim Flug ein braunes Band um die Karte
}
