# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name AboutText extends RefCounted
## The words of About. The wording is the playbook's (6.3 and 16.3, section 5), with the app name
## filled in. "What it is" and the license row subtitles for the added rows are ours.

const TITLE: String = "About"
const MADE_BY: String = "Made by Bart Basi"
const COPYRIGHT: String = "Copyright 2026 Play, Inc."
const SOURCE_PREFIX: String = "Source code: "

const WHAT_TITLE: String = "What it is"
const WHAT: String = "Fair Deal Solitaire is a collection of four solitaire games: Klondike, Spider, FreeCell and TriPeaks. Every default deal is checked first, so it can be won."

const OFFLINE_TITLE: String = "Offline, no data"
const OFFLINE: String = "Fair Deal Solitaire works fully offline. It collects no data, has no ads or accounts and asks for no permissions. Only three buttons open another app on your phone: Buy me a coffee and the source code link open your browser, and Send feedback opens your email app with a draft you can edit. The app itself sends nothing."

const SUPPORT_TITLE: String = "Supporting Fair Deal Solitaire"
const SUPPORT: String = "Fair Deal Solitaire is free, with no ads and no tracking, and it always will be. If you'd like to support more games like it, you can buy me a coffee. Never expected, always appreciated."

const LICENSES_TITLE: String = "Licenses"
## Never counts the terms (CLAUDE.md): "with additional terms".
const LICENSES: String = "Fair Deal Solitaire is free software: you can share and change it under the GNU General Public License, version 3, with additional terms. Any copy keeps the attribution above, and changed versions are marked as changed. Fair Deal Solitaire comes with no warranty."

const FEEDBACK_TITLE: String = "Feedback"
const FEEDBACK: String = "I'd love to hear what you think: what you enjoyed, where you got stuck, and what you'd like to see next."
const SEND_FEEDBACK: String = "Send feedback"

## The license rows: [page, name, what it is].
const ROWS: Array[Array] = [
	[&"app", "Fair Deal Solitaire", "GNU GPL version 3, with additional terms"],
	[&"engine", "Godot Engine", "MIT license and its parts"],
	[&"android", "Android libraries", "Apache License 2.0, LLVM libc++"],
	[&"font", "Outfit font", "SIL Open Font License 1.1"],
]


## "Version 0.1", or "" when the project has no version.
static func version_text() -> String:
	var version: String = Links.version()
	return "" if version == "" else "Version " + version


static func source_text() -> String:
	return SOURCE_PREFIX + Links.SOURCE_SHOWN
