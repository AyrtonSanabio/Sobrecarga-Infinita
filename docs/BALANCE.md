# Evidências de balanceamento

Validação executada em 2026-08-11 com Godot 4.6.3. As simulações selecionam cartas por uma política determinística que reconhece retorno, portais, espelhos, circuitos, economia, risco, recompensas apocalípticas e Heroicas. A lógica avança em passos de 0,05 segundo sem depender da renderização.

## Run de fumaça

- Duração: 174,85 s.
- Pontuação: 6.580.827.
- Nível de ameaça: 9.
- Abates: 430.
- Cartas: 18.
- Maior sequência: 246.
- Primeira carta por pontuação: 9,90 s.
- A seed não manteve `x64` por dois drafts tardios consecutivos; o intervalo especial de 18 s não entrou na média.
- Pico de inimigos simultâneos: 40, abaixo do teto físico de 180.

## Lote ofensivo

Foram simuladas 24 seeds com prioridade para upgrades ofensivos e mecânicos.

- Menor duração: 119,35 s.
- Mediana: 352,80 s (5min53s).
- Maior duração: 600 s.
- Quatro runs alcançaram 10 minutos, o limite aceito pelo teste.
- Média de cartas: 26,33.
- Pontuação mediana: 1.433.028.176.
- A maior pontuação permaneceu finita e ultrapassou `1e100`; acima dos sufixos conhecidos, o HUD usa notação científica.

## Build de pontuação

Foram simuladas 64 seeds priorizando poder e economia. A melhor run ultrapassou `1e100` pontos em 600 s e permaneceu finita; a interface usa sufixos enquanto são legíveis e depois muda para notação científica.

## Cobertura

Os resultados incluem 54 cartas, seis recompensas apocalípticas, cinco Heroicas únicas e suas evoluções, dez arquétipos, Fusão, Sobrecarga, Banco, Jackpot, três poderes globais, retorno, até 24 portais e 12 espelhos persistentes, circuito elétrico, economia, sequência protegida, risco acumulável e dificuldade reativa ao poder da build. Ainda são necessários testes de campo com escolhas humanas para calibrar clareza e preferência, não integridade da simulação.
