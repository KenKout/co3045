shader_type spatial;
// Recolours a Kenney mini character. Each vertex carries its part in COLOR:
//   r = slot / 8  (0 keep, 1 skin, 2 hair, 3 top, 4 bottom, 5 shoes)
//   g = the part's average texture brightness in the source model
// A recoloured texel keeps its shading ramp: tint * (brightness / average).
render_mode cull_back;

uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform vec4 skin : source_color = vec4(1.0);
uniform vec4 hair : source_color = vec4(1.0);
uniform vec4 top : source_color = vec4(1.0);
uniform vec4 bottom : source_color = vec4(1.0);
uniform vec4 shoes : source_color = vec4(1.0);

varying flat int v_slot;
varying float v_ref;

void vertex() {
	v_slot = int(COLOR.r * 8.0 + 0.5);
	v_ref = max(COLOR.g, 0.05);
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	if (v_slot > 0) {
		vec4 t = v_slot == 1 ? skin : v_slot == 2 ? hair : v_slot == 3 ? top : v_slot == 4 ? bottom : shoes;
		vec3 lin = c;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		// the compatibility renderer samples source_color textures without linearising them
		lin = pow(c, vec3(2.2));
#endif
		float l = dot(lin, vec3(0.299, 0.587, 0.114));
		c = clamp(t.rgb * (l / v_ref), 0.0, 1.0);
	}
	ALBEDO = c;
	ROUGHNESS = 0.85;
}
