shader_type spatial;
// Häuser in der Ferne: UV + UV2.x = Hausmitte. Näher als "weit" steht das echte Haus, dann fällt dieses zusammen
uniform float weit = 185.; varying vec3 ton;
void vertex() { if (distance(vec3(UV.x, UV2.x, UV.y), CAMERA_POSITION_WORLD) < weit) VERTEX = vec3(0.); ton = pow(COLOR.rgb, vec3(2.2)); }
void fragment() { ALBEDO = ton * mix(.5, 1., COLOR.a); ROUGHNESS = mix(.08, .85, COLOR.a); SPECULAR = mix(.9, .3, COLOR.a); }
