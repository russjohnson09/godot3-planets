extends Reference
## App version footer text ("v1.0.0" or "v1.0.0 (2026-01-01)"),
## shared by every screen that shows it. version.txt is the single
## source of truth; release_date.txt stays "dev" until a release
## export stamps it.

static func text() -> String:
	var version = _read_text_file("res://version.txt", "dev")
	var release_date = _read_text_file("res://release_date.txt", "dev")
	if release_date == "dev":
		return "v%s" % version
	return "v%s (%s)" % [version, release_date]


static func _read_text_file(path: String, fallback: String) -> String:
	var file = File.new()
	if not file.file_exists(path):
		return fallback
	file.open(path, File.READ)
	var text = file.get_as_text().strip_edges()
	file.close()
	if text.empty():
		return fallback
	return text
