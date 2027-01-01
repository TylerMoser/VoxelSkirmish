## The colours a player has given their models in place of their own: a dictionary of
## a colour for each place of the faction's palette ([FactionPalette]) they have
## changed, and nothing for the rest. A [Roster] has one, for everybody on it
## ([member Roster.livery]), and so has each [Character], over the roster's
## ([member Character.livery]). Here is what both need done with one.
##
## Only for show: nothing in the rules reads it.
class_name Livery

## The places a colour can be given to: 0 is no voxel, and the last is blood's.
const FIRST_PLACE := 1
const LAST_PLACE := VoxelShape.BLOOD - 1
## How far from grey a shade has to be for its own hue to count in full as it is
## shifted with others ([method shifted]). The hue of a near grey is all but chance.
const FULL_HUE_SATURATION := 0.15


## [param livery] in plain values, to save or send: each place, as text, and its colour
## as "rrggbb".
static func write(livery: Dictionary[int, Color]) -> Dictionary:
	var data := {}
	for place in livery:
		data[str(place)] = livery[place].to_html(false)
	return data


## The livery [param data] says, as [method write] has it. Anything in it that is no
## colour for a place is left out, and it is empty for what is no livery at all.
static func read(data: Variant) -> Dictionary[int, Color]:
	var livery: Dictionary[int, Color] = {}
	if data is Dictionary:
		for key: Variant in data:
			if _is_entry(key, data[key]):
				livery[int(key as String)] = Color.html(data[key])
	return livery


## Whether all of [param data] is a livery, as [method write] has it.
static func is_livery(data: Variant) -> bool:
	return data is Dictionary and (data as Dictionary).keys().all(
		func(key: Variant) -> bool: return _is_entry(key, data[key]))


static func _is_entry(key: Variant, color: Variant) -> bool:
	if not (key is String and color is String) or (key as String).length() > 3:
		return false
	# As it is written and no other way, so no place can be there twice.
	var place := (key as String).to_int()
	return (
		str(place) == key and place >= FIRST_PLACE and place <= LAST_PLACE
		and (color as String).length() == 6 and Color.html_is_valid(color)
	)


## Whether [param a] and [param b] are the same colour once saved, a byte a channel.
static func is_same(a: Color, b: Color) -> bool:
	return a.to_html(false) == b.to_html(false)


## [param shade], one of several changed together, as it is once the one they go by has
## gone from [param from] to [param to]: as much darker or lighter than it as before,
## and as much greyer or stronger, and as far round the colours from it. Never past black
## or white, however far that one goes, so shades told apart before still are, unless
## that one goes all the way.
static func shifted(shade: Color, from: Color, to: Color) -> Color:
	var saturation := _stretched(shade.s, from.s, to.s)
	var hue := shade.h
	if to.s > 0.0:
		var turned := shade.h + to.h - from.h if from.s > 0.0 else shade.h
		# A near grey given some colour is given the new one: where its own lay would be
		# seen for the first time, and looks like nothing anyone chose.
		var kept := minf(minf(shade.s, from.s) / FULL_HUE_SATURATION, 1.0)
		var given := clampf((saturation - shade.s) / FULL_HUE_SATURATION, 0.0, 1.0)
		hue = turned + wrapf(to.h - turned, -0.5, 0.5) * (1.0 - kept) * given
	return Color.from_hsv(fposmod(hue, 1.0), saturation, _stretched(shade.v, from.v, to.v))


## [param value] where 0, [param from] and 1 have gone to 0, [param to] and 1.
static func _stretched(value: float, from: float, to: float) -> float:
	if value <= from:
		return to * value / from if from > 0.0 else to
	return 1.0 - (1.0 - to) * (1.0 - value) / (1.0 - from)
