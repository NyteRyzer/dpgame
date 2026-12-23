// Fabric shader for the generated clothing meshes.
// UV = bind-pose (x, y), UV2.x = bind-pose z, UV2.y = 1 on the inner face of
// a hem lip. Patterns are laid out in bind space so they stick to the cloth.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform int fabric = 0;   // 0 cotton, 1 denim, 2 sneaker, 3 satin suit, 4 glossy
uniform int form = 2;     // 0 human outfit, 1 ghost outfit, 2 always
uniform vec4 color : source_color = vec4(1.0);
uniform vec4 color2 : source_color = vec4(1.0);
uniform float logo_on = 0.0;
uniform vec4 logo_color : source_color = vec4(0.85, 0.1, 0.1, 1.0);
uniform float chest_y = 1.36;
uniform float new_ghost = 0.0;
uniform float band_top = 100.0;
uniform float band_bottom = -100.0;
uniform float alpha = 1.0;
uniform vec4 aura : source_color = vec4(0.3, 1.0, 0.5, 1.0);
uniform float flash = 0.0;
// Glowing seam where the transformation rings pass.
uniform float band_glow = 0.0;
uniform vec4 band_color : source_color = vec4(0.6, 1.0, 0.8, 1.0);
uniform float hide_legs = 0.0;

varying float vy;
varying vec3 bind;
varying float inner;

void vertex() {
	vy = VERTEX.y;
	bind = vec3(UV.x, UV.y, UV2.x);
	inner = UV2.y;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[x + y * 4] + 0.5) / 16.0;
}

void fragment() {
	float g = (vy <= band_top && vy >= band_bottom) ? new_ghost : 1.0 - new_ghost;
	if ((form == 0 && g > 0.5) || (form == 1 && g < 0.5)) {
		discard;
	}
	if (hide_legs > 0.5 && bind.y < 0.98) {
		discard;
	}
	if (alpha < 0.99 && alpha < bayer4(FRAGCOORD.xy)) {
		discard;
	}
	vec3 col = color.rgb;
	vec2 nm = vec2(0.0);
	float rough = 0.85;
	float spec = 0.25;
	// Lay patterns out around the body: across = x (and z on the sides).
	vec2 fp = vec2(bind.x + bind.z * 0.7, bind.y);
	if (fabric == 0) {
		// Cotton knit: fine ribs plus soft mottling.
		float rib = sin(fp.x * 1400.0) * 0.5 + 0.5;
		nm.x = (rib - 0.5) * 0.18;
		col *= 0.93 + 0.07 * noise(fp * 60.0);
		// Printed logo on the chest.
		vec2 c = vec2(bind.x / 0.115, (bind.y - chest_y) / 0.09);
		float logo = smoothstep(1.03, 0.96, length(c)) * step(0.0, bind.z);
		col = mix(col, logo_color.rgb, logo * logo_on);
	} else if (fabric == 1) {
		// Denim twill: diagonal weave, fading and seams.
		float tw = sin((fp.x + fp.y) * 900.0) * 0.5 + 0.5;
		float thread = noise(fp * vec2(400.0, 30.0));
		col = mix(col * 0.78, col * 1.18, tw * 0.55 + thread * 0.25);
		float fade = smoothstep(0.03, 0.12, bind.z) * smoothstep(0.35, 0.7, bind.y) * (1.0 - smoothstep(0.75, 0.95, bind.y));
		col = mix(col, col * 1.45 + vec3(0.05), fade * 0.45);
		// Side seams with orange top-stitching.
		float seam = smoothstep(0.006, 0.0, abs(abs(bind.x) - 0.17 + bind.y * 0.04)) * step(0.15, bind.y);
		col = mix(col, vec3(0.85, 0.55, 0.2), seam * 0.6);
		nm.x = (tw - 0.5) * 0.25;
	} else if (fabric == 2) {
		// Sneakers: rubber sole, toe cap and laces in the second colour.
		float sole = 1.0 - smoothstep(0.03, 0.04, bind.y);
		float toe = smoothstep(0.08, 0.1, bind.z) * (1.0 - smoothstep(0.06, 0.075, bind.y));
		float lace_zone = step(0.045, bind.z) * step(0.06, bind.y) * (1.0 - step(0.115, bind.y));
		float laces = lace_zone * step(0.6, fract(bind.y * 90.0)) * (1.0 - smoothstep(0.012, 0.02, abs(abs(bind.x) - 0.105)));
		col = mix(col, color2.rgb, clamp(sole + toe + laces, 0.0, 1.0));
		rough = mix(0.7, 0.4, sole);
		nm.y = sole * (sin(bind.y * 900.0) * 0.2);
	} else if (fabric == 3) {
		// Satin bodysuit: sheen and panel seams.
		rough = 0.45;
		spec = 0.4;
		float seam = smoothstep(0.004, 0.0, abs(bind.x)) * step(0.0, bind.z);
		seam += smoothstep(0.005, 0.0, abs(abs(bind.x) - 0.14)) * step(0.9, bind.y);
		col *= 1.0 - seam * 0.35;
		col += color.rgb * 0.06 * noise(fp * 25.0);
		vec2 c = vec2(bind.x / 0.115, (bind.y - chest_y) / 0.09);
		float logo = smoothstep(1.03, 0.96, length(c)) * step(0.0, bind.z);
		col = mix(col, logo_color.rgb, logo * logo_on);
	} else {
		// Glossy gloves, boots, belt and collar.
		rough = 0.28;
		spec = 0.6;
		col *= 0.95 + 0.05 * noise(fp * 40.0);
	}
	// Inner face of hems and cuffs is in shadow.
	col *= mix(1.0, 0.45, inner);
	if (!FRONT_FACING) {
		col *= 0.5;
	}
	vec3 em = vec3(0.0);
	if (form == 1) {
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		em = aura.rgb * rim * 0.5;
	}
	em += vec3(1.0, 1.0, 0.8) * flash;
	float seam = exp(-abs(vy - band_top) * 28.0) + exp(-abs(vy - band_bottom) * 28.0);
	em += band_color.rgb * band_glow * seam * 3.0;
	col = mix(col, band_color.rgb, clamp(band_glow * seam, 0.0, 0.8));
	ALBEDO = col;
	EMISSION = em;
	ROUGHNESS = rough;
	SPECULAR = spec;
	NORMAL_MAP = normalize(vec3(nm, 1.0)) * 0.5 + 0.5;
}
