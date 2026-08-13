# Forca estatistica das cartas

Relatorio gerado por `tests/card_strength_analysis.gd`. Cada carta recebe seis comparacoes pareadas contra um controle com a mesma seed durante 180 segundos. A metrica de run usa a mediana da diferenca de logaritmo da pontuacao, sobrevivencia normalizada e chefes derrotados. O DPS e medido separadamente em tres contextos de build.

Estes numeros medem impacto marginal e nao provam causalidade absoluta. Cartas de combo, economia tardia e requisitos Heroicos precisam de mais amostras antes de nerfs definitivos.

## Maiores impactos na run

| # | Carta | Raridade | Indice | Delta log-score | Delta sobrevivencia | DPS | Vitorias pareadas |
|---:|---|---|---:|---:|---:|---:|---:|
| 1 | Pacto da Economia Infinita | heroic | 6.2795 | +5.9518 | +0.0s | x1.000 | 6/6 |
| 2 | Fundo de Guerra | legendary | 3.9765 | +3.5279 | +8.5s | x1.000 | 6/6 |
| 3 | Jackpot Sob Cerco | legendary | 3.2130 | +3.2130 | +8.5s | x3.000 | 6/6 |
| 4 | Seguro de Sequencia | rare | 2.1057 | +1.7779 | +8.5s | x1.000 | 6/6 |
| 5 | Protocolo do Apocalipse Cromatico | legendary | 1.7766 | +1.4448 | +8.5s | x5.391 | 6/6 |
| 6 | Protocolo Railgun | legendary | 1.7748 | +1.0929 | +8.5s | x2.203 | 4/6 |
| 7 | Dizimo dos Mil Portais | legendary | 1.7647 | +1.7277 | +8.5s | x1.208 | 5/6 |
| 8 | Singularidade de Cerco | legendary | 1.6058 | +0.9238 | +8.5s | x4.000 | 5/6 |
| 9 | Dividendo de Aniquilacao | legendary | 1.4910 | +1.1479 | +8.5s | x5.211 | 6/6 |
| 10 | Juros de Overkill | rare | 1.3596 | +1.0608 | +8.5s | x1.000 | 4/6 |
| 11 | Portal Corrompido | legendary | 1.3514 | +1.3000 | +4.6s | x1.085 | 5/6 |
| 12 | Singularidade de Execucao | legendary | 1.2129 | +0.7907 | +8.5s | x1.087 | 6/6 |
| 13 | Carga Supernova | legendary | 1.1892 | +0.8920 | +2.6s | x1.200 | 6/6 |
| 14 | Ogiva de Bolso | common | 1.0493 | +1.0465 | +0.0s | x1.149 | 5/6 |
| 15 | Amplificador de Placar | common | 0.9762 | +0.6857 | +1.9s | x1.000 | 5/6 |

## Maiores multiplicadores ofensivos

| # | Carta | Raridade | DPS | Indice de run |
|---:|---|---|---:|---:|
| 1 | Paradoxo do Acelerador | legendary | x21.000 | 0.7997 |
| 2 | Protocolo do Apocalipse Cromatico | legendary | x5.391 | 1.7766 |
| 3 | Dividendo de Aniquilacao | legendary | x5.211 | 1.4910 |
| 4 | Cronoforja Balistica | legendary | x4.884 | 0.7829 |
| 5 | Singularidade de Cerco | legendary | x4.000 | 1.6058 |
| 6 | Fundicao de Projeteis | legendary | x3.456 | 0.4517 |
| 7 | Jackpot Sob Cerco | legendary | x3.000 | 3.2130 |
| 8 | Cerco dos Mil Portais | heroic | x2.521 | 0.0172 |
| 9 | Matriz de Tempestade Absoluta | heroic | x2.441 | 0.9197 |
| 10 | Retorno Impossivel | heroic | x2.267 | 0.4527 |
| 11 | Protocolo Railgun | legendary | x2.203 | 1.7748 |
| 12 | Reator de Corrente | legendary | x1.992 | 0.3639 |
| 13 | Corredor Especular | heroic | x1.850 | 0.5075 |
| 14 | Camara Duplicadora | rare | x1.640 | 0.8510 |
| 15 | Duplicacao Quantica | legendary | x1.560 | 0.1894 |

## Reproduzir

```powershell
A:\Tools\Godot\godot.cmd --headless --path A:\Projetos\roguelite-upgrades-run --script res://tests/card_strength_analysis.gd
```
