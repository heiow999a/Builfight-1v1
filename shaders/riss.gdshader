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
	float c = texture(r, u * .20).r; float fein = texture(r, u * .52 + .37).r; float feld = texture(z, u * .11).r * .7 + texture(z, u * .37).g * .3;
	float da = smoothstep(.72 - s * .62, .80 - s * .55, feld);
	float riss = (1. - smoothstep(.02 + .03 * s, .06 + .07 * s, c)) + (1. - smoothstep(.01, .05 + .04 * s, fein)) * .65 * smoothstep(.35, .8, s);
	float bruch = smoothstep(.80, .90, feld * (.62 + s * .5)) * step(.55, s) * .7;
	ALBEDO = vec3(.030, .024, .018); ALPHA = clamp(max(riss * da, bruch), 0., 1.) * .88;
}
