class_name JudgmentSoulEncounter
extends Area2D

## Alma especial de la Costa. La decisión se abre al interactuar, no al matar enemigos.
## El dibujo es un alma de píxeles. El id y el panel de Juicio no cambian.

@export var soul_id: String = "costa_herald_soul"

const TEX_W: int = 15
const TEX_H: int = 22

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
	_orb.texture = soul_texture()
	_orb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_orb.position = Vector2(0, -14)
	_orb.scale = Vector2(2.0, 2.0)
	add_child(_orb)
	_label = Label.new()
	_label.position = Vector2(-40, -52)
	_label.add_theme_font_size_override("font_size", 8)
	_label.text = LocalizationService.t("judgment.soul_hint")
	_label.visible = false
	add_child(_label)
	if JudgmentSystem != null and not JudgmentSystem.can_use_soul(soul_id):
		queue_free()


## Alma en forma de llama cian, con núcleo claro y cola curvada. No es una cruz ni un rombo.
static func soul_texture() -> ImageTexture:
	var image := Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var rows: PackedStringArray = PackedStringArray([
		"...............",
		".......n.......",
		"......nun......",
		"......nugn.....",
		"......nugwn....",
		".....nugwwn....",
		".....nugwwun...",
		"..n..ngwwwun...",
		".nun.ngwwwwn...",
		"..ngnuwwwwwgn..",
		"...nugwwwwun...",
		"....nugwwgn....",
		".....nuggn.....",
		"......nun......",
		".......nun.....",
		"........nun....",
		".........nun...",
		"..........nn...",
		".........nun...",
		".........nn....",
		"..........n....",
		"...............",
	])
	var palette := {
		"n": Color(0.05, 0.14, 0.25, 1),
		"u": Color(0.28, 0.69, 0.84, 1),
		"g": Color(0.55, 0.86, 0.94, 1),
		"w": Color(0.86, 0.96, 1.0, 1),
	}
	for y in TEX_H:
		var row: String = rows[y]
		for x in TEX_W:
			var key: String = row.substr(x, 1)
			if palette.has(key):
				image.set_pixel(x, y, palette[key])
	return ImageTexture.create_from_image(image)


func _physics_process(delta: float) -> void:
	_pulse += delta
	if _orb != null:
		var glow := 0.85 + sin(_pulse * 3.0) * 0.15
		_orb.modulate = Color(glow, glow, 1.0, 1.0)
		_orb.scale = Vector2(2.0, 2.0)
	if _player_near and Input.is_action_just_pressed("interact"):
		_open_decision()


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
