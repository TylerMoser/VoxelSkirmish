@tool
## Has every export carry the .vox files ([code]VoxExporter.gd[/code]).
extends EditorPlugin

const Exporter := preload("res://addons/vox_export/VoxExporter.gd")

var _exporter: Exporter


func _enter_tree() -> void:
	_exporter = Exporter.new()
	add_export_plugin(_exporter)


func _exit_tree() -> void:
	remove_export_plugin(_exporter)
	_exporter = null
