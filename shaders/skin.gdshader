shader_type spatial;
// EIN Shader für alle Skins, Hacken, Gleiter und eigenen Waffen, in Lobby, Shop, Vorschaubild und Spiel.
// c Farbe | n Relief (rg) + Rauheit (b) | m Metall (r), Leuchten (g), Effektmaske (b) | detail kachelbar: Risskanten (r), Wolken (g), Korn (b)
// Effekte rechnen in der Ruhehaltung (CUSTOM0), haften also am Körper und bleiben auch ganz nah scharf.
uniform sampler2D c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D n : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D m : hint_default_black, repeat_enable, filter_linear_mipmap;
uniform sampler2D detail : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform int art = 0;                                // 0 Stoff, 1 Nebel, 2 Eis, 3 Rüstung, 4 Lava
uniform vec3 f1 : source_color = vec3(1.); uniform vec3 f2 : source_color = vec3(1.); uniform vec3 f3 : source_color = vec3(1.);
uniform vec4 rand : source_color = vec4(1., 1., 1., 0.); // Randlicht: Farbe und Stärke
uniform vec4 kante : source_color = vec4(0.);       // Seltenheitsschimmer (Beute am Boden)
uniform vec3 toenung = vec3(1.); uniform float licht = 1.; uniform float glut = 1.9; uniform float korn = .10;
varying vec3 ruhe;
void vertex() { ruhe = CUSTOM0.xyz; }
float zufall(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float sterne(vec2 u, float dichte) { // gerechnete Sterne: scharf in jeder Entfernung, funkeln leicht
	vec2 z = floor(u), r = fract(u) - .5; float h = zufall(z); if (h < dichte) return 0.;
	vec2 o = vec2(zufall(z + 3.1), zufall(z + 7.7)) * .6 - .3; float d = length(r - o), g = .05 + .09 * fract(h * 57.); float w = max(fwidth(u.x) + fwidth(u.y), .001);
	return smoothstep(g + w, g * .25, d) * (.65 + .35 * sin(TIME * (1.5 + 3. * h) + h * 60.)) * clamp(.5 / w, 0., 1.);
}
void fragment() {
	vec3 a = texture(c, UV).rgb * toenung, k = texture(n, UV).rgb, q = texture(m, UV).rgb; float f = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 3.), rau = k.z, met = q.r; vec3 glanz = a * q.g * glut;
	vec2 u = vec2(ruhe.x + ruhe.z * .71, ruhe.y + ruhe.z * .37); float g = texture(detail, u * 5.).b - .5; a *= 1. + g * korn * 2.; rau = clamp(rau + g * .12, .04, 1.); float spek = .35;
	if (art > 0 && q.b > .02) {
		float e = q.b;
		if (art == 1) { // Nebel mit Tiefe, Farbwolken und Sterne
			vec2 v = u + VIEW.xy * -.07; float w1 = texture(detail, v * 1.15).g, w2 = texture(detail, v * 1.9 + vec2(.31, TIME * .006)).g; vec3 neb = mix(f1, f2, smoothstep(.44, .60, w1)); neb = mix(neb, f3, smoothstep(.53, .68, w2) * .85);
			vec3 fl = abs(cross(dFdx(ruhe), dFdy(ruhe))); vec2 st = fl.y > max(fl.x, fl.z) ? ruhe.xz : (fl.x > fl.z ? ruhe.zy : ruhe.xy); st += VIEW.xy * -.04; float s = sterne(st * 62., .90) + sterne(st * 140. + 9., .92) * .6; a = mix(a, neb * .75, .72 * e); glanz += (neb * smoothstep(.46, .70, max(w1, w2)) * .50 + vec3(.95, .92, 1.) * s * 1.3) * e; spek = .6;
		} else if (art == 2) { // Eis: innere Sprünge, Licht scheint an dünnen Rändern durch
			float r = texture(detail, u * 1.7 + VIEW.xy * .03).r, w = texture(detail, u * 2.6).g; a = mix(a, f3, (1. - smoothstep(.0, .055, r)) * .38 * e); a = mix(a, f1, smoothstep(.50, .66, w) * .30 * e);
			glanz += f2 * (.02 + .34 * f) * e; rau = mix(rau, rau * .62, e); spek = .75;
		} else if (art == 3) { // Rüstung: gebürstetes Metall, Himmel spiegelt sich am Rand
			float b = texture(detail, vec2(u.x * 1.6, u.y * 21.)).b - .5; rau = clamp(rau + b * .16, .10, 1.); a *= 1. + b * .10; glanz += a * f * .30 * e; spek = .6;
		} else { // Lava: Glut pulsiert, feine Adern laufen über den Stein
			float r = texture(detail, u * 1.35).r, w = texture(detail, u * 1.1 + vec2(0., TIME * .012)).g, pu = .82 + .18 * sin(TIME * 1.7 + w * 14.); float ad = (1. - smoothstep(.004, .030, r)) * smoothstep(.47, .60, w); a *= 1. - ad * .5 * e; glanz = glanz * pu + mix(f1, f2, ad) * ad * 1.5 * pu * e + f1 * f * .10 * e;
		}
	}
	ALBEDO = a * licht; NORMAL_MAP = vec3(k.xy, 1.); ROUGHNESS = rau; METALLIC = met * .85; SPECULAR = spek; EMISSION = glanz + rand.rgb * rand.a * f * (.35 + .65 * licht) + kante.rgb * kante.a * f;
}
