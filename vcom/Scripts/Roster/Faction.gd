## A side a [Roster] can be drawn from, such as the Freemen: what it is called,
## what it says of itself as the player chooses one, and who will fight for it.
##
## Stateless, like an [Item]: every roster of a faction points at the one
## [code].tres[/code], and saves name it by its path, so never move one once
## in play.
class_name Faction
extends Resource

@export var display_name := ""
@export_multiline var description := ""
## The unit types for hire, in the order the Hire tab shows them. Each is a
## [Character] to be copied, never hired itself (see [method Character.hire]),
## so there are always more: its name is the type's ("Raider"), and its
## [member Character.hire_cost] what each one costs. Saves name these by path
## too.
@export var recruits: Array[Character] = []
## What it teaches them all: the same [member Character.faction_tree] each of them has.
@export var teaches: FactionTree
