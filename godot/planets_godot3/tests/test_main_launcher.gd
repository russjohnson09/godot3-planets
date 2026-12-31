extends SceneTree
## Headless test for the screen manager: main.tscn starts on the
## menu, plays/stops the planet song, and navigates through the
## dormant list / detail / quiz screens and back to the menu.
## Run:
##   godot3 --path godot/planets_godot3 \
##     -s res://tests/test_main_launcher.gd --audio-driver Dummy

var failures = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	if cond:
		print("ok - ", label)
	else:
		failures += 1
		print("FAIL - ", label)


func _run() -> void:
	var packed = load("res://main.tscn")
	_check(packed != null, "main.tscn loads")
	if packed == null:
		quit(1)
		return
	var main = packed.instance()
	root.add_child(main)

	for i in range(5):
		yield(self, "idle_frame")

	_check(main.current_screen_name() == "Menu",
		"starts on Menu (got %s)" % main.current_screen_name())
	var music = main.get_node_or_null("Music")
	_check(music != null and music.stream != null,
		"background music player has a stream")
	var song = main.get_node_or_null(
		"Margin/ScreenHost/Menu/SongPlayer")
	_check(song != null and song.stream != null,
		"planet song player has a stream")
	var song_button = main.get_node_or_null(
		"Margin/ScreenHost/Menu/Margin/VBox/SongButton")
	if song_button != null:
		song_button.emit_signal("pressed")
		_check(song != null and song.playing,
			"song plays on button press")
		_check(music != null and music.stream_paused,
			"background music pauses while song plays")
		song_button.emit_signal("pressed")
		_check(song != null and not song.playing,
			"song stops on second press")
		_check(music != null and not music.stream_paused,
			"background music resumes")

	var menu_screen = main.get_node_or_null("Margin/ScreenHost/Menu")
	var line_current = main.get_node_or_null(
		"Margin/ScreenHost/Menu/Margin/VBox/Lyrics/LineCurrent")
	var line_next = main.get_node_or_null(
		"Margin/ScreenHost/Menu/Margin/VBox/Lyrics/LineNext")
	_check(menu_screen != null and menu_screen._lines.size() == 29,
		"song lyrics load (29 timed lines)")
	if menu_screen != null and line_current != null:
		menu_screen._update_lyrics(50.0)
		_check(line_current.text == "Mercury's closest to the sun",
			"lyric line shown for t=50 (got '%s')" % line_current.text)
		_check(
			line_next.text == "Then Venus, then the Earth we're living on",
			"next lyric previewed for t=50 (got '%s')" % line_next.text)
		menu_screen._update_lyrics(0.5)
		_check(line_current.text == "" and
			line_next.text == "Around and around the sun we go",
			"intro shows first line as up next (got '%s')" % line_next.text)
		menu_screen._update_lyrics(-1.0)
		_check(line_current.text == "" and line_next.text == "",
			"lyrics clear when stopped")

	# The planet list is dormant (nothing links to it yet) but must
	# stay functional.
	main.show_list()
	for i in range(3):
		yield(self, "idle_frame")
	_check(main.current_screen_name() == "PlanetList",
		"planet list shown")
	var rows = main.get_node_or_null(
		"Margin/ScreenHost/PlanetList/Margin/VBox/Scroll/Rows"
	)
	_check(rows != null and rows.get_child_count() == 8,
		"list shows 8 planet rows")

	main.show_detail(3)
	for i in range(3):
		yield(self, "idle_frame")
	_check(main.current_screen_name() == "PlanetDetail",
		"detail screen shown")
	var title = main.get_node_or_null(
		"Margin/ScreenHost/PlanetDetail/Margin/VBox/TopBar/Title"
	)
	_check(title != null and title.text == "Mars",
		"detail title is Mars (got %s)" % (title.text if title else "none"))
	var facts = main.get_node_or_null(
		"Margin/ScreenHost/PlanetDetail/Margin/VBox/Scroll/Content/FactList"
	)
	_check(facts != null and facts.get_child_count() == 6,
		"detail shows 6 fact rows")

	main.show_quiz()
	for i in range(3):
		yield(self, "idle_frame")
	_check(main.current_screen_name() == "Quiz", "quiz screen shown")
	var question = main.get_node_or_null(
		"Margin/ScreenHost/Quiz/Margin/VBox/Question"
	)
	_check(question != null and not question.text.empty(),
		"quiz shows a question")
	var answers = main.get_node_or_null(
		"Margin/ScreenHost/Quiz/Margin/VBox/Answers"
	)
	_check(answers != null and answers.get_child_count() == 4,
		"quiz shows 4 answer buttons")
	if answers != null:
		var labeled = true
		for b in answers.get_children():
			if b.text.empty():
				labeled = false
		_check(labeled, "every answer button has a label")

	main.show_menu()
	for i in range(3):
		yield(self, "idle_frame")
	_check(main.current_screen_name() == "Menu",
		"back to Menu")

	if failures == 0:
		print("ok - all launcher checks passed")
		quit(0)
	else:
		print("FAIL - %d check(s) failed" % failures)
		quit(1)
