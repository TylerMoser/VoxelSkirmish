## The code a match is known by while its host waits for another player: made
## here for the host to read out, and typed in by whoever joins.
##
## Waiting for Epic's services, which will find a match by its code; until then one
## is joined at its host's address ([Transport]).
##
## Letters and digits easily taken for each other (I, L and 1, O and 0) are left
## out.
class_name MatchCode

const LENGTH := 6
const ALPHABET := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"


## A new code, at random. On a generator of its own, never the global one, which
## battles are replayed by.
static func make() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var code := ""
	for i in LENGTH:
		code += ALPHABET[rng.randi_range(0, ALPHABET.length() - 1)]
	return code


## [param typed] as a code has it: in capitals, with nothing no code has, and no
## longer than one.
static func clean(typed: String) -> String:
	var code := ""
	for letter in typed.to_upper():
		if ALPHABET.contains(letter):
			code += letter
	return code.left(LENGTH)
