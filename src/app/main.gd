# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends Control
## Placeholder main scene for the scaffold. It shows the working name and the
## window size, so an install on the phone proves the build runs and resizes.
## The real front door replaces this in the build phase.

var _label: Label = Label.new()


func _ready() -> void:
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 64)
	add_child(_label)
	get_viewport().size_changed.connect(_show_size)
	_show_size()


func _show_size() -> void:
	var size_px: Vector2i = DisplayServer.window_get_size()
	_label.text = "Fair Deal Solitaire\nscaffold build\n%d x %d" % [size_px.x, size_px.y]
