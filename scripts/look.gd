class_name Look
extends Node
## Do hoa dien anh: mau gan don sac (giu do), suong nhieu lop sau lung, tia sang, vien toi,
## hat nhieu. Tat duoc trong menu tam dung de quay ve mau sang.

const GRADE := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float red = smoothstep(0.24, 0.45, c.r - max(c.g, c.b));
	vec3 mono = l * vec3(0.92, 1.0, 1.06);
	vec3 o = mix(mix(mono, c, 0.2), c * 1.12, red);
	o = (o - 0.45) * 1.14 + 0.45;
	vec2 d = (SCREEN_UV - 0.5) * vec2(1.0, 1.15);
	o *= mix(0.42, 1.0, 1.0 - smoothstep(0.3, 0.78, length(d)));
	// bam khong dung sin: tranh van soc cheo
	vec3 p = fract(vec3((FRAGCOORD.xy + floor(TIME * 24.0) * vec2(17.0, 31.0)).xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	float grain = fract((p.x + p.y) * p.z);
	COLOR = vec4(o + (grain - 0.5) * 0.045, 1.0);
}
"""
const HAZE := """
shader_type canvas_item;
void fragment() {
	float a = mix(0.28, 0.66, smoothstep(0.1, 0.72, UV.y));
	float x = UV.x + UV.y * 0.34;
	float shaft = pow(max(sin(x * 15.0 + sin(x * 6.0) * 2.0 + TIME * 0.08), 0.0), 6.0) * (1.0 - UV.y);
	COLOR = vec4(mix(vec3(0.42, 0.48, 0.53), vec3(0.93, 0.95, 0.9), shaft), a + shaft * 0.12);
}
"""

var on := true
var grade_layer: CanvasLayer
var haze_layer: CanvasLayer
var glow: PointLight2D


static func screen(code: String) -> ColorRect:
	var rect := ColorRect.new()
	rect.size = Vector2(1280, 720)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = code
	var material := ShaderMaterial.new()
	material.shader = shader
	rect.material = material
	return rect


func _ready() -> void:
	haze_layer = CanvasLayer.new()
	haze_layer.layer = -6  # tren phong nen, duoi trang mau va the gioi
	haze_layer.add_child(screen(HAZE))
	add_child(haze_layer)
	grade_layer = CanvasLayer.new()
	grade_layer.layer = 1  # duoi HUD
	grade_layer.add_child(screen(GRADE))
	add_child(grade_layer)


func follow(player: Node2D) -> void:
	## Quang den quanh nhan vat de khong chim vao nen toi.
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var disc := GradientTexture2D.new()
	disc.gradient = fade
	disc.width = 512
	disc.height = 512
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(0.5, 0.0)
	glow = PointLight2D.new()
	glow.texture = disc
	glow.color = Color("ffe6c0")
	glow.energy = 0.75
	player.add_child(glow)
	apply(on)


func apply(value: bool) -> void:
	on = value
	haze_layer.visible = on
	grade_layer.visible = on
	if glow:
		glow.visible = on


func ambient(night: bool, blood: bool) -> Color:
	## Mau anh sang cua the gioi.
	if blood:
		return Color(0.8, 0.4, 0.38) if on else Color("ff9c94")
	if night:
		return Color(0.34, 0.4, 0.55) if on else Color("9db4ee")
	return Color(0.62, 0.66, 0.7) if on else Color.WHITE
