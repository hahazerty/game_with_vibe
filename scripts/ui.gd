extends CanvasLayer

@onready var score_label = get_node_or_null("ScoreLabel")
@onready var hp_label = get_node_or_null("HpLabel")
@onready var time_label = get_node_or_null("TimeLabel")
@onready var best_label = get_node_or_null("BestLabel")
@onready var power_up_label = get_node_or_null("PowerUpLabel")
@onready var color_queue_container = get_node_or_null("ColorQueue")
@onready var flash_rect = get_node_or_null("Flash")
@onready var tutorial_panel = get_node_or_null("TutorialPanel")
@onready var game_over_panel = get_node_or_null("GameOverPanel")

var flash_tween: Tween = null


func _ready():
    GameManager.score_changed.connect(_on_score_changed)
    GameManager.health_changed.connect(_on_health_changed)
    GameManager.color_queue_changed.connect(_on_color_queue_changed)
    GameManager.game_over.connect(_on_game_over)
    GameManager.flash_good.connect(_on_flash_good)
    GameManager.flash_bad.connect(_on_flash_bad)

    var start_button = get_node_or_null("TutorialPanel/Margin/VBox/StartButton")
    if start_button:
        start_button.pressed.connect(_on_start_pressed)

    var restart_button = get_node_or_null("GameOverPanel/Margin/VBox/RestartButton")
    if restart_button:
        restart_button.pressed.connect(_on_restart_pressed)

    # Le tutoriel ne s'affiche qu'au premier lancement
    if tutorial_panel:
        tutorial_panel.visible = not GameManager.tutorial_seen
    if game_over_panel:
        game_over_panel.visible = false

    if score_label:
        score_label.text = "Score : %d" % GameManager.score
    if hp_label:
        hp_label.text = "PV : %d/%d" % [GameManager.get_current_hp(), GameManager.get_max_hp()]
    if best_label:
        best_label.text = "Record : %d" % GameManager.best_score
    if power_up_label:
        power_up_label.text = GameManager.get_power_up_status_text()
    _on_color_queue_changed(GameManager.get_next_colors())


func _process(_delta):
    if time_label:
        time_label.text = "Temps : %d s" % int(GameManager.elapsed_time)
    if power_up_label:
        power_up_label.text = GameManager.get_power_up_status_text()


func _on_start_pressed():
    GameManager.tutorial_seen = true
    if tutorial_panel:
        tutorial_panel.visible = false
    GameManager.start_game()


func _on_restart_pressed():
    GameManager.reset_game()
    get_tree().reload_current_scene()


func _on_score_changed(new_score):
    if score_label:
        score_label.text = "Score : %d" % new_score


func _on_health_changed(new_hp, max_hp):
    if hp_label:
        hp_label.text = "PV : %d/%d" % [new_hp, max_hp]
        if new_hp > max_hp * 0.5:
            hp_label.add_theme_color_override("font_color", Color(0.3, 1, 0.3))
        elif new_hp > max_hp * 0.25:
            hp_label.add_theme_color_override("font_color", Color(1, 1, 0.3))
        else:
            hp_label.add_theme_color_override("font_color", Color(1, 0.3, 0.3))


func _on_color_queue_changed(colors):
    if color_queue_container == null:
        return
    var color_list = GameManager.get_color_list()
    var rects = color_queue_container.get_children()
    for i in range(rects.size()):
        if i < colors.size():
            rects[i].color = color_list[colors[i]]
        else:
            rects[i].color = Color(0.2, 0.2, 0.2, 0.4)


func _on_game_over():
    if game_over_panel:
        var final_score = game_over_panel.get_node_or_null("Margin/VBox/FinalScore")
        var final_time = game_over_panel.get_node_or_null("Margin/VBox/FinalTime")
        var final_best = game_over_panel.get_node_or_null("Margin/VBox/FinalBest")

        if final_score:
            final_score.text = "Score final : %d" % GameManager.score
        if final_time:
            final_time.text = "Temps de survie : %d s" % int(GameManager.elapsed_time)
        if final_best:
            var record_text = "Record : %d" % GameManager.best_score
            if GameManager.score >= GameManager.best_score and GameManager.score > 0:
                record_text += "  (NOUVEAU RECORD !)"
            final_best.text = record_text

        game_over_panel.visible = true

    if best_label:
        best_label.text = "Record : %d" % GameManager.best_score


func _on_flash_good():
    _flash(Color(0.3, 1.0, 0.3))


func _on_flash_bad():
    _flash(Color(1.0, 0.25, 0.25))


func _flash(color):
    if flash_rect == null:
        return
    if flash_tween:
        flash_tween.kill()
    flash_rect.color = Color(color.r, color.g, color.b, 0.35)
    flash_tween = create_tween()
    flash_tween.tween_property(flash_rect, "color:a", 0.0, 0.4)
