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


func start_networked_game() -> void:
	# Host-only: start the game and sync to all peers.
	if not multiplayer.is_server():
		return
	game_state.start_game()
	sync_game_state.rpc(game_state.to_dict())


@rpc("authority", "call_local", "reliable")
func sync_game_state(state_data: Dictionary) -> void:
	game_state.apply_dict(state_data)
	# Ensure the game table is shown on all peers.
	if get_tree().current_scene != null:
		var current := get_tree().current_scene
		if current.scene_file_path != "res://scenes/game/game_table.tscn":
			get_tree().change_scene_to_file("res://scenes/game/game_table.tscn")
	# Notify UI to refresh.
	game_state.turn_changed.emit(game_state.get_current_turn_player_id())


@rpc("any_peer", "call_local", "reliable")
func request_play_card(card_id: String) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	# call_local comes from server as sender 0; use server peer id in that case.
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
	var result := game_state.play_card(sender_id, card_id)
	if result.get("ok", false):
		sync_game_state.rpc(game_state.to_dict())
	else:
		# Send error only to requester.
		if sender_id == multiplayer.get_unique_id():
			action_rejected.rpc_id(sender_id, str(result.get("error", "Play rejected.")))
		else:
			action_rejected.rpc_id(sender_id, str(result.get("error", "Play rejected.")))


@rpc("any_peer", "call_local", "reliable")
func request_draw_card() -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
	var result := game_state.draw_card_for_player(sender_id)
	if result.get("ok", false):
		sync_game_state.rpc(game_state.to_dict())
	else:
		action_rejected.rpc_id(sender_id, str(result.get("error", "Draw rejected.")))


@rpc("authority", "call_local", "reliable")
func action_rejected(reason: String) -> void:
	# The game table can display this; for now just print.
	print("Action rejected: %s" % reason)
