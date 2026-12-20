extends Area2D

const Effects = preload("res://scripts/effects.gd")

# Vitesse de déplacement
const SPEED = 300.0

# Signal émis quand le joueur fusionne avec une boule
signal fusion_occurred(ball_color)

# Signal émis quand le joueur touche une boule de couleur différente
signal wrong_color_touched(ball_color)

# Signal émis quand le joueur meurt
signal player_died

# Empêche de déclencher le Game Over plusieurs fois
var is_dead = false

@onready var audio_effects = get_node_or_null("AudioEffects")


func _ready():
    add_to_group("player")
    area_entered.connect(_on_area_entered)
    update_mesh_color(GameManager.get_current_player_color())


func _process(delta):
    if is_dead:
        return

    if Input.is_action_just_pressed("switch_color"):
        GameManager.switch_player_color()
        _play_sound("switch")
        _burst(GameManager.get_color_list()[GameManager.get_current_player_color()])

    var velocity = Vector2.ZERO

    if Input.is_action_pressed("move_left"):
        velocity.x -= 1
    if Input.is_action_pressed("move_right"):
        velocity.x += 1
    if Input.is_action_pressed("move_up"):
        velocity.y -= 1
    if Input.is_action_pressed("move_down"):
        velocity.y += 1

    if velocity.length() > 0:
        velocity = velocity.normalized()

    position += velocity * SPEED * delta

    var viewport_size = get_viewport_rect().size
    var radius = get_radius()
    position.x = clamp(position.x, radius, viewport_size.x - radius)
    position.y = clamp(position.y, radius, viewport_size.y - radius)


func _on_area_entered(area):
    if is_dead:
        return
    if area and area.is_in_group("power_ups"):
        var power_up_color = area.get_color()
        GameManager.apply_power_up(area.get_power_up_type())
        GameManager.remove_power_up(area)
        _play_sound("powerup")
        _burst(power_up_color)
        return
    if area and area.is_in_group("balls"):
        if area.get_color_type() == GameManager.get_current_player_color():
            fusion_occurred.emit(area.get_color_type())
            GameManager.increase_player_size(5)
            GameManager.add_score(10)
            GameManager.heal(GameManager.HP_GAIN_FUSION)
            _play_sound("fusion")
            _burst(GameManager.get_color_list()[area.get_color_type()])
        else:
            wrong_color_touched.emit(area.get_color_type())
            if GameManager.consume_shield():
                _play_sound("powerup")
                _burst(Color(0.3, 0.6, 1.0))
            else:
                GameManager.decrease_player_size(10)
                GameManager.remove_score(5)
                GameManager.take_damage(GameManager.HP_LOSS_WRONG_COLOR)
                _play_sound("damage")
                _burst(Color(1.0, 0.25, 0.25))
                if GameManager.get_current_hp() <= 0:
                    is_dead = true
                    player_died.emit()
        GameManager.remove_ball(area)


func _play_sound(effect_name):
    if audio_effects:
        audio_effects.play(effect_name)


func _burst(color):
    Effects.burst(get_tree().current_scene, global_position, color)


func get_radius():
    var collision_shape = get_node_or_null("CollisionShape2D")
    if collision_shape and collision_shape.shape is CircleShape2D:
        return collision_shape.shape.radius
    return 30.0


func update_mesh_color(color_index):
    var visual = get_node_or_null("CircleVisual")
    if visual:
        var color_list = GameManager.get_color_list()
        if color_index >= 0 and color_index < color_list.size():
            visual.circle_color = color_list[color_index]
