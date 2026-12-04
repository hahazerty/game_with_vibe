extends Node

# Couleurs disponibles pour les boules
const COLOR_LIST = [Color.RED, Color.GREEN, Color.BLUE, Color.YELLOW, Color.PURPLE, Color.CYAN]

# Taille initiale du joueur
const INITIAL_PLAYER_RADIUS = 30.0
const MIN_PLAYER_RADIUS = 5.0
const MAX_PLAYER_RADIUS = 100.0

# Vitesse de spawn des boules (en secondes)
const SPAWN_INTERVAL = 2.0
const SPAWN_COUNT = 3
const MAX_SPAWN_ATTEMPTS = 100
const MIN_SPAWN_DISTANCE = 100.0

# Rayon minimal pour déclencher le Game Over
const MIN_RADIUS_FOR_GAME_OVER = 15.0

# Signal émis quand le jeu commence
signal game_started

# Signal émis quand le jeu se termine
signal game_over

# Signal émis quand le score change
signal score_changed(new_score)

# Couleur actuelle du joueur (index dans COLOR_LIST)
var current_player_color = 0

# Score du joueur
var score = 0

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


func _ready():
    ball_scene = preload("res://scenes/colored_ball.tscn")


func init_game():
    player = get_tree().get_first_node_in_group("player")

    if player:
        game_active = true
        update_player_color(current_player_color)
        spawn_timer = SPAWN_INTERVAL
        game_started.emit()
    else:
        push_error("Player node not found!")


func _process(delta):
    if not game_active:
        if player == null:
            player = get_tree().get_first_node_in_group("player")
            if player:
                init_game()
        return

    spawn_timer -= delta
    if spawn_timer <= 0.0:
        spawn_random_balls()
        spawn_timer = SPAWN_INTERVAL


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


func increase_player_size(amount):
    if player:
        var collision_shape = player.get_node_or_null("CollisionShape2D")
        if collision_shape and collision_shape.shape is CircleShape2D:
            var shape = collision_shape.shape
            shape.radius = min(shape.radius + amount, MAX_PLAYER_RADIUS)


func decrease_player_size(amount):
    if player:
        var collision_shape = player.get_node_or_null("CollisionShape2D")
        if collision_shape and collision_shape.shape is CircleShape2D:
            var shape = collision_shape.shape
            shape.radius = max(shape.radius - amount, MIN_PLAYER_RADIUS)


func add_score(points):
    score += points
    score_changed.emit(score)


func remove_score(points):
    score = max(score - points, 0)
    score_changed.emit(score)


func remove_ball(ball):
    if ball and active_balls.has(ball):
        active_balls.erase(ball)
        ball.queue_free()


func trigger_game_over():
    if not game_active:
        return
    game_active = false
    game_over.emit()


func get_color_list():
    return COLOR_LIST


func get_current_player_color():
    return current_player_color
