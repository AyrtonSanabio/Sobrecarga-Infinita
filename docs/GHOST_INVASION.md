# Fantasma da Sua Run

## Objetivo

O modo inverte a fantasia principal sem adicionar controle tático. A build de Defesa mais forte ocupa o fim do corredor e atira automaticamente. O jogador controla somente as compras de mutações das criaturas e vence quando uma delas alcança o Fantasma.

## Referência registrada

- Nome: `FANTASMA TRANSFINITO // RUN 61`.
- Seed: `6388469` (`61 * 104729`).
- Placar: `4,24355988024031e+100`.
- Potência ofensiva exportada: `1,65496821206719e+73`.
- Duração: `477,6 s`.
- Escolhas: `27`.
- Abates: `4102`.
- Maior sequência: `3304`.
- Chefes derrotados: `15`.
- Construções: `24` portais e `12` espelhos permanentes.

O arquivo reproduzível é `data/ghost_reference.json`. `tests/generate_ghost_reference.gd` refaz a simulação e sobrescreve esse artefato. Em runtime, `scripts/main.gd` compara a referência com o snapshot salvo em `user://progress.cfg` e entrega ao modo o maior placar.

## Loop

1. Receber Biomassa suficiente para uma escolha inicial entre três mutações.
2. Gerar enxames continuamente no início do corredor ou em portais liberados pela build.
3. Ganhar Biomassa principalmente pelo avanço, com bônus por dano absorvido e últimos 15%.
4. Pausar quando o custo crescente for alcançado e escolher obrigatoriamente uma carta.
5. Empilhar cartas e liberar evoluções adicionais nos níveis 3 e 6.
6. Romper o Fantasma antes do limite de sete minutos.

## Escala do Fantasma

O snapshot conserva a identidade mecânica, não o dano literal. A potência normalizada considera a ordem decimal do placar e o número de cartas, ficando entre `260` e `2200` DPS-base de simulação. O ataque usa os atributos reais exportados para alcance, quantidade de alvos, crítico, execução e poderes globais. Cada mutação comprada multiplica a adaptação defensiva por `2,4`, até o teto numérico de segurança.

Essa separação é necessária porque o DPS bruto da referência excede `1e73`; aplicá-lo diretamente tornaria a Invasão matematicamente impossível e esconderia as criaturas antes do primeiro frame.

## Cartas exponenciais

- `Enxame de Duplicação`: dobra a quantidade a cada pilha.
- `Carapaça Transfinita`: multiplica a vida por quatro.
- `Herança dos Cadáveres`: cada morte aumenta de forma composta a vida futura.
- `Horizonte Recursivo`: duplica criaturas ao cruzar o meio do corredor.
- `Mitose Fractal`: mortes criam fragmentos que preservam parte da escala.
- `Liturgia do Nêmesis`: materializa uma unidade alimentada pela vida já perdida.
- `Praga Exponencial`: combina quantidade, crescimento por morte e risco inimigo.
- `Legião Infinita`: `APEX` de quantidade, economia e vida composta.
- `Deus-Cadáver`: `APEX` que gera Nêmesis frequentes e absorve a massa morta.
- `Colapso da Defesa`: `APEX` que reduz fortemente dano e cadência do Fantasma em troca de metade do enxame atual.
- `A Última Célula`: `APEX` que evolui toda a espécie quando chega aos últimos 10%.
- `Devorador de Horizontes`: `APEX` que sequestra portais/espelhos e gera o enxame já no fim do corredor.

## Critério de balanceamento

`tests/invasion_balance.gd` executa 24 seeds, metade com avaliador estratégico e metade com escolhas aleatórias. O alvo é garantir que ao menos uma rota estratégica rompa a referência, impedir vitória aleatória universal e manter a mediana entre 90 e 330 segundos.
