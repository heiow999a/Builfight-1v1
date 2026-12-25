shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// Explosion auf einer dem Blick zugewandten Fläche: glühender Kern, der in Flammenballen zerreißt, zu Ruß abkühlt und weich ausläuft
uniform float u = 0.; uniform sampler2D r : repeat_enable, filter_linear_mipmap;
varying vec2 q; varying float zf;
void vertex() {
	float g = length(MODEL_MATRIX[0].xyz); vec3 m = MODEL_MATRIX[3].xyz; zf = fract(m.x * 3.17 + m.z * 5.31); q = VERTEX.xy; vec4 mv = VIEW_MATRIX * vec4(m, 1.);
	mv.xy += (q + vec2(0., .22)) * g * 1.22; mv.z += g * .35; POSITION = PROJECTION_MATRIX * mv; // etwas zum Betrachter gerückt, damit die Fläche nicht im Wrack steckt
}
void fragment() {
	float d = length(q); vec2 w = q * .23 + zf; float n1 = texture(r, w * (1.1 - .35 * u) + vec2(0., -u * .10)).r, n2 = texture(r, w * 2.6 + vec2(u * .12, -u * .22)).g, n3 = texture(r, w * 6.1 - vec2(0., u * .3)).b;
	float n = n1 * .5 + n2 * .32 + n3 * .18; float form = 1. - d + (n - .5) * 1.25; // wolkiger Umriss statt Kugel
	float dicht = smoothstep(.10, .42, form); float glut = clamp(form * 1.5 + (n2 - .5) * .9 - u * 1.75 + .55, 0., 1.);
	vec3 c = mix(vec3(.055, .045, .04), vec3(.62, .10, .015), smoothstep(.06, .32, glut)); c = mix(c, vec3(1., .42, .07) * 1.3, smoothstep(.28, .56, glut)); c = mix(c, vec3(1., .84, .50) * 1.9, smoothstep(.56, .92, glut));
	ALBEDO = c * mix(.75, 1.15, n3); ALPHA = dicht * (1. - smoothstep(.45, 1., u + (n - .5) * .5)) * smoothstep(1., .80, d) * smoothstep(-.72, -.20, q.y + (n1 - .5) * .5);
}
