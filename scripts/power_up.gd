extends Area2D

var power_up_type = GameManager.PowerUpType.HEAL
var lifetime = GameManager.POWER_UP_LIFETIME


func _ready():
    add_to_group("power_ups")
    update_visual()


func _process(delta):
    lifetime -= delta
    if lifetime <= 0.0:
        GameManager.remove_power_up(self)


func set_power_up_type(new_type):
    power_up_type = new_type
    update_visual()


func update_visual():
    var visual = get_node_or_null("CircleVisual")
    var icon = get_node_or_null("Icon")
    if visual:
        visual.circle_color = get_color()
    if icon:
        match power_up_type:
            GameManager.PowerUpType.HEAL:
                icon.text = "+"
            GameManager.PowerUpType.SHIELD:
                icon.text = "B"
            GameManager.PowerUpType.SLOW:
                icon.text = "R"


func get_power_up_type():
    return power_up_type


func get_color():
    match power_up_type:
        GameManager.PowerUpType.HEAL:
            return Color(0.3, 1.0, 0.3)
        GameManager.PowerUpType.SHIELD:
            return Color(0.3, 0.6, 1.0)
        GameManager.PowerUpType.SLOW:
            return Color(1.0, 0.9, 0.3)
    return Color.WHITE
