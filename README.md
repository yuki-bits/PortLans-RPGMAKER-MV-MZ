# PortLans RPG Maker MV/MZ — versão 0.3-beta

> **Status:** Versão `0.3-beta` (em desenvolvimento ativo e testes reais em 1 GB de RAM)

Ferramenta e **wiki aberta** que, a partir de **uma cópia sua** de um jogo **RPG Maker MV ou MZ** (APK ou pasta), gera um **port nativo ARM64 de uso pessoal** para consoles **Anbernic RG35XX 2024 (H700) / R36S** rodando **Knulli / ArkOS + runtime `pmjs`**. Tudo é feito direto do **celular ou tablet Android**, usando o **Termux** (sem precisar de PC).

> **English (short):** PortLans builds a personal-use native ARM64 port of an RPG Maker MV/MZ game you own (APK or folder) for Anbernic/R36S handhelds running Knulli + `pmjs`, directly from an Android device via Termux. Ports are for your own device only.

---

## Antes de tudo: leia isto

- **Uso pessoal.** O port é para o seu aparelho, feito a partir da sua cópia original. **Não é pacote para distribuir.**
- **Não envie** os ports gerados ao PortMaster nem a outros catálogos ou repositórios.
- O PortLans **não inclui jogos**, **não inclui binários proprietários protegidos**, **não remove proteções** e **não descriptografa** arquivos. Se encontrar assets criptografados, apenas avisa.
- Use apenas jogos que você possui, respeitando as leis e licenças do seu país.
- É um projeto **hobista, didático e em beta**. Alguns jogos funcionam bem, outros exigem ajustes. Veja o [KNOWN_ISSUES.md](KNOWN_ISSUES.md).

---

## Para quem é este projeto (Projeto Wiki)

Foi feito por um hobista, **de leigo para leigo**. Além de automatizar toda a montagem do port no Termux, este repositório funciona como uma **wiki passo a passo** para você entender como cada ajuste funciona por baixo dos panos (normalização Linux, conversão de imagens/áudio, plugins de proteção e leitura de `log.txt`).

- **[Tutorial completo (passo a passo para iniciantes)](docs/TUTORIAL.md)**
- **[Como funciona a correção automática por log](docs/CORRECAO-AUTOMATICA.md)**

---

## O que ele faz

- **Lê APK ou pasta de jogo:** extrai `assets/www` de um APK RPG Maker MV/MZ ou copia uma pasta de jogo (Windows, Linux ou Android). APKs de outras engines são recusados com aviso claro.
- **Normaliza e limpa o pacote:** ajusta nomes de pastas/arquivos para minúsculo (padrão Linux), limpa sobras de Windows/Android (`*.exe`, `*.dll`, `cordova.js` antigo) e limpa comentários com `url()` no `gamefont.css` que travam o menu no `pmjs`.
- **Converte mídia para o portátil:** converte texturas `.webp` para `.png`, corrige PNGs falsos (cabeçalho errado) e converte áudios `.m4a` do Android para `.ogg` via `ffmpeg`.
- **Configura motor e controles:** gera `package.json`, `pmjs.config.json` (com `memoryReducer` e compressão ASTC/LZ4), ajusta `System.json` e mapeia os botões automaticamente (`game.gptk` + `LEIA_COMANDOS.txt`).
- **Desativa plugins incompatíveis e injeta proteção:** remove wrappers de APK mobile que quebram no Linux e injeta os plugins `NM_Port*` adequados ao peso do jogo (`LEVE`, `MEDIO` ou `PESADO`).
- **Aprende com os logs (`correcao`):** você coloca o `log.txt` de um jogo que travou na pasta 5, roda `correcao`, recebe o pacote corrigido na pasta 6 (`COMO_APLICAR.txt`) e o PortLans memoriza plugins problemáticos para os próximos ports.

### Plugins injetados (`NM_Port*`)

| Plugin | Função |
|---|---|
| `NM_PortGuardian` | Corretor em tempo real: evita tela preta por erro de plugin, imagem ou áudio, isola métodos quebrados e registra a saúde no log. |
| `NM_PortStretch` | Estica a imagem até preencher a tela do aparelho, mantendo a resolução original e o toque alinhado. Ligado por padrão. |
| `NM_PortCompat` | Polyfills pontuais de DOM, fonte e recorte de sprite para o `pmjs`, sem alterar os plugins originais do jogo. |
| `NM_PortOptimizer` | Pula atualizações visuais de sprites fora da câmera e informa no log se há margem de desempenho. |
| `NM_PortSafeBoost` | Ajusta o coletor de lixo WebGL/V8 na troca de mapa para segurar o consumo em 1 GB de RAM. |
| `NM_PortMemoryUI` / `NM_PortSceneMemory` | Relatórios periódicos de FPS, cenas e memória (dispensados automaticamente em jogos leves). |
| `NM_PortFix` (`--diag`) | Logger leve opcional de FPS e quadros pulados. |

### Tamanho da tela

- **Padrão (esticado):** mantém a resolução original do jogo e estica a imagem até preencher a tela do aparelho sem barras pretas.
- **`--sem-esticar`:** força `800×600` no `System.json` e no `package.json` sem esticar.
- **`--no-res`:** mantém a resolução original do jogo sem alterar o `System.json`.

---

## Instalação rápida

Você precisa de um **celular ou tablet Android** e do **Termux** (instale pelo **F-Droid** ou GitHub; a versão da Play Store está desatualizada). Depois:

```sh
pkg install -y git
git clone https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ
cd PortLans-RPGMAKER-MV-MZ
bash instalar.sh
```

---

## Como atualizar

**Jeito mais fácil (online):**

```sh
portlans --atualizar
```

Ele compara a sua versão com a do GitHub. Se houver uma nova, salva um backup da versão atual em `_sistema/backup/` e atualiza sem tocar nos seus ports nem nos seus logs.

**Jeito pelo repositório (quem instalou com `git clone`):**

```sh
cd PortLans-RPGMAKER-MV-MZ
git pull
bash instalar.sh
```

---

## Comandos principais

| Comando | Para quê |
|---|---|
| `portar` | Gera o port a partir do APK ou da pasta colocada na pasta 1. |
| `correcao` | Lê os logs da pasta 5 e prepara as correções prontas na pasta 6. |
| `portlans --verificar` | Confere se o Termux, Python, Pillow, FFmpeg e pastas estão prontos. |
| `portlans --atualizar` | Baixa a versão mais recente do GitHub e atualiza (faz backup antes). |
| `portlans --help` | Lista todas as opções avançadas (`--sem-esticar`, `--intro`, `--pngquant`, `--diag`). |

---

## Pastas no Android (em `/storage/emulated/0/PortLans/`)

| Pasta | Para quê |
|---|---|
| `1 - Coloque seu APK aqui` | Entrada: coloque aqui o APK ou a pasta do jogo RPG Maker MV/MZ. |
| `2 - Jogos portados` | Saída: pasta do port pronto + arquivo `.sh`. Copie ambos para `roms/ports/` do aparelho. |
| `3 - Plugins injetados` | Cópia dos plugins `NM_Port*.js` injetados (e subpasta para seus plugins extras). |
| `4 - Log do codigo (Termux)` | Log de cada port gerado no Termux. |
| `5 - Correcao de jogo` | Coloque aqui o `log.txt` dos jogos que travaram no console. |
| `6 - Correcoes prontas` | Uma pasta por jogo com os arquivos corrigidos, relatório e `COMO_APLICAR.txt`. |
| `_sistema` | Memória interna, lista aprendida de plugins, mídia de introdução e backups. |

---

## O que o PortLans **não** faz

- Não apaga nem altera a cópia original do seu jogo (trabalha sempre sobre uma cópia).
- Não inclui a runtime `pmjs_v1.squashfs` nem arquivos de jogos comerciais.
- Não descriptografa assets protegidos (`.rpgmvp`, `.rpgmvo`, etc.).
- Não garante 100% de compatibilidade em todos os jogos; casos complexos exigem ajuste manual.

---

## Documentação

- [Tutorial completo (passo a passo para iniciantes)](docs/TUTORIAL.md)
- [Como funciona a correção automática](docs/CORRECAO-AUTOMATICA.md)
- [Bugs conhecidos](KNOWN_ISSUES.md)
- [Compatibilidade: relatos de aparelhos e jogos](COMPATIBILIDADE.md)
- [Agradecimentos e ferramentas usadas](AGRADECIMENTOS.md)
- [Como ajudar](CONTRIBUINDO.md) e [Roadmap](ROADMAP.md)

## Licença

[MIT](LICENSE). Vale para o código e documentação do PortLans. Os jogos e a runtime `pmjs` pertencem aos seus respectivos autores.
