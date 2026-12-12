extends Node

# Couleurs disponibles pour les boules
const COLOR_LIST = [Color.RED, Color.GREEN, Color.BLUE, Color.YELLOW, Color.PURPLE, Color.CYAN]

# Taille du joueur
const INITIAL_PLAYER_RADIUS = 30.0
const MIN_PLAYER_RADIUS = 5.0
const MAX_PLAYER_RADIUS = 100.0

# Rayon minimal pour déclencher le Game Over
const MIN_RADIUS_FOR_GAME_OVER = 15.0

# Spawn des boules
const SPAWN_INTERVAL = 2.0
const SPAWN_INTERVAL_MIN = 0.6
const SPAWN_INTERVAL_DECAY = 0.02
const SPAWN_COUNT = 3
const MAX_SPAWN_ATTEMPTS = 100
const MIN_SPAWN_DISTANCE = 100.0

# Sauvegarde du record
const SAVE_PATH = "user://highscore.save"

# Signal émis quand la partie démarre réellement
signal game_started

# Signal émis quand le jeu se termine
signal game_over

# Signal émis quand le score change
signal score_changed(new_score)

# Signaux pour les effets visuels de l'UI
signal flash_good
signal flash_bad

# Couleur actuelle du joueur (index dans COLOR_LIST)
var current_player_color = 0

# Score du joueur
var score = 0

# Meilleur score sauvegardé
var best_score = 0

# Temps de survie en secondes
var elapsed_time = 0.0

# Timer pour le spawn des boules
var spawn_timer = 0.0

# Référence au joueur
var player = null

# Scène pré-chargée pour les boules
var ball_scene = null

# Liste des boules colorées actives
var active_balls = []

# Vrai tant que la partie est en cours
var game_active = false

# Vrai une fois que le tutoriel a été vu (persiste entre les rechargements)
var tutorial_seen = false


func _ready():
    ball_scene = preload("res://scenes/colored_ball.tscn")
    _load_best_score()


func init_game():
    player = get_tree().get_first_node_in_group("player")

    if player:
        _set_player_radius(INITIAL_PLAYER_RADIUS)
        update_player_color(current_player_color)
    else:
        push_error("Player node not found!")


func start_game():
    if game_active or player == null:
        return
    game_active = true
    elapsed_time = 0.0
    spawn_timer = SPAWN_INTERVAL
    game_started.emit()


func reset_game():
    score = 0
    elapsed_time = 0.0
    game_active = false
    current_player_color = randi() % COLOR_LIST.size()
    for ball in active_balls:
        if is_instance_valid(ball):
            ball.queue_free()
    active_balls.clear()
    score_changed.emit(score)


func _process(delta):
    if player == null:
        player = get_tree().get_first_node_in_group("player")
        if player:
            init_game()
            if tutorial_seen:
                start_game()
        return

    if not game_active:
        return

    elapsed_time += delta
    spawn_timer -= delta
    if spawn_timer <= 0.0:
        spawn_random_balls()
        spawn_timer = get_spawn_interval()


func get_spawn_interval():
    return max(SPAWN_INTERVAL - elapsed_time * SPAWN_INTERVAL_DECAY, SPAWN_INTERVAL_MIN)


func switch_player_color():
    if not game_active:
        return
    current_player_color = (current_player_color + 1) % COLOR_LIST.size()
    update_player_color(current_player_color)


func spawn_random_balls():
    if ball_scene == null:
        push_error("Ball scene not loaded!")
        return

    var screen_size = get_viewport().get_visible_rect().size

    for i in range(SPAWN_COUNT):
        spawn_single_ball(screen_size)


func spawn_single_ball(screen_size):
    var random_color_type = randi() % COLOR_LIST.size()

    var spawn_position = Vector2.ZERO
    var attempts = 0

    while attempts < MAX_SPAWN_ATTEMPTS:
        spawn_position = Vector2(
            randf() * screen_size.x,
            randf() * screen_size.y
        )

        if player == null or spawn_position.distance_to(player.position) >= MIN_SPAWN_DISTANCE:
            break

        attempts += 1

    if attempts < MAX_SPAWN_ATTEMPTS:
        var new_ball = ball_scene.instantiate()
        if new_ball:
            new_ball.position = spawn_position
            if new_ball.has_method("set_color_type"):
                new_ball.set_color_type(random_color_type)
            get_tree().current_scene.add_child(new_ball)
            active_balls.append(new_ball)


func update_player_color(new_color):
    current_player_color = new_color

    if player:
        var visual = player.get_node_or_null("CircleVisual")
        if visual:
            visual.circle_color = COLOR_LIST[new_color]


func _set_player_radius(radius):
    if player == null:
        return
    var collision_shape = player.get_node_or_null("CollisionShape2D")
    if collision_shape and collision_shape.shape is CircleShape2D:
        collision_shape.shape.radius = radius


func get_player_radius():
    if player == null:
        return INITIAL_PLAYER_RADIUS
    var collision_shape = player.get_node_or_null("CollisionShape2D")
    if collision_shape and collision_shape.shape is CircleShape2D:
        return collision_shape.shape.radius
    return INITIAL_PLAYER_RADIUS


func increase_player_size(amount):
    _set_player_radius(min(get_player_radius() + amount, MAX_PLAYER_RADIUS))


func decrease_player_size(amount):
    _set_player_radius(max(get_player_radius() - amount, MIN_PLAYER_RADIUS))


func add_score(points):
    score += points
    score_changed.emit(score)
    flash_good.emit()


func remove_score(points):
    score = max(score - points, 0)
    score_changed.emit(score)
    flash_bad.emit()


func remove_ball(ball):
    if ball and active_balls.has(ball):
        active_balls.erase(ball)
        ball.queue_free()


func trigger_game_over():
    if not game_active:
        return
    game_active = false
    if score > best_score:
        best_score = score
        _save_best_score()
    game_over.emit()


func _load_best_score():
    if FileAccess.file_exists(SAVE_PATH):
        var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
        if file:
            best_score = file.get_32()


func _save_best_score():
    var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file:
        file.store_32(best_score)


func get_color_list():
    return COLOR_LIST


func get_current_player_color():
    return current_player_color
