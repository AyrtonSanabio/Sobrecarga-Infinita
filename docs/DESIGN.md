# Especificação consolidada

## Fantasia central

Entregar a mecânica prometida por anúncios de jogos hiperbólicos: o personagem fica no fim de um corredor, ataca sozinho e transforma uma pistola simples em uma máquina visualmente absurda. O jogador não movimenta, mira nem ativa habilidades. Sua agência está na escolha rápida de upgrades e na construção de sinergias multiplicativas.

A comparação com *Balatro* se refere à escalada, aos combos e à sensação de quebrar o jogo, não a deckbuilding. Não existem controles táticos, mas o jogador pode acelerar a simulação inteira em `1X`, `2X`, `4X` ou `8X`; a velocidade escolhida permanece entre runs.

## Modo alternativo: Fantasma da Sua Run

O menu inicial oferece os dois lados do mesmo corredor. Em `Defesa Infinita`, a pistola constrói a run normalmente. Em `Fantasma da Sua Run`, a defesa é reconstruída a partir do snapshot de maior placar e o jogador compra mutações para criaturas que avançam automaticamente da Invasão 0 ao Fantasma 1000.

O snapshot persiste placar, potência ofensiva, duração, seed, níveis de carta, atributos da arma, abates, sequência, chefes, portais e espelhos. O jogo compara o snapshot salvo em `user://progress.cfg` com `data/ghost_reference.json` e usa sempre o maior. A referência embutida foi reproduzida da run 61 do benchmark: `4,24e+100`, potência `1,65e+73`, 27 escolhas, 15 chefes, 24 portais e 12 espelhos. Uma nova run só substitui esse Fantasma quando ultrapassa seu placar, com checkpoints em drafts, patentes, chefes e derrota.

Aplicar literalmente um DPS de `1,65e+73` eliminaria qualquer criatura no primeiro cálculo. Por isso, a Invasão normaliza a potência pela ordem decimal do placar e pela quantidade de cartas. A impressão digital da build continua real: alcance, cadência visual, número de alvos, crítico, execução, Plasma, Orbital, Reversão Temporal, portais e espelhos são derivados diretamente do snapshot. Cada compra aumenta também a adaptação do Fantasma, mantendo a corrida entre duas curvas exponenciais.

A Invasão começa com Biomassa para uma escolha gratuita e termina quando uma criatura alcança 1000 ou quando passam sete minutos. Distância percorrida é a principal renda; dano absorvido, escudo quebrado e mortes contribuem menos, enquanto os últimos 15% concedem prêmio alto. Isso impede que uma estratégia baseada apenas em morrer perto da entrada compre toda a árvore sem avançar.

As 27 cartas de criatura ficam em catálogo separado. Cinco são `APEX`, únicas e acima das Lendárias. Pilhas repetidas recebem evolução adicional nos níveis 3 e 6. As rotas incluem quantidade exponencial, vida composta por morte, impactos de fase, mitose, duplicação no meio do corredor, incubação, fusão em Colosso, portais profundos, Nêmesis alimentado por cadáveres, redução de alcance/dano inimigo e sequestro das construções do Fantasma.

## Loop da run

1. Escolher uma entre três modificações aleatórias da pistola antes dos inimigos aparecerem.
2. Inimigos entram continuamente por um portal e formam uma fila compacta no corredor.
3. A pistola ataca automaticamente o inimigo da frente.
4. Cada abate concede pontos; inimigos mais resistentes e elites valem mais.
5. Abates separados por no máximo dois segundos formam sequência e aumentam o multiplicador.
6. Ao alcançar um marco crescente de pontuação, a escolha é armazenada; quando o intervalo de combate permite, toda a lógica pausa e três cartas aparecem.
7. Escolher obrigatoriamente uma carta. Não existe rerrolagem nem descarte.
8. Qualquer inimigo que toque o personagem encerra imediatamente a run.

O seletor de velocidade fica disponível desde o draft inicial e também durante as escolhas. A aceleração afeta cronômetro, ataques, inimigos, sequência e dificuldade, enquanto menus e animações da interface continuam em tempo real.

A faixa principal de uma run é de cinco a dez minutos. Builds frágeis podem cair antes disso; combinações excepcionais podem seguir indefinidamente. Marcos excedentes nunca são perdidos, mas abrem um por vez, com 8 segundos entre escolhas normais e 18 segundos quando o multiplicador já está em `x64` ou acima.

## Alcance e legibilidade

A pistola começa com alcance lógico de 540 em um corredor de 1000 unidades. Portanto, inimigos atravessam 46% do corredor antes de poderem receber dano. Upgrades podem elevar o alcance até 900, mas os primeiros 10% do corredor permanecem invulneráveis a tiro direto, área, perfuração, ricochete e corrente. A fronteira da zona de disparo é desenhada no cenário e o HUD mostra alcance atual e máximo. Poderes globais declaram explicitamente quando ignoram essa regra.

O corredor funciona como uma régua visual, com Entrada 0, marcas em 250, 500 e 750 e Defesa 1000. A linha de alcance cruza essa régua para deixar claro quando o alvo passa a ser vulnerável.

## Draft inteligente

Cada carta declara tags e efeitos atômicos em `data/upgrades.json`. A build atual é convertida em pesos por tag. O sorteio reserva duas posições para cartas com sobreposição de tags e uma posição para um atributo ainda pouco desenvolvido. Raridade e proteção contra repetição ajustam probabilidades, mas nunca proíbem acumular uma carta.

Não existem condições do tipo `if carta == X e carta == Y`. Combos emergem da composição de atributos genéricos.

Raridades: comum, rara, lendária e Heroica. Algumas cartas oferecem poder alto com penalidades. Todos os upgrades são exclusivos da run; progressão persistente futura desbloqueará possibilidades, não poder bruto.

Heroicas nunca aparecem no sorteio comum. Quando ao menos três requisitos individuais estão satisfeitos, uma ruptura separada oferece três Heroicas. Cada uma é única, a run aceita no máximo três e a carta evolui uma única vez após 250 abates desde sua escolha. A apresentação congela e dessatura o corredor, desenha rachaduras e só então devolve foco às opções.

O catálogo começa com melhorias diretas legíveis e libera cartas transformadoras por quantidade de escolhas. Entre elas estão duplicação total de projéteis, Railgun, corrente ampliada, explosões em cadeia por morte, execução com pontuação, cadência extrema e três poderes globais automáticos. O desbloqueio tardio evita sobrecarregar os primeiros minutos e permite que a build mude de escala.

Quando a run alcança ao mesmo tempo 1 bilhão de pontos e multiplicador `x64`, entra definitivamente no limiar apocalíptico. Os drafts normais passam a usar um conjunto exclusivo de seis recompensas: cada opção entrega multiplicadores ofensivos grandes e declara na própria carta a regra inimiga permanente recebida em troca. Upgrades automáticos nunca reaplicam essas cartas sem escolha do jogador.

## Pontuação

- Pontos são concedidos por abate, não por acerto.
- Valor base deriva de vida máxima, defesa e categoria de elite.
- Sequência zera imediatamente após dois segundos sem abate.
- As faixas ficam progressivamente mais difíceis e dobram o multiplicador: `x2`, `x4`, `x8`, `x16` e assim por diante, sem teto fixo.
- Excesso de dano pode gerar pontos, mas possui limite de duas vezes a vida do alvo.
- Upgrades podem melhorar pontuação, sequência, multiplicador e conversão de excesso.
- Marcos usam fórmula fixa crescente e preservam todo o excesso.
- Juros de sequência e overkill podem multiplicar o ganho; inimigos vivos podem aumentar pontos e acelerar a carga de poderes.
- O placar não fica preso a um teto fixo; acima das ordens normais ele troca para notação compacta e continua escalando sem risco de `int64`.
- Patamares cromáticos alteram placar, fundo, corredor, régua e portal em cinco estágios de pontuação.

## Dificuldade

O nível sobe claramente a cada 20 segundos. Cada nível aumenta vida, defesa e frequência de surgimento. Velocidade base cresce 2% por nível e para em 148% do valor inicial; apenas o Batedor Vetorial ultrapassa esse perfil de forma marcante. Depois do nível 10, vida e defesa recebem pressão exponencial adicional; depois do nível 24, a escalada infinita aperta novamente. Upgrades automáticos elevam a curva inimiga em 5% cada. Uma pressão reativa adicional cresce suavemente com cartas escolhidas e carga de portais/espelhos, acompanhando builds caóticas sem apagar a vantagem ofensiva.

Risco voluntário afeta somente lotes, frequência e chance de elite. O valor pode acumular sem teto de carta, mas cada lote representa no máximo seis unidades e a simulação mantém até 180 inimigos ativos, incluindo fragmentos e crias.

Elites aparecem por probabilidade crescente e são garantidos após 30 segundos sem um elite. Chefes só entram na escala extrema da run e não substituem a pressão contínua de inimigos comuns.

## Arquétipos de inimigo

- Marchador: referência básica para leitura da curva.
- Batedor Vetorial: menos resistente e 42% mais rápido que o arquétipo base.
- Casulo Fractal: ao morrer, gera dois fragmentos com breve proteção de surgimento.
- Portador de Fase: possui uma camada de escudo equivalente a 40% da vida e resistência total menor que a versão anterior.
- Reator Orgânico: regenera uma parcela da vida máxima continuamente.
- Elite: modificação rara aplicável a qualquer arquétipo, com aura visual, mais vida, defesa e pontos.
- Couraçado Modular: três placas absorvem dano e reduzem sua defesa ao quebrar.
- Reator Instável: explode ao morrer e pode iniciar reações em cadeia favoráveis ao jogador.
- Incubadora: produz até três crias enquanto permanece viva.
- Colosso de Estágios: perde partes, defesa e muda de forma ao atravessar faixas de vida.
- Berserker: acelera moderadamente abaixo de 40% de vida.
- Fusão: depois do nível 12, unidades iguais muito próximas podem formar uma unidade maior até o segundo grau.

## Chefes cósmicos e patentes

O placar concede as patentes `LENDARIO` em `1e6`, `HEROICO` em `1e9`, `NIVEL SOLAR` em `1e12`, `GALACTICO` em `1e18`, `SINGULARIDADE` em `1e30`, `IMPOSSIVEL` em `1e60` e `TRANSFINITO` em `1e100`. Um salto que atravesse várias faixas mostra apenas a patente mais alta e informa internamente quantas foram cruzadas, evitando spam. O recorde pessoal é apenas incentivo visual e não concede poder persistente.

O primeiro chefe começa em `1e12`; cada próximo marco multiplica o requisito por `1e6`. A convergência consome até vinte inimigos vivos e combina três medidas para calcular a vida: durabilidade absorvida, dano bruto recente antes do overkill e DPS estimado da build. A estimativa considera dano, cadência, multitiro, crítico, área, perfuração, ricochete, corrente, retorno, portais, espelhos, Plasma e Orbital.

O chefe recebe vida suficiente para uma meta dinâmica de 180 a 260 unidades percorridas, convertida em três a oito segundos conforme sua velocidade. Uma janela de materialização de 0,8 segundo bloqueia dano primário e secundário antes do primeiro frame visível. Depois disso não há trava de fase nem invulnerabilidade artificial: uma build excepcional ainda pode superar a estimativa.

Cada chefe é uma composição de núcleo e partes na mesma fila. A pistola continua mirando o elemento da frente, portanto os segmentos funcionam como camadas físicas de encontro sem criar controles novos. O núcleo atravessa três fases, perdendo defesa e acelerando apenas moderadamente. Qualquer parte que alcance a Defesa 1000 encerra a run.

- Leviatã de Cristal Líquido: cinco segmentos, placas, escudo e prêmio de portal dimensional permanente.
- Medusa Catódica: quatro segmentos, escudo e regeneração; concede corrente e cadência.
- Olho de Antena: quatro segmentos fortemente blindados; concede crítico, multiplicador crítico e execução.
- Serpente de Segmentos: seis anéis e maior avanço; concede multitiro, perfuração e retorno.

Derrotar o núcleo colapsa as partes restantes, concede pontos, absorve um efeito mecânico e dobra o multiplicador permanente da run. Nenhuma carta abre durante convergência ou luta; a fila de marcos permanece intacta e volta depois de um novo intervalo de combate.

## Medição de força das cartas

`tests/card_strength_analysis.gd` executa comparações pareadas: controle e variante usam a mesma seed, recebem a mesma simulação de 180 segundos e diferem apenas pela carta analisada. O índice de run combina mediana do delta de log-score, sobrevivência normalizada e chefes derrotados. Um segundo ranking mede a razão de DPS em três contextos de build para não confundir economia e preservação de combo com dano direto.

O relatório é diagnóstico, não um nerf automático. Cartas de requisito tardio, sinergias raras e efeitos Heroicos exigem mais seeds e telemetria de partidas humanas antes de mudanças definitivas.

## Sistemas de poder

- Sobrecarga exige 18 abates em sequência, dura quatro segundos e concede +40% de cadência e +1 projétil. A carga se dissipa quando a sequência termina.
- Banco de Excesso armazena 35% do overkill dentro de um limite relativo à build e descarrega tudo na rajada seguinte.
- Jackpot exige três eventos críticos consecutivos e torna a próxima rajada inteiramente crítica.
- Toda carta evolui ao alcançar níveis 5 e 10. A rota é inferida por tags e libera comportamento novo, não apenas o mesmo atributo em escala maior.
- Lança de Plasma Transversal: atravessa todo o corredor a cada ciclo e causa dano em todos os inimigos, mesmo fora do alcance da pistola.
- Martelo Orbital: identifica a unidade de maior durabilidade em qualquer ponto e detona uma área ao redor dela.
- Reversão Temporal: recua simultaneamente toda a fila em direção ao portal.
- Câmara de Retorno: projéteis perfurantes voltam pela fila; a forma Heroica percorre todos os alvos e reativa efeitos de acerto.
- Portais: surgem por tempo, quantidade de abates ou dobra de combo. Até 24 ocupam uma grade de duas linhas e permanecem pela run inteira. A cada 22 abates, a Tríade cria um portal por nível; quando a grade lota, novos gatilhos sobrecarregam construções existentes. A forma Heroica materializa ao menos oito e copia poderes globais.
- Espelhos: até 12 ocupam posições únicas, permanecem pela run inteira e refletem rajadas com crescimento visual e de dano. A carta de risco libera a energia armazenada sem remover o espelho. A forma Heroica materializa ao menos seis e repete efeitos de acerto.
- Circuito Fechado: correntes ligam os alvos em um laço e descarregam novamente em todos os conectados.
- Economia e sequência: juros, marcos menores, carga por ocupação, upgrades automáticos, proteção periódica, perda gradual de patamar e execução de emergência.

## Feedback audiovisual

O áudio fica isolado em `scripts/audio`. Disparos escolhem camadas por cadência, projéteis, Railgun, crítico e explosivos. Vida, morte, escudo, placa e execução possuem impactos distintos. Novos patamares de combo sobem a altura da nota. Cinco loops procedurais respondem separadamente a ambiente, ritmo, poder, graves de ameaça e surto de combo/construções.

Chamadas WAV substituíveis anunciam `OVERDRIVE`, `CHAIN REACTION` e `LEGENDARY`. Um inimigo nos 15% finais ativa sirene e batimento. Plasma, impacto orbital, reversão temporal, retorno, portais, espelhos, eletricidade e troca de tema possuem assinaturas procedurais próprias. Pools e cooldowns impedem a criação de uma fonte por bala. As cinco camadas musicais continuam durante drafts intermediários para não quebrar o fluxo audiovisual.

Patentes, recorde e cada etapa de chefe possuem stingers separados. A convergência combina grave ascendente e alarme; partes produzem impactos secos; mudança de fase adiciona sino dissonante; derrota combina varredura longa e acorde de recompensa. A música eleva automaticamente graves e surto enquanto uma convergência ou chefe está ativo.

Elites e grupos de cinco ou mais mortes congelam a simulação por 30–60 ms. Railgun, explosões, execuções e descargas produzem tremor; patamares de combo e elites perigosos ativam câmera lenta breve. Cada dobra mostra `x2` e o multiplicador total no centro. Apenas críticos e novos picos relevantes mostram dano, evitando texto sobre cada inimigo. Correntes desenham arcos entre os alvos e poderes globais ocupam o corredor. Cada projétil agregado recebe uma cor distinta e aumentos de multitiro ativam uma explosão cromática. Esses efeitos são reduzidos em `2X`, `4X` e `8X`.

## Desempenho

O número mostrado pode representar milhares de disparos por segundo, mas tiros são resolvidos em lotes. Retornos, reflexos e disparos de portal também são agregados em feixes transitórios. A apresentação usa poucos rastros, aumenta largura e intensidade e não cria um objeto para cada bala. Inimigos são dados da simulação e desenhados por uma única camada visual.

O som de disparo é sintetizado ao iniciar o jogo. Seis players formam uma pool e rajadas sonoras são limitadas a no máximo aproximadamente 18 por segundo. Quantidade de balas altera intensidade e afinação sem criar uma fonte de áudio por projétil.

## Decisões provisórias

- Visão lateral 2D em 1280x720, escolhida para tornar fila, alvo da frente e rastros legíveis.
- Os cinco arquétipos usam formas e cores procedurais provisórias até a direção de arte final.
- Título de trabalho: Sobrecarga Infinita.
- Arte vetorial procedural temporária, sem definir ainda o estilo final dos personagens.
