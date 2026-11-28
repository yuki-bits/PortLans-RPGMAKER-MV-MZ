# Agradecimentos e ferramentas usadas

O PortLans só existe porque outros projetos fizeram trabalho antes. Obrigado a todos.

## Projetos principais

- **pmjs** — runtime nativo que roda jogos RPG Maker MV/MZ no Knulli, sem navegador. Base de tudo o que este
  projeto faz no aparelho. Repositório: PortsMaster/pmjs no GitHub.
- **PortMaster** — catálogo e sistema de instalação de ports para handhelds. Organiza como os ports são
  colocados e lançados no Knulli.
- **Knulli** — sistema operacional para handhelds Anbernic e outros, onde os ports rodam.

## Engines e bibliotecas do jogo

- **RPG Maker MV e MZ** (Kadokawa / Gotcha Gotcha Games) — as engines dos jogos que o PortLans porta.
- **PixiJS** — renderização 2D usada pelo RPG Maker (versões 4.5.4 e 5.3.12, conforme o runtime).
- **Effekseer** — efeitos visuais. Licença registrada em AVISOS_DE_TERCEIROS.md.

## Ferramentas usadas pelo PortLans

- **Termux** — terminal Android onde o PortLans roda.
- **Python 3** — linguagem do motor do PortLans.
- **Pillow** — tratamento de imagens (conversão de `.webp` para `.png`).
- **FFmpeg** — conversão de áudio `.m4a` para `.ogg`.
- **Git** — baixar e atualizar o projeto.
- **pngquant** — opção para reduzir o tamanho de PNGs (opcional).
- **libwebp (dwebp)** — alternativa de conversão de `.webp` (opcional).
- **LZ4** — compressão de blocos usada pelo runtime (licença em AVISOS_DE_TERCEIROS.md).
- **ASTC Encoder** — codificação de texturas usada pelo runtime (licença em AVISOS_DE_TERCEIROS.md).

## Comunidade

Obrigado às pessoas que testaram os ports, enviaram logs e relataram problemas. Cada relato em
COMPATIBILIDADE.md e cada log enviado ajudam a melhorar o PortLans.

Para detalhes de licenças de terceiros, veja **AVISOS_DE_TERCEIROS.md** no repositório do pmjs e no do PortLans.
