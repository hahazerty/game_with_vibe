extends CanvasLayer

# Référence au label de score
var score_label

# Référence au label Game Over
var game_over_label


func _ready():
    score_label = get_node_or_null("ScoreLabel")
    game_over_label = get_node_or_null("GameOverLabel")
    
    GameManager.score_changed.connect(_on_score_changed)
    GameManager.game_over.connect(_on_game_over)
    
    if score_label:
        score_label.text = "Score: %d" % GameManager.score


func _on_score_changed(new_score):
    if score_label:
        score_label.text = "Score: %d" % new_score


func _on_game_over():
    if game_over_label:
        game_over_label.visible = true
