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
git clone [https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ)
cd PortLans-RPGMAKER-MV-MZ
bash instalar.sh
