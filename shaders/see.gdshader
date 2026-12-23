shader_type spatial;
// See: zwei laufende Wellenbilder, in der Ferne ruhig
uniform sampler2D r : repeat_enable, filter_linear_mipmap_anisotropic; varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec2 u = w.xz; float nah = smoothstep(140., 10., -VERTEX.z); vec2 g = (texture(r, u * .021 + TIME * vec2(.004, .006)).rg - .5) * .9 + (texture(r, u * .083 - TIME * vec2(.011, .007)).gb - .5) * .8 * nah;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(g.x * .20, 1., g.y * .20)), 0.)).xyz); ALBEDO = mix(vec3(.022, .060, .072), vec3(.05, .10, .085), texture(r, u * .012).b); ROUGHNESS = .08; SPECULAR = .7;
}
