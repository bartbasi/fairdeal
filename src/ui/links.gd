# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Links extends RefCounted
## The only way out of the app (docs/ARCHITECTURE.md section 11). Every address is a constant
## written once, never built from input. Only the subject and body of the feedback draft carry
## the version and the device. This is the only file that calls OS.shell_open, and open() hands
## on only an address that is_ours() accepts, whoever calls it.

const COFFEE_URL: String = "https://buymeacoffee.com/playinc"
const SOURCE_URL: String = "https://github.com/bartbasi/fairdeal"
const SOURCE_SHOWN: String = "github.com/bartbasi/fairdeal"
const FEEDBACK_EMAIL: String = "bartbasi@gmail.com"

## Who opens a link. Empty means the phone (OS.shell_open). Tests put a recorder here and
## reset it to Callable() in after_each().
static var opener: Callable = Callable()


## Hands url to the opener, or to the phone when no opener is set. Does nothing for an address
## that is not ours. A failure to open shows nothing.
static func open(url: String) -> void:
	if not is_ours(url):
		return
	if opener.is_valid():
		opener.call(url)
		return
	OS.shell_open(url)


## True for the coffee address, the source address, or exactly the feedback draft of this build.
static func is_ours(url: String) -> bool:
	return url == COFFEE_URL or url == SOURCE_URL or url == feedback_url(version(), device_text())


static func open_coffee() -> void:
	open(COFFEE_URL)


static func open_source() -> void:
	open(SOURCE_URL)


static func send_feedback() -> void:
	open(feedback_url(version(), device_text()))


static func app_name() -> String:
	return str(ProjectSettings.get_setting("application/config/name", ""))


static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


static func device_text() -> String:
	return "%s, %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version_alias()]


## The email draft: to the fixed address, with the version in the subject and the version and
## device in the body, so the player writes above that line and can edit all of it. uri_encode
## escapes &, ?, #, = and line breaks, so a strange model name cannot add a recipient or a header.
static func feedback_url(version_text: String, device: String) -> String:
	var subject: String = "%s feedback (version %s)" % [app_name(), version_text]
	var body: String = "\n\n\nSent from %s %s on %s" % [app_name(), version_text, device]
	return "mailto:%s?subject=%s&body=%s" % [FEEDBACK_EMAIL, subject.uri_encode(), body.uri_encode()]
