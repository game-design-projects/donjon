// The inside of a model or prop (built with mesh_kit.gd): black, so what is behind it is hidden and only its lines
// (ink.gdshader, the next pass) show. A part whose vertex alpha is 0 is drawn solid in its vertex colour instead, dimmed
// with distance (pupils, mouths, slits, a crack in a wall). `flash` lights everything up in its colour, for a hit.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform float flash = 0.0;
uniform float cell = 2.0;
uniform float fade_floor = 0.15;
// Used only by the separate stairwell mesh. Other props keep their original shader path.
uniform bool reveal_stair = false;
uniform float reveal_start = -1000.0;
uniform float reveal_now = 0.0;
uniform float reveal_seconds = 0.45;
uniform float reveal_intensity = 3.0;
uniform float reveal_warmth = 1.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float z = max(0.0, length(CAMERA_POSITION_WORLD - world_pos) / cell - 0.43);
	float fade = clamp(1.15 - z * 0.16, fade_floor, 1.0);
	vec3 col = COLOR.a < 0.25 ? COLOR.rgb * fade : vec3(0.0); // (alpha is kept at 8 bits)
	if (reveal_stair && reveal_start >= 0.0) {
		// The rim catches first; the light then runs down the existing stepped geometry.
		float age = reveal_now - reveal_start - clamp(-world_pos.y / 1.5, 0.0, 1.0) * 0.11;
		if (age >= 0.0 && age < reveal_seconds && length(COLOR.rgb) > 0.01) {
			float t = age / reveal_seconds;
			float glow = (0.72 + 0.28 * smoothstep(0.0, 0.14, t)) * (1.0 - smoothstep(0.22, 1.0, t));
			float grey = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
			vec3 stone = mix(grey * vec3(0.78, 0.89, 1.06), COLOR.rgb, smoothstep(0.0, 0.5, reveal_warmth));
			col += (vec3(1.0) - exp(-stone * reveal_intensity * 0.74)) * 0.58 * glow * mix(0.7, 1.0, reveal_warmth);
		}
	}
	ALBEDO = mix(col, COLOR.rgb, clamp(flash, 0.0, 1.0));
}
