// Realistic facade: world-space wall texture, glass windows showing interior
// rooms (lit at night), sills and floor bands.
shader_type spatial;

global uniform float night_factor;

uniform vec4 wall_color : source_color = vec4(0.6, 0.6, 0.65, 1.0);
uniform vec4 trim_color : source_color = vec4(0.3, 0.3, 0.34, 1.0);
uniform vec2 window_spacing = vec2(3.0, 3.6);
uniform bool windows = true;
uniform bool use_tex = false;
uniform float tex_scale = 0.2;
uniform sampler2D wall_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D interior_lit : source_color, filter_linear_mipmap;
uniform sampler2D interior_lit2 : source_color, filter_linear_mipmap;
uniform sampler2D interior_dark : source_color, filter_linear_mipmap;

varying vec3 wpos;
varying vec3 wnorm;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 suv = abs(wnorm.y) > 0.5 ? wpos.xz : (abs(wnorm.x) > 0.5 ? wpos.zy : wpos.xy);
	vec3 tex = use_tex ? texture(wall_tex, suv * tex_scale).rgb : vec3(0.5);
	vec3 base = abs(wnorm.y) > 0.5 ? trim_color.rgb : wall_color.rgb;
	vec3 col = clamp(base * tex * 2.0, 0.0, 1.0);
	// Grime streaks towards the bottom.
	col *= 0.86 + 0.14 * smoothstep(0.0, 6.0, wpos.y);
	float rough = 0.9;
	float spec = 0.35;
	float metal = 0.0;
	vec3 em = vec3(0.0);
	vec3 nmap = use_tex ? texture(wall_normal, suv * tex_scale).rgb : vec3(0.5, 0.5, 1.0);
	if (windows && abs(wnorm.y) < 0.5) {
		float u = abs(wnorm.x) > 0.5 ? wpos.z : wpos.x;
		vec2 g = vec2(u, wpos.y - 0.6) / window_spacing;
		vec2 f = fract(g);
		bool frame = f.x > 0.18 && f.x < 0.82 && f.y > 0.24 && f.y < 0.82 && wpos.y > 1.2;
		bool glass = f.x > 0.22 && f.x < 0.78 && f.y > 0.28 && f.y < 0.78 && wpos.y > 1.2;
		if (frame && !glass) {
			col = vec3(0.16, 0.16, 0.17);
			rough = 0.5;
		}
		if (glass) {
			vec2 iuv = vec2((f.x - 0.22) / 0.56, 1.0 - (f.y - 0.28) / 0.5);
			float h = hash(floor(g) + floor(wpos.xz * 0.01));
			vec3 room = h < 0.5 ? texture(interior_lit, iuv).rgb : texture(interior_lit2, iuv).rgb;
			vec3 dark = texture(interior_dark, iuv).rgb;
			bool lit = h < 0.12 + 0.55 * night_factor;
			vec3 inside = lit ? room : dark * 0.5;
			col = mix(vec3(0.03, 0.04, 0.05), inside, 0.55);
			if (lit) {
				em = room * (0.15 + 1.6 * night_factor);
			}
			rough = 0.04;
			spec = 0.9;
			metal = 0.15;
			nmap = vec3(0.5, 0.5, 1.0);
		}
		// Window sill shadow line.
		if (f.y > 0.2 && f.y < 0.24 && f.x > 0.18 && f.x < 0.82 && wpos.y > 1.2) {
			col *= 0.55;
		}
		// Floor bands.
		if (fract(wpos.y / window_spacing.y) < 0.04) {
			col *= 0.82;
		}
	}
	ALBEDO = col;
	EMISSION = em;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	NORMAL_MAP = nmap;
}
