shader_type canvas_item;

uniform vec3 animation_state = vec3(0.0);
uniform float distortion_strength = 0.025;
uniform float distortion_speed = 3.0;

vec2 ghost_hash_pair(vec2 point) {
	vec3 hashed = fract(vec3(point.xyx) * 0.1031);
	hashed += dot(hashed, hashed.yzx + 33.33);
	return fract(vec2(
		(hashed.x + hashed.y) * hashed.z,
		(hashed.y + hashed.z) * hashed.x
	));
}

float ghost_hash(vec2 point) {
	vec3 hashed = fract(vec3(point.xyx) * 0.1031);
	hashed += dot(hashed, hashed.yzx + 33.33);
	return fract((hashed.x + hashed.y) * hashed.z);
}

vec2 ghost_noise_pair(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = fract(point);
	blend = blend * blend * (3.0 - 2.0 * blend);
	vec2 lower = mix(ghost_hash_pair(cell), ghost_hash_pair(cell + vec2(1.0, 0.0)), blend.x);
	vec2 upper = mix(ghost_hash_pair(cell + vec2(0.0, 1.0)), ghost_hash_pair(cell + vec2(1.0, 1.0)), blend.x);
	return mix(lower, upper, blend.y);
}

float ghost_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = fract(point);
	blend = blend * blend * (3.0 - 2.0 * blend);
	float lower = mix(ghost_hash(cell), ghost_hash(cell + vec2(1.0, 0.0)), blend.x);
	float upper = mix(ghost_hash(cell + vec2(0.0, 1.0)), ghost_hash(cell + vec2(1.0, 1.0)), blend.x);
	return mix(lower, upper, blend.y);
}

void fragment() {
	vec2 warped_uv = UV;
	if (distortion_strength > 0.0001 && animation_state.y > 0.0001) {
		float phase_time = animation_state.x * distortion_speed;
		vec2 warp = ghost_noise_pair(UV * vec2(10.0, 10.0) + vec2(phase_time, -phase_time * 0.6)) * 2.0 - 1.0;
		warped_uv += warp * distortion_strength * animation_state.y;
	}
	vec4 ghost = texture(TEXTURE, warped_uv) * COLOR;
	if (animation_state.z > 0.0001) {
		float breakup = ghost_noise(warped_uv * vec2(38.0, 27.0));
		float dissolve_threshold = mix(-0.15, 1.15, animation_state.z);
		ghost.a *= smoothstep(dissolve_threshold - 0.12, dissolve_threshold + 0.12, breakup);
	}
	COLOR = ghost;
}
