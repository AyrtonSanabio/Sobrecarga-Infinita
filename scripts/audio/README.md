# Modulo de audio

Este diretorio concentra todo o audio inicial do jogo.

## Arquivos

- `audio_director.gd`: recebe eventos da simulacao, escolhe camadas, controla pools, cooldowns, musica adaptativa, alerta de perigo e vozes.
- `procedural_audio_factory.gd`: gera SFX e as cinco camadas musicais uma vez durante a inicializacao.
- `../sound_manager.gd`: shim de compatibilidade para testes e referencias antigas. Nao contem logica de audio.
- `../../assets/audio/voice/*.wav`: chamadas de voz substituiveis sem alterar codigo de combate.

## Eventos consumidos

`shot`, `kill`, `shield_break`, `armor_break`, `execution`, `combo_tier`, `draft`, `card`, `card_evolution`, `heroic_evolution`, `overdrive`, `chain_reaction`, `jackpot_ready`, `fusion`, `stage_break`, `incubate`, `massacre`, `portal_open`, `portal_volley`, `mirror_open`, `mirror_volley`, `mirror_break`, `electric_circuit`, `auto_upgrade`, `sequence_guard`, `emergency_shot`, `rank_up`, `record_broken`, `boss_convergence`, `boss_spawn`, `boss_segment_break`, `boss_phase`, `boss_defeated` e `boss_reward`.

O modelo apenas publica dados. Nenhum script de combate cria players, sintetiza ondas ou conhece volumes. Para trocar os sons temporarios, altere a biblioteca na fabrica ou substitua as chamadas WAV mantendo os mesmos nomes.
