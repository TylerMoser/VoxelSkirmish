## What a [Faction] teaches everyone who fights for it: the first [SkillTree] on
## their Skills page, the same for every one of its unit types.
##
## A resource of its own, and not part of the [Faction]: a faction points at its unit
## types, so were they to point back at it neither could be loaded. Both point at this
## ([member Faction.teaches], [member Character.faction_tree]).
##
## Saves name one by its path, so never move or rename one once in play.
class_name FactionTree
extends SkillSource
