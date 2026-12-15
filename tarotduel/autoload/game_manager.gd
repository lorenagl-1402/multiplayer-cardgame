extends Node

# Global game manager (Autoload).
# Holds the current game state and coordinates high-level flow.

const NetworkManagerScript = preload("res://scripts/network/network_manager.gd")

var network: NetworkManager
var game_state: GameState = GameState.new()


func _ready() -> void:
	network = NetworkManagerScript.new()
	network.name = "NetworkManager"
	add_child(network)


func create_new_game_state() -> void:
	game_state = GameState.new()


func start_local_test_game() -> void:
	# Helper for local development without networking.
	create_new_game_state()
	game_state.add_player(1, "Player 1")
	game_state.add_player(2, "Player 2")
	game_state.start_game()
