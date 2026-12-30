class_name JudgmentSoulEncounter
extends Area2D

## Alma especial de la Costa. La decisión se abre al interactuar, no al matar enemigos.

@export var soul_id: String = "costa_herald_soul"

const ORB_PATH := "res://assets/provisional/sprites/soul_orb_provisional.png"

var _player_near: bool = false
var _label: Label
var _orb: Sprite2D
var _pulse: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	add_to_group("judgment_soul")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(48, 64)
	shape.shape = rect
	add_child(shape)
	_orb = Sprite2D.new()
	_orb.name = "SoulOrb"
	_orb.texture = load(ORB_PATH) as Texture2D
	_orb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_orb.position = Vector2(0, -10)
	_orb.scale = Vector2(2.0, 2.0)
	add_child(_orb)
	_label = Label.new()
	_label.position = Vector2(-40, -28)
	_label.add_theme_font_size_override("font_size", 8)
	_label.text = LocalizationService.t("judgment.soul_hint")
	_label.visible = false
	add_child(_label)
	if JudgmentSystem != null and not JudgmentSystem.can_use_soul(soul_id):
		queue_free()


func _physics_process(delta: float) -> void:
	_pulse += delta
	if _orb != null:
		var glow := 0.85 + sin(_pulse * 3.0) * 0.15
		_orb.modulate = Color(glow, glow, 1.0, 1.0)
		_orb.scale = Vector2.ONE * (2.0 + sin(_pulse * 3.0) * 0.12)
	queue_redraw()
	if _player_near and Input.is_action_just_pressed("interact"):
		_open_decision()


func _draw() -> void:
	draw_arc(Vector2(0, -10), 11.0, 0.0, TAU, 16, Color(0.95, 0.85, 0.55, 0.75), 1.5)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("alia_marker"):
		_player_near = true
		_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("alia_marker"):
		_player_near = false
		_label.visible = false


func _open_decision() -> void:
	var panel := get_tree().get_first_node_in_group("judgment_decision_panel") as JudgmentDecisionPanel
	if panel == null:
		return
	panel.open_for(soul_id)
	if not panel.closed.is_connected(_on_panel_closed):
		panel.closed.connect(_on_panel_closed)


func _on_panel_closed() -> void:
	if JudgmentSystem != null and not JudgmentSystem.can_use_soul(soul_id):
		queue_free()
