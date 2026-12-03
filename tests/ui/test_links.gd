# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The three ways out of the app (ARCH 11, CLAUDE.md 2026-11-08). Every test puts a recorder in
## Links.opener, so nothing real ever opens.

var _calls: PackedStringArray = PackedStringArray()


func before_each() -> void:
	_calls = PackedStringArray()
	Links.opener = func(url: String) -> void: _calls.append(url)


func after_each() -> void:
	# A lambda left in a static var crashed another Play, Inc. game's engine on quit.
	Links.opener = Callable()


func _count(text: String, part: String) -> int:
	return text.split(part).size() - 1


func test_the_addresses_are_the_fixed_constants() -> void:
	assert_eq(Links.COFFEE_URL, "https://buymeacoffee.com/playinc")
	assert_eq(Links.SOURCE_URL, "https://github.com/bartbasi/fairdeal")
	assert_eq(Links.SOURCE_SHOWN, "github.com/bartbasi/fairdeal")
	assert_eq(Links.FEEDBACK_EMAIL, "bartbasi@gmail.com")
	assert_eq("https://" + Links.SOURCE_SHOWN, Links.SOURCE_URL, "About shows the same address it opens")


func test_the_coffee_button_hands_its_constant_to_the_opener_once() -> void:
	Links.open_coffee()
	assert_eq(_calls, PackedStringArray([Links.COFFEE_URL]))


func test_the_source_link_hands_its_constant_to_the_opener_once() -> void:
	Links.open_source()
	assert_eq(_calls, PackedStringArray([Links.SOURCE_URL]))


func test_send_feedback_hands_the_draft_to_the_opener_once() -> void:
	Links.send_feedback()
	assert_eq(_calls.size(), 1)
	assert_eq(_calls[0], Links.feedback_url(Links.version(), Links.device_text()))
	assert_true(_calls[0].begins_with("mailto:bartbasi@gmail.com?subject="), "to the fixed address only")


func test_open_refuses_every_address_that_is_not_ours() -> void:
	var refused: PackedStringArray = PackedStringArray([
		"",
		"https://example.com",
		"http://buymeacoffee.com/playinc",
		"https://buymeacoffee.com/playinc/",
		"https://buymeacoffee.com/playinc ",
		"https://buymeacoffee.com/playinc?utm=1",
		"https://buymeacoffee.com/playinc#x",
		"https://buymeacoffee.com/other",
		"https://github.com/bartbasi/fairdeal/issues",
		"https://github.com/bartbasi/other",
		"mailto:someone@example.com",
		"mailto:bartbasi@gmail.com",
		"mailto:bartbasi@gmail.com?subject=hello",
		"mailto:bartbasi@gmail.com,other@example.com?subject=x",
		"file:///etc/passwd",
		"tel:123",
		"intent://x#Intent;end",
	])
	for url: String in refused:
		Links.open(url)
		assert_false(Links.is_ours(url), "refused: %s" % url)
	assert_eq(_calls.size(), 0, "nothing reached the opener")


func test_the_feedback_draft_of_another_version_or_device_is_not_ours() -> void:
	# Only the draft built from this build's own version and device is ours.
	var other: String = Links.feedback_url("999", Links.device_text())
	var other_device: String = Links.feedback_url(Links.version(), "Some other phone")
	assert_false(Links.is_ours(other))
	assert_false(Links.is_ours(other_device))
	Links.open(other)
	Links.open(other_device)
	assert_eq(_calls.size(), 0)


func test_is_ours_accepts_the_three_addresses_only() -> void:
	assert_true(Links.is_ours(Links.COFFEE_URL))
	assert_true(Links.is_ours(Links.SOURCE_URL))
	assert_true(Links.is_ours(Links.feedback_url(Links.version(), Links.device_text())))


func test_open_hands_on_an_address_that_is_ours() -> void:
	Links.open(Links.COFFEE_URL)
	Links.open(Links.SOURCE_URL)
	assert_eq(_calls, PackedStringArray([Links.COFFEE_URL, Links.SOURCE_URL]))


func test_the_feedback_subject_and_body_follow_the_contract() -> void:
	var url: String = Links.feedback_url("1.2", "Phone X, Android 16")
	var name: String = Links.app_name()
	assert_eq(name, "Fair Deal Solitaire")
	var parts: PackedStringArray = url.split("?")
	assert_eq(parts.size(), 2, "one question mark")
	assert_eq(parts[0], "mailto:bartbasi@gmail.com")
	var fields: PackedStringArray = parts[1].split("&")
	assert_eq(fields.size(), 2, "a subject and a body, nothing else")
	assert_true(fields[0].begins_with("subject="))
	assert_true(fields[1].begins_with("body="))
	assert_eq(fields[0].trim_prefix("subject=").uri_decode(), "Fair Deal Solitaire feedback (version 1.2)")
	assert_eq(fields[1].trim_prefix("body=").uri_decode(), "\n\n\nSent from Fair Deal Solitaire 1.2 on Phone X, Android 16")


func test_a_strange_model_name_cannot_add_a_recipient_or_a_header() -> void:
	var nasty: String = "X&bcc=evil@example.com?cc=a@b.c#frag=1\r\nBcc: z@example.com"
	var url: String = Links.feedback_url("1&2=3", nasty)
	assert_eq(_count(url, "?"), 1, "one question mark")
	assert_eq(_count(url, "&"), 1, "one separator between the subject and the body")
	assert_eq(_count(url, "="), 2, "only subject= and body=")
	assert_eq(_count(url, "#"), 0)
	assert_false(url.contains("\n") or url.contains("\r") or url.contains(" "), "no raw line break or space")
	assert_false(url.contains("&bcc="))
	assert_false(url.contains(",") and url.find(",") < url.find("?"), "no second recipient")
	var body: String = url.split("&body=")[1].uri_decode()
	assert_true(body.ends_with(nasty), "the text is kept, only escaped")


func test_the_version_and_the_device_come_from_the_project_and_the_phone() -> void:
	assert_eq(Links.version(), str(ProjectSettings.get_setting("application/config/version")))
	assert_true(Links.version() != "")
	assert_true(Links.device_text().contains(OS.get_name()))
	assert_eq(Links.device_text(), "%s, %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version_alias()])


func test_only_the_links_file_hands_anything_to_another_app() -> void:
	# The project test checks every file; this one checks src/ui and src/app by name. The call's
	# name is built in two parts so that this file does not hold the whole word itself.
	var call_name: String = "shell" + "_open"
	for folder: String in ["res://src/ui", "res://src/app"]:
		for file_name: String in DirAccess.get_files_at(folder):
			if not file_name.ends_with(".gd") or file_name == "links.gd":
				continue
			var text: String = FileAccess.get_file_as_string(folder.path_join(file_name))
			assert_false(text.contains(call_name), "%s must go through Links" % file_name)
			assert_false(text.contains("Links.open("), "%s must use open_coffee, open_source or send_feedback" % file_name)
