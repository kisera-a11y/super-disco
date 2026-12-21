shader_type canvas_item;
// Stand-in seasonal look for grass and plants until there's seasonal art:
// drain some colour, tint, then wash toward snow-white.
uniform vec4 tint : source_color = vec4(1.0);
uniform float desaturate = 0.0;
uniform float snow = 0.0;

void fragment() {
	vec4 c = COLOR;  // already the texture times the modulate colour
	float grey = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(c.rgb, vec3(grey), desaturate);
	col *= tint.rgb;
	col = mix(col, vec3(0.93, 0.96, 1.0), snow);
	COLOR = vec4(col, c.a);
}
