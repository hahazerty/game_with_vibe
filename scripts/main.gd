extends Node2D

func _ready():
    call_deferred("_init_game")

func _init_game():
    GameManager.init_game()
