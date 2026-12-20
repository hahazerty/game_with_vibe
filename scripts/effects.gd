extends Node2D


static func burst(parent: Node, position: Vector2, color: Color):
    if parent == null:
        return
    var particles = CPUParticles2D.new()
    particles.position = position
    particles.amount = 16
    particles.lifetime = 0.6
    particles.one_shot = true
    particles.explosiveness = 1.0
    particles.direction = Vector2.UP
    particles.spread = 180.0
    particles.initial_velocity_min = 80.0
    particles.initial_velocity_max = 220.0
    particles.gravity = Vector2(0, 300)
    particles.scale_amount_min = 2.0
    particles.scale_amount_max = 5.0
    particles.color = color
    parent.add_child(particles)
    particles.emitting = true
    parent.get_tree().create_timer(1.0).timeout.connect(particles.queue_free)
