class_name ArkCamera
extends Camera2D

## Câmera 2D Fullscreen Mobile (720x1560) com zoom suave entre visão geral da Arca e foco em salas/eventos.

const OVERVIEW_POS: Vector2 = Vector2(360.0, 780.0)
const OVERVIEW_ZOOM: Vector2 = Vector2(1.0, 1.0)

var _tween: Tween
var _shake_amount: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	position = OVERVIEW_POS
	zoom = OVERVIEW_ZOOM
	make_current()


func _process(delta: float) -> void:
	if _shake_amount > 0.1:
		offset = Vector2(
			_rng.randf_range(-_shake_amount, _shake_amount),
			_rng.randf_range(-_shake_amount, _shake_amount)
		)
		_shake_amount = lerpf(_shake_amount, 0.0, delta * 8.0)
	else:
		offset = Vector2.ZERO


func zoom_to_overview(duration: float = 0.45) -> void:
	_animate_to(OVERVIEW_POS, OVERVIEW_ZOOM, duration)


func focus_room(room_center: Vector2, zoom_level: float = 1.85, shift_for_panel: bool = false, duration: float = 0.55) -> void:
	var target_pos: Vector2 = room_center
	if shift_for_panel:
		# Desloca a câmera para baixo para enquadrar a sala na janela superior (y=124..534) acima do card de crise
		target_pos += Vector2(0.0, 392.0)
	_animate_to(target_pos, Vector2(zoom_level, zoom_level), duration)


func shake(intensity: float = 10.0) -> void:
	if SaveManager.reduce_motion:
		return
	_shake_amount = maxf(_shake_amount, intensity)


func _animate_to(target_pos: Vector2, target_zoom: Vector2, duration: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.set_trans(Tween.TRANS_CUBIC)
	_tween.set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position", target_pos, duration)
	_tween.tween_property(self, "zoom", target_zoom, duration)
