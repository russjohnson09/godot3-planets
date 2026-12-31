extends Control
## Multiple-choice planet quiz. One round = ROUND_SIZE questions drawn
## from the question bank; answering locks the buttons until "Next"
## advances. main.gd owns navigation (back_requested).

signal back_requested

const Questions = preload("res://quiz/questions.gd")

var _questions = []
var _index = 0
var _score = 0

onready var _progress = $Margin/VBox/Progress
onready var _question_label = $Margin/VBox/Question
onready var _answers = $Margin/VBox/Answers
onready var _feedback = $Margin/VBox/Feedback
onready var _next_button = $Margin/VBox/NextButton
onready var _result_panel = $Margin/VBox/ResultPanel


func _ready() -> void:
	for i in range(_answers.get_child_count()):
		_answers.get_child(i).connect("pressed", self, "_on_answer", [i])
	_next_button.connect("pressed", self, "_on_next")
	$Margin/VBox/TopBar/BackButton.connect("pressed", self, "_on_back")
	$Margin/VBox/ResultPanel/ResultButtons/PlayAgainButton.connect(
		"pressed", self, "_on_play_again"
	)
	$Margin/VBox/ResultPanel/ResultButtons/BackToPlanetsButton.connect(
		"pressed", self, "_on_back"
	)
	start_round(Questions.make_round(OS.get_ticks_msec()))


func start_round(round_questions: Array) -> void:
	_questions = round_questions
	_index = 0
	_score = 0
	_result_panel.hide()
	_question_label.show()
	_answers.show()
	_progress.show()
	_show_question()


func _show_question() -> void:
	var question = _questions[_index]
	_progress.text = "Question %d of %d   -   Score: %d" % [
		_index + 1, _questions.size(), _score
	]
	_question_label.text = question["text"]
	for i in range(_answers.get_child_count()):
		var button = _answers.get_child(i)
		button.text = question["choices"][i]
		button.disabled = false
		button.modulate = Color(1, 1, 1)
	_feedback.text = ""
	_next_button.hide()


func _on_answer(choice: int) -> void:
	var question = _questions[_index]
	var correct = choice == question["answer"]
	if correct:
		_score += 1
		_feedback.text = "Correct!"
	else:
		_feedback.text = "Not quite - it is %s." % question["choices"][question["answer"]]
	for i in range(_answers.get_child_count()):
		var button = _answers.get_child(i)
		button.disabled = true
		if i == question["answer"]:
			button.modulate = Color(0.55, 1.0, 0.55)
		elif i == choice:
			button.modulate = Color(1.0, 0.55, 0.55)
	_next_button.show()


func _on_next() -> void:
	_index += 1
	if _index < _questions.size():
		_show_question()
	else:
		_finish()


func _finish() -> void:
	_question_label.hide()
	_answers.hide()
	_feedback.text = ""
	_next_button.hide()
	_progress.hide()
	$Margin/VBox/ResultPanel/Result.text = "You scored %d / %d" % [
		_score, _questions.size()
	]
	_result_panel.show()


func _on_play_again() -> void:
	start_round(Questions.make_round(OS.get_ticks_msec()))


func _on_back() -> void:
	emit_signal("back_requested")
