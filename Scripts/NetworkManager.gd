# Author: Aldanis Vigo <aldanisvigo@gmail.com>

extends Node2D
var host:MultiplayerPeer
var player_scene:PackedScene
var level_scene:PackedScene
var port:int = 777
var max_players:int = 4
var is_host:bool = false
var level_has_been_loaded:bool = false
var players: Dictionary = {}   

# Spawn Bounds in the world.
@export var spawn_min_x: float = 0.0
@export var spawn_max_x: float = 100.0
@export var spawn_min_y: float = 0.0
@export var spawn_max_y: float = 100.0


@export var level_scene_path: String = "res://Scenes/gamescene.tscn"

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	pass
	
func _on_connection_failed():
	print("Connecting to the server failed.")
	pass
	
func _on_connected_to_server():
	print("Successfully connected to the server.")
	pass
	
func _on_peer_connected(peerId: int):
	print("Peer has connected to the server with id: ", peerId)
	if is_host:
		# Spawn player on host
		_spawn_player(peerId)
		
		# Tell everyone else (including new client) to spawn that player
		rpc("_spawn_remote_player", peerId)
		
		# Tell the new client to spawn existing players
		for existing_id in players.keys():
			if existing_id != peerId:
				rpc_id(peerId, "_spawn_remote_player", existing_id)

	pass
	
@rpc("any_peer")
func _spawn_remote_player(peer_id: int) -> void:
	if players.has(peer_id):
		return

	# Wait for scene to be ready
	while not get_tree().current_scene:
		await get_tree().process_frame

	var p := _spawn_player(peer_id)
	print("Spawned remote player on peer %d -> Player_%d" % [multiplayer.get_unique_id(), peer_id])

func _on_peer_disconnected(peerId: int):
	# Remove the peer from the peers list
	print("Peer has disconnected from the server with id: ", peerId)
	pass


# -----------------------
# HOST / JOIN
# -----------------------
func host_game() -> void:
	if not player_scene:
		push_error("NetworkManager: player_scene not assigned!")
		return
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, max_players)
	if err != OK:
		push_error("Failed to create server: %s" % err)
		return
	multiplayer.multiplayer_peer = peer
	is_host = true
	_load_level_and_spawn_local()

func join_game(ip: String = "127.0.0.1") -> void:
	if not player_scene:
		push_error("NetworkManager: player_scene not assigned!")
		return
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	if err != OK:
		push_error("Failed to create client: %s" % err)
		return
	multiplayer.multiplayer_peer = peer
	is_host = false
	# Load the level scene for the client
	_load_level_and_spawn_local()
	
func _load_level_and_spawn_local():
	if level_has_been_loaded:
		return
	
	level_has_been_loaded = true
	
	var err := get_tree().change_scene_to_packed(level_scene)
	if err != OK:
		push_error("Failed to load level: %s" % level_scene.resource_name)
		return

	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame

	var my_id := multiplayer.get_unique_id()
	var local_player = _spawn_player(my_id)
	print("Local player spawned:", my_id)

	if is_host:
		rpc("_spawn_remote_player", my_id)
		#_spawn_enemies_host()
	pass

func _spawn_player(peer_id: int) -> Node:
	if players.has(peer_id):
		return players[peer_id]
	if not player_scene:
		push_error("Player scene not assigned")
		return null

	var p := player_scene.instantiate()
	p.name = "Player_%d" % peer_id

	var pos = Vector2(
		randf_range(spawn_min_x, spawn_max_x),
		randf_range(spawn_min_y, spawn_max_y)
	)

	var root := get_tree().current_scene
	if root:
		root.add_child(p)
	else:
		add_child(p)

	p.global_position = pos
	p.set_multiplayer_authority(peer_id)

	if peer_id == multiplayer.get_unique_id() and p.has_node("Camera2D"):
		p.get_node("Camera2D").current = true

	players[peer_id] = p
	return p
	
