extends Control

@onready var host_button: Button = $Menu/HostButton
@onready var join_button: Button = $Menu/JoinButton
@onready var local_test_button: Button = $Menu/LocalTestButton
@onready var address_input: LineEdit = $Menu/AddressInput
@onready var status_label: Label = $Menu/StatusLabel


func _ready() -> void:
	host_button.pressed.connect(_on_host_pressed)
	join_button.pressed.connect(_on_join_pressed)
	local_test_button.pressed.connect(_on_local_test_pressed)

	GameManager.network.peer_connected.connect(_on_peer_connected)
	GameManager.network.peer_disconnected.connect(_on_peer_disconnected)
	GameManager.network.connection_succeeded.connect(_on_connection_succeeded)
	GameManager.network.connection_failed.connect(_on_connection_failed)
	GameManager.network.server_disconnected.connect(_on_server_disconnected)


func _on_host_pressed() -> void:
	var error := GameManager.network.host_game()
	if error != OK:
		_set_status("Failed to host: %s" % error)
		return
	_set_status("Hosting on port %d. Waiting for player..." % NetworkManager.DEFAULT_PORT)
	GameManager.create_new_game_state()
	GameManager.game_state.add_player(multiplayer.get_unique_id(), "Host")


func _on_join_pressed() -> void:
	var address := address_input.text.strip_edges()
	if address.is_empty():
		address = "127.0.0.1"
	var error := GameManager.network.join_game(address)
	if error != OK:
		_set_status("Failed to join: %s" % error)
		return
	_set_status("Connecting to %s..." % address)


func _on_local_test_pressed() -> void:
	# Local hot-seat test (no networking). Useful for testing core gameplay.
	GameManager.start_local_test_game()
	get_tree().change_scene_to_file("res://scenes/game/game_table.tscn")


func _on_peer_connected(peer_id: int) -> void:
	_set_status("Peer connected: %d" % peer_id)
	if multiplayer.is_server():
		# Register the connected client and start the networked game.
		GameManager.game_state.add_player(peer_id, "Player 2")
		_set_status("Player connected. Starting game...")
		GameManager.start_networked_game()


func _on_peer_disconnected(peer_id: int) -> void:
	_set_status("Peer disconnected: %d" % peer_id)


func _on_connection_succeeded() -> void:
	_set_status("Connected to server.")
	# TODO: Wait for host to start/sync the game.


func _on_connection_failed() -> void:
	_set_status("Connection failed.")


func _on_server_disconnected() -> void:
	_set_status("Server disconnected.")


func _set_status(message: String) -> void:
	status_label.text = "Status: %s" % message
	print(message)
