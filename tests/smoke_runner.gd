extends Node

# Test de gameplay de bout en bout, lance avec :
#   godot --headless -- --smoke-test
# Ne fait rien en dehors de ce mode (utilise par la CI).

var failures = 0


func _ready():
    if not ("--smoke-test" in OS.get_cmdline_user_args()):
        return
    _run_test()


func _run_test():
    await get_tree().create_timer(0.5).timeout

    _check(GameManager.player != null, "le joueur doit exister apres init")
    if failures > 0:
        return _finish()

    GameManager.start_game()
    _check(GameManager.game_active, "la partie doit etre active apres start_game()")

    # Fusion : une boule alliee teleporte sur le joueur doit rapporter des points
    GameManager.spawn_random_balls()
    _check(GameManager.active_balls.size() > 0, "des boules doivent exister")
    if failures > 0:
        return _finish()

    var ball = GameManager.active_balls[0]
    ball.set_color_type(GameManager.get_current_player_color())
    var player = GameManager.player
    var fused = false
    for i in range(180):
        if not is_instance_valid(ball):
            break
        ball.global_position = player.global_position
        await get_tree().physics_frame
        if GameManager.score >= 10:
            fused = true
            break
    _check(fused, "la fusion doit rapporter au moins 10 points (score=%d)" % GameManager.score)

    # Changement de couleur
    var color_before = GameManager.get_current_player_color()
    GameManager.switch_player_color()
    _check(GameManager.get_current_player_color() != color_before,
        "switch_player_color doit changer la couleur")

    # Synchro hitbox / visuel apres changement de taille
    GameManager._set_player_radius(42.0)
    var shape = GameManager.player.get_node("CollisionShape2D")
    var visual = GameManager.player.get_node("CircleVisual")
    _check(is_equal_approx(shape.shape.radius, 42.0), "la hitbox doit avoir le nouveau rayon")
    _check(is_equal_approx(visual.radius, 42.0), "le visuel doit avoir le nouveau rayon")

    # Game Over : PV forces a zero
    GameManager.take_damage(GameManager.get_max_hp())
    var over = false
    for i in range(120):
        await get_tree().physics_frame
        if not GameManager.game_active:
            over = true
            break
    _check(over, "le game over doit arreter la partie")
    _check(GameManager.best_score >= GameManager.score,
        "le record doit etre au moins egal au score")
    _check(FileAccess.file_exists(GameManager.SAVE_PATH),
        "le record doit etre sauvegarde sur disque")

    _finish()


func _check(condition, message):
    if not condition:
        push_error("SMOKE TEST ECHOUE : " + message)
        failures += 1


func _finish():
    if failures > 0:
        print("SMOKE TEST ECHOUE : %d echec(s)" % failures)
        get_tree().quit(1)
    else:
        print("SMOKE TEST OK : toutes les verifications passees")
        get_tree().quit(0)
