extends Node2D

func _ready():
    call_deferred("_init_game")

func _init_game():
    GameManager.init_game()
    # Après un restart, le tutoriel a déjà été vu : on démarre directement
    if GameManager.tutorial_seen:
        GameManager.start_game()
