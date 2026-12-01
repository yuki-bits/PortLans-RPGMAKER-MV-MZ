# Runtimes alternativas ao pmjs — ideia em avaliação

> **Status: PRECISA DE TESTE.** Nada aqui foi medido no aparelho ainda. Isto é um
> registro de caminhos possíveis, não uma promessa de desempenho e não uma
> substituição do PortLans v0.4-beta.

## Por que isso existe

O PortLans gera ports que rodam com **pmjs**. Boa parte do histórico de correções
foi causada por limitações específicas desse runtime (recursos de render
recusados, DOM mínimo, scripts dinâmicos ignorados, escala fracionária da tela).
Existem outras runtimes nativas para RPG Maker MV/MZ que podem evitar algumas
dessas gambiarras — ou não. Só um teste no aparelho decide.

## Comparação (informação dos repositórios oficiais, 01/12/2026)

| Runtime | Motor JS | Possível ganho | Por que ainda não é "vitória" |
|---|---|---|---|
| **PocketMZ β** | Node 24 + extensão nativa `pmzrt` (V8/JIT) | ~150–280 MB menos RAM, startup mais rápido, funciona com driver Mali/PowerVR **fechado** (Knulli/ArkOS/muOS), 30 fps por padrão, mouse virtual, otimizações gerais (pulo de `ToneFilter`, janela/picture vazia, downsample de imagens, áudio streaming) e backup automático de saves | Projeto de nov/2026, código 100% AI-written, o próprio autor avisa de travamentos/reboot/save corrompido; é um launcher (jogos em `roms/rpgmaker/`), não um port por jogo; ajustado para RK3566/1 GB |
| **quixjs 0.7.0** | JavaScriptCore (JIT) | Melhor pipeline de frame: canvas WebGL direto da GPU, `present_ahead`, `pixel_perfect`, 30 fps de desenho com 60 updates, hooks no TOML (sem editar arquivos do jogo) e ferramentas de medição (`--fps`, `--profile`) | Sem mouse/toque; PixiJS v4 é a referência testada; MZ tem port de exemplo, mas não é a referência principal |
| **pmjs** (o atual) | Node.js (V8/JIT) | Referência oficial de compatibilidade MV 1.6.2/Pixi 4.5.4 e MZ 1.10/Pixi 5.3.12 — tende a rodar jogos MZ mais "naturalmente" | É a origem das incompatibilidades que o PortLans contorna com plugins e patches |
| **Outsider** | QuickJS-NG (**sem JIT**) | Compatibilidade visual muito boa em MZ (6 jogos comparados com o player original: 0–4% de pixels diferentes), binário pequeno, SDL3 GPU | Só MZ; exige Vulkan (difícil em GPU Mali de handheld barato); sem JIT é exatamente o que pesa em jogos com muito JS por quadro |
| **NW.js (launcher Linux)** | V8/Chromium | Máxima compatibilidade, FPS bem acima de Wine | Pesado; em sistemas com driver fechado o NW.js nem inicia |
| Taurin / RPG Reactor / rpg-maker-clone | Rust / PixiJS 8 / quickjs-ng | Ideias interessantes | MV-only ou em estágio inicial / não é substituto direto dos arquivos do jogo |

## O que os números dizem (e o que não dizem)

- **JS puro:** pmjs e quixjs usam JIT (V8 e JavaScriptCore). Não há evidência de
  que um execute o JavaScript do jogo mais rápido que o outro. O Outsider, sem
  JIT, provavelmente perde em jogos com muito script por frame.
- **Caminho até a tela:** é aqui que o quixjs e o PocketMZ podem ganhar — menos
  cópias de buffer, menos camada de compatibilidade, escala inteira.
- **Não existe benchmark direto** entre nenhum par dessas runtimes. A tabela
  acima é leitura de documentação, não medição no handheld.

## Como testar sem quebrar o que já funciona

1. Usar **cópia** do jogo e **backup do save** — nunca o port já aprovado.
2. Um jogo por vez, começando pelo mais pesado e por um MZ com tela 640×480.
3. Comparar, na mesma cena: FPS/bateria, travamentos, áudio, imagem e toque.
4. Só trocar o runtime padrão se houver ganho claro e confirmação visual.
5. Nada de enviar ports ao PortMaster: uso pessoal, a partir da própria cópia.

## Links

- pmjs — https://github.com/bbbreaddd/pmjs
- quixjs — https://github.com/lowlevel-1989/quixjs
- PocketMZ — https://github.com/LGHstormape-crypto/PocketMZ
- Outsider — https://github.com/General-Arcade/outsider
- NW.js launcher — https://github.com/bakustarver/rpgmakermlinux-cicpoffs
