extends SceneTree
## Headless test for the screen manager: main.tscn starts on the
## menu, plays/stops the planet song, and navigates through the
## dormant list / detail / quiz screens and back to the menu.
## Run:
##   godot3 --path godot/planets_godot3 \
##     -s res://tests/test_main_launcher.gd --audio-driver Dummy

const Lyrics = preload("res://data/lyrics.gd")

var failures = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	if cond:
		print("ok - ", label)
	else:
		failures += 1
		print("FAIL - ", label)


## Every child of a MarginContainer must stay inside that
## container's bounds.
func _margins_fit(node) -> bool:
	var ok = true
	for child in node.get_children():
		if not _margins_fit(child):
			ok = false
	if node is MarginContainer:
		var bounds = Rect2(Vector2(), node.get_rect().size)
		for child in node.get_children():
			if not bounds.encloses(child.get_rect()):
				ok = false
	return ok


## Every Control's GLOBAL rect must stay inside the viewport.
## Godot margins are edge OFFSETS relative to anchors: positive
## margin_left/top inset correctly, but positive margin_right/
## margin_bottom EXPAND the container's right/bottom edges past
## the screen - which is what pushed lyric lines, the version
## footer, the quiz button and the detail fact values off screen.
## ScrollContainer subtrees are skipped: their children
## legitimately extend past the scroll's visible rect (clipped).
func _on_screen(node, vp) -> bool:
	var ok = true
	if node is Control:
		var r = node.get_global_rect()
		if r.position.x < -0.5 or r.position.y < -0.5 \
				or r.end.x > vp.x + 0.5 or r.end.y > vp.y + 0.5:
			ok = false
	for child in node.get_children():
		if child is ScrollContainer:
			continue
		if not _on_screen(child, vp):
			ok = false
	return ok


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
	var menu_screen = main.get_node_or_null("Margin/ScreenHost/Menu")
	_check(menu_screen != null and _margins_fit(menu_screen),
		"menu content fits inside its margin containers")
	_check(_on_screen(main, root.get_visible_rect().size),
		"all controls stay inside the viewport")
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

	# Karaoke body display: the last body named in the lyrics is
	# shown. body_at must strip possessives ("Mercury's" -> mercury)
	# and swap mid-line ("Then Mars and Jupiter, Saturn, Uranus").
	if menu_screen != null:
		var lines = menu_screen._lines
		_check(Lyrics.body_at(lines, 5.0) == "",
			"no body before the first sung name")
		_check(Lyrics.body_at(lines, 10.0) == "sun",
			"sun shown during the first chorus")
		_check(Lyrics.body_at(lines, 49.0) == "mercury",
			"possessive 'Mercury's' maps to mercury")
		_check(Lyrics.body_at(lines, 53.0) == "earth",
			"last-named body is sticky across lines")
		_check(Lyrics.body_at(lines, 57.0) == "saturn",
			"body swaps mid-line (mars -> ... -> saturn)")
		_check(Lyrics.body_at(lines, 80.0) == "pluto",
			"pluto shown for the demotion verse")
		var body_rect = main.get_node_or_null(
			"Margin/ScreenHost/Menu/Margin/VBox/Body")
		menu_screen._update_lyrics(57.0)
		_check(body_rect != null
			and body_rect.texture != null
			and body_rect.texture.resource_path.ends_with("saturn.png"),
			"menu shows the named body's texture")
		menu_screen._update_lyrics(-1.0)
		_check(body_rect != null
			and body_rect.texture.resource_path.ends_with("sun.png"),
			"body display resets to the sun when stopped")

	# Menu -> list -> menu round trip through the real buttons.
	var planets_button = main.get_node_or_null(
		"Margin/ScreenHost/Menu/Margin/VBox/PlanetsButton")
	_check(planets_button != null, "menu has a planets button")
	if planets_button != null:
		planets_button.emit_signal("pressed")
		for i in range(3):
			yield(self, "idle_frame")
		_check(main.current_screen_name() == "PlanetList",
			"planets button opens the list")
	var back_button = main.get_node_or_null(
		"Margin/ScreenHost/PlanetList/Margin/VBox/TopBar/BackButton")
	_check(back_button != null, "list has a back-to-menu button")
	if back_button != null:
		back_button.emit_signal("pressed")
		for i in range(3):
			yield(self, "idle_frame")
		_check(main.current_screen_name() == "Menu",
			"back button returns to the menu")

	main.show_list()
	for i in range(3):
		yield(self, "idle_frame")
	_check(main.current_screen_name() == "PlanetList",
		"planet list shown")
	_check(_margins_fit(
		main.get_node("Margin/ScreenHost/PlanetList")),
		"planet list content fits inside its margin containers")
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
	_check(_margins_fit(
		main.get_node("Margin/ScreenHost/PlanetDetail")),
		"detail content fits inside its margin containers")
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
	# "Listen" plays the planet's pregenerated narration clip and
	# ducks the ambient music, same as the songs.
	var narrator = main.get_node_or_null(
		"Margin/ScreenHost/PlanetDetail/Narrator")
	var listen_button = main.get_node_or_null(
		"Margin/ScreenHost/PlanetDetail/Margin/VBox/TopBar/ListenButton")
	_check(narrator != null and narrator.stream != null
		and not narrator.stream.loop,
		"detail has a non-looping narration clip")
	if listen_button != null:
		listen_button.emit_signal("pressed")
		_check(narrator.playing, "listen plays the narration")
		_check(music != null and music.stream_paused,
			"background music pauses while narrating")
		listen_button.emit_signal("pressed")
		_check(not narrator.playing, "second press stops the narration")
		_check(music != null and not music.stream_paused,
			"background music resumes")

	main.show_quiz()
	for i in range(3):
		yield(self, "idle_frame")
	_check(main.current_screen_name() == "Quiz", "quiz screen shown")
	_check(_margins_fit(main.get_node("Margin/ScreenHost/Quiz")),
		"quiz content fits inside its margin containers")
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
