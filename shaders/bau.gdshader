shader_type spatial;
//KLEIN
// EIN Material für alles Gebaute (Häuser, Zäune, Möbel, Bauteile): 16 Oberflächen als Textur-Array.
// UV fertig skaliert, UV2.x = Lage (32 Fensterglas, 48 Lampe), UV2.y = Raumlicht, COLOR.rgb Tönung (sRGB), COLOR.a Himmelsanteil
uniform sampler2DArray c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray n : repeat_enable, filter_linear_mipmap;
uniform sampler2D rausch : repeat_enable, filter_linear_mipmap;
varying flat float lage; varying vec3 ton; varying vec2 gross;
void vertex() {
	lage = UV2.x; ton = pow(COLOR.rgb, vec3(2.2)); vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; gross = abs(NORMAL.y) > .7 ? w.xz : vec2(w.x + w.z, w.y);
}
void fragment() {
	float ao = COLOR.a;
	if (lage > 40.) { ALBEDO = ton; EMISSION = ton * 1.6; ROUGHNESS = .6; }
	else if (lage > 30.) { ALBEDO = ton * .5; ROUGHNESS = .07; SPECULAR = .9; METALLIC = .25; AO = max(ao, .7); }
	else {
		vec3 u = vec3(UV, lage); vec3 a = texture(c, u).rgb, k = texture(n, u).rgb;
		// großflächige, je Haus andere Tönung statt wiederholter Flecken
#ifdef KLEIN
		float g = texture(rausch, gross * .021).r;
#else
		float g = texture(rausch, gross * .021).r * .7 + texture(rausch, gross * .093).g * .3;
#endif
		a *= ton * (.90 + .20 * g);
		ALBEDO = a; NORMAL_MAP = vec3(k.xy, 1.); ROUGHNESS = clamp(k.z + (g - .5) * .10, .05, 1.); SPECULAR = .45 * ao; AO = ao; AO_LIGHT_AFFECT = .3;
		EMISSION = a * vec3(1., .985, .96) * ao * UV2.y; // gestreutes Raumlicht
	}
}
