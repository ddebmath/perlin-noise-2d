extends Node2D

const SIZE := 8
const MULTIPLIER := 100
const IMAGE_WIDTH := SIZE * MULTIPLIER
const IMAGE_HEIGHT := SIZE * MULTIPLIER

var gradients := []
@onready var texture_rect := $TextureRect

func _ready():
	randomize()
	_generate_gradients()
	_generate_image()

func _input(event):
	if event.is_action_pressed("ui_accept"):
		_generate_gradients()
		_generate_image()

func _generate_gradients():
	gradients = []
	for i in range(SIZE + 2):  # +2 to prevent out-of-range at edges
		var row := []
		for j in range(SIZE + 2):
			var angle = randf() * TAU
			row.append(Vector2(cos(angle), sin(angle)))
		gradients.append(row)

func _smootherstep(x: float) -> float:
	return x * x * x * (x * (x * 6 - 15) + 10)

func _dot_grid_gradient(ix: int, iy: int, x: float, y: float) -> float:
	var gradient = gradients[ix][iy]
	var dx = x - ix
	var dy = y - iy
	return gradient.dot(Vector2(dx, dy))

func _perlin(x: float, y: float) -> float:
	var x0 = floor(x)
	var x1 = x0 + 1
	var y0 = floor(y)
	var y1 = y0 + 1

	var sx = _smootherstep(x - x0)
	var sy = _smootherstep(y - y0)

	var n0 = _dot_grid_gradient(x0, y0, x, y)
	var n1 = _dot_grid_gradient(x1, y0, x, y)
	var ix0 = lerp(n0, n1, sx)

	n0 = _dot_grid_gradient(x0, y1, x, y)
	n1 = _dot_grid_gradient(x1, y1, x, y)
	var ix1 = lerp(n0, n1, sx)

	return lerp(ix0, ix1, sy)

func _generate_image():
	var img = Image.create(IMAGE_WIDTH, IMAGE_HEIGHT, false, Image.FORMAT_RGB8)

	var deep_water = Color8(54, 122, 189)
	var shallow_water = Color8(118, 165, 175)
	var beach = Color8(238, 214, 175)
	var plains = Color8(34, 139, 34)
	var mountain = Color8(97, 59, 26)
	var snow = Color8(255, 250, 250)

	var min_z = INF
	var max_z = -INF
	var noise_map := []

	# 1st pass: compute noise and min/max
	for x in IMAGE_WIDTH:
		noise_map.append([])
		for y in IMAGE_HEIGHT:
			var nx = float(x) / MULTIPLIER
			var ny = float(y) / MULTIPLIER
			var z = _perlin(nx, ny)
			noise_map[x].append(z)
			if z < min_z: min_z = z
			if z > max_z: max_z = z

	# 2nd pass: normalize and color
	for x in IMAGE_WIDTH:
		for y in IMAGE_HEIGHT:
			var z = noise_map[x][y]
			z = (z - min_z) / (max_z - min_z)  # normalize to [0, 1]

			var color = Color.BLACK
			if z < 0.2:
				color = deep_water
			elif z < 0.35:
				color = shallow_water
			elif z < 0.5:
				color = beach
			elif z < 0.7:
				color = plains
			elif z < 0.85:
				color = mountain
			else:
				color = snow

			img.set_pixel(x, y, color)

	img.generate_mipmaps()
	var tex = ImageTexture.create_from_image(img)
	texture_rect.texture = tex
