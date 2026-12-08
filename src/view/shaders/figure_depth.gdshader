// The other half of a drawn figure (figure.gdshader is its picture): its silhouette alone, in black, written into the depth buffer
// before any see-through surface is drawn. A figure's picture blends and writes no depth, so it only hid what stood behind it if it was
// drawn after that; here the nearer silhouette hides a farther figure, a wall drawing or a torch flame whatever the order they are
// drawn in. The soft rim of the picture (alpha under a half) stays blended and shows what is behind it.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform sampler2D sheet : hint_default_transparent, filter_linear_mipmap, repeat_disable;
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0); // where the frame is in the atlas: offset, size
uniform float fade_out = 0.0; // 1 is gone: a fading figure no longer hides anything

void fragment() {
	float a = texture(sheet, cell.xy + UV * cell.zw).a;
	ALBEDO = vec3(0.0);
	ALPHA = (a >= 0.5 && fade_out < 0.02) ? 1.0 : 0.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
