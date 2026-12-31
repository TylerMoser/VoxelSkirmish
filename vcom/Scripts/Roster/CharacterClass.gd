## What someone has trained as: a [SkillTree], the same whether the class is
## the character's Main Class or their Multi-Class. The player chooses both
## ([method Character.take_class]), from [constant ClassPicker.CLASSES].
##
## Saves name one by its path, so never move or rename one once in play.
class_name CharacterClass
extends SkillSource

## What it is about, in a line, for whoever is choosing one.
@export_multiline var description := ""
