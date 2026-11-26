# res://src/core/background_music.gd
# Música de ambiente tipo concesionario. Es un Autoload, así que arranca
# sola al abrir la app y sigue sonando aunque MainApp cambie de pantalla
# (menú, configurador, rines, minijuegos...). No sabe nada de las
# escenas: solo reproduce el mix en bucle.
#
# Desde cualquier escena puedes usar:
#   BackgroundMusic.pausar()
#   BackgroundMusic.reanudar()
#   BackgroundMusic.cambiar_volumen(-6.0)
#
# Nota (exportación Web): el navegador no deja sonar audio hasta que el
# usuario toca la pantalla, así que ahí la música empieza con el primer
# clic. En PC y celular arranca de una.
extends Node

const MUSIC_PATH: String = "res://src/assets/audio/ambiente_concesionario.ogg"

# El mix ya viene nivelado a volumen de fondo, por eso 0 dB es "bajito".
# Más negativo = más bajo (por ejemplo -6.0); positivo = más alto.
const VOLUMEN_DB: float = 0.0

# La música sube suavemente al abrir la app en vez de entrar de golpe.
const FADE_IN_SECONDS: float = 2.0
const SILENCE_DB: float = -40.0

var player: AudioStreamPlayer = null

func _ready() -> void:
	# Sigue sonando aunque algún minijuego pause el árbol.
	process_mode = Node.PROCESS_MODE_ALWAYS

	var music: AudioStream = load(MUSIC_PATH) as AudioStream
	if music == null:
		push_error("BackgroundMusic: no fue posible cargar la música: %s" % MUSIC_PATH)
		return

	# Cuando termina el mix vuelve a empezar.
	if music is AudioStreamOggVorbis:
		(music as AudioStreamOggVorbis).loop = true

	player = AudioStreamPlayer.new()
	player.stream = music
	player.volume_db = SILENCE_DB
	add_child(player)
	player.play()

	create_tween().tween_property(player, "volume_db", VOLUMEN_DB, FADE_IN_SECONDS)

func pausar() -> void:
	if player:
		player.stream_paused = true

func reanudar() -> void:
	if player:
		player.stream_paused = false

func cambiar_volumen(nuevo_volumen_db: float) -> void:
	if player:
		create_tween().tween_property(player, "volume_db", nuevo_volumen_db, 0.5)
