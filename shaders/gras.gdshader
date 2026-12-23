shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Kurzes Wiesengras: ein Netz für alle Büschel, INSTANCE_CUSTOM.xy wählt das Bild, .z die Wuchshöhe. Wind, weiches Ausblenden am Rand
uniform sampler2D c : source_color, repeat_disable, filter_linear_mipmap; uniform float weit = 40.; uniform vec3 pos;
varying float h; varying float fern;
void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz; float d = distance(w.xz, CAMERA_POSITION_WORLD.xz); float f = smoothstep(weit, weit * .72, d); h = 1. - UV.y; fern = smoothstep(8., weit, d);
	VERTEX *= f; float t = TIME * 1.5; float s = sin(t + w.x * .35 + w.z * .27) * .6 + sin(t * 2.3 + w.x * 1.1 + VERTEX.x * 2.) * .3; VERTEX.x += s * .055 * h; VERTEX.z += s * .04 * h;
	UV = (UV * vec2(.992, .985) + vec2(.004, .01) + INSTANCE_CUSTOM.xy) * .5; NORMAL = normalize(vec3(0., 1., 0.) + NORMAL * .18);
}
void fragment() {
	vec4 a = texture(c, UV); vec2 g = fwidth(UV) * vec2(textureSize(c, 0)); float l = max(0., .5 * log2(max(dot(g, g), 1e-6))); if (a.a * (1. + l * .30) < .42) discard;
	vec3 gm = mix(a.rgb, vec3(.088, .108, .044), .25 + fern * .75); ALBEDO = gm * COLOR.rgb * mix(1.12, 1.0, fern); ROUGHNESS = .9; SPECULAR = 0.; AO = mix(.74, 1., smoothstep(0., .5, h)); AO_LIGHT_AFFECT = .55; BACKLIGHT = a.rgb * .08 * h * (1. - fern); NORMAL = normalize((VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz);
}
