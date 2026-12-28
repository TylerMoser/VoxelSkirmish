// A shard of broken glass, the second of its two passes (GlassShard.gdshader's
// next pass): as VoxelGlassShine.gdshader shines a pane, its glint of the sky
// and the sun added on top, and the share of its colour it does not let
// through lit as any voxel is; less of either in the fog of war.
shader_type spatial;
render_mode blend_add, cull_back, depth_draw_never, fog_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://Scripts/Terrain/FogOfWar.gdshaderinc"

varying flat vec4 tint;
varying flat float clarity;
varying flat vec3 fog_point;

void vertex() {
	tint = COLOR;
	clarity = INSTANCE_CUSTOM.x;
	fog_point = MODEL_MATRIX[3].xyz + vec3(0.0, 0.25, 0.0);
}

void fragment() {
	vec3 c = tint.rgb;
	if (!OUTPUT_IS_SRGB) {
		c = mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
	}
	c *= 1.0 - clarity;
	float shine = 1.0;
	if (fog_of_war > 0.0) {
		vec2 fog = fog_at(fog_point);
		c = under_fog(c, fog);
		shine = shine_under_fog(fog);
	}
	ALBEDO = c;
	METALLIC = 0.0;
	SPECULAR = 0.5 * shine;
	ROUGHNESS = 0.04;
}
