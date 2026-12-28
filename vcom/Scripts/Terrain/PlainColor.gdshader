// Anything on the map drawn in plain colours rather than read from voxels: a lump of
// debris (VoxelDebris), a crate's board as the importer made it (TerrainDestruction),
// the scenery's ground plane (SceneryGround). Lit as Godot's StandardMaterial3D, or
// the MagicaVoxel importer's material, would light it, its corners' colours (sRGB)
// its own; but under the fog of war, which no built-in material knows anything of
// (FogOfWar.gdshaderinc).
shader_type spatial;
// StandardMaterial3D's lighting, named outright, as Voxels.gdshader has it.
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://Scripts/Terrain/FogOfWar.gdshaderinc"

// What its corners' colours are multiplied by.
uniform vec4 color : source_color = vec4(1.0);
// Whether it is ground, in the fog by the air in front of it, or something lying
// loose, by where each corner of it is.
uniform bool fog_faces = false;

varying vec3 fog_point;

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(
				pow((COLOR.rgb + vec3(0.055)) * (1.0 / (1.0 + 0.055)), vec3(2.4)),
				COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
	fog_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	fog_point += fog_faces ? 0.5 * normalize(mat3(MODEL_MATRIX) * NORMAL) : vec3(0.0, 0.25, 0.0);
}

void fragment() {
	vec3 albedo = color.rgb * COLOR.rgb;
	float shine = 1.0;
	if (fog_of_war > 0.0) {
		vec2 fog = fog_at(fog_point);
		albedo = under_fog(albedo, fog);
		shine = shine_under_fog(fog);
	}
	ALBEDO = albedo;
	METALLIC = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.5 * shine;
}
