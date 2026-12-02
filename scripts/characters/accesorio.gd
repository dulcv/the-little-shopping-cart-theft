class_name Accesorio
extends Sprite2D
## Accesorio (sombrero, gorra, lentes...) pegado a la cabeza de un pollo.
## Debe ser hijo de un AnimatedSprite2D con los frames del pollo.
## Sigue el volteo (flip_h), las vistas arriba/abajo y el balanceo de 1 px
## del cuerpo (mismos valores que BODY_BOB de player.gd).

## Posición relativa al centro del sprite cuando mira de lado (hacia la derecha).
@export var lado: Vector2 = Vector2(3, -8)
## Vista de espaldas (animaciones *_up): cabeza arriba al centro.
@export var arriba: Vector2 = Vector2(-1, -8)
## Vista de frente (animaciones *_down): cabeza abajo al centro.
@export var abajo: Vector2 = Vector2(0, 6)
## Lentes, cadena...: solo tienen sentido de lado.
@export var solo_de_lado: bool = false

const BOB := {
	&"idle": [0, 0, 1, 1, 1], &"idle_up": [0, 0, 1, 1], &"idle_down": [0, 0, -1, -1],
	&"walk": [0, -1, -1, 0], &"run": [0, -1, -1, 0],
	&"walk_up": [0, -1, 0, -1], &"run_up": [0, -1, 0, -1],
	&"walk_down": [0, 1, 0, 1], &"run_down": [0, 1, 0, 1],
}

var _padre: AnimatedSprite2D

const CARPETA := "res://assets/sprites/generado/accesorios/"

## Crea y pega un accesorio a un AnimatedSprite2D de pollo.
## Ej: Accesorio.poner($AnimatedSprite2D, "sombrero_detective", Vector2(3, -8))
static func poner(sprite: AnimatedSprite2D, nombre: String, p_lado: Vector2,
		p_solo_de_lado: bool = false) -> Accesorio:
	var ruta := CARPETA + nombre + ".png"
	if sprite == null or not ResourceLoader.exists(ruta):
		return null
	var a := Accesorio.new()
	a.name = nombre.to_pascal_case()
	a.texture = load(ruta)
	a.lado = p_lado
	a.solo_de_lado = p_solo_de_lado
	sprite.add_child(a)
	return a

func _ready() -> void:
	_padre = get_parent() as AnimatedSprite2D
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_actualizar()

func _process(_delta: float) -> void:
	_actualizar()

func _actualizar() -> void:
	if _padre == null:
		return
	var anim := String(_padre.animation)
	var bob := 0
	var tabla: Array = BOB.get(_padre.animation, [])
	if not tabla.is_empty():
		bob = tabla[_padre.frame % tabla.size()]
	if anim.ends_with("_up"):
		visible = not solo_de_lado
		flip_h = false
		position = arriba + Vector2(0, bob)
	elif anim.ends_with("_down"):
		visible = not solo_de_lado
		flip_h = false
		position = abajo + Vector2(0, bob)
	else:
		# Vista de lado (idle, walk, attack, damage, die...): sigue a la cabeza
		# midiendo dónde está la cresta en el cuadro actual respecto al idle.
		# Así encaja también en cuadros más anchos (attack) o tirado (die).
		var d = _desplazamiento_cabeza()
		if d == null:
			d = Vector2(0, bob)
		# Lo del cuello (cadena, lentes) no tiene sentido con el pollo tirado.
		visible = not (solo_de_lado and anim == "die")
		flip_h = _padre.flip_h
		var x: float = lado.x + d.x
		position = Vector2(-x if flip_h else x, lado.y + d.y)

## --- Seguimiento de la cabeza por cuadro -----------------------------------

## Caché compartida: textura del cuadro -> posición de la cresta (o null).
static var _cache_cresta := {}

## Diferencia entre la cresta del cuadro actual y la del primer cuadro de
## "idle" (la pose para la que están medidos los offsets). null si no se puede.
func _desplazamiento_cabeza():
	var frames := _padre.sprite_frames
	if frames == null or not frames.has_animation(_padre.animation) \
			or not frames.has_animation(&"idle"):
		return null
	if _padre.frame >= frames.get_frame_count(_padre.animation):
		return null
	var base = _cresta(frames.get_frame_texture(&"idle", 0))
	var actual = _cresta(frames.get_frame_texture(_padre.animation, _padre.frame))
	if base == null or actual == null:
		return null
	return (actual - base).round()

## Centro (x) y borde superior (y) de la cresta roja, relativo al centro del
## cuadro. Se calcula una vez por textura.
static func _cresta(tex: Texture2D):
	if tex == null:
		return null
	if _cache_cresta.has(tex):
		return _cache_cresta[tex]
	var res = null
	var img := tex.get_image()
	if img != null:
		if img.is_compressed():
			img.decompress()
		var w := img.get_width()
		var h := img.get_height()
		var arriba_y := -1
		var suma_x := 0.0
		var n := 0
		for y in h:
			for x in w:
				var c := img.get_pixel(x, y)
				if c.a > 0.5 and c.r > 0.47 and c.g < 0.32 and c.b < 0.32:
					if arriba_y == -1:
						arriba_y = y
					if y <= arriba_y + 1:
						suma_x += x
						n += 1
			if arriba_y != -1 and y > arriba_y + 1:
				break
		if n > 0:
			res = Vector2(suma_x / n - w / 2.0, arriba_y - h / 2.0)
	_cache_cresta[tex] = res
	return res
