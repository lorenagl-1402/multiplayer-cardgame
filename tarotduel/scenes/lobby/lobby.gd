extends Control

# Lobby scene placeholder.
# The main menu currently handles basic host/join flow.
# Move lobby/matchmaking UI here as the project grows.

@onready var status_label: Label = $StatusLabel


func set_status(message: String) -> void:
	status_label.text = message
