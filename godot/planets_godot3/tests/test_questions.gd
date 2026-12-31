extends SceneTree
## Headless checks for res://quiz/questions.gd: the bank is
## well-formed, order questions match the data, and make_round()
## keeps the answer index consistent after shuffling.
## Run:
##   godot3 --path godot/planets_godot3 \
##     -s res://tests/test_questions.gd --audio-driver Dummy

const Planets = preload("res://data/planets.gd")
const Questions = preload("res://quiz/questions.gd")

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
	var bank = Questions.build_bank()
	# 8 order questions + fixed questions.
	_check(bank.size() >= 20, "bank has %d questions" % bank.size())

	for q in bank:
		_check(q["choices"].size() == 4,
			"4 choices for '%s'" % q["text"])
		var unique = []
		for c in q["choices"]:
			if not unique.has(c):
				unique.append(c)
		_check(unique.size() == q["choices"].size(),
			"choices unique for '%s'" % q["text"])
		_check(q["answer"] >= 0 and q["answer"] < q["choices"].size(),
			"answer index valid for '%s'" % q["text"])

	# Every order question's correct answer is the planet with that
	# order in the data.
	for planet in Planets.all():
		var text = "Which planet is %s from the Sun?" % Planets.ordinal(
			planet["order"]
		)
		var found = false
		for q in bank:
			if q["text"] == text:
				found = true
				_check(q["choices"][q["answer"]] == planet["name"],
					"'%s' answers %s" % [text, planet["name"]])
		_check(found, "order question exists: %s" % text)

	# Fixed-question spot checks: the known answers survive in choices.
	var expectations = {
		"Which is the largest planet?": "Jupiter",
		"Which is the smallest planet?": "Mercury",
		"Which planet is known as the Red Planet?": "Mars",
		"Which is the hottest planet?": "Venus",
		"How many moons does Earth have?": "1",
	}
	for text in expectations.keys():
		for q in bank:
			if q["text"] == text:
				_check(q["choices"][q["answer"]] == expectations[text],
					"'%s' answers %s" % [text, expectations[text]])

	# Rounds: right size, answer index still correct after shuffling,
	# and two seeds give different orderings.
	var round_a = Questions.make_round(1)
	var round_b = Questions.make_round(2)
	_check(round_a.size() == Questions.ROUND_SIZE, "round size")
	for q in round_a:
		var bank_q = null
		for b in bank:
			if b["text"] == q["text"]:
				bank_q = b
		_check(bank_q != null,
			"round question '%s' comes from the bank" % q["text"])
		if bank_q != null:
			_check(
				q["choices"][q["answer"]] == bank_q["choices"][bank_q["answer"]],
				"answer preserved for '%s'" % q["text"]
			)
	var texts_a = []
	for q in round_a:
		texts_a.append(q["text"])
	var texts_b = []
	for q in round_b:
		texts_b.append(q["text"])
	_check(texts_a != texts_b, "different seeds give different rounds")
	var round_same = Questions.make_round(1)
	var texts_same = []
	for q in round_same:
		texts_same.append(q["text"])
	_check(texts_a == texts_same, "same seed reproduces a round")

	if failures == 0:
		print("ok - all question checks passed")
		quit(0)
	else:
		print("FAIL - %d check(s) failed" % failures)
		quit(1)
