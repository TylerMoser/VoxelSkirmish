// The fog of war over a battlefield, as FogOfWar.gd keeps it (Docs/FOG.md): what a
// surface is left looking like where the player's squad does not see. Every shader
// that draws something lying or standing on the map includes it, and only colours
// what it draws by it: nothing is hidden here. An enemy nobody sees is not drawn at
// all (Unit.set_fogged()).
//
// Three looks. Seen now, a surface is as it always was. Seen before but not now, it
// is dim and has lost most of its colour. Never seen, it is nearly dark, its shape
// only just there. How dark and how grey is these constants' to say, and nothing
// else's.

// How thick the fog is: 1 in a battle fought in it, thinning away to nothing once it
// is over, and 0 in any other, where none of this is looked at (project.godot's
// shader_globals; FogOfWar.gd sets every one of these).
global uniform float fog_of_war;
// A texel for each cell of the battlefield, x across, z down and y deep (FogCells.gd):
// red, how far it is seen now, and green, how far it has ever been, each on its way
// from 0 to 1 or back as that changes.
global uniform sampler3D fog_cells : filter_linear, repeat_disable;
// The least corner of the box of cells it covers, in the world, and its size.
global uniform vec3 fog_corner;
global uniform vec3 fog_size;

// The layer a camera sees that has no fog at all in what it draws, though a battle is
// fought in it: one that looks at a figure in a menu, or for a portrait, in a world of its own, not
// at the map (FogOfWar.FREE_LAYER). None but those has it: a Camera3D begins with the
// first twenty.
const uint FOG_FREE_LAYER = 1u << 20u;
// Whether what is being drawn can be in the fog, in any vertex() or fragment().
#define CAN_BE_IN_FOG (fog_of_war > 0.0 && (CAMERA_VISIBLE_LAYERS & FOG_FREE_LAYER) == 0u)

// What is left of the light on ground seen before, and of its colour.
const vec3 FOG_REMEMBERED = vec3(0.25, 0.29, 0.38);
const float FOG_REMEMBERED_COLOR = 0.45;
// What is left of the light on ground never seen; of its colour, nothing.
const vec3 FOG_UNKNOWN = vec3(0.045, 0.055, 0.085);
// How sharp the edge of what is seen is: the shares of a cell's texel it fades
// between. The middle, a half, is the line between two cells, where a wall stands,
// so the nearer both are to a half the less light shows past the foot of one.
const float FOG_EDGE_FROM = 0.3;
const float FOG_EDGE_TO = 0.7;
// How far past the battlefield's edge, in metres, what is seen there fades out over
// the scenery round it, which nobody ever looks at or sees.
const float FOG_SPILL = 7.0;

// How far the cell of air [point], in the world, is in is seen now, and how far it
// has ever been: a surface asks for the cell in front of it, half a cell out along
// the way it faces, so the two sides of a wall are each lit by their own.
vec2 fog_at(vec3 point) {
	vec3 at = point - fog_corner;
	vec2 fog = smoothstep(FOG_EDGE_FROM, FOG_EDGE_TO, textureLod(fog_cells, (at / fog_size).xzy, 0.0).rg);
	vec2 past = max(max(-at.xz, at.xz - fog_size.xz), vec2(0.0));
	fog *= 1.0 - smoothstep(0.0, FOG_SPILL, length(past));
	return mix(vec2(1.0), fog, fog_of_war);
}

// [color] (linear) as it is seen under [fog], as fog_at() gives it.
vec3 under_fog(vec3 color, vec2 fog) {
	float grey = dot(color, vec3(0.2126, 0.7152, 0.0722));
	vec3 remembered = mix(vec3(grey), color, FOG_REMEMBERED_COLOR) * FOG_REMEMBERED;
	return mix(mix(grey * FOG_UNKNOWN, remembered, fog.y), color, fog.x);
}

// How much of its shine something under [fog] keeps: its glint, or its own glow.
float shine_under_fog(vec2 fog) {
	return mix(mix(0.05, 0.25, fog.y), 1.0, fog.x);
}
