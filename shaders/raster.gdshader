shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Feld beim Editieren: eine einzige Fläche, dünner klarer Rand, kaum Füllung
uniform vec4 farbe : source_color = vec4(.6, .8, 1., 1.); uniform float fuell = .15;
void fragment() { vec2 d = min(UV, 1. - UV) / max(fwidth(UV), vec2(1e-5)); float r = min(d.x, d.y); float rand = 1. - smoothstep(1.6, 2.8, r); ALBEDO = farbe.rgb; ALPHA = max(fuell, rand * .95) * farbe.a; }
