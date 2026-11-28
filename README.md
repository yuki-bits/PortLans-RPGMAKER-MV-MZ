# PortLans RPG Maker MV/MZ — versão 0.3-beta

Ferramenta que, a partir de **uma cópia sua** de um jogo RPG Maker MV ou MZ, gera um **port de uso pessoal** para
consoles Anbernic / R36S com **Knulli + runtime pmjs**. Tudo é feito direto do **celular Android**, usando o **Termux**.

> English (short): PortLans builds a personal-use port of an RPG Maker MV/MZ game you own (APK or folder) for
> Anbernic/R36S handhelds running Knulli + pmjs, from an Android phone via Termux. Ports are for your own device only.

---

## Antes de tudo: leia isto

- **Uso pessoal.** O port é para o seu aparelho, feito a partir da sua cópia original. **Não é pacote para distribuir.**
- **Não envie** os ports gerados ao PortMaster nem a outros catálogos ou repositórios.
- O PortLans **não inclui jogos**, **não remove proteções** e **não descriptografa** arquivos. Se encontrar arquivos
  criptografados, só avisa.
- Use apenas jogos que você possui, respeitando as leis e licenças do seu país.
- É um projeto **hobista e em beta**. Alguns jogos funcionam bem, outros não. Veja o [KNOWN_ISSUES.md](KNOWN_ISSUES.md).

---

## Para quem é este projeto

Foi feito por um hobista, de leigo para leigo. Se você nunca programou, tudo bem: o log mostra cada etapa, e os
comandos são curtos. Para começar, siga o **[Tutorial completo](docs/TUTORIAL.md)**.

---

## O que ele faz

- Lê um **APK** de jogo RPG Maker MV/MZ (pasta `assets/www`) ou uma **pasta de jogo** (Windows, Linux ou Android).
  APKs de outras engines são recusados, com mensagem clara.
- Monta o port sozinho: organiza pastas, converte `.webp` para `.png`, corrige imagens com formato errado, ajusta
  `package.json`, `pmjs.config.json` e `System.json`, mapeia os controles e cria o lançador `.sh` do Knulli.
- **Desativa plugins incompatíveis** com o pmjs (por exemplo, wrappers de APK e gravadores de tela), sem mexer no resto.
- **Injeta plugins de diagnóstico e desempenho** (`NM_Port*`, veja a tabela abaixo).
- **Converte áudio** `.m4a` (formato do Android) para `.ogg`, quando o `ffmpeg` está instalado.
- **Limpa o `gamefont.css`** removendo comentários com `url()` que travam o menu no pmjs.
- **Aprende com os logs**: você coloca o `log.txt` de um jogo que travou na pasta de correção e roda `correcao`.
  Explicação completa em [docs/CORRECAO-AUTOMATICA.md](docs/CORRECAO-AUTOMATICA.md).

### Plugins injetados

| Plugin | Função |
|---|---|
| `NM_PortGuardian` | Corretor em tempo real: evita tela preta por erro de plugin, imagem ou áudio, isola métodos quebrados, reinicia o loop e escreve a saúde do jogo no log. |
| `NM_PortStretch` | Estica a imagem até preencher a tela do aparelho, mantendo a resolução original. Ligado por padrão. |
| `NM_PortCompat` | Pequenos ajustes (polyfills) para o pmjs. Não altera os plugins originais do jogo. |
| `NM_PortOptimizer` | Pula atualizações fora da tela e informa se ainda há margem de desempenho. |
| `NM_PortSafeBoost` | Coleta de lixo de memória na troca de mapa. |
| `NM_PortMemoryUI` / `NM_PortSceneMemory` | Relatórios de memória (dispensados em jogos leves). |
| `NM_PortFix` (`--diag`) | Registro leve de FPS e quadros perdidos. |

O perfil do jogo (LEVE, MÉDIO ou PESADO) é detectado sozinho. Para forçar um perfil, use a variável `PORTLANS_PERFIL`.

### Tamanho da tela

- **Padrão:** mantém a resolução original do jogo e estica a imagem até a tela do aparelho. Pode haver leve distorção,
  sem barras pretas.
- **`--sem-esticar`:** força 800x600 no `System.json`. Use se o modo padrão der problema no seu aparelho.
- **`--no-res`:** mantém a resolução original, sem mudar o `System.json`.

> O esticamento ainda não foi confirmado no Knulli, inclusive o toque na tela esticada. Se algo ficar fora do lugar,
> relate com o modelo do aparelho e o log.

---

## Instalação rápida

Você precisa de um **celular Android** e do **Termux** (instale pelo **F-Droid**; a versão da Play Store está
desatualizada). Depois:

```sh
pkg install -y git
git clone https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ
cd PortLans-RPGMAKER-MV-MZ
bash instalar.sh
```

O passo a passo completo, com explicações de cada tela, está em **[docs/TUTORIAL.md](docs/TUTORIAL.md)**.

---

## Como atualizar

**Jeito mais fácil (online):**

```sh
portlans --atualizar
```

Ele compara a sua versão com a do GitHub. Se houver uma nova, pergunta se você quer atualizar, guarda um backup
da versão atual e troca. Seus ports e seus logs **não são tocados**.

**Jeito pelo repositório (quem instalou com `git clone`):**

```sh
cd PortLans-RPGMAKER-MV-MZ
git pull
bash instalar.sh
```

Veja os detalhes e como voltar para a versão anterior em [docs/TUTORIAL.md](docs/TUTORIAL.md).

---

## Comandos principais

| Comando | Para quê |
|---|---|
| `portar` | Gera o port a partir do APK ou da pasta que você colocou na pasta 1. |
| `correcao` | Lê os logs da pasta 5 e prepara as correções na pasta 6. |
| `portlans --verificar` | Diz o que está faltando no seu ambiente. |
| `portlans --atualizar` | Baixa a versão mais recente do GitHub e troca a que o Termux usa (faz backup antes). |
| `portlans --help` | Lista todas as opções avançadas. |

---

## Pastas do PortLans (em `/storage/emulated/0/PortLans/`)

| Pasta | Para quê |
|---|---|
| `1 - Coloque seu APK aqui` | Entrada: APK ou pasta do jogo. |
| `2 - Jogos portados` | Saída: pasta do port + arquivo `.sh`. Copie para o aparelho. |
| `3 - Plugins injetados` | Cópia dos plugins injetados. Você pode colocar plugins extras em uma subpasta. |
| `4 - Log do codigo (Termux)` | Log de cada port feito. |
| `5 - Correcao de jogo` | Coloque aqui o `log.txt` dos jogos que travaram. |
| `6 - Correcoes prontas` | Uma pasta por jogo, com a correção, um relatório e o passo a passo (`COMO_APLICAR.txt`). |
| `_sistema` | Memória do PortLans (lista aprendida, mídia da introdução). |

---

## O que o PortLans **não** faz

- Não tira o jogo da pasta original. Ele trabalha sobre uma **cópia** do port.
- Não corrige jogo sem os dados dele. A correção offline depende dos arquivos do port estarem presentes.
- Não resolve problema de carregamento lento do cartão ou da memória do aparelho.
- Não garante que todo jogo funcione. Sempre há casos que precisam de ajuste manual.

---

## Documentação

- [Tutorial completo (passo a passo para iniciantes)](docs/TUTORIAL.md)
- [Como funciona a correção automática](docs/CORRECAO-AUTOMATICA.md)
- [Bugs conhecidos](KNOWN_ISSUES.md)
- [Compatibilidade: relatos de aparelhos e jogos](COMPATIBILIDADE.md)
- [Agradecimentos e ferramentas usadas](AGRADECIMENTOS.md)
- [Como ajudar](CONTRIBUINDO.md) e [Roadmap](ROADMAP.md)

## Status: 0.3-beta

- Testado em uma pequena coleção de jogos do autor; **pode falhar em outros**. Não há garantia.
- O desempenho depende do jogo e do aparelho.
- Se algo falhar, abra uma issue usando o modelo de **bug**, com o log do PortLans (pasta 4) e o `log.txt` do jogo.
  **Remova dados pessoais antes de enviar.**

## Licença

[MIT](LICENSE). Vale para o código do PortLans. Os jogos e o runtime pmjs pertencem aos seus respectivos autores.
