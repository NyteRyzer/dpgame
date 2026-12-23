// Outfit shader for the animated characters.
// The body mesh carries a baked region id in COLOR.r (head, collar, torso,
// arms, hands, belt, hips, legs, boots) and a chest-logo mask in COLOR.g.
// Each region gets a human-outfit and a ghost-outfit colour (or keeps the
// skin texture). The transformation sweep is a height band: inside
// [band_bottom, band_top] the body shows the `new_ghost` form.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform int part = 0; // 0 body, 1 hair, 2 eyes, 3 eyebrows
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_normal = false;
uniform vec4 human_colors[11] : source_color;
uniform float human_skin[11];
uniform vec4 ghost_colors[11] : source_color;
uniform float ghost_skin[11];
uniform vec4 skin_tint : source_color = vec4(1.0);
uniform vec4 logo_human : source_color = vec4(0.85, 0.12, 0.12, 1.0);
uniform float logo_human_on = 0.0;
uniform vec4 logo_ghost : source_color = vec4(1.0);
uniform float logo_ghost_on = 0.0;
uniform vec4 hair_human : source_color = vec4(0.07, 0.06, 0.08, 1.0);
uniform vec4 hair_ghost : source_color = vec4(0.95, 0.97, 1.0, 1.0);
uniform vec4 eye_ghost : source_color = vec4(0.3, 1.0, 0.4, 1.0);
uniform vec4 aura : source_color = vec4(0.3, 1.0, 0.5, 1.0);
uniform float new_ghost = 0.0;
uniform float band_top = 100.0;
uniform float band_bottom = -100.0;
uniform float alpha = 1.0;
uniform float flash = 0.0;
// Glowing seam where the transformation rings pass.
uniform float band_glow = 0.0;
uniform vec4 band_color : source_color = vec4(0.6, 1.0, 0.8, 1.0);
uniform float hide_legs = 0.0; // ghost-tail form
uniform float eye_glow = 0.0;  // possessed / hypnotised civilians
// Regions hidden under clothing meshes, per form (1 = covered).
uniform float human_cover[11];
uniform float ghost_cover[11];

varying float vy;
varying vec4 vcol;

void vertex() {
	vy = VERTEX.y;
	vcol = COLOR;
}

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

void fragment() {
	// Screen-door transparency for intangibility / invisibility.
	if (alpha < 0.99 && alpha < bayer4(FRAGCOORD.xy)) {
		discard;
	}
	float g = (vy <= band_top && vy >= band_bottom) ? new_ghost : 1.0 - new_ghost;
	vec4 tex = texture(albedo_tex, UV);
	float lum = dot(tex.rgb, vec3(0.3, 0.59, 0.11));
	vec3 col;
	vec3 em = vec3(0.0);
	if (part == 0) {
		int r = clamp(int(vcol.r * 255.0 / 16.0), 0, 10);
		if (hide_legs > 0.5 && r >= 8) {
			discard;
		}
		if ((g > 0.5 ? ghost_cover[r] : human_cover[r]) > 0.5) {
			discard;
		}
		vec3 skin = tex.rgb * skin_tint.rgb;
		// Cloth keeps a little of the sculpted shading from the skin texture.
		float detail = mix(1.0, clamp(lum / 0.55, 0.6, 1.25), 0.35);
		vec3 hc = mix(human_colors[r].rgb * detail, skin, human_skin[r]);
		vec3 gc = mix(ghost_colors[r].rgb * detail, skin, ghost_skin[r]);
		// Smooth chest logo from the baked chest coordinates.
		vec2 c = (vcol.gb - 0.5) * 4.0;
		float d = length(c * vec2(1.0, 1.15));
		float logo = smoothstep(1.02, 0.96, d) * step(0.5, vcol.a);
		hc = mix(hc, logo_human.rgb, logo * logo_human_on);
		gc = mix(gc, logo_ghost.rgb, logo * logo_ghost_on);
		col = mix(hc, gc, g);
	} else if (part == 1 || part == 3) {
		// Keep strand detail but let white hair stay white.
		float shade = clamp(lum / 0.32, 0.55, 1.35);
		float ghost_shade = clamp(lum / 0.32, 0.8, 1.15);
		col = mix(hair_human.rgb * shade, hair_ghost.rgb * ghost_shade, g);
		em = hair_ghost.rgb * g * 0.22 * float(part == 1);
	} else {
		float eg = max(g, eye_glow);
		col = mix(tex.rgb, eye_ghost.rgb, eg * step(0.25, 1.0 - lum));
		em = eye_ghost.rgb * eg * 2.5 * step(0.25, 1.0 - lum);
	}
	// Ghostly rim light in ghost form.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	em += aura.rgb * rim * g * 0.6;
	em += vec3(1.0, 1.0, 0.8) * flash;
	float seam = exp(-abs(vy - band_top) * 28.0) + exp(-abs(vy - band_bottom) * 28.0);
	em += band_color.rgb * band_glow * seam * 3.0;
	col = mix(col, band_color.rgb, clamp(band_glow * seam, 0.0, 0.8));
	ALBEDO = col;
	EMISSION = em;
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
	if (use_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
}
