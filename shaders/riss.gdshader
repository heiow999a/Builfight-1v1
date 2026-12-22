shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// Risse über beschädigten Teilen: breiten sich mit s (0 bis 1) von einzelnen Stellen über die ganze Fläche aus
uniform sampler2D r : repeat_enable, filter_linear_mipmap;
uniform sampler2D z : repeat_enable, filter_linear_mipmap;
uniform float s = .5;
varying vec3 w; varying vec3 n;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; n = mat3(MODEL_MATRIX) * NORMAL; }
void fragment() {
	vec3 a = abs(n); vec2 u = a.y > .65 ? w.xz : (a.x > a.z ? w.zy : w.xy);
	vec2 v = u + (vec2(texture(z, u * .9).r, texture(z, u * .9 + .4).r) - .5) * .35;
	float c = texture(r, v * .13).r; float fein = texture(r, v * .31 + .37).r; float feld = texture(z, u * .13).r * .65 + texture(z, u * .41).g * .35;
	float da = smoothstep(.70 - s * .42, .82 - s * .36, feld);
	float riss = (1. - smoothstep(.002, .012 + .016 * s, c)) + (1. - smoothstep(.002, .010 + .014 * s, fein)) * .7 * smoothstep(.45, .9, s);
	float bruch = smoothstep(.66, .74, feld * (.70 + s * .32)) * step(.55, s) * .45;
	ALBEDO = vec3(.030, .024, .018); ALPHA = clamp(max(riss * da, bruch), 0., 1.) * .88;
}
