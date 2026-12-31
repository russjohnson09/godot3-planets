extends Reference
## Quiz question bank. Display-independent so the headless tests can
## verify it: every question is a dict with
##   text      the question shown to the player
##   choices   PoolStringArray of exactly 4 unique answers
##   answer    index into choices of the correct answer
##
## build_bank() returns the full deterministic bank; make_round()
## draws a shuffled round from it with a seeded RNG so games differ
## but tests stay reproducible.

const Planets = preload("res://data/planets.gd")

const ROUND_SIZE = 8


static func build_bank() -> Array:
	var bank = []
	for planet in Planets.all():
		bank.append(_order_question(planet))
	for fixed in _fixed_questions():
		bank.append(_question(fixed["text"], fixed["choices"], fixed["correct"]))
	return bank


static func make_round(round_seed: int, size: int = ROUND_SIZE) -> Array:
	var rng = RandomNumberGenerator.new()
	rng.seed = round_seed
	var bank = build_bank()
	_shuffle(bank, rng)
	var round_questions = []
	for i in range(min(size, bank.size())):
		var q = bank[i].duplicate()
		var choices = q["choices"]
		var correct_text = choices[q["answer"]]
		_shuffle(choices, rng)
		q["choices"] = choices
		q["answer"] = choices.find(correct_text)
		round_questions.append(q)
	return round_questions


# "Which planet is Nth from the Sun?" - distractors are the three
# planets after it in the list (wrapping), so every choice is a real
# planet name.
static func _order_question(planet: Dictionary) -> Dictionary:
	var index = planet["order"] - 1
	var choices = PoolStringArray([planet["name"]])
	for offset in range(1, 4):
		choices.append(Planets.all()[(index + offset) % Planets.count()]["name"])
	return _question(
		"Which planet is %s from the Sun?" % Planets.ordinal(planet["order"]),
		choices,
		planet["name"]
	)


static func _fixed_questions() -> Array:
	return [
		{
			"text": "Which is the largest planet?",
			"choices": PoolStringArray(["Jupiter", "Saturn", "Earth", "Neptune"]),
			"correct": "Jupiter",
		},
		{
			"text": "Which is the smallest planet?",
			"choices": PoolStringArray(["Mercury", "Mars", "Venus", "Neptune"]),
			"correct": "Mercury",
		},
		{
			"text": "Which planet is closest to the Sun?",
			"choices": PoolStringArray(["Mercury", "Venus", "Earth", "Mars"]),
			"correct": "Mercury",
		},
		{
			"text": "Which planet is farthest from the Sun?",
			"choices": PoolStringArray(["Neptune", "Uranus", "Saturn", "Jupiter"]),
			"correct": "Neptune",
		},
		{
			"text": "Which planet is known as the Red Planet?",
			"choices": PoolStringArray(["Mars", "Jupiter", "Venus", "Mercury"]),
			"correct": "Mars",
		},
		{
			"text": "Which planet has the most famous rings?",
			"choices": PoolStringArray(["Saturn", "Jupiter", "Uranus", "Neptune"]),
			"correct": "Saturn",
		},
		{
			"text": "Which planet is so light it would float in water?",
			"choices": PoolStringArray(["Saturn", "Earth", "Mercury", "Neptune"]),
			"correct": "Saturn",
		},
		{
			"text": "Which planet rolls around the Sun on its side?",
			"choices": PoolStringArray(["Uranus", "Venus", "Mars", "Jupiter"]),
			"correct": "Uranus",
		},
		{
			"text": "Which is the hottest planet?",
			"choices": PoolStringArray(["Venus", "Mercury", "Mars", "Jupiter"]),
			"correct": "Venus",
		},
		{
			"text": "Which planet has the Great Red Spot storm?",
			"choices": PoolStringArray(["Jupiter", "Saturn", "Mars", "Neptune"]),
			"correct": "Jupiter",
		},
		{
			"text": "How many moons does Earth have?",
			"choices": PoolStringArray(["1", "2", "0", "4"]),
			"correct": "1",
		},
		{
			"text": "Which planet was found by mathematics before being seen?",
			"choices": PoolStringArray(["Neptune", "Mars", "Venus", "Uranus"]),
			"correct": "Neptune",
		},
		{
			"text": "Which planet is home to the giant volcano Olympus Mons?",
			"choices": PoolStringArray(["Mars", "Earth", "Venus", "Mercury"]),
			"correct": "Mars",
		},
		{
			"text": "Which is the only planet known to have life?",
			"choices": PoolStringArray(["Earth", "Mars", "Venus", "Jupiter"]),
			"correct": "Earth",
		},
	]


static func _question(text: String, choices, correct: String) -> Dictionary:
	var answer = choices.find(correct)
	return {"text": text, "choices": choices, "answer": answer}


static func _shuffle(array, rng: RandomNumberGenerator) -> void:
	for i in range(array.size() - 1, 0, -1):
		var j = rng.randi_range(0, i)
		var tmp = array[i]
		array[i] = array[j]
		array[j] = tmp
