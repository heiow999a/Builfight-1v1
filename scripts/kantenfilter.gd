class_name Kantenfilter
extends CanvasLayer
# Kantenglättung als letzter Bildschritt (FXAA-Verfahren) für den OpenGL-Weg auf Android: MSAA zusammen mit Skalierung oder Glow hat dort in Godot 4.6
# ein Speicherleck, und das eingebaute FXAA gibt es nur unter Vulkan. Liegt unter der Anzeige, Schrift und Knöpfe bleiben unberührt.
var bild := ColorRect.new()
const CODE := "shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D s : hint_screen_texture, filter_linear, repeat_disable;
float h(vec3 c) { return dot(c, vec3(.299, .587, .114)); }
void fragment() {
	vec2 p = SCREEN_PIXEL_SIZE; vec3 m = textureLod(s, SCREEN_UV, 0.).rgb; float hm = h(m);
	float a = h(textureLod(s, SCREEN_UV + vec2(-1., -1.) * p, 0.).rgb), b = h(textureLod(s, SCREEN_UV + vec2(1., -1.) * p, 0.).rgb), c = h(textureLod(s, SCREEN_UV + vec2(-1., 1.) * p, 0.).rgb), d = h(textureLod(s, SCREEN_UV + vec2(1., 1.) * p, 0.).rgb);
	float lo = min(hm, min(min(a, b), min(c, d))), hi = max(hm, max(max(a, b), max(c, d)));
	if (hi - lo < max(.035, hi * .11)) { COLOR = vec4(m, 1.); }
	else {
		vec2 r = vec2(-((a + b) - (c + d)), (a + c) - (b + d)); float k = max((a + b + c + d) * .03125, .0078125);
		r = clamp(r / (min(abs(r.x), abs(r.y)) + k), vec2(-8.), vec2(8.)) * p;
		vec3 x = .5 * (textureLod(s, SCREEN_UV + r * (1. / 3. - .5), 0.).rgb + textureLod(s, SCREEN_UV + r * (2. / 3. - .5), 0.).rgb);
		vec3 y = x * .5 + .25 * (textureLod(s, SCREEN_UV - r * .5, 0.).rgb + textureLod(s, SCREEN_UV + r * .5, 0.).rgb); float hy = h(y);
		COLOR = vec4((hy < lo || hy > hi) ? x : y, 1.);
	}
}"
func _init() -> void:
	layer = 0; var sh := Shader.new(); sh.code = CODE; var m := ShaderMaterial.new(); m.shader = sh; bild.material = m; bild.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); bild.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(bild); visible = false
func an(x: bool) -> void:
	if visible != x: visible = x
