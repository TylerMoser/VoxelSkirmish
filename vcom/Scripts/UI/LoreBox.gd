## Where the player writes the lore of a [Roster], or of a [Character] on it, as many
## paragraphs as they like: [member Roster.lore], [member Character.lore]. What is
## written is kept as it is typed ([code]Campaign.write_lore()[/code]), so there is
## nothing to press to save it, and nothing is lost by leaving the page.
##
## In a column down the middle of its parent, as wide as a line of text is easy to
## read.
class_name LoreBox
extends TextArea

const WIDTH := 900.0
const FOR_ROSTER := "Write the lore of %s here: who they are, what brought them together, what they fight for." \
	+ "\n\nIt is saved as you write."
const FOR_CHARACTER := "Write %s's lore here: who they are, where they came from, what they have lived through." \
	+ "\n\nIt is saved as you write."
const NOTHING_YET := "Nothing has been written about %s yet. Lore is written between battles, in Roster Management."

## Whose lore it is, a [Roster] or a [Character]; null for nobody's.
var _of: Resource


func _init() -> void:
	super()
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_bottom = 1.0
	offset_left = -WIDTH * 0.5
	offset_right = WIDTH * 0.5
	text_changed.connect(_keep)
	# It only says so as the frame ends, which may be too late for the last letter.
	tree_exiting.connect(_keep)


## Shows the lore of [param of], a [Roster] or a [Character], or of nobody for null.
## [param can_write] false, it is only there to be read. Shown the same again, it
## leaves the caret and the page where they are.
func show_lore(of: Resource, can_write: bool) -> void:
	_keep()
	var lore: String = of.get(&"lore") if of != null else ""
	if of != _of or lore != text:
		show_text(lore)
	_of = of
	editable = can_write and of != null
	# With nothing to do in it, the arrow keys pass it by.
	focus_mode = FOCUS_ALL if editable else FOCUS_CLICK
	placeholder_text = ""
	if of != null:
		var hint := FOR_ROSTER if of is Roster else FOR_CHARACTER
		placeholder_text = (hint if can_write else NOTHING_YET) % of.get(&"display_name")


func _keep() -> void:
	if _of != null and editable and text != _of.get(&"lore"):
		Campaign.write_lore(_of, text)
