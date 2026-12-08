# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Builds the small static site for GitHub Pages from docs/store/privacy-policy.md. It writes:
##     index.html                   the game page
##     privacy-policy/index.html    the policy
##     .nojekyll                    empty, so GitHub serves the files as they are
## Run from the repo root, with no window needed:
##     godot --headless --path . --script res://tools/store/make_site.gd
## It writes to docs/store/site/. To write somewhere else (the store check does this to
## compare), add a folder:  -- --out=/some/folder
## The markdown reader knows only what the policy uses: headings, paragraphs, bullet lists
## and bold. Three plain addresses in the policy text become links. Nothing here ships in
## the APK.

const POLICY_FILE: String = "res://docs/store/privacy-policy.md"
const DEFAULT_OUT: String = "res://docs/store/site"

const GAME_TITLE: String = "Fair Deal Solitaire"
const COPYRIGHT: String = "Copyright 2026 Play, Inc."
const MADE_BY: String = "Made by Bart Basi"
## The only outbound addresses on the pages. All are plain links.
const SOURCE_URL: String = "https://github.com/bartbasi/fairdeal"
const PLAY_URL: String = "https://play.google.com/store/apps/details?id=io.github.bartbasi.fairdeal"
const COFFEE_URL: String = "https://buymeacoffee.com/playinc"
const COMPANY_URL: String = "https://freeplayinc.org/"
const FEEDBACK_URL: String = "mailto:bartbasi@gmail.com"

## Inline CSS. No script, no font file, no image, nothing from another address. Light colors
## by default, dark through prefers-color-scheme. The check script reads the color lines
## (one rule per line, background then color) and tests 4.5:1, so keep this shape.
const CSS: String = """
:root { color-scheme: light dark; }
html, body { background: #ffffff; color: #1b1b1b; }
body { margin: 0 auto; padding: 1rem 1.25rem 3rem; max-width: 40rem;
  font-family: system-ui, -apple-system, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
  font-size: 1.0625rem; line-height: 1.6; }
h1 { font-size: 1.7rem; line-height: 1.25; margin: 1.5rem 0 0.75rem; }
h2 { font-size: 1.25rem; line-height: 1.3; margin: 2rem 0 0.5rem; }
p, ul { margin: 0.75rem 0; }
li { margin: 0.4rem 0; }
a { color: #0b5a3c; text-decoration: underline; }
nav, footer { color: #4a4a4a; font-size: 0.95rem; }
footer { margin-top: 2.5rem; padding-top: 1rem; border-top: 1px solid #c9c9c9; }
@media (prefers-color-scheme: dark) {
html, body { background: #14181a; color: #ececec; }
a { color: #86d4a8; }
nav, footer { color: #b8b8b8; }
footer { border-top-color: #3a3f42; }
}
"""


## The game page text. It says only what docs/store/listing.md's claims table backs.
func _home_lines() -> PackedStringArray:
	return PackedStringArray([
		"<h1>Fair Deal Solitaire</h1>",
		"<p>Fair Deal Solitaire is a solitaire collection for Android phones with four classic games. Every deal you get by default has been played to a win by the game's own solver, so you know it can be won.</p>",
		"<p>It is free. <a href=\"%s\">Get it on Google Play</a>.</p>" % PLAY_URL,
		"<h2>The four games</h2>",
		"<ul>",
		"<li>Klondike, with Draw 1 or Draw 3</li>",
		"<li>Spider, with 1, 2 or 4 suits</li>",
		"<li>FreeCell</li>",
		"<li>TriPeaks</li>",
		"</ul>",
		"<h2>Proven winnable deals</h2>",
		"<p>Each of the seven ways to play has 5,000 deals that the solver has won before the game ships. A checked deal can be won, but that does not mean it is easy. If you want a random deal, you can pick one. The game tells you plainly that a random deal may not be winnable.</p>",
		"<p>You can type a deal number to play the same deal again. Hints, a check that answers yes, no or not sure, and a replay of the solver's win are there when you want them.</p>",
		"<h2>Offline and private</h2>",
		"<p>The game works fully offline. It has no ads, no in-app purchases, no accounts and no tracking, and it asks for no Android permissions. It collects no data. The <a href=\"privacy-policy/\">privacy policy</a> has the details.</p>",
		"<h2>Free software</h2>",
		"<p>Fair Deal Solitaire is free software under the GNU GPL version 3, with additional terms. Every card, table and sound is made by the game's own code. The <a href=\"%s\">source code</a> is public.</p>" % SOURCE_URL,
		"<h2>Links</h2>",
		"<ul>",
		"<li><a href=\"%s\">Fair Deal Solitaire on Google Play</a></li>" % PLAY_URL,
		"<li><a href=\"%s\">Source code</a></li>" % SOURCE_URL,
		"<li><a href=\"privacy-policy/\">Privacy policy</a></li>",
		"<li><a href=\"%s\">Play, Inc.</a></li>" % COMPANY_URL,
		"</ul>",
	])


func _init() -> void:
	var out_dir: String = _out_dir()
	var policy_md: String = FileAccess.get_file_as_string(POLICY_FILE)
	if policy_md.is_empty():
		push_error("make_site: could not read the policy.")
		quit(1)
		return
	var policy_title: String = _first_heading(policy_md)
	var ok: bool = true
	ok = _write(out_dir.path_join("index.html"), _home_page()) and ok
	ok = _write(out_dir.path_join("privacy-policy/index.html"), _policy_page(policy_title, policy_md)) and ok
	ok = _write(out_dir.path_join(".nojekyll"), "") and ok
	if not ok:
		quit(1)
		return
	print("Site written to ", out_dir)
	quit(0)


func _out_dir() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			return arg.substr(6)
	return ProjectSettings.globalize_path(DEFAULT_OUT)


func _write(path: String, text: String) -> bool:
	var err: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if err != OK:
		push_error("make_site: cannot make the folder for %s (error %d)." % [path, err])
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("make_site: cannot write %s." % path)
		return false
	file.store_string(text)
	file.close()
	return true


func _first_heading(md: String) -> String:
	for line: String in md.split("\n"):
		if line.begins_with("# "):
			return line.substr(2).strip_edges()
	return GAME_TITLE


## Plain text to HTML text. Only the characters that matter in HTML.
func _escape(text: String) -> String:
	return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;")


## Escapes the text, turns **bold** into <strong>, and links the three plain addresses.
func _inline(text: String) -> String:
	var bold: RegEx = RegEx.create_from_string("\\*\\*(.+?)\\*\\*")
	return _linkify(bold.sub(_escape(text), "<strong>$1</strong>", true))


## The only addresses the policy text may link. The words stay as written.
func _linkify(text: String) -> String:
	var addresses: RegEx = RegEx.create_from_string(
		"bartbasi@gmail\\.com|github\\.com/bartbasi/fairdeal|buymeacoffee\\.com/playinc")
	var out: String = ""
	var at: int = 0
	for found: RegExMatch in addresses.search_all(text):
		var shown: String = found.get_string()
		out += text.substr(at, found.get_start() - at)
		out += "<a href=\"%s\">%s</a>" % [_href_for(shown), shown]
		at = found.get_end()
	return out + text.substr(at)


func _href_for(shown: String) -> String:
	if shown.begins_with("github"):
		return SOURCE_URL
	if shown.begins_with("buymeacoffee"):
		return COFFEE_URL
	return FEEDBACK_URL


## Headings, paragraphs, bullet lists. A paragraph is the lines up to a blank line.
func _markdown_to_html(md: String) -> String:
	var html: PackedStringArray = []
	var para: PackedStringArray = []
	var in_list: bool = false
	for raw: String in md.split("\n"):
		var line: String = raw.strip_edges(false, true)
		if line.begins_with("- "):
			_flush_paragraph(html, para)
			if not in_list:
				html.append("<ul>")
				in_list = true
			html.append("<li>%s</li>" % _inline(line.substr(2)))
			continue
		if in_list:
			html.append("</ul>")
			in_list = false
		if line.is_empty():
			_flush_paragraph(html, para)
		elif line.begins_with("## "):
			_flush_paragraph(html, para)
			html.append("<h2>%s</h2>" % _inline(line.substr(3)))
		elif line.begins_with("# "):
			_flush_paragraph(html, para)
			html.append("<h1>%s</h1>" % _inline(line.substr(2)))
		else:
			para.append(line)
	_flush_paragraph(html, para)
	if in_list:
		html.append("</ul>")
	return "\n".join(html)


func _flush_paragraph(html: PackedStringArray, para: PackedStringArray) -> void:
	if para.is_empty():
		return
	html.append("<p>%s</p>" % _inline(" ".join(para)))
	para.clear()


func _page(title: String, body: String) -> String:
	return """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>%s</title>
<style>%s</style>
</head>
<body>
%s
</body>
</html>
""" % [_escape(title), CSS, body]


func _home_page() -> String:
	var body: String = "\n".join([
		"<main>",
		"\n".join(_home_lines()),
		"</main>",
		"<footer>",
		"<p>%s<br>%s</p>" % [_escape(COPYRIGHT), _escape(MADE_BY)],
		"</footer>",
	])
	return _page(GAME_TITLE + ": solitaire for Android", body)


func _policy_page(title: String, policy_md: String) -> String:
	var body: String = "\n".join([
		"<nav><a href=\"../\">%s</a></nav>" % _escape(GAME_TITLE),
		"<main>",
		_markdown_to_html(policy_md),
		"</main>",
	])
	return _page(title, body)
