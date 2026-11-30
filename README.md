# PortLans RPG Maker MV/MZ — versão 0.4-beta

> **Status:** Versão `0.4-beta` (em desenvolvimento ativo e testes reais em 1 GB de RAM)

Ferramenta e **wiki aberta** que, a partir de **uma cópia sua** de um jogo **RPG Maker MV ou MZ** (APK ou pasta), gera um **port nativo ARM64 de uso pessoal** para consoles **Anbernic RG35XX 2024 (H700) / R36S** rodando **Knulli / ArkOS + runtime `pmjs`**. Tudo é feito direto do **celular ou tablet Android**, usando o **Termux** (sem precisar de PC).

> **English (short):** PortLans builds a personal-use native ARM64 port of an RPG Maker MV/MZ game you own (APK or folder) for Anbernic/R36S handhelds running Knulli + `pmjs`, directly from an Android device via Termux. Ports are for your own device only.

---

## Antes de tudo: leia isto

- **Uso pessoal.** O port é para o seu aparelho, feito a partir da sua cópia original. **Não é pacote para distribuir.**
- **Não envie** os ports gerados ao PortMaster nem a outros catálogos ou repositórios.
- O PortLans **não inclui jogos**, **não inclui binários proprietários protegidos**, **não remove proteções** e **não descriptografa** arquivos. Se encontrar assets criptografados, apenas avisa.
- Use apenas jogos que você possui, respeitando as leis e licenças do seu país.
- É um projeto **hobista, didático e em beta**. Alguns jogos funcionam bem, outros exigem ajustes. Veja o [KNOWN_ISSUES.md](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/KNOWN_ISSUES.md).

---

## Comece em 5 minutos

> Android + Termux + uma cópia sua de um jogo RPG Maker MV/MZ.

```sh
pkg install -y git
git clone https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ
cd PortLans-RPGMAKER-MV-MZ
bash instalar.sh
portlans --verificar
```

1. Autorize o acesso ao armazenamento com `termux-setup-storage`, se solicitado.
2. Coloque o APK ou a pasta do jogo em `1 - Coloque seu APK aqui`.
3. Execute `portar`.
4. Copie a pasta gerada e o arquivo `.sh` para `roms/ports/` no console.

### Fluxo do RPG Maker

```text
APK ou pasta MV/MZ
       |
       v
Identificação e extração
       |
       v
Normalização e conversão de mídia
       |
       v
Configuração pmjs e controles
       |
       v
Plugins NM_Port* conforme perfil
       |
       v
Pasta do port + launcher .sh
```

## Para quem é este projeto

## A wiki deste projeto

Foi feito por um hobista, **de leigo para leigo**. Além de automatizar toda a montagem do port no Termux, este repositório funciona como uma **wiki passo a passo** para você entender como cada ajuste funciona por baixo dos panos (normalização Linux, conversão de imagens/áudio, plugins de proteção e leitura de `log.txt`).

- **[Aula completa — pastas, plugins, tilemap e dicionário técnico](https://yuki-bits.github.io/PortLans-RPGMAKER-MV-MZ/aula/)** (também em [Markdown](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/docs/AULA.md))
- **[Tutorial completo (passo a passo para iniciantes)](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/docs/TUTORIAL.md)**
- **[Como funciona a correção automática por log](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/docs/CORRECAO-AUTOMATICA.md)**

---

## O que ele faz

- **Lê APK ou pasta de jogo:** extrai `assets/www` de um APK RPG Maker MV/MZ ou copia uma pasta de jogo (Windows, Linux ou Android). APKs de outras engines são recusados com aviso claro.
- **Normaliza e limpa o pacote:** ajusta nomes de pastas/arquivos para minúsculo (padrão Linux), limpa sobras de Windows/Android (`*.exe`, `*.dll`, `cordova.js` antigo) e limpa comentários com `url()` no `gamefont.css` que travam o menu no `pmjs`.
- **Converte mídia para o portátil:** converte texturas `.webp` para `.png`, corrige PNGs falsos (cabeçalho errado) e converte áudios `.m4a` do Android para `.ogg` via `ffmpeg`.
- **Configura motor e controles:** gera `package.json`, `pmjs.config.json` (com `memoryReducer` e compressão ASTC/LZ4), ajusta `System.json` e mapeia os botões automaticamente (`game.gptk` + `LEIA_COMANDOS.txt`).
- **Usa o modo nativo nos jogos MZ (padrão):** em vez de esticar a imagem, o jogo é ajustado para **640×480 de verdade**, que é o tamanho da tela do aparelho. Isso evita o piso piscante, deixa o mapa com mais espaço visível e enquadra as CG. Em jogos MV esse modo não se aplica.
- **Desativa plugins incompatíveis e injeta proteção:** remove wrappers de APK mobile que quebram no Linux e injeta os plugins `NM_Port*` adequados ao peso do jogo (`LEVE`, `MEDIO` ou `PESADO`).
- **Aprende com os logs (`correcao`):** você coloca o `log.txt` de um jogo que travou na pasta 5, roda `correcao`, recebe o pacote corrigido na pasta 6 (`COMO_APLICAR.txt`) e o PortLans memoriza plugins problemáticos para os próximos ports.

### Plugins injetados (`NM_Port*`)

| Plugin | Função |
|---|---|
| `NM_PortGuardian` | Corretor em tempo real: evita tela preta por erro de plugin, imagem ou áudio, isola métodos quebrados e registra a saúde no log. |
| `NM_PortStretch` | Ajusta a imagem à tela. Em **MZ** trava 640×480 nativo (piso firme e CG enquadrada); em **MV** estica a resolução original mantendo o toque alinhado. |
| `NM_PortCompat` | Polyfills pontuais de DOM, fonte e recorte de sprite para o `pmjs`, sem alterar os plugins originais do jogo. |
| `NM_PortOptimizer` | Pula atualizações visuais de sprites fora da câmera e informa no log se há margem de desempenho. |
| `NM_PortSafeBoost` | Ajusta o coletor de lixo WebGL/V8 na troca de mapa para segurar o consumo em 1 GB de RAM. |
| `NM_PortMemoryUI` / `NM_PortSceneMemory` | Relatórios periódicos de FPS, cenas e memória (dispensados automaticamente em jogos leves). |
| `NM_PortFix` (`--diag`) | Logger leve opcional de FPS e quadros pulados. |

### Tamanho da tela

Pense na tela do aparelho como uma grade de 640×480 pontinhos. O ideal é que cada ponto do jogo caia **exatamente** em um ponto dessa grade. Se o jogo pede outra resolução e a imagem é esticada, um ponto do mapa pode cair “entre” dois pontos da tela — é daí que vêm as linhas escuras que piscam quando você anda.

- **Padrão em jogos MZ (recomendado):** o PortLans ajusta o jogo para **640×480 de verdade**. O piso fica firme, você vê mais mapa e as imagens grandes (CG) ficam enquadradas. É o modo `--mz-native`, que já vem ligado.
- **`--sem-mz-native`:** desliga esse modo e volta ao esticamento antigo. Use só se um jogo MZ específico ficar melhor assim.
- **Padrão em jogos MV:** mantém a resolução original e estica a imagem até preencher a tela, sem barras pretas.
- **`--sem-esticar`:** força `800×600` no `System.json` e no `package.json`, sem esticar.
- **`--no-res`:** mantém a resolução original do jogo sem alterar o `System.json`.

Ajustes finos só para MZ: `--tile=30` controla o tamanho do “quadradinho” do cenário e `--cg-shift=-40` desloca a CG para a esquerda. Na dúvida, deixe os valores padrão.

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

**Fixar uma versão do atualizador (opcional):**

Por padrão, o instalador consulta a branch móvel `main`. Para usar uma referência específica, informe `PORTLANS_REF` com uma tag que aponte para a versão desejada ou o SHA completo de um commit:

```sh
# Use o nome de uma tag criada para a versão desejada
PORTLANS_REF=<tag-publicada> bash instalar.sh

# Exemplo fixando exatamente o commit integrado do atualizador
PORTLANS_REF=e85f16a7cdfb555b7a860f3bad2c8928a8fa521d bash instalar.sh
```

A tag `v0.4-beta` aponta para a versão atual do atualizador. As tags antigas (`v0.3-beta` e anteriores) apontam para versões sem alguns ajustes; não as use para instalar o atualizador protegido. A referência fixa a origem dos arquivos baixados, mas não substitui a confirmação quando os hashes diferem do registro local. `PORTLANS_FORCE_UPDATE=1` pula a confirmação, mas **não** permite trocar um instalador protegido por uma versão sem essa proteção contra downgrade.

## Comandos principais

| Comando | Para quê |
|---|---|
| `portar` | Gera o port a partir do APK ou da pasta colocada na pasta 1. |
| `correcao` | Lê os logs da pasta 5 e prepara as correções prontas na pasta 6. |
| `portlans --verificar` | Confere se o Termux, Python, Pillow, FFmpeg e pastas estão prontos. |
| `portlans --atualizar` | Baixa a versão mais recente do GitHub e atualiza (faz backup antes). |
| `portlans --help` | Lista as opções avançadas (`--sem-mz-native`, `--tile=`, `--cg-shift=`, `--sem-esticar`, `--intro`, `--pngquant`, `--diag`). |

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

## Diagnóstico: o jogo travou?

1. Copie o `log.txt` da pasta do port no console.
2. Coloque-o em `5 - Correcao de jogo`.
3. Execute `correcao`.
4. Leia `6 - Correcoes prontas/<projeto>/COMO_APLICAR.txt`.

A correção automática do RPG Maker pode preparar arquivos corrigidos do port e aprender padrões de plugins problemáticos. Ela não altera o APK nem a cópia original, não envia arquivos ao console e não garante corrigir erros desconhecidos. Mantenha a pasta-fonte em `2 - Jogos portados`.

Ao pedir ajuda, informe modelo do console, firmware e versão, versão do PortLans, engine MV/MZ, sintoma e log. Remova dados pessoais antes de publicar.

## Compatibilidade: expectativas

| Cenário | Situação | Observação |
|---|---|---|
| MV com assets leves | Testado em casos do projeto | Não significa compatibilidade universal. |
| MZ | Testado em casos do projeto | Plugins e recursos específicos podem exigir ajustes. |
| Muitos plugins ou plugins mobile | Pode exigir ajustes | Wrappers de toque/APK podem ser incompatíveis com pmjs. |
| Vídeos e mídia muito pesados | Não garantido | 1 GB de RAM pode ser insuficiente. |
| APK com assets criptografados | Não suportado | O PortLans não descriptografa nem remove proteção. |
| Jogos sem teste registrado | Não testado | Relate o resultado com log e configuração. |

## Por que PMJS aqui e NW.js no TyranoScript?

O PortLans RPG Maker foi construído para a runtime `pmjs`, usada neste projeto para executar jogos MV/MZ e suas configurações específicas. Já os jogos TyranoScript dependem de APIs de navegador. Nos testes desse projeto, o `pmjs` não ofereceu compatibilidade suficiente, por isso o TyranoScript usa NW.js ARM64. As runtimes não são intercambiáveis.

## PortLans e PortMaster

| Ferramenta | Função |
|---|---|
| PortLans | Prepara localmente um port pessoal a partir da sua cópia do jogo. |
| PortMaster | Ecossistema usado pelo console para instalar e executar ports compatíveis. |
| Resultado do PortLans | Port para uso no seu próprio aparelho, não para redistribuição. |

## Simulação e pré-verificação

Use `portlans --verificar` antes de portar. **Ainda não existe `--dry-run` implementado**; não use essa opção esperando uma simulação. Faça testes com uma cópia do jogo e mantenha o original intacto.

## Documentação

- [Histórico de versões](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/CHANGELOG.md)
- [Política de segurança e modelo de confiança](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/SECURITY.md)
- [Testes automatizados](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/tests/test_installer.sh) (também executados no GitHub Actions)

- [Tutorial completo (passo a passo para iniciantes)](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/docs/TUTORIAL.md)
- [Como funciona a correção automática](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/docs/CORRECAO-AUTOMATICA.md)
- [Bugs conhecidos](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/KNOWN_ISSUES.md)
- [Compatibilidade: relatos de aparelhos e jogos](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/COMPATIBILIDADE.md)
- [Agradecimentos e ferramentas usadas](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/AGRADECIMENTOS.md)
- [Como ajudar](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/CONTRIBUINDO.md) e [Roadmap](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/ROADMAP.md)

## Licença

[MIT](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/blob/main/LICENSE). Vale para o código e documentação do PortLans. Os jogos e a runtime `pmjs` pertencem aos seus respectivos autores.
