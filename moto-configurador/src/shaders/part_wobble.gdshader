// res://src/shaders/part_wobble.gdshader
// Laboratorio 12 — adaptado de pizza_heat.gdshader (Pizza Rush) al
// "Taller de Repuestos". En Pizza Rush, la distorsión representaba el
// calor durante la cocción; en este proyecto no hay un estado de
// "cocción", así que el mismo algoritmo (desplazar la coordenada UV con
// una onda senoidal en función del tiempo) se reutiliza para otra
// situación real del minijuego: un pequeño "tembleque" mientras el
// jugador sostiene el repuesto con el mouse, para dar más sensación de
// que lo está cargando/manipulando activamente camino a la canasta.
shader_type canvas_item;

uniform float distortion_strength : hint_range(0.0, 0.05) = 0.01;
uniform float wave_frequency : hint_range(1.0, 80.0) = 30.0;
uniform float wave_speed : hint_range(0.0, 10.0) = 6.0;

void fragment() {
	vec2 distorted_uv = UV;

	float wave = sin(
		UV.y * wave_frequency + TIME * wave_speed
	);

	distorted_uv.x += wave * distortion_strength;

	COLOR = texture(TEXTURE, distorted_uv) * COLOR;
}
