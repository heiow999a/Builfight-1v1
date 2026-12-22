shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Goldener Schimmer über Kisten: Randlicht und eine wandernde Glanzbahn
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() { float f = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.); float z = fract((w.x + w.z) * .35 + w.y * .8 - TIME * .35); float b = smoothstep(.0, .06, z) * smoothstep(.16, .06, z); float p = .75 + .25 * sin(TIME * 2.6); ALBEDO = vec3(1., .68, .20) * (f * .85 * p + b * .75 + .10 * p); }
