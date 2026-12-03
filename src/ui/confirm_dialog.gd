# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name ConfirmDialog extends ModalPanel
## A plain confirm (playbook 6.4): a title, a line, the confirm button and a button to keep
## things as they are. Back is the same as keeping.

var _on_confirm: Callable = Callable()


static func create(app_root: App, title: String, text: String, confirm_text: String, keep_text: String, on_confirm: Callable) -> ConfirmDialog:
	var dialog: ConfirmDialog = ConfirmDialog.new()
	dialog.app = app_root
	dialog._on_confirm = on_confirm
	dialog.add_title(title)
	dialog.add_text(text)
	dialog.add_button(confirm_text, UiTheme.PRIMARY_BUTTON, dialog.confirm)
	dialog.add_button(keep_text, &"", dialog.close)
	return dialog


## The confirm button: the dialog closes, then the action runs.
func confirm() -> void:
	var action: Callable = _on_confirm
	close()
	if action.is_valid():
		action.call()
