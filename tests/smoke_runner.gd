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

    var start_button = get_tree().current_scene.get_node("UI/TutorialPanel/Margin/VBox/StartButton")
    var start_label = start_button.get_node("Label")
    _check(start_label.get_global_rect() == start_button.get_global_rect(),
        "le libelle de Commencer doit occuper toute la zone cliquable")
    var tutorial_panel = get_tree().current_scene.get_node("UI/TutorialPanel")
    _check(tutorial_panel.get_combined_minimum_size().y <= tutorial_panel.size.y,
        "le tutoriel ne doit pas depasser son panneau")

    var game_over_panel = get_tree().current_scene.get_node("UI/GameOverPanel")
    game_over_panel.visible = true
    await get_tree().process_frame
    var restart_button = get_tree().current_scene.get_node("UI/GameOverPanel/Margin/VBox/RestartButton")
    var restart_label = restart_button.get_node("Label")
    _check(restart_label.get_global_rect() == restart_button.get_global_rect(),
        "le libelle de Rejouer doit occuper toute la zone cliquable")
    game_over_panel.visible = false

    var audio_effects = GameManager.player.get_node("AudioEffects")
    var tone = audio_effects._make_tone(440.0, 880.0, 0.01)
    _check(tone.data.size() > 0, "les effets sonores doivent etre generes")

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
    var next_colors = GameManager.get_next_colors()
    _check(next_colors.size() == GameManager.COLOR_QUEUE_SIZE,
        "la file doit contenir trois prochaines couleurs")
    var expected_color = next_colors[0]
    var color_before = GameManager.get_current_player_color()
    GameManager.switch_player_color()
    _check(GameManager.get_current_player_color() == expected_color,
        "Espace doit utiliser la premiere couleur de la file")
    _check(GameManager.get_current_player_color() != color_before,
        "la prochaine couleur doit etre differente de la couleur actuelle")
    _check(GameManager.get_next_colors().size() == GameManager.COLOR_QUEUE_SIZE,
        "la file doit etre rechargee apres un changement de couleur")

    var color_before_growth = GameManager.get_current_player_color()
    var radius_before_growth = GameManager.get_player_radius()
    GameManager._auto_growth()
    _check(GameManager.get_current_player_color() == color_before_growth,
        "la croissance automatique ne doit pas changer la couleur")
    _check(GameManager.get_player_radius() > radius_before_growth,
        "la croissance automatique doit augmenter le rayon")

    # Synchro hitbox / visuel apres changement de taille
    GameManager._set_player_radius(42.0)
    var shape = GameManager.player.get_node("CollisionShape2D")
    var visual = GameManager.player.get_node("CircleVisual")
    _check(is_equal_approx(shape.shape.radius, 42.0), "la hitbox doit avoir le nouveau rayon")
    _check(is_equal_approx(visual.radius, 42.0), "le visuel doit avoir le nouveau rayon")

    GameManager.take_damage(20)
    var hp_after_damage = GameManager.get_current_hp()
    GameManager.apply_power_up(GameManager.PowerUpType.HEAL)
    _check(GameManager.get_current_hp() == min(hp_after_damage + GameManager.HEAL_AMOUNT, GameManager.get_max_hp()),
        "le power-up soin doit restaurer des PV")

    GameManager.apply_power_up(GameManager.PowerUpType.SHIELD)
    _check(GameManager.consume_shield(), "le bouclier doit absorber un coup")
    _check(not GameManager.consume_shield(), "le bouclier doit etre a usage unique")

    GameManager.apply_power_up(GameManager.PowerUpType.SLOW)
    _check(GameManager.get_ball_speed_multiplier() < 1.0,
        "le ralenti doit reduire la vitesse des boules")

    GameManager.spawn_power_up()
    _check(GameManager.active_power_ups.size() > 0, "un power-up doit pouvoir apparaitre")
    for power_up in GameManager.active_power_ups.duplicate():
        GameManager.remove_power_up(power_up)
    _check(GameManager.active_power_ups.is_empty(), "les power-ups retires ne doivent pas rester actifs")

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
