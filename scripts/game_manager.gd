extends Node

# Couleurs disponibles pour les boules
const COLOR_LIST = [Color.RED, Color.GREEN, Color.BLUE, Color.YELLOW, Color.PURPLE, Color.CYAN]

# Taille du joueur
const INITIAL_PLAYER_RADIUS = 30.0
const MIN_PLAYER_RADIUS = 5.0
const MAX_PLAYER_RADIUS = 100.0

# Points de vie du joueur
const MAX_PLAYER_HP = 100
const HP_LOSS_WRONG_COLOR = 15
const HP_GAIN_FUSION = 5

# Croissance automatique
const GROWTH_INTERVAL_MIN = 15.0
const GROWTH_INTERVAL_MAX = 20.0
const GROWTH_AMOUNT = 8

const COLOR_QUEUE_SIZE = 3

enum PowerUpType { HEAL, SHIELD, SLOW }

const POWER_UP_SPAWN_INTERVAL_MIN = 10.0
const POWER_UP_SPAWN_INTERVAL_MAX = 16.0
const POWER_UP_LIFETIME = 12.0
const MAX_ACTIVE_POWER_UPS = 2
const HEAL_AMOUNT = 25
const SLOW_DURATION = 6.0
const SLOW_SPEED_MULTIPLIER = 0.45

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

# Signal émis quand les PV changent
signal health_changed(new_hp, max_hp)

# Signal émis quand le joueur grandit automatiquement
signal auto_growth_occurred

signal color_queue_changed(colors)

# Signaux pour les effets visuels de l'UI
signal flash_good
signal flash_bad

# Couleur actuelle du joueur (index dans COLOR_LIST)
var current_player_color = 0

var color_queue: Array[int] = []

# Score du joueur
var score = 0

# Points de vie du joueur
var current_hp = MAX_PLAYER_HP

# Meilleur score sauvegardé
var best_score = 0

# Temps de survie en secondes
var elapsed_time = 0.0

# Timer pour le spawn des boules
var spawn_timer = 0.0

var growth_timer = 0.0
var power_up_timer = 0.0
var slow_timer = 0.0
var shield_active = false

# Référence au joueur
var player = null

# Scène pré-chargée pour les boules
var ball_scene = null
var power_up_scene = null

# Liste des boules colorées actives
var active_balls = []
var active_power_ups = []

# Vrai tant que la partie est en cours
var game_active = false

# Vrai une fois que le tutoriel a été vu (persiste entre les rechargements)
var tutorial_seen = false


func _ready():
    ball_scene = preload("res://scenes/colored_ball.tscn")
    power_up_scene = preload("res://scenes/power_up.tscn")
    _load_best_score()


func init_game():
    player = get_tree().get_first_node_in_group("player")

    if player:
        _set_player_radius(INITIAL_PLAYER_RADIUS)
        update_player_color(current_player_color)
        current_hp = MAX_PLAYER_HP
        health_changed.emit(current_hp, MAX_PLAYER_HP)
        _refill_color_queue()
        color_queue_changed.emit(color_queue.duplicate())
        _reset_growth_timer()
        _reset_power_up_timer()
    else:
        push_error("Player node not found!")


func start_game():
    if game_active or player == null:
        return
    game_active = true
    elapsed_time = 0.0
    spawn_timer = SPAWN_INTERVAL
    _reset_growth_timer()
    _reset_power_up_timer()
    game_started.emit()


func reset_game():
    score = 0
    current_hp = MAX_PLAYER_HP
    elapsed_time = 0.0
    game_active = false
    current_player_color = randi() % COLOR_LIST.size()
    shield_active = false
    slow_timer = 0.0
    color_queue.clear()
    _refill_color_queue()
    for ball in active_balls:
        if is_instance_valid(ball):
            ball.queue_free()
    for power_up in active_power_ups:
        if is_instance_valid(power_up):
            power_up.queue_free()
    active_balls.clear()
    active_power_ups.clear()
    score_changed.emit(score)
    health_changed.emit(current_hp, MAX_PLAYER_HP)
    color_queue_changed.emit(color_queue.duplicate())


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
    growth_timer -= delta
    power_up_timer -= delta
    if slow_timer > 0.0:
        slow_timer = max(slow_timer - delta, 0.0)
    if spawn_timer <= 0.0:
        spawn_random_balls()
        spawn_timer = get_spawn_interval()
    if growth_timer <= 0.0:
        _auto_growth()
        _reset_growth_timer()
    if power_up_timer <= 0.0:
        if active_power_ups.size() < MAX_ACTIVE_POWER_UPS:
            spawn_power_up()
        _reset_power_up_timer()


func get_spawn_interval():
    return max(SPAWN_INTERVAL - elapsed_time * SPAWN_INTERVAL_DECAY, SPAWN_INTERVAL_MIN)


func _reset_growth_timer():
    growth_timer = randf_range(GROWTH_INTERVAL_MIN, GROWTH_INTERVAL_MAX)


func _reset_power_up_timer():
    power_up_timer = randf_range(POWER_UP_SPAWN_INTERVAL_MIN, POWER_UP_SPAWN_INTERVAL_MAX)


func _auto_growth():
    if not game_active or player == null:
        return
    increase_player_size(GROWTH_AMOUNT)
    auto_growth_occurred.emit()


func take_damage(amount):
    if not game_active:
        return
    current_hp = max(current_hp - amount, 0)
    health_changed.emit(current_hp, MAX_PLAYER_HP)
    flash_bad.emit()
    if current_hp <= 0:
        _on_player_death()


func heal(amount):
    if not game_active:
        return
    current_hp = min(current_hp + amount, MAX_PLAYER_HP)
    health_changed.emit(current_hp, MAX_PLAYER_HP)
    flash_good.emit()


func _on_player_death():
    if not game_active:
        return
    game_active = false
    if score > best_score:
        best_score = score
        _save_best_score()
    game_over.emit()


func switch_player_color():
    if not game_active:
        return
    if color_queue.is_empty():
        _refill_color_queue()
    if color_queue.is_empty():
        return
    current_player_color = color_queue.pop_front()
    _refill_color_queue()
    update_player_color(current_player_color)
    color_queue_changed.emit(color_queue.duplicate())


func _refill_color_queue():
    while color_queue.size() < COLOR_QUEUE_SIZE:
        var candidates = []
        for i in range(COLOR_LIST.size()):
            if i != current_player_color and not color_queue.has(i):
                candidates.append(i)
        if candidates.is_empty():
            break
        color_queue.append(candidates[randi() % candidates.size()])


func get_next_colors():
    return color_queue.duplicate()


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


func spawn_power_up():
    if power_up_scene == null:
        push_error("Power-up scene not loaded!")
        return

    var screen_size = get_viewport().get_visible_rect().size
    var spawn_position = Vector2.ZERO
    var attempts = 0

    while attempts < MAX_SPAWN_ATTEMPTS:
        spawn_position = Vector2(
            randf_range(60.0, screen_size.x - 60.0),
            randf_range(60.0, screen_size.y - 60.0)
        )
        if player == null or spawn_position.distance_to(player.position) >= 150.0:
            break
        attempts += 1

    if attempts >= MAX_SPAWN_ATTEMPTS:
        return

    var new_power_up = power_up_scene.instantiate()
    if new_power_up:
        var types = [PowerUpType.HEAL, PowerUpType.SHIELD, PowerUpType.SLOW]
        if current_hp >= MAX_PLAYER_HP:
            types = [PowerUpType.SHIELD, PowerUpType.SLOW]
        new_power_up.set_power_up_type(types[randi() % types.size()])
        new_power_up.position = spawn_position
        get_tree().current_scene.add_child(new_power_up)
        active_power_ups.append(new_power_up)


func apply_power_up(power_up_type):
    match power_up_type:
        PowerUpType.HEAL:
            heal(HEAL_AMOUNT)
        PowerUpType.SHIELD:
            shield_active = true
            flash_good.emit()
        PowerUpType.SLOW:
            slow_timer = SLOW_DURATION
            flash_good.emit()


func consume_shield():
    if not shield_active:
        return false
    shield_active = false
    flash_good.emit()
    return true


func get_ball_speed_multiplier():
    if slow_timer > 0.0:
        return SLOW_SPEED_MULTIPLIER
    return 1.0


func get_power_up_status_text():
    var statuses = []
    if shield_active:
        statuses.append("Bouclier : 1 coup")
    if slow_timer > 0.0:
        statuses.append("Ralenti : %d s" % int(ceil(slow_timer)))
    if statuses.is_empty():
        return "Power-up : aucun"
    return " | ".join(statuses)


func remove_power_up(power_up):
    if power_up and active_power_ups.has(power_up):
        active_power_ups.erase(power_up)
        power_up.queue_free()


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
    var visual = player.get_node_or_null("CircleVisual")
    if visual:
        visual.radius = radius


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
    _on_player_death()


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


func get_current_hp():
    return current_hp


func get_max_hp():
    return MAX_PLAYER_HP
