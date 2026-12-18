@tool
extends EditorPlugin
## Registers the export plugin that cuts the web build into a base download
## (title, map, first world) and one pack per other world.

const Exporter := preload("res://addons/world_packs/exporter.gd")

var _exporter: EditorExportPlugin


func _enter_tree() -> void:
	_exporter = Exporter.new()
	add_export_plugin(_exporter)


func _exit_tree() -> void:
	remove_export_plugin(_exporter)
