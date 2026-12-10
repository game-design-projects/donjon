// The dungeon: walls are black faces whose edges show as lines in the floor's wall colour, dimmer with distance, like
// torchlight that doesn't reach far; the nearest torches glow on the walls round them in the accent colour. The floor and
// ceiling are only black; the walls' edges show where they meet.
// UV runs 0..1 across one cell's face, so the edge of the face is the line.
// Colours are written as they should look (no sRGB conversion), so a line fades the way a drawn line does over black.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform int kind = 0;                         // 0 wall, 1 floor / ceiling
uniform vec3 line_color = vec3(0.91, 0.89, 0.82);
uniform float line_px = 2.0;                  // line width near, in the view's pixels
uniform float cell = 2.0;                     // world units per cell
uniform float fade_floor = 0.15;              // the dimmest a line gets far away
uniform vec4 torches[10];                     // xyz: a flame; w: how bright it flickers now (0 = no torch). stage.gd sets them
uniform vec3 torch_color = vec3(1.0, 0.7, 0.28);
uniform float drawn = 0.0;                    // 0 the plain wire, 1 hand-drawn brick and flagstone joints
uniform float gold = 0.0;                     // once the hoard was melted on the last floor (the true ending): how much of it has crept up into this floor's walls, 0..1 (Floors.gold_share)
uniform float warmth = 1.0;                   // how warm the halls are (rules/warmth.gd): the joints go as it falls, and at 0 only the wire is left

uniform bool reveal_enabled = false;
uniform sampler2D reveal_times : filter_nearest, repeat_disable;
uniform float reveal_now = 0.0;
uniform float reveal_seconds = 0.45;
uniform float reveal_intensity = 3.0;
uniform float reveal_wall_delay = 0.04;
uniform float reveal_ceiling_delay = 0.03;
uniform float reveal_panel_inset = 0.14;
uniform int reveal_style = 2;                // 0 original panels, 1 lit stone, 2 lit stone with a local directional sweep
uniform float reveal_grid_size = 21.0;
varying vec3 world_pos;

// 1 within `px` screen pixels of the edge where x (0..1) is 0
float edge_line(float x, float px) {
	float d = x / max(fwidth(x), 1e-5);
	return 1.0 - smoothstep(px - 0.5, px + 0.5, d);
}

// The torches' glow at `p`: the accent at a third at the flame, falling off to nothing a little over half a wall away
vec3 torch_glow(vec3 p) {
	float g = 0.0;
	for (int i = 0; i < 10; i++) {
		vec4 t = torches[i];
		if (t.w > 0.0) {
			g += 0.33 * clamp(1.0 - length(t.xyz - p) / 1.35, 0.0, 1.0) * t.w;
		}
	}
	return torch_color * min(g, 0.6);
}

float hash1(float n) {
	return fract(sin(n * 91.3458) * 47453.5453);
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// A line `px` pixels wide along whole numbers of v; it fades out before its rows get close enough to shimmer
float joint(float v, float px) {
	float w = max(fwidth(v), 1e-5);
	float d = min(fract(v), 1.0 - fract(v)) / w;
	return (1.0 - smoothstep(px - 0.5, px + 0.5, d)) * (1.0 - smoothstep(0.1, 0.3, w));
}

// Courses of stone in running bond, drawn by a slightly unsteady hand: a course (along y) has its own offset, a stone its own length,
// and now and then a joint is left out. `p` is in stones.
float masonry(vec2 p, float px, float seed) {
	vec2 q = p + vec2(sin(p.y * 2.3 + seed) * 0.018, sin(p.x * 1.7 + seed) * 0.03 + sin(p.x * 5.1) * 0.008);
	float course = floor(q.y);
	float along = q.x + 0.5 * mod(course, 2.0) + hash1(course + seed) * 0.24;
	float stone = floor(along);
	float bed = joint(q.y, px) * step(0.14, hash2(vec2(floor(q.x * 1.5), course + seed)));
	float nudged = along + (hash2(vec2(stone, course)) - 0.5) * 0.3;
	float upright = joint(nudged, px) * step(0.2, hash2(vec2(floor(nudged + 0.5), course + seed + 3.0)));
	return max(bed, upright);
}

// Melted gold that crept up a wall from the floor and set: a wavering line for some of the wall's columns, each as far up
// as it got, with a bead where it stopped. The hoard was melted on the last floor, so `amount` (0..1) is how much of it
// reached this one: with less there are fewer lines, thinner and shorter, and near none only stubs at the foot of the wall.
// `across` runs along the wall, `up` is the height off the floor.
float gold_runs(float across, float up, float top, float amount, float px) {
	float u = across * 2.6;
	float id = floor(u);
	if (hash1(id + 11.0) > 0.12 + amount * 0.58) {
		return 0.0;
	}
	float reach = top * amount * (0.3 + hash1(id + 5.0) * 0.62);
	float x = fract(u) - 0.5 + sin(up * 6.0 + id * 1.7) * 0.05 + (hash1(id + 2.0) - 0.5) * 0.5;
	float w = max(fwidth(u), 1e-5);
	float wide = px * (0.55 + amount * 0.75);
	float run = (1.0 - smoothstep(wide - 0.5, wide + 0.5, abs(x) / w)) * step(up, reach);
	float r = 0.02 + amount * 0.04;
	float bead = (1.0 - smoothstep(r * 0.75, r, length(vec2(x / 2.6, up - reach)))) * step(0.3, amount);
	return max(run, bead) * (1.0 - smoothstep(0.12, 0.35, w));
}

// Where it came up: stretches of the wall's foot are gold, longer ones the more of it there is.
float gold_foot(float across, float up, float amount, float px) {
	float d = up / max(fwidth(up), 1e-5);
	float line = 1.0 - smoothstep(px - 0.5, px + 0.5, d);
	return line * step(hash1(floor(across * 1.4) + 23.0), 0.35 + amount * 0.6);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 col = vec3(0.0);
	vec3 ambient_glow = vec3(0.0);
	float detail = 0.0;
	if (kind == 0) {
		float z = max(0.0, length(CAMERA_POSITION_WORLD - world_pos) / cell - 0.43);
		float fade = clamp(1.15 - z * 0.16, fade_floor, 1.0);
		float px = fade > 0.67 ? line_px : line_px * 0.75;
		// a side edge is shared with the next face, which draws the other half; top and bottom are drawn whole
		float seam = max(edge_line(UV.x, px * 0.5), edge_line(1.0 - UV.x, px * 0.5));
		vec3 glow = torch_glow(world_pos);
		ambient_glow = glow;
		float stones = 0.0;
		if (drawn > 0.5) {
			float drawn_in = smoothstep(0.02, 0.32, warmth);
			stones = masonry(vec2((world_pos.x + world_pos.z) / 1.0, world_pos.y / 0.4251), px * 0.5, 0.0) * drawn_in * (1.0 - smoothstep(3.0, 7.0, z));
			glow += line_color * 0.018 * warmth * fade; // the stone itself holds a little light
			seam *= mix(1.0, 0.6, drawn_in); // among the stones a cell's edge needn't shout
		}
		float e = max(max(edge_line(UV.y, px), edge_line(1.0 - UV.y, px)), seam);
		detail = max(e, stones * 0.65);
		col = mix(mix(glow, line_color * fade, stones * 0.5), line_color * fade, e);
		if (gold > 0.0) {
			float along = world_pos.x + world_pos.z;
			float runs = max(gold_runs(along, world_pos.y, 1.7, gold, px * 0.75), gold_foot(along, world_pos.y, gold, px * 1.2));
			col = mix(col, vec3(1.0, 0.8, 0.22) * max(fade, 0.35), runs);
		}
	} else if (drawn > 0.5) {
		bool below = world_pos.y < 0.5;
		float z = max(0.0, length(CAMERA_POSITION_WORLD - world_pos) / cell - 0.43);
		float fade = clamp(1.15 - z * 0.16, fade_floor, 1.0);
		float flags = masonry(world_pos.xz * vec2(0.92, 1.15) + (below ? vec2(0.0) : vec2(0.37, 0.61)), 0.9, below ? 7.0 : 13.0) * smoothstep(0.02, 0.32, warmth) * (1.0 - smoothstep(1.6, 5.0, z));
		ambient_glow = torch_glow(world_pos);
		detail = flags;
		col = mix(ambient_glow * 0.45, line_color * fade, flags * (below ? 0.36 : 0.22));
	}
	if (reveal_enabled) {
		float start = texture(reveal_times, UV2).r;
		float delay = kind == 0 ? reveal_wall_delay :
			(world_pos.y > 0.85 ? reveal_wall_delay + reveal_ceiling_delay : 0.0);
		float age = reveal_now - start - delay;
		if (start >= 0.0 && age < reveal_seconds) {
			if (reveal_style == 0) {
				// Original panel treatment, retained for matched-frame comparison.
				float t = clamp(age / max(reveal_seconds, 0.001), 0.0, 1.0);
				col *= smoothstep(0.0, 1.0, t);
				if (age >= 0.0) {
					vec2 d = min(UV, vec2(1.0) - UV);
					vec2 aa = max(fwidth(UV), vec2(0.0001));
					vec2 inside = smoothstep(vec2(reveal_panel_inset) - aa * 0.5,
						vec2(reveal_panel_inset) + aa * 0.5, d);
					float glow = 1.0 - smoothstep(0.04, 1.0, t);
					vec3 light = mix(torch_color, line_color, 0.25);
					vec3 peak = (vec3(1.0) - exp(-light * reveal_intensity)) * 0.68;
					col += peak * glow * inside.x * inside.y;
				}
			} else if (age < 0.0) {
				col *= 0.2;
			} else {
				// The same opaque faces stay in place. The stone's own joints and edge lines
				// catch more of the light than its broad, still-solid interior.
				float local_age = age;
				if (reveal_style == 2) {
					vec2 cell_center = (UV2 * reveal_grid_size - vec2(0.5)) * cell;
					vec2 from_eye = cell_center - CAMERA_POSITION_WORLD.xz;
					vec2 along = from_eye / max(length(from_eye), 0.001);
					float across = dot(world_pos.xz - cell_center, along);
					float floor_sweep = clamp(across / cell + 0.5, 0.0, 1.0);
					float travel = kind == 0 ? clamp(world_pos.y / 1.7, 0.0, 1.0) * 0.075 :
						(world_pos.y > 0.85 ? (1.0 - floor_sweep) * 0.065 : floor_sweep * 0.095);
					local_age -= travel;
				}
				if (local_age < 0.0) {
					col *= 0.2;
				} else {
					float t = clamp(local_age / max(reveal_seconds, 0.001), 0.0, 1.0);
					float ignition = 0.72 + 0.28 * smoothstep(0.0, 0.14, t);
					float afterglow = 1.0 - smoothstep(0.22, 1.0, t);
					float strength = ignition * afterglow * mix(0.70, 1.0, smoothstep(0.0, 0.5, warmth));
					// A soft face boundary lets neighbouring panels join without painting empty space.
					vec2 edge_dist = min(UV, vec2(1.0) - UV);
					float panel = smoothstep(0.012, 0.065, min(edge_dist.x, edge_dist.y));
					float luma = dot(line_color, vec3(0.299, 0.587, 0.114));
					vec3 cold_stone = luma * vec3(0.78, 0.89, 1.06);
					vec3 stone = mix(cold_stone, line_color, smoothstep(0.0, 0.5, warmth));
					vec3 light = mix(stone, torch_color, (0.18 + 0.20 * warmth)) + ambient_glow * 0.32;
					float grain = 0.94 + 0.06 * sin(world_pos.x * 2.3 + world_pos.z * 1.7 + world_pos.y * 3.1);
					vec3 peak = (vec3(1.0) - exp(-light * reveal_intensity * 0.74)) * 0.66;
					col = col * (0.76 + 0.24 * t) + peak * strength * grain * (0.72 * panel + 0.20 * detail);
				}
			}
		}
	}
	ALBEDO = col;
}
