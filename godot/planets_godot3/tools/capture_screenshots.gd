extends Node
## Planet Learner screenshot capture harness
## (tools/capture_screenshots.tscn).
##
## This scene is a test/tooling scene, not part of the game: it
## instances the real main.tscn, drives its screen manager through
## the three screens, waits for layout + rendering to settle, and
## saves the root viewport as PNGs. Run it locally -- do not open
## it as the game:
##
##   xvfb-run -a -s "-screen 0 740x1160x24" godot \
##       --audio-driver Dummy \
##       --resolution 540x960 --path godot/planets_godot3 \
##       tools/capture_screenshots.tscn
##
## Screens captured, in order (fixed quiz seed, no network):
##   01-menu.png           -- the menu home screen: title + the
##                            play-song button + "up next" lyric
##   02-menu-song.png      -- the song playing: the LONGEST lyric
##                            line large, next line dimmed (player
##                            seeked to 52s)
##   03-planet-list.png    -- the dormant planet list, all eight rows
##   04-planet-detail.png  -- Saturn's detail screen: disc, fact
##                            list, description, did-you-know panel
##   05-quiz.png           -- first question of a seeded round
##   06-quiz-answered.png  -- after pressing the correct answer:
##                            feedback text + Next button
##   07-quiz-result.png    -- the result panel after the last
##                            question (always 8/8: the harness
##                            presses the correct answer)
##
## Needs a real renderer: under --headless the dummy driver returns
## empty viewport images, so captures must run under Xvfb (or a real
## display). Do not add --rendering-driver: a driver the binary lacks
## makes Godot demote the positional scene arg to a plain project run.
##
## Configuration via environment variables,
## or equivalently user args after "--" on the godot command line:
##   PLANETS_SCREENSHOT_SIZE=1080x2400 window/viewport size in
##                                     pixels (default: the
##                                     reference phone's portrait
##                                     canvas)
##   PLANETS_SCREENSHOT_DIR=res://screenshots/planet
##                                     output directory (res:// or
##                                     an absolute path inside the
##                                     project)
##   PLANETS_SCREENSHOT_SEED=1         quiz round seed (default 1)
##   PLANETS_SCREENSHOT_SCALE=0.5      shrink the physical window
##                                     below the capture size -
##                                     viewport stretch still renders
##                                     the PNGs at full resolution, so
##                                     the tall portrait canvas fits
##                                     any monitor (default 1)
## Env vars are primary because Godot may not deliver user
## args when a scene is passed positionally (see
## _parse_user_args).

const MAIN_SCENE = "res://main.tscn"
const Questions = preload("res://quiz/questions.gd")

const DEFAULT_SIZE = Vector2(1080, 2400)
const DEFAULT_DIR = "res://screenshots/planet"
const DEFAULT_SEED = 1
const DETAIL_INDEX = 5

var target_size: Vector2 = DEFAULT_SIZE
var output_dir: String = DEFAULT_DIR
var output_dir_abs: String = ""
## Path actually passed to Image.save_png(). Always a res://
## (or user://) path inside the project: save_png() to a bare
## absolute path outside the project is not reliable from a
## running game (observed on Linux: the save reported success
## but no file appeared at that OS path).
var save_dir: String = DEFAULT_DIR
var quiz_seed: int = DEFAULT_SEED
var window_scale: float = 1.0
var failures: int = 0


func _ready() -> void:
	_parse_user_args()
	_resolve_output_dirs()
	# Best effort: request the window size here too, so the
	# capture is the right size even if --resolution was forgotten.
	OS.window_size = Vector2(target_size.x * window_scale, target_size.y * window_scale)
	if window_scale != 1.0:
		# Viewport stretch renders the full capture canvas and blits
		# it scaled to the window - PNGs stay at capture resolution
		# while the window fits a real monitor (no display is 2400px
		# tall, and OS clamping would otherwise corrupt the shot).
		get_tree().set_screen_stretch(
			SceneTree.STRETCH_MODE_VIEWPORT,
			SceneTree.STRETCH_ASPECT_KEEP,
			target_size
		)
	_run()


func _resolve_output_dirs() -> void:
	var project_root_abs = \
		ProjectSettings.globalize_path("res://").trim_suffix("/")
	if output_dir.begins_with("res://") or output_dir.begins_with("user://"):
		save_dir = output_dir
	elif output_dir.is_abs_path() and \
			output_dir.begins_with(project_root_abs + "/"):
		save_dir = "res://" + output_dir.trim_prefix(project_root_abs + "/")
	elif output_dir.is_abs_path():
		# Outside the project: try it as-is and let _capture's
		# file_exists check report honestly if it did not land.
		save_dir = output_dir
	else:
		save_dir = "res://" + output_dir
	output_dir_abs = ProjectSettings.globalize_path(save_dir) \
		if save_dir.begins_with("res://") or save_dir.begins_with("user://") \
		else save_dir


func _parse_user_args() -> void:
	# Primary mechanism: PLANETS_SCREENSHOT_* env vars.
	# User args after "--" are
	# also accepted below, but depending on argument placement
	# Godot may not deliver them at all when a scene is given
	# positionally, so do not rely on them alone.
	var env_size = OS.get_environment("PLANETS_SCREENSHOT_SIZE")
	if env_size != "":
		var env_parts = env_size.split("x")
		if env_parts.size() == 2 and env_parts[0].is_valid_integer() \
				and env_parts[1].is_valid_integer():
			target_size = Vector2(int(env_parts[0]), int(env_parts[1]))
	var env_dir = OS.get_environment("PLANETS_SCREENSHOT_DIR")
	if env_dir != "":
		output_dir = env_dir
	var env_seed = OS.get_environment("PLANETS_SCREENSHOT_SEED")
	if env_seed.is_valid_integer():
		quiz_seed = int(env_seed)
	var env_scale = OS.get_environment("PLANETS_SCREENSHOT_SCALE")
	if env_scale.is_valid_float() and env_scale.to_float() > 0.0:
		window_scale = env_scale.to_float()
	# Godot 3 has no get_cmdline_user_args(); get_cmdline_args()
	# returns engine args too, so only the screenshot-* prefixes are
	# honoured below.
	print("capture_screenshots: cmdline_args=%s env_size=%s env_dir=%s env_seed=%s" % [
		OS.get_cmdline_args(),
		OS.get_environment("PLANETS_SCREENSHOT_SIZE"),
		OS.get_environment("PLANETS_SCREENSHOT_DIR"),
		OS.get_environment("PLANETS_SCREENSHOT_SEED")])
	for raw_arg in OS.get_cmdline_args():
		var arg = str(raw_arg).lstrip("-")
		if arg.begins_with("screenshot-size="):
			var parts = arg.trim_prefix("screenshot-size=").split("x")
			if parts.size() == 2 and parts[0].is_valid_integer() \
					and parts[1].is_valid_integer():
				target_size = Vector2(int(parts[0]), int(parts[1]))
		elif arg.begins_with("screenshot-dir="):
			output_dir = arg.trim_prefix("screenshot-dir=")
		elif arg.begins_with("screenshot-seed="):
			var seed_text = arg.trim_prefix("screenshot-seed=")
			if seed_text.is_valid_integer():
				quiz_seed = int(seed_text)
		elif arg.begins_with("screenshot-scale="):
			var scale_text = arg.trim_prefix("screenshot-scale=")
			if scale_text.is_valid_float() and scale_text.to_float() > 0.0:
				window_scale = scale_text.to_float()


func _run() -> void:
	var dir = Directory.new()
	var open_err = OK
	if not dir.dir_exists(output_dir_abs):
		open_err = dir.make_dir_recursive(output_dir_abs)
	if open_err != OK:
		push_error("capture_screenshots: cannot create %s (err %d)" % [
			output_dir_abs, open_err
		])
		get_tree().quit(1)
		return

	var main = (load(MAIN_SCENE) as PackedScene).instance()
	add_child(main)
	yield(_settle(), "completed")
	print("capture_screenshots: window=%s logical_viewport=%s -> %s" % [
		OS.window_size, get_viewport().get_visible_rect().size,
		output_dir_abs])

	# 01: the menu - main._ready() calls show_menu().
	_capture("01-menu.png")

	# 02: the song playing with karaoke lyrics + the named-body
	# display. Playback position does not advance under the Dummy
	# audio driver, so seek the player itself to a mid-song
	# timestamp (53s = "Then Venus, then the Earth we're living on"
	# - the longest line AND Earth just named, so the Body rect
	# shows earth.png) and let _process drive the labels.
	var menu = main.get_node("Margin/ScreenHost/Menu")
	menu.get_node("Margin/VBox/SongButton").emit_signal("pressed")
	menu.get_node("SongPlayer").seek(53.0)
	yield(_settle(), "completed")
	_capture("02-menu-song.png")

	# 03: the planet list - dormant (nothing links to it), but kept
	# working and covered by a shot.
	main.show_list()
	yield(_settle(), "completed")
	_capture("03-planet-list.png")

	# 04: a detail screen. Fixed index so the shot is stable.
	main.show_detail(DETAIL_INDEX)
	yield(_settle(), "completed")
	_capture("04-planet-detail.png")

	# 05: the quiz. quiz._ready() starts a round on a wall-clock
	# seed; immediately re-seed so the shown question is stable.
	main.show_quiz()
	var quiz = main.get_node("Margin/ScreenHost/Quiz")
	quiz.start_round(Questions.make_round(quiz_seed))
	yield(_settle(), "completed")
	_capture("05-quiz.png")

	# 06: the answered state - feedback text, green/red tints and
	# the Next button. Press the correct answer.
	var answers = quiz.get_node("Margin/VBox/Answers")
	answers.get_child(quiz._questions[quiz._index]["answer"]) \
		.emit_signal("pressed")
	yield(_settle(), "completed")
	_capture("06-quiz-answered.png")

	# 07: the result panel. Advance past the answered question, then
	# answer the rest. Signal handlers are synchronous, so the
	# presses can run back-to-back; settle once before the readback.
	var next_button = quiz.get_node("Margin/VBox/NextButton")
	next_button.emit_signal("pressed")
	for i in range(quiz._index, quiz._questions.size()):
		answers.get_child(quiz._questions[quiz._index]["answer"]) \
			.emit_signal("pressed")
		next_button.emit_signal("pressed")
	yield(_settle(), "completed")
	_capture("07-quiz-result.png")

	if failures > 0:
		push_error("capture_screenshots: %d capture(s) failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


## Let layout settle and a rendered frame be available to read
## back (reading the viewport in the frame a change was made in can
## return the previous frame). Godot 3 note: VisualServer's
## frame_post_draw signal does not reliably fire under a scripted
## run, so plain idle frames are the settle mechanism here.
func _settle(frames: int = 6) -> void:
	for i in range(frames):
		yield(get_tree(), "idle_frame")


func _mark(stage: String) -> void:
	# Windows GUI godot drops stdout - progress goes to a file so a
	# hung capture still says where it stopped.
	var f = File.new()
	f.open("user://capture-progress.log", File.WRITE_READ)
	f.seek_end()
	f.store_line(stage)
	f.close()


func _capture(file_name: String) -> void:
	_mark("capture %s: get_data" % file_name)
	var image = get_viewport().get_texture().get_data()
	if image == null or image.is_empty():
		push_error("capture_screenshots: empty viewport image for %s" % file_name)
		failures += 1
		return
	# GLES readback is bottom-up; flip so the PNG matches the window.
	image.flip_y()
	var path = save_dir.plus_file(file_name)
	var err = image.save_png(path)
	if err != OK or not _file_exists(path):
		push_error("capture_screenshots: save_png(%s) failed (err %d)" % [
			path, err
		])
		failures += 1
		return
	print("capture_screenshots: saved %s (%dx%d)" % [
		file_name, image.get_width(), image.get_height()
	])
	_mark("capture %s: saved" % file_name)


func _file_exists(path: String) -> bool:
	var f = File.new()
	return f.file_exists(path)
