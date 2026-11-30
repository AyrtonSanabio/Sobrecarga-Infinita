# Sobrecarga Infinita

Protótipo jogável de um roguelite de combate automático em corredor. O jogador começa com uma pistola, escolhe uma entre três cartas e observa a build crescer enquanto inimigos ficam mais numerosos e resistentes. Um único inimigo que alcance o personagem encerra a run.

## Executar

Use `run.bat` ou execute:

```powershell
A:\Tools\Godot\godot.cmd --path A:\Projetos\roguelite-upgrades-run
```

O menu inicial permite defender o corredor ou invadir a build mais forte registrada. Não existem controles táticos durante o combate. Escolha `1X`, `2X`, `4X` ou `8X` para acelerar toda a simulação e clique em uma carta quando uma escolha aparecer. A partida, a pontuação e a sequência ficam pausadas enquanto as cartas estão na tela.

## Vertical slice atual

- Modo alternativo `Fantasma da Sua Run`: o jogador controla a evolução automática de um enxame e tenta atravessar a defesa construída pela melhor run registrada.
- A referência embutida é a run 61 do benchmark: placar `4,24e+100`, potência ofensiva `1,65e+73`, 27 escolhas, 15 chefes, 24 portais e 12 espelhos.
- O jogo compara a referência com `user://progress.cfg`, sempre carrega a build de maior placar e substitui o Fantasma por checkpoints quando uma run de Defesa realmente o supera.
- A Invasão dura no máximo sete minutos, começa com uma compra gratuita e converte distância, dano absorvido e quase-rupturas em Biomassa para novas escolhas.
- Catálogo separado com 27 mutações acumuláveis, cinco cartas `APEX` únicas e evoluções exponenciais nos níveis 3 e 6. Quantidade, vida composta, mitose, incubação, portais profundos, fusão, Nêmesis e sabotagem da defesa formam rotas distintas.
- O DPS bruto absurdo do snapshot define a identidade da build, mas é normalizado pela ordem do placar e pelas cartas para manter o desafio rompível; alcance, multitiro, crítico, execução, poderes globais, portais e espelhos continuam reproduzidos diretamente.
- Fluxo contínuo em um corredor lateral, com jogador parado e pistola automática.
- Seletor permanente de velocidade `1X`, `2X`, `4X` e `8X`, disponível desde a escolha inicial e preservado ao reiniciar.
- Alcance base de 540, teto de 900 e 10% iniciais do corredor sempre protegidos para os inimigos ficarem visíveis antes dos disparos.
- O áudio de gameplay usa somente as amostras marcadas como aprovadas na Validação Audiovisual. Eventos cujo som antigo foi rejeitado recebem uma nova variação das fontes aprovadas, sem reativar o arquivo rejeitado.
- Morte imediata se qualquer inimigo atravessar o corredor.
- Nível de ameaça aumenta a cada 20 segundos usando apenas o tempo sobrevivido.
- Vida, defesa e quantidade aumentam; velocidade base cresce pouco e possui teto de 48%.
- Dez arquétipos: os cinco tipos originais, Couraçado Modular, Reator Instável, Incubadora, Colosso de Estágios e Berserker, além de Fusão tardia entre unidades iguais e elites combináveis.
- Pontos somente por abate, calculados a partir da vida, defesa e categoria de elite.
- Sequência base exige um abate a cada 2 segundos e zera quando expira; cartas podem protegê-la, reduzir somente um patamar ou disparar uma execução de emergência.
- Multiplicador ilimitado, com faixas progressivamente mais difíceis.
- Carta inicial antes do combate e novas cartas em marcos crescentes de pontuação.
- Excesso e múltiplos marcos são preservados em uma fila; escolhas ficam separadas por 8 segundos normalmente e 18 segundos a partir de `x64`, sem silenciar a música adaptativa.
- Duas opções sinérgicas e uma nova rota calculadas por tags, sem combinações hardcoded.
- Cinquenta e quatro upgrades orientados a dados: 43 cartas normais, seis recompensas apocalípticas acumuláveis e cinco Heroicas únicas.
- Cartas mecânicas cobrem retorno de projéteis, portais e espelhos permanentes, circuitos elétricos, economia, preservação de sequência e alto risco por quantidade/elites.
- Draft Heroico exclusivo oferece três opções após requisitos diferentes, limita a run a três Heroicas e evolui cada uma após 250 abates de uso.
- Cartas acumuladas evoluem nos níveis 5 e 10, liberando Rajada Eco, Colapso Terminal, Ressonância de Aniquilação ou Motor de Sequência conforme as tags.
- Sobrecarga automática por abates rápidos, Banco de Excesso para a próxima rajada e Jackpot após críticos consecutivos.
- Lança de Plasma Transversal, Martelo Orbital e Reversão Temporal quebram alcance e regras normais em ciclos automáticos.
- Câmara de Retorno percorre a fila no caminho de volta; até 24 portais e 12 espelhos permanentes ocupam posições únicas, refletem rajadas e acumulam carga sem desaparecer.
- A Tríade Dimensional cria um portal adicional por nível a cada 22 abates; uma grade lotada converte novos gatilhos em sobrecarga dos portais existentes.
- Ao alcançar simultaneamente 1 bilhão de pontos e `x64`, drafts normais passam definitivamente a oferecer somente recompensas apocalípticas com bônus enormes e modificadores inimigos transparentes.
- Circuito Fechado descarrega em todos os alvos conectados, com arcos multicamada, flashes de contato e silhuetas energizadas.
- Cartas econômicas pagam juros por combo/overkill, aproximam marcos, carregam poderes com inimigos vivos e concedem upgrades automáticos por elites ou grandes sequências.
- Cartas de risco podem aumentar quantidade, elite, vida, defesa, velocidade e escudo inimigos; o HUD mostra a pressão total e todos os efeitos também atingem inimigos já vivos.
- Dano, cadência, projéteis, perfuração, área, ricochete, corrente, crítico, execução e pontuação.
- A pontuação não trava em um teto fixo; depois das ordens normais o HUD muda para notação compacta e o score continua escalando.
- Patentes `LENDARIO`, `HEROICO`, `NIVEL SOLAR`, `GALACTICO`, `SINGULARIDADE`, `IMPOSSIVEL` e `TRANSFINITO` surgem como chamadas transitórias sem pausar a run; o recorde pessoal é persistido em `user://progress.cfg`.
- A partir de `NIVEL SOLAR`, enxames convergem em quatro chefes cósmicos rotativos, com núcleo, partes destrutíveis, três fases e recompensa automática que dobra o multiplicador permanente da run.
- A vida de cada chefe usa a durabilidade da onda, o dano bruto recente antes do overkill e uma estimativa do DPS atual, incluindo crítico, multitiro, área, perfuração, retorno, corrente, portais, espelhos, Plasma e Orbital. O alvo é percorrer entre 180 e 260 unidades do corredor; 0,8 s de materialização impede eliminação antes do primeiro frame visível.
- Um analisador estatístico compara todas as 54 cartas contra controles com as mesmas seeds e produz rankings independentes de impacto na run e multiplicação ofensiva em `docs/CARD_STRENGTH_REPORT.md` e `artifacts/card-strength.json`.
- Leviatã de Cristal Líquido, Medusa Catódica, Olho de Antena e Serpente de Segmentos usam artes próprias; inimigos normais usam quatorze modelos renderizados do acervo, com silhuetas diferentes para suas regras.
- Projéteis calculados em lotes; até 12 rastros cromáticos distintos representam o multitiro e milhares de tiros ampliam intensidade sem criar objetos individuais.
- Módulo de áudio isolado com pools, cooldowns, variação de afinação e sequências ritmadas. Somente as duas amostras aprovadas atualmente (`audio_armor` e `audio_execution`) são carregadas no gameplay; música, vozes e efeitos rejeitados foram desativados.
- Treze VFX continuam catalogados para avaliação, mas o gameplay consulta `validation_reviews.cfg` e bloqueia os rejeitados. Os aprovados formam impactos, explosões escalonadas, pulsos de borda e celebrações proporcionais a combo, patente, recorde e chefe.
- Inimigos comuns renderizados a partir de quatorze modelos 3D do acervo do Laboratório Arcano; o personagem também usa um modelo pré-renderizado do acervo no lugar da antiga silhueta geométrica.
- Tela de Validação Audiovisual no menu inicial e no menu de pausa, com 47 itens atuais, incluindo 12 opções de áudio, quatorze modelos de inimigos e cinco cenários pintados. Sons antigos rejeitados saem do catálogo; as novas variações podem ser aprovadas ou rejeitadas individualmente e controlam o gameplay ao fechar a tela. Itens pendentes continuam audíveis para avaliação; somente itens rejeitados são retirados do jogo.
- `Esc` abre o menu de pausa durante Defesa e Invasão. O menu permite continuar, reiniciar, abrir a validação, voltar à seleção de modo ou sair.
- Patentes, recorde, convergência, entrada, quebra de segmento, mudança de fase, derrota e absorção de núcleo possuem assinaturas sonoras procedurais próprias.
- Congelamento de impacto, tremor controlado, câmera lenta contextual, apresentações exclusivas Lendária e Heroica, slam de multiplicador e chamadas seletivas de dano crítico.
- Placar e corredor percorrem cinco cenários pintados em marcos de pontuação; plasma e corrente elétrica possuem representação direta no campo.
- Tela detalhada de resultado e reinício imediato.
- Simulação limitada a 180 inimigos ativos; risco e milhares de tiros continuam escalando numericamente sem criar um objeto visual por bala.

Identidade narrativa, arte final, áudio ambiente e metaprogressão de desbloqueios ainda serão decididos.

Créditos e licenças dos assets adicionais ficam na pasta `LICENSES`.

## Validar

```powershell
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\roguelite-upgrades-run --import
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\roguelite-upgrades-run --script res://tests/test_runner.gd
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\roguelite-upgrades-run --script res://tests/speed_control.gd
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\roguelite-upgrades-run --script res://tests/invasion_mode.gd
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\roguelite-upgrades-run --script res://tests/invasion_balance.gd
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\roguelite-upgrades-run --script res://tests/smoke_run.gd
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\roguelite-upgrades-run --script res://tests/balance_batch.gd
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\roguelite-upgrades-run --script res://tests/score_build.gd
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\roguelite-upgrades-run --script res://tests/card_strength_analysis.gd
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\roguelite-upgrades-run --quit-after 120
A:\Tools\Godot\godot.cmd --path A:\Projetos\roguelite-upgrades-run --audio-driver Dummy --script res://tests/capture.gd
```
