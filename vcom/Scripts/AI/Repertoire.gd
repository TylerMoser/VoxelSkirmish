## What a computer-controlled unit knows how to do, and what it thinks of in choosing where to be: the pieces a [TacticalAI]
## plans with. One is shared by every kind of enemy ([code]Resources/AI/Repertoire.tres[/code]), so that what is added to
## it they all have, each weighing it by its own [Temperament]; a kind that should know more, or less, has one of its
## own.
class_name Repertoire
extends Resource

@export var behaviors: Array[AIBehavior] = []
@export var considerations: Array[AIConsideration] = []
