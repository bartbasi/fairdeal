# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The security baseline from CLAUDE.md, checked on every script: no network
## code, no loader that can create objects from file data, no Godot randomness
## near deals, and no stray code that hands an address to the phone.

## Words that must never appear in a script. Matched as whole words.
const FORBIDDEN: PackedStringArray = [
	"HTTPRequest", "HTTPClient", "StreamPeerTCP", "StreamPeerTLS", "TCPServer",
	"PacketPeerUDP", "UDPServer", "PacketPeerDTLS", "DTLSServer",
	"WebSocketPeer", "WebSocketMultiplayerPeer", "WebRTCPeerConnection",
	"WebRTCMultiplayerPeer", "WebRTCDataChannel", "ENetConnection",
	"ENetMultiplayerPeer", "ENetPacketPeer", "MultiplayerPeer", "JavaScriptBridge",
	"str_to_var", "bytes_to_var", "bytes_to_var_with_objects", "get_var",
	"ConfigFile", "dict_to_inst", "base64_to_variant", "UPNP", "UPNPDevice",
	"resolve_hostname", "resolve_hostname_addresses", "resolve_hostname_queue_item",
	"JavaClassWrapper", "JNISingleton", "decode_var", "to_native", "Expression",
	"source_code", "load_resource_pack", "shell_show_in_file_manager",
	"request_permission", "request_permissions",
	"StreamPeerUDS", "UDSServer", "StreamPeerSocket", "SocketServer", "IP",
	"JavaClass", "JavaObject",
]
## Calls the game itself must never make. Tests and tools may load scenes and
## run Godot, so these are checked in everything that ships: every folder except
## the ones the export leaves out.
const GAME_FORBIDDEN: PackedStringArray = [
	"ResourceLoader", "OS\\.execute", "OS\\.execute_with_pipe", "OS\\.create_process",
	"OS\\.create_instance", "Engine\\.get_singleton", "ClassDB\\.instantiate",
	"OS\\.kill", "OS\\.set_restart_on_exit", "clipboard_get", "clipboard_get_primary",
	"set_script",
]
## Folders the export leaves out (export_presets.cfg). Everything else ships.
const NOT_SHIPPED: PackedStringArray = [
	"res://tests/", "res://tools/", "res://prototypes/", "res://scripts/",
]
## Godot's own randomness. Deals, the solver and the tests use our seeded
## generator only (CLAUDE.md). Deal numbers and library positions are picked in
## the app and the save code, so the whole game is checked, not only the rules.
const GODOT_RANDOM: PackedStringArray = [
	"randi", "randf", "randi_range", "randf_range", "randfn", "randomize",
	"rand_from_seed", "RandomNumberGenerator", "pick_random",
]
## Array.shuffle() takes no arguments. Our own shuffle always takes a generator.
const GODOT_SHUFFLE: String = "\\.shuffle\\s*\\(\\s*\\)"
## The only folders that may use Godot's randomness: throwaway prototypes, and the
## tools that draw the icon and the store graphics. Everything else is checked.
const RANDOM_ALLOWED: PackedStringArray = [
	"res://prototypes/", "res://tools/icon/", "res://tools/store/",
]
## Files scanned: scripts, shaders, and scenes and resources, which can hold scripts.
const SCANNED: PackedStringArray = ["gd", "gdshader", "tscn", "tres"]
## Binary scenes and resources cannot be scanned, so the project has none.
const BINARY: PackedStringArray = ["scn", "res"]
## Compiled code and packed files cannot be scanned either, and the game needs none.
const COMPILED: PackedStringArray = [
	"gdextension", "gdc", "pck", "zip", "so", "dll", "jar", "aar",
]
## The only file in the game that opens files and parses JSON. It holds the size
## cap and the byte checks (docs/ARCHITECTURE.md section 7.2).
const JSON_FILES: PackedStringArray = ["res://src/save/json_file.gd"]
## Reads the license texts that ship inside the package, as plain text only.
const TEXT_READERS: PackedStringArray = ["res://src/ui/license_text.gd"]
## The only file allowed to call OS.shell_open (docs/ARCHITECTURE.md section 11).
const LINKS_FILES: PackedStringArray = ["res://src/ui/links.gd"]
## The rules engine and the solver run on a worker thread (docs/ARCHITECTURE.md
## section 5), so they hold no Nodes and no shared static state.
const THREAD_SAFE_DIRS: PackedStringArray = ["res://src/rules/", "res://src/solver/"]
const THREAD_UNSAFE: String = "(\\bextends\\s+(?:Node\\w*|Control|CanvasItem)\\b|\\bstatic\\s+var\\b)"
## Skipped only at the top of the project. A folder with one of these names deeper
## down would ship, so it is scanned.
const SKIPPED_DIRS: PackedStringArray = [".godot", ".git", ".claude", "android", "build", "docs"]
## Text files checked for a path into a user folder, docs included.
const USER_PATH_SCANNED: PackedStringArray = [
	"gd", "gdshader", "tscn", "tres", "md", "sh", "ps1", "cfg", "godot", "txt", "json",
	"tsv", "import", "uid", "gitignore", "gitattributes",
]
const USER_PATH_SKIPPED: PackedStringArray = [".godot", ".git", "android", "build", "data"]
## This folder names the forbidden words on purpose.
const OWN_DIR: String = "res://tests/project"


func test_no_network_code_or_unsafe_loaders() -> void:
	var regex: RegEx = RegEx.create_from_string("\\b(" + "|".join(FORBIDDEN) + ")\\b")
	for path: String in _scripts():
		_fail_on_match(path, regex)


func test_the_game_never_loads_resources_or_runs_programs() -> void:
	# A bare load( call, but not preload(), which only takes paths written in the
	# code, and not a method of our own such as a save store's load_stats.
	var regex: RegEx = RegEx.create_from_string(
		"(\\b(?:" + "|".join(GAME_FORBIDDEN) + ")\\b|(?<![\\w.])load\\s*\\()")
	var checked: int = 0
	for path: String in _scripts():
		if _in_any(path, NOT_SHIPPED):
			continue
		checked += 1
		_fail_on_match(path, regex)
	assert_true(checked > 0, "the game's own files were scanned")


func test_deals_solver_and_tests_never_use_godot_randomness() -> void:
	var regex: RegEx = RegEx.create_from_string(
		"(\\b(?:" + "|".join(GODOT_RANDOM) + ")\\b|" + GODOT_SHUFFLE + ")")
	for path: String in _scripts():
		if not _in_any(path, RANDOM_ALLOWED):
			_fail_on_match(path, regex)


func test_rules_and_solver_hold_no_nodes_or_static_state() -> void:
	var regex: RegEx = RegEx.create_from_string(THREAD_UNSAFE)
	for path: String in _scripts():
		if _in_any(path, THREAD_SAFE_DIRS):
			_fail_on_match(path, regex)


func test_no_scene_or_resource_holds_a_script() -> void:
	# A script written inside a scene or resource would dodge the checks above.
	for path: String in _scripts():
		if path.get_extension() != "tscn" and path.get_extension() != "tres":
			continue
		if FileAccess.get_file_as_string(path).contains("type=\"GDScript\""):
			fail("%s holds a script; put it in a .gd file" % path)


func test_the_game_never_uses_the_prototypes() -> void:
	# prototypes/ is left out of the export, so a path into it would break the game.
	for path: String in _scripts():
		if _in_any(path, NOT_SHIPPED):
			continue
		if FileAccess.get_file_as_string(path).contains("res://prototypes"):
			fail("%s uses a file in prototypes/, which does not ship" % path)


func test_the_project_has_no_binary_scenes_or_resources() -> void:
	var found: PackedStringArray = PackedStringArray()
	_collect("res://", found, BINARY)
	for path: String in found:
		fail("%s is a binary scene or resource, which the checks cannot read" % path)


func test_the_project_has_no_compiled_code_or_packed_files() -> void:
	var found: PackedStringArray = PackedStringArray()
	_collect("res://", found, COMPILED)
	for path: String in found:
		fail("%s is compiled code or a packed file, which the checks cannot read" % path)


func test_no_file_names_a_user_folder() -> void:
	# A path into a user folder gives away the account name (CLAUDE.md). Docs are
	# checked too. Write %TEMP%, %APPDATA% or %USERPROFILE% instead.
	var regex: RegEx = RegEx.create_from_string(
		"(?i)(c:[\\\\/]+users[\\\\/]+\\w|/c/users/\\w|/home/\\w)")
	var files: PackedStringArray = PackedStringArray()
	_collect_text("res://", files)
	assert_true(files.size() > 0, "text files were scanned")
	for path: String in files:
		_fail_on_match(path, regex)


func _collect_text(dir_path: String, out: PackedStringArray) -> void:
	for sub_dir: String in DirAccess.get_directories_at(dir_path):
		if dir_path == "res://" and USER_PATH_SKIPPED.has(sub_dir):
			continue
		_collect_text(dir_path.path_join(sub_dir), out)
	for file_name: String in DirAccess.get_files_at(dir_path):
		if USER_PATH_SCANNED.has(file_name.get_extension()) or file_name == "NOTICE":
			out.append(dir_path.path_join(file_name))


func test_only_the_json_file_reads_files_or_parses_json() -> void:
	# A second reader in the game would skip the size cap and the byte checks of
	# JsonFile (docs/ARCHITECTURE.md section 7.2).
	var any_read: RegEx = RegEx.create_from_string(
		"(\\bJSON\\s*\\.\\s*\\w+|\\bFileAccess\\s*\\.\\s*open\\w*|\\bget_file_as_\\w+)")
	var all_but_text: RegEx = RegEx.create_from_string(
		"(\\bJSON\\s*\\.\\s*\\w+|\\bFileAccess\\s*\\.\\s*open\\w*|\\bget_file_as_bytes)")
	var checked: int = 0
	for path: String in _scripts():
		if _in_any(path, NOT_SHIPPED) or JSON_FILES.has(path):
			continue
		checked += 1
		_fail_on_match(path, all_but_text if TEXT_READERS.has(path) else any_read)
	assert_true(checked > 0, "the game's own files were scanned")


func test_only_the_links_file_opens_addresses() -> void:
	for path: String in _scripts():
		if LINKS_FILES.has(path):
			continue
		if FileAccess.get_file_as_string(path).contains("shell_open"):
			fail("%s calls shell_open, which only the links file may do" % path)


func _fail_on_match(path: String, regex: RegEx) -> void:
	var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
	for i: int in lines.size():
		var found: RegExMatch = regex.search(lines[i])
		if found != null:
			fail("%s:%d uses %s" % [path, i + 1, found.get_string(1)])


func _in_any(path: String, dirs: PackedStringArray) -> bool:
	for dir_path: String in dirs:
		if path.begins_with(dir_path):
			return true
	return false


func _scripts() -> PackedStringArray:
	var files: PackedStringArray = PackedStringArray()
	_collect("res://", files, SCANNED)
	return files


func _collect(dir_path: String, out: PackedStringArray, extensions: PackedStringArray) -> void:
	for sub_dir: String in DirAccess.get_directories_at(dir_path):
		var sub_path: String = dir_path.path_join(sub_dir)
		if (dir_path == "res://" and SKIPPED_DIRS.has(sub_dir)) or sub_path == OWN_DIR:
			continue
		_collect(sub_path, out, extensions)
	for file_name: String in DirAccess.get_files_at(dir_path):
		if extensions.has(file_name.get_extension()):
			out.append(dir_path.path_join(file_name))
