shader_type sky;
// Himmelsfoto (nur obere Hälfte gespeichert), darunter Dunst und Bodenfarbe
uniform sampler2D b : source_color, repeat_enable, filter_linear; uniform float dreh = 0.; uniform vec3 boden : source_color = vec3(.33, .33, .27); uniform float kraft = 1.;
void sky() {
	float h = asin(clamp(EYEDIR.y, -1., 1.)) / PI; float u = atan(EYEDIR.x, -EYEDIR.z) / TAU + .5 + dreh; float v = (.5 - h) / .53;
	vec3 a = textureLod(b, vec2(u, clamp(v, .001, .94)), 0.).rgb; a = a / max(1. - a, vec3(.12));
	float gl = dot(a, vec3(.3, .5, .2)); a = mix(a, vec3(gl) * vec3(.94, 1., 1.05), .34) * 1.12 + vec3(.035, .045, .055); // weniger sattes Blau, leichter Dunst
	vec3 dunst = vec3(.60, .68, .76); a = mix(a, dunst, smoothstep(.075, .0, h) * .75); COLOR = mix(a, boden, smoothstep(.0, -.03, h)) * kraft;
}
