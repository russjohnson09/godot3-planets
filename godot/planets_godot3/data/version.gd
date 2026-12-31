extends Reference
## App version footer text ("v1.0.0 (2026-01-01)" on releases,
## "dev" on local builds), shared by every screen that shows it.
## Git tags are the version source of truth: the release export
## stamps version.txt/release_date.txt (both generated, never
## committed) so tag, APK version/name and this footer agree.

static func text() -> String:
	var version = _read_text_file("res://version.txt", "dev")
	if version == "dev":
		return "dev"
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
