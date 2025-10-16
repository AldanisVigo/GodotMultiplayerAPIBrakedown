# Author: Aldanis Vigo <aldanisvigo@gmail.com>

extends Node2D

@onready var JoinGameButton:Button = $CanvasLayer/JoinGameButton
@onready var HostGameButton:Button = $CanvasLayer/HostGameButton
@onready var serverIpAddress:TextEdit = $CanvasLayer/ServerIPAddress

func _ready() -> void:
	# Preload the player scene in the NetworkManager so it can instantiate them.
	NetworkManager.player_scene = preload("res://Scenes/player.tscn")
	
	# Preload the level scene in the NetworkManager so it can instantiate it
	NetworkManager.level_scene = preload("res://Scenes/gamescene.tscn")
	
	# Connect the join game button
	JoinGameButton.pressed.connect(_on_join_game_pressed)
	
	# Connect the host game button
	HostGameButton.pressed.connect(_on_host_game_pressed)
	
	pass


func _on_join_game_pressed():
	NetworkManager.join_game(serverIpAddress.text)
	pass
	
func _on_host_game_pressed():
	NetworkManager.host_game()
	pass
	
