extends CanvasLayer

signal closed
signal preview_requested(event: Dictionary, play_audio: bool)

const REVIEW_PATH := "user://validation_reviews.cfg"
const STATUS_PENDING := "pending"
const STATUS_APPROVED := "approved"
const STATUS_REJECTED := "rejected"

var review_path := REVIEW_PATH
var entries: Array[Dictionary] = []
var reviews: Dictionary = {}
var visible_entries: Array[Dictionary] = []
var selected_id := ""

var root_control: Control
var category_filter: OptionButton
var status_filter: OptionButton
var item_list: ItemList
var detail_label: RichTextLabel
var preview_label: Label
var preview_image: TextureRect
var play_button: Button
var count_label: Label
var status_label: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_entries()
	_build_ui()
	_load_reviews()
	_refresh_list()
	visible = false

func open() -> void:
	visible = true
	_refresh_list()
	if not visible_entries.is_empty():
		item_list.select(0)
		_select_visible_entry(0)

func close() -> void:
	visible = false
	closed.emit()

func set_review(entry_id: String, status: String) -> void:
	if status not in [STATUS_PENDING, STATUS_APPROVED, STATUS_REJECTED]:
		return
	reviews[entry_id] = status
	_save_reviews()
	selected_id = entry_id
	_refresh_list()

func get_review(entry_id: String) -> String:
	return str(reviews.get(entry_id, STATUS_PENDING))

func _build_entries() -> void:
	entries = [
		_entry("audio_shot", "Disparo comum", "Áudio", "shot", ["shot_light (procedural)", "assets/audio/sfx/force_field_1.ogg", "impact (procedural)"], ["small_hit", "hyperspeed"], "Som de arma procedural combinado ao forceField_000.ogg e ao impacto leve.", {"type": "shot", "target_x": 430.0, "bullets": 2, "projectiles": 1, "serial": 2}, true),
		_entry("audio_kill", "Destruição de inimigo", "Áudio", "kill", ["assets/audio/sfx/explosion_crunch_1.ogg ou explosion_crunch_3.ogg", "kill (procedural)"], ["big_hit"], "Alterna explosões externas e acrescenta o corpo sonoro procedural.", {"type": "kill", "x": 470.0, "elite": false}, true),
		_entry("audio_shield", "Quebra de escudo", "Áudio", "shield_break", ["assets/audio/sfx/force_field_1.ogg"], ["electric_shield"], "O force field externo acompanha a ruptura elétrica.", {"type": "shield_break", "x": 500.0}, true),
		_entry("audio_armor", "Quebra de armadura", "Áudio", "armor_break", ["assets/audio/sfx/explosion_crunch_1.ogg"], ["impact"], "Explosão curta e grave para placas de armadura.", {"type": "armor_break", "x": 500.0}, true),
		_entry("audio_execution", "Execução", "Áudio", "execution", ["assets/audio/sfx/explosion_crunch_2.ogg"], ["impact"], "Explosão externa com afinação mais baixa para destacar a execução.", {"type": "execution", "x": 500.0}, true),
		_entry("audio_orbital", "Ataque orbital", "Áudio", "orbital_strike", ["orbital (procedural)", "assets/audio/sfx/explosion_crunch_3.ogg"], ["explosion"], "Stinger orbital procedural seguido de explosão externa.", {"type": "orbital_strike", "x": 520.0, "radius": 145.0}, true),
		_entry("audio_portal", "Abertura de portal", "Áudio", "portal_open", ["portal_open (procedural)", "assets/audio/sfx/force_field_2.ogg"], ["vortex"], "Camada de abertura e campo de força sustentando o portal.", {"type": "portal_open", "portal": {"x": 520.0}}, true),
		_entry("audio_boss", "Mudança de fase do chefe", "Áudio", "boss_phase", ["boss_phase (procedural)", "assets/audio/sfx/explosion_crunch_3.ogg"], ["explosion"], "Stinger de fase com ruptura pesada externa.", {"type": "boss_phase", "x": 420.0, "phase": 2}, true),
		_entry("audio_laser_light", "Laser leve do acervo", "Áudio", "shot", ["assets/audio/sfx/arcano/laser_retro_1..3.ogg"], ["small_hit", "hyperspeed"], "Três variações curtas da Kenney alternadas nos tiros comuns para evitar repetição.", {"type": "shot", "target_x": 420.0, "bullets": 2, "projectiles": 1, "serial": 5}, true),
		_entry("audio_laser_heavy", "Laser pesado do acervo", "Áudio", "shot pesado", ["assets/audio/sfx/arcano/laser_large_1..3.ogg"], ["big_hit", "hyperspeed"], "Três disparos encorpados usados em rajadas fortes, explosivas e railgun.", {"type": "shot", "target_x": 380.0, "bullets": 24, "projectiles": 4, "serial": 6, "visual_tier": 3, "critical": true, "railgun": true}, true),
		_entry("audio_metal", "Ruptura metálica", "Áudio", "armor_break", ["assets/audio/sfx/arcano/impact_metal_1..2.ogg"], ["impact"], "Impactos metálicos reais alternados na quebra de armadura.", {"type": "armor_break", "x": 500.0}, true),
		_entry("audio_creature", "Voz de criatura", "Áudio", "kill / boss_spawn", ["assets/audio/sfx/arcano/creature_hurt_1..2.ogg", "creature_roar.ogg"], ["big_hit", "vortex"], "Vozes CC0 dão presença orgânica aos inimigos abatidos, elites e chefes.", {"type": "boss_spawn", "x": 300.0}, true),
		_entry("audio_low_explosion", "Explosão subgrave", "Áudio", "orbital_strike", ["assets/audio/sfx/arcano/explosion_low_1..2.ogg"], ["explosion", "magma"], "Camada grave reservada para ataque orbital e rupturas de chefe.", {"type": "orbital_strike", "x": 520.0, "radius": 150.0}, true),

		_entry("vfx_small_hit", "Impacto pequeno", "VFX", "shot", ["shot_light"], ["assets/vfx/small_hit.png - 6x5, 30 quadros"], "Nasce no alvo de todo disparo comum e dura 0,34 segundo.", {"type": "shot", "target_x": 450.0, "bullets": 1, "projectiles": 1, "serial": 3}, false),
		_entry("vfx_big_hit", "Impacto crítico", "VFX", "shot crítico", ["critical"], ["assets/vfx/big_hit.png - 6x5, 30 quadros"], "Impacto maior amarelo usado em crítico e destruições marcantes.", {"type": "shot", "target_x": 480.0, "bullets": 8, "projectiles": 2, "serial": 2, "critical": true, "visual_tier": 2}, false),
		_entry("vfx_hyperspeed", "Rastro de hipervelocidade", "VFX", "shot", [], ["assets/vfx/hyperspeed.png - 6x5, 30 quadros"], "Aparece entre a arma e o alvo em disparos alternados.", {"type": "shot", "target_x": 380.0, "bullets": 4, "projectiles": 2, "serial": 4, "visual_tier": 2}, false),
		_entry("vfx_charged", "Carga da arma", "VFX", "shot avançado", [], ["assets/vfx/charged.png - 7x6, 40 quadros"], "Surge no cano a partir do nível visual 2, a cada quatro disparos.", {"type": "shot", "target_x": 400.0, "bullets": 16, "projectiles": 3, "serial": 4, "visual_tier": 3}, false),
		_entry("vfx_shield", "Escudo elétrico", "VFX", "shield_break", [], ["assets/vfx/electric_shield.png - 6x5, 30 quadros"], "Animação azul posicionada no inimigo que perdeu o escudo.", {"type": "shield_break", "x": 500.0}, false),
		_entry("vfx_explosion", "Explosão", "VFX", "death_burst", [], ["assets/vfx/explosion.png - 6x5, 30 quadros"], "Explosão escalada pelo raio do evento e acompanhada de tremor.", {"type": "death_burst", "x": 500.0, "radius": 135.0}, false),
		_entry("vfx_impact", "Impacto de armadura", "VFX", "armor_break", [], ["assets/vfx/impact.png - 6x5, 30 quadros"], "Estilhaços claros na quebra de armadura e nas execuções.", {"type": "armor_break", "x": 500.0}, false),
		_entry("vfx_vortex", "Vórtice de portal", "VFX", "portal_open", [], ["assets/vfx/vortex.png - 6x5, 30 quadros"], "Vórtice roxo deslocado para cima no ponto de abertura.", {"type": "portal_open", "portal": {"x": 500.0}}, false),
		_entry("vfx_anima", "Ascensão de energia", "VFX", "heroic_evolution", [], ["assets/vfx/anima.png - 6x5, 30 quadros"], "Efeito amplo usado na evolução heroica para substituir flashes simples.", {"type": "heroic_evolution"}, false),
		_entry("vfx_constellation", "Constelação arcana", "VFX", "rank_up", [], ["assets/vfx/constellation.png - 6x5, 30 quadros"], "Selo estelar exibido em novos rankings e mudanças marcantes de cenário.", {"type": "rank_up", "index": 3}, false),
		_entry("vfx_magma", "Ruptura de magma", "VFX", "orbital_strike", [], ["assets/vfx/magma.png - 6x5, 30 quadros"], "O impacto orbital ganha uma expansão de fogo e magma sobre a explosão principal.", {"type": "orbital_strike", "x": 520.0, "radius": 150.0}, false),
		_entry("vfx_tentacles", "Tentáculos do portal", "VFX", "portal_open", [], ["assets/vfx/tentacles.png - 6x5, 30 quadros"], "Camada orgânica acompanha o vórtice e diferencia a abertura de portais.", {"type": "portal_open", "portal": {"x": 500.0}}, false),
		_entry("vfx_wheel", "Selo de proteção", "VFX", "sequence_guard", [], ["assets/vfx/wheel.png - 6x5, 30 quadros"], "Roda arcana aparece junto à defesa quando a proteção de sequência é ativada.", {"type": "sequence_guard"}, false),

		_entry("shot_common", "Desenho do tiro comum", "Tiros", "shot", ["shot_light", "kenney_force_field_1"], ["small_hit", "hyperspeed"], "Polilinha com 11 pontos, curva senoidal, brilho externo, núcleo branco e estilhaço móvel.", {"type": "shot", "target_x": 320.0, "bullets": 2, "projectiles": 1, "serial": 2, "visual_tier": 0}, true),
		_entry("shot_multishot", "Desenho de tiro múltiplo", "Tiros", "shot", ["shot_heavy", "kenney_force_field_1"], ["small_hit", "hyperspeed"], "Até cinco trajetórias curvas paralelas, com deslocamento vertical e cores derivadas do disparo.", {"type": "shot", "target_x": 350.0, "bullets": 24, "projectiles": 5, "serial": 6, "visual_tier": 2}, true),
		_entry("shot_railgun", "Desenho do railgun crítico", "Tiros", "shot", ["shot_railgun", "kenney_force_field_2", "critical"], ["small_hit", "hyperspeed", "big_hit"], "Traço mais espesso, tremor de câmera, estilhaço ampliado e impacto crítico.", {"type": "shot", "target_x": 260.0, "bullets": 50, "projectiles": 3, "serial": 8, "visual_tier": 4, "critical": true, "railgun": true}, true),

		_entry("enemy_eye_drone", "Drone ocular", "Inimigos", "imagem do inimigo", [], [], "Modelo usado pelos inimigos runner, splitter, regenerator e incubator. A cor aplicada pelo jogo varia conforme o tipo.", {}, false, "res://assets/art/enemies/enemy_eye_drone.png"),
		_entry("enemy_quad_shell", "Casco quádruplo", "Inimigos", "imagem do inimigo", [], [], "Modelo usado pelos inimigos shielded, armored e colossus. O jogo mantém escudo e armadura como indicadores separados.", {}, false, "res://assets/art/enemies/enemy_quad_shell.png"),
		_entry("enemy_trilobite", "Trilobita", "Inimigos", "imagem do inimigo", [], [], "Modelo-base dos demais inimigos comuns. As diferenças de vida, velocidade, tamanho e cor continuam definidas pelo tipo do inimigo.", {}, false, "res://assets/art/enemies/enemy_trilobite.png"),
		_entry("enemy_imp", "Colosso imp", "Inimigos", "imagem do inimigo", [], [], "Modelo do colosso e do berserker, com silhueta alta e arma pesada.", {}, false, "res://assets/art/enemies/enemy_imp.png"),
		_entry("enemy_puglin", "Reator puglin", "Inimigos", "imagem do inimigo", [], [], "Criatura orgânica usada pelo regenerator para diferenciar sua leitura no corredor.", {}, false, "res://assets/art/enemies/enemy_puglin.png"),
		_entry("enemy_shell_skull", "Crânio couraçado", "Inimigos", "imagem do inimigo", [], [], "Crânio blindado usado pelo armored, reforçando visualmente as placas de proteção.", {}, false, "res://assets/art/enemies/enemy_shell_skull.png"),
		_entry("enemy_spider", "Aranha fractal", "Inimigos", "imagem do inimigo", [], [], "Aranha mecânico-orgânica usada pelo splitter e por seus fragmentos.", {}, false, "res://assets/art/enemies/enemy_spider.png"),
		_entry("enemy_eye_cake", "Incubadora ocular", "Inimigos", "imagem do inimigo", [], [], "Massa de olhos usada pela incubadora para comunicar a geração de enxame.", {}, false, "res://assets/art/enemies/enemy_eye_cake.png"),
		_entry("enemy_alien_bulb", "Bulbo instável", "Inimigos", "imagem do inimigo", [], [], "Bulbo alienígena usado pelo reator instável e pelas crias menores.", {}, false, "res://assets/art/enemies/enemy_alien_bulb.png"),

		_entry("scenario_neon", "Laboratório ciano", "Cenários", "tema visual 0", [], [], "Ambiente tecnorgânico completo com cristais, névoa e portal ciano. Substitui a antiga grade geométrica.", {}, false, "res://assets/art/backgrounds/biome_cyan.png"),
		_entry("scenario_forge", "Forja vulcânica", "Cenários", "tema visual 1", [], [], "Fundição alienígena com lava, metal queimado, correntes e passagem central.", {}, false, "res://assets/art/backgrounds/biome_forge.png"),
		_entry("scenario_magenta", "Jardim magenta", "Cenários", "tema visual 2", [], [], "Jardim cósmico com raízes, cristais e ruínas tecnomágicas sob uma nebulosa.", {}, false, "res://assets/art/backgrounds/biome_magenta.png"),
		_entry("scenario_ruby", "Colapso rubro", "Cenários", "tema visual 3", [], [], "Laboratório destruído por energia carmesim, com metal retorcido e fissuras no corredor.", {}, false, "res://assets/art/backgrounds/biome_ruby.png"),
		_entry("scenario_solar", "Cidadela solar", "Cenários", "tema visual 4", [], [], "Construção cósmica dourada acima das nuvens, usada no estágio visual mais avançado.", {}, false, "res://assets/art/backgrounds/biome_solar.png"),
	]
	var retired_audio_ids := [
		"audio_shot", "audio_kill", "audio_shield", "audio_orbital", "audio_portal", "audio_boss",
		"audio_laser_light", "audio_laser_heavy", "audio_metal", "audio_creature", "audio_low_explosion",
	]
	entries = entries.filter(func(entry: Dictionary) -> bool: return str(entry.id) not in retired_audio_ids)
	entries.append_array([
		_entry("audio_variant_shot", "Novo disparo energizado", "Áudio", "shot", ["audio_armor aprovado - pitch 1,62 a 1,96"], ["small_hit"], "Variação curta e aguda da amostra aprovada. O cooldown evita sobreposição excessiva em builds rápidas.", {"type": "shot", "target_x": 430.0, "bullets": 8, "projectiles": 2, "serial": 12, "audio_variant": "audio_variant_shot"}, true),
		_entry("audio_variant_kill", "Novo impacto de eliminação", "Áudio", "kill", ["audio_armor aprovado - três afinações"], ["small_hit"], "Impacto discreto para eliminações comuns; elites recebem a fonte de execução aprovada.", {"type": "kill", "x": 470.0, "elite": false, "audio_variant": "audio_variant_kill"}, true),
		_entry("audio_variant_shield", "Nova ruptura de escudo", "Áudio", "shield_break", ["audio_armor aprovado - pitch 1,46"], ["electric_shield"], "Substitui completamente o antigo force field rejeitado por uma versão cristalina da amostra aprovada.", {"type": "shield_break", "x": 500.0, "audio_variant": "audio_variant_shield"}, true),
		_entry("audio_variant_portal", "Novo pulso de portal", "Áudio", "portal_open", ["audio_armor + audio_execution aprovados"], ["impact"], "Entrada grave seguida de uma cauda curta e aguda; não utiliza o som de portal rejeitado.", {"type": "portal_open", "portal": {"x": 520.0}, "audio_variant": "audio_variant_portal"}, true),
		_entry("audio_variant_mirror", "Novo reflexo prismático", "Áudio", "mirror_volley", ["audio_armor aprovado - pitch alto"], ["impact", "small_hit"], "Ping cristalino sincronizado com a curva, a rebatida e a faísca do espelho.", {"type": "mirror_volley", "shots": [{"mirror": 520.0, "to": 340.0}], "audio_variant": "audio_variant_mirror"}, true),
		_entry("audio_variant_combo", "Nova escada de combo", "Áudio", "combo_tier", ["audio_armor + audio_execution aprovados"], ["constellation"], "Notas curtas sobem em sequência e terminam com um impacto aprovado, seguindo a cadência de recompensa.", {"type": "combo_tier", "multiplier": 16.0, "audio_variant": "audio_variant_combo"}, true),
		_entry("audio_variant_orbital", "Novo impacto orbital", "Áudio", "orbital_strike", ["audio_execution aprovado - pitch grave"], ["explosion", "magma"], "Impacto pesado usando somente a fonte de execução aprovada; o subgrave rejeitado não participa.", {"type": "orbital_strike", "x": 520.0, "radius": 145.0, "audio_variant": "audio_variant_orbital"}, true),
		_entry("audio_variant_temporal", "Nova reversão temporal", "Áudio", "temporal_reversal", ["audio_armor aprovado - grave + cauda aguda"], ["constellation"], "Duas afinações opostas criam sensação de reversão sem usar síntese procedural.", {"type": "temporal_reversal", "audio_variant": "audio_variant_temporal"}, true),
		_entry("audio_variant_boss", "Nova chegada de chefe", "Áudio", "boss_spawn", ["audio_execution + audio_armor aprovados"], ["explosion", "impact"], "Entrada grave em duas batidas para chefes, sem rugido, sirene ou explosão rejeitada.", {"type": "boss_spawn", "x": 300.0, "audio_variant": "audio_variant_boss"}, true),
		_entry("audio_variant_ui", "Nova confirmação e recompensa", "Áudio", "card", ["audio_armor aprovado - pitch 1,58"], [], "Clique sonoro curto para cartas, upgrades e confirmações, derivado da fonte aprovada.", {"type": "card", "card": {"rarity": "rare"}, "audio_variant": "audio_variant_ui"}, true),
	])
	entries.append_array([
		_entry("enemy_wasp", "Vespa prismatica", "Inimigos", "imagem do inimigo", [], [], "Vespa de silhueta leve usada pelos corredores rapidos.", {}, false, "res://assets/art/enemies/enemy_wasp.png"),
		_entry("enemy_frog", "Sapo toxico", "Inimigos", "imagem do inimigo", [], [], "Criatura compacta usada por fragmentos e regeneradores.", {}, false, "res://assets/art/enemies/enemy_frog.png"),
		_entry("enemy_rat", "Rato de laboratorio", "Inimigos", "imagem do inimigo", [], [], "Inimigo terrestre baixo usado por divisores e enxames.", {}, false, "res://assets/art/enemies/enemy_rat.png"),
		_entry("enemy_snake", "Serpente sentinela", "Inimigos", "imagem do inimigo", [], [], "Serpente vertical usada por incubadoras e colossos.", {}, false, "res://assets/art/enemies/enemy_snake.png"),
		_entry("enemy_snake_angry", "Serpente furiosa", "Inimigos", "imagem do inimigo", [], [], "Variante agressiva usada pelos reatores instaveis e berserkers.", {}, false, "res://assets/art/enemies/enemy_snake_angry.png"),
	])

func _entry(id: String, title: String, category: String, event_name: String, audio: Array, vfx: Array, drawing: String, event: Dictionary, play_audio: bool, image_path: String = "") -> Dictionary:
	return {"id": id, "title": title, "category": category, "event_name": event_name, "audio": audio, "vfx": vfx, "drawing": drawing, "event": event, "play_audio": play_audio, "image": image_path}

func _build_ui() -> void:
	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root_control)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.005, 0.012, 0.018, 0.58)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(backdrop)

	var header := Panel.new()
	header.position = Vector2(18, 14)
	header.size = Vector2(1244, 76)
	header.add_theme_stylebox_override("panel", _panel_style(Color("#091B22"), Color("#35F2DB"), 2, 12))
	root_control.add_child(header)

	var title := Label.new()
	title.position = Vector2(24, 10)
	title.size = Vector2(780, 54)
	title.text = "VALIDAÇÃO AUDIOVISUAL  //  EVENTOS REAIS DO JOGO"
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color("#E8FFFF"))
	header.add_child(title)

	count_label = Label.new()
	count_label.position = Vector2(760, 10)
	count_label.size = Vector2(300, 54)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_label.add_theme_font_size_override("font_size", 15)
	count_label.add_theme_color_override("font_color", Color("#8FC7C5"))
	header.add_child(count_label)

	var close_button := Button.new()
	close_button.position = Vector2(1115, 13)
	close_button.size = Vector2(108, 50)
	close_button.text = "VOLTAR"
	close_button.add_theme_font_size_override("font_size", 16)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	var left_panel := Panel.new()
	left_panel.position = Vector2(18, 102)
	left_panel.size = Vector2(342, 600)
	left_panel.add_theme_stylebox_override("panel", _panel_style(Color("#07181E"), Color("#2D6F75"), 2, 10))
	root_control.add_child(left_panel)

	var category_title := Label.new()
	category_title.position = Vector2(16, 12)
	category_title.size = Vector2(145, 22)
	category_title.text = "CATEGORIA"
	category_title.add_theme_font_size_override("font_size", 13)
	left_panel.add_child(category_title)

	category_filter = OptionButton.new()
	category_filter.position = Vector2(14, 36)
	category_filter.size = Vector2(150, 40)
	for option in ["Todos", "Áudio", "VFX", "Tiros", "Inimigos", "Cenários"]:
		category_filter.add_item(option)
	category_filter.item_selected.connect(func(_index: int) -> void: _refresh_list())
	left_panel.add_child(category_filter)

	var status_title := Label.new()
	status_title.position = Vector2(178, 12)
	status_title.size = Vector2(145, 22)
	status_title.text = "SITUAÇÃO"
	status_title.add_theme_font_size_override("font_size", 13)
	left_panel.add_child(status_title)

	status_filter = OptionButton.new()
	status_filter.position = Vector2(176, 36)
	status_filter.size = Vector2(150, 40)
	for option in ["Todos", "Aprovados", "Rejeitados", "Pendentes"]:
		status_filter.add_item(option)
	status_filter.item_selected.connect(func(_index: int) -> void: _refresh_list())
	left_panel.add_child(status_filter)

	item_list = ItemList.new()
	item_list.position = Vector2(14, 90)
	item_list.size = Vector2(312, 494)
	item_list.add_theme_font_size_override("font_size", 15)
	item_list.item_selected.connect(_select_visible_entry)
	left_panel.add_child(item_list)

	var preview_panel := Panel.new()
	preview_panel.position = Vector2(374, 102)
	preview_panel.size = Vector2(500, 438)
	preview_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.02, 0.07, 0.08, 0.24), Color("#35F2DB"), 3, 10))
	root_control.add_child(preview_panel)

	var preview_title := Label.new()
	preview_title.position = Vector2(18, 14)
	preview_title.size = Vector2(464, 34)
	preview_title.text = "PRÉVIA NO CORREDOR"
	preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_title.add_theme_font_size_override("font_size", 21)
	preview_title.add_theme_color_override("font_color", Color("#8AFFF0"))
	preview_panel.add_child(preview_title)

	preview_image = TextureRect.new()
	preview_image.position = Vector2(32, 56)
	preview_image.size = Vector2(436, 238)
	preview_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_image.visible = false
	preview_panel.add_child(preview_image)

	preview_label = Label.new()
	preview_label.position = Vector2(32, 305)
	preview_label.size = Vector2(436, 105)
	preview_label.text = "Selecione um item e pressione REPRODUZIR.\nA animação aparecerá aqui usando o renderer real do jogo."
	preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_label.add_theme_font_size_override("font_size", 16)
	preview_label.add_theme_color_override("font_color", Color("#B8D7D5"))
	preview_panel.add_child(preview_label)

	var detail_panel := Panel.new()
	detail_panel.position = Vector2(888, 102)
	detail_panel.size = Vector2(374, 600)
	detail_panel.add_theme_stylebox_override("panel", _panel_style(Color("#101520"), Color("#686F9A"), 2, 10))
	root_control.add_child(detail_panel)

	detail_label = RichTextLabel.new()
	detail_label.position = Vector2(18, 16)
	detail_label.size = Vector2(338, 432)
	detail_label.bbcode_enabled = true
	detail_label.fit_content = false
	detail_label.add_theme_font_size_override("normal_font_size", 15)
	detail_label.add_theme_font_size_override("bold_font_size", 18)
	detail_panel.add_child(detail_label)

	status_label = Label.new()
	status_label.position = Vector2(18, 454)
	status_label.size = Vector2(338, 38)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 17)
	detail_panel.add_child(status_label)

	_add_review_button(detail_panel, "APROVAR", Vector2(18, 508), Color("#174A3D"), Color("#5CFFB3"), STATUS_APPROVED)
	_add_review_button(detail_panel, "REJEITAR", Vector2(132, 508), Color("#4A1725"), Color("#FF6B8A"), STATUS_REJECTED)
	_add_review_button(detail_panel, "PENDENTE", Vector2(246, 508), Color("#3C3315"), Color("#FFE27A"), STATUS_PENDING)

	play_button = Button.new()
	play_button.position = Vector2(374, 554)
	play_button.size = Vector2(500, 62)
	play_button.text = "REPRODUZIR EVENTO SELECIONADO"
	play_button.add_theme_font_size_override("font_size", 20)
	play_button.add_theme_stylebox_override("normal", _panel_style(Color("#123E42"), Color("#35F2DB"), 3, 10))
	play_button.add_theme_stylebox_override("hover", _panel_style(Color("#1A5B5C"), Color("#9CFFF3"), 5, 10))
	play_button.pressed.connect(_preview_selected)
	root_control.add_child(play_button)

	var help := Label.new()
	help.position = Vector2(374, 626)
	help.size = Vector2(500, 66)
	help.text = "ÁUDIO, VFX e TIROS reproduzem o evento real.  •  INIMIGOS mostra os modelos.\nCENÁRIOS exibe os cinco temas reais do corredor."
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size", 14)
	help.add_theme_color_override("font_color", Color("#87AEB0"))
	root_control.add_child(help)

func _add_review_button(parent: Control, text: String, position: Vector2, background: Color, border: Color, status: String) -> void:
	var button := Button.new()
	button.position = position
	button.size = Vector2(104, 58)
	button.text = text
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_stylebox_override("normal", _panel_style(background, border, 2, 8))
	button.add_theme_stylebox_override("hover", _panel_style(background.lightened(0.12), border, 4, 8))
	button.pressed.connect(func() -> void:
		if not selected_id.is_empty():
			set_review(selected_id, status)
	)
	parent.add_child(button)

func _refresh_list() -> void:
	if item_list == null:
		return
	var wanted_category := category_filter.get_item_text(category_filter.selected) if category_filter != null else "Todos"
	var wanted_status := status_filter.get_item_text(status_filter.selected) if status_filter != null else "Todos"
	visible_entries.clear()
	item_list.clear()
	for entry in entries:
		var status := get_review(str(entry.id))
		if wanted_category != "Todos" and str(entry.category) != wanted_category:
			continue
		if wanted_status == "Aprovados" and status != STATUS_APPROVED:
			continue
		if wanted_status == "Rejeitados" and status != STATUS_REJECTED:
			continue
		if wanted_status == "Pendentes" and status != STATUS_PENDING:
			continue
		visible_entries.append(entry)
		var marker := "○"
		var color := Color("#FFE27A")
		if status == STATUS_APPROVED:
			marker = "✓"
			color = Color("#5CFFB3")
		elif status == STATUS_REJECTED:
			marker = "✕"
			color = Color("#FF6B8A")
		item_list.add_item("%s  %s" % [marker, str(entry.title)])
		item_list.set_item_custom_fg_color(item_list.item_count - 1, color)
	_update_counts()
	if visible_entries.is_empty():
		selected_id = ""
		detail_label.text = "[center]Nenhum item corresponde aos filtros.[/center]"
		status_label.text = ""
		preview_image.visible = false
		return
	var selection_index := 0
	for index in visible_entries.size():
		if str(visible_entries[index].id) == selected_id:
			selection_index = index
			break
	item_list.select(selection_index)
	_select_visible_entry(selection_index)

func _select_visible_entry(index: int) -> void:
	if index < 0 or index >= visible_entries.size():
		return
	var entry: Dictionary = visible_entries[index]
	selected_id = str(entry.id)
	var audio_text := "Nenhum" if (entry.audio as Array).is_empty() else "\n• " + "\n• ".join(entry.audio)
	var vfx_text := "Nenhum" if (entry.vfx as Array).is_empty() else "\n• " + "\n• ".join(entry.vfx)
	var image_path := str(entry.get("image", ""))
	var image_text := "Nenhuma" if image_path.is_empty() else image_path.trim_prefix("res://")
	detail_label.text = "[font_size=23][b]%s[/b][/font_size]\n\n[b]Categoria:[/b] %s\n[b]Evento do código:[/b] %s\n\n[b]Áudio usado:[/b] %s\n\n[b]VFX usado:[/b] %s\n\n[b]Imagem exibida:[/b] %s\n\n[b]Como funciona:[/b]\n%s" % [
		str(entry.title).to_upper(), str(entry.category), str(entry.event_name), audio_text, vfx_text, image_text, str(entry.drawing)
	]
	_update_status_label()
	_show_entry_image(entry)
	if image_path.is_empty():
		preview_label.text = "%s\nEvento: %s\nPressione REPRODUZIR para conferir." % [str(entry.title).to_upper(), str(entry.event_name)]
		play_button.text = "REPRODUZIR EVENTO SELECIONADO"
	else:
		preview_label.text = "%s\nImagem real usada no projeto." % str(entry.title).to_upper()
		play_button.text = "EXIBIR IMAGEM SELECIONADA"

func _preview_selected() -> void:
	var entry := _find_entry(selected_id)
	if entry.is_empty():
		return
	if not str(entry.get("image", "")).is_empty():
		_show_entry_image(entry)
		preview_label.text = "EXIBINDO: %s\nImagem real carregada dos assets do jogo." % str(entry.title).to_upper()
		return
	preview_image.visible = false
	preview_label.text = "REPRODUZINDO: %s\nEvento real enviado ao WorldView%s." % [str(entry.title).to_upper(), " e ao AudioDirector" if bool(entry.play_audio) else ""]
	preview_requested.emit((entry.event as Dictionary).duplicate(true), bool(entry.play_audio))

func _show_entry_image(entry: Dictionary) -> void:
	var image_path := str(entry.get("image", ""))
	if image_path.is_empty() or not ResourceLoader.exists(image_path):
		preview_image.texture = null
		preview_image.visible = false
		return
	preview_image.texture = load(image_path) as Texture2D
	preview_image.visible = preview_image.texture != null

func _find_entry(entry_id: String) -> Dictionary:
	for entry in entries:
		if str(entry.id) == entry_id:
			return entry
	return {}

func _update_status_label() -> void:
	var status := get_review(selected_id)
	status_label.text = "SITUAÇÃO: PENDENTE DE VALIDAÇÃO"
	status_label.add_theme_color_override("font_color", Color("#FFE27A"))
	if status == STATUS_APPROVED:
		status_label.text = "SITUAÇÃO: APROVADO"
		status_label.add_theme_color_override("font_color", Color("#5CFFB3"))
	elif status == STATUS_REJECTED:
		status_label.text = "SITUAÇÃO: REJEITADO"
		status_label.add_theme_color_override("font_color", Color("#FF6B8A"))

func _update_counts() -> void:
	var approved := 0
	var rejected := 0
	for entry in entries:
		match get_review(str(entry.id)):
			STATUS_APPROVED: approved += 1
			STATUS_REJECTED: rejected += 1
	var pending := entries.size() - approved - rejected
	count_label.text = "APROVADOS %d  •  REJEITADOS %d  •  PENDENTES %d" % [approved, rejected, pending]

func _load_reviews() -> void:
	reviews.clear()
	var config := ConfigFile.new()
	if config.load(review_path) != OK:
		return
	for entry in entries:
		var entry_id := str(entry.id)
		var status := str(config.get_value("reviews", entry_id, STATUS_PENDING))
		if status in [STATUS_PENDING, STATUS_APPROVED, STATUS_REJECTED]:
			reviews[entry_id] = status

func _save_reviews() -> void:
	var config := ConfigFile.new()
	for entry in entries:
		var entry_id := str(entry.id)
		config.set_value("reviews", entry_id, get_review(entry_id))
	var save_error := config.save(review_path)
	if save_error != OK:
		push_warning("Nao foi possivel salvar a validacao audiovisual: %s" % error_string(save_error))

func _panel_style(background: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style
