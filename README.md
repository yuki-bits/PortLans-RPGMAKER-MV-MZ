# PortLans RPGMAKER MV/MZ — versão 0.1 beta

Ferramenta para **gerar, a partir de uma cópia sua (legítima) de um jogo RPG Maker MV ou MZ, um port de uso pessoal**
para o seu **Anbernic / R36S** (Knulli + runtime pmjs), usando o **Android + Termux**.

> English (short): PortLans builds a personal-use port of an RPG Maker MV/MZ game you own (APK or folder) for
> Anbernic/R36S handhelds running Knulli + pmjs, from an Android phone via Termux. It injects diagnostic/performance
> plugins and learns from game logs. Ports are for your own device only — not for distribution or PortMaster submission.

## Sobre o projeto (feito por um hobista)

O PortLans é um **projeto hobista**, feito de leigo para leigo. Eu não sou programador profissional: montei isso
para aprender a portar jogos RPG Maker que eu comprei e tinha no Android, e queria rodá-los no meu Anbernic RG35XX 2024.
O script me ajudou a portar **4 jogos** e eu acho que ele pode ajudar muito mais gente, principalmente quem quer
**aprender como um port é feito**: o log mostra cada etapa e o código tem comentários para quem está começando.

O que ele **não** é:
- **Não é o jeito que o PortMaster distribui ports.** O PortMaster usa seus próprios pacotes e regras.
  Os ports gerados aqui são de uso pessoal e não devem ser enviados ao PortMaster.
- **Não é um produto nem tem garantia.** Alguns jogos funcionam bem, outros não. Muitas coisas ainda estão em teste.
- **Não tem ligação com os autores do pmjs, do PortMaster, do Knulli ou dos plugins que o PortLans reconhece.**

Os plugins que o PortLans injeta (`NM_Port*`) são os de diagnóstico e desempenho. Alguns jogos comprados já
trazem plugins próprios, que o PortLans preserva ou corrige quando dão erro. A ideia é melhorar o desempenho e
ajudar a achar o problema, sem mexer no conteúdo do jogo.

**Quer ajudar?** Opiniões, sugestões e melhorias são bem-vindas. Veja [CONTRIBUINDO.md](CONTRIBUINDO.md). Próximos passos e critérios para a versão 1.0: [ROADMAP.md](ROADMAP.md).

## ⚠️ Uso pessoal — leia isto

- O port gerado é **para o seu dispositivo, a partir da sua cópia original**. **Não é um pacote para distribuir.**
- **Não publique, não compartilhe e não envie** os ports gerados ao **PortMaster** ou a qualquer outro catálogo/repositório.
- O PortLans **não inclui jogos**, **não remove proteções** e **não descriptografa** arquivos. Se detectar assets
  criptografados, ele apenas avisa.
- Você é responsável por usar apenas jogos que possui e de acordo com as leis e licenças do seu país.

## O que ele faz

- Extrai **apenas jogos RPG Maker MV e MZ** de APKs (`assets/www`) ou usa a pasta do jogo (Windows/Linux/Android).
  APKs de outras engines são recusados com mensagem clara.
- Cria o port **automaticamente**: normaliza pastas, converte `.webp → .png`, corrige imagens com formato errado,
  ajusta `package.json`/`pmjs.config.json`/`System.json`, mapeia controles e gera o lançador `.sh`.
- **Desativa plugins incompatíveis** com o pmjs (wrappers de APK, gravadores de tela, pré-carregadores pesados etc.)
  sem tocar no resto do jogo.
- **Injeta plugins que ajudam a achar erros e a ganhar desempenho** (veja abaixo).
- **Aprende com os logs**: você coloca o `log.txt` do jogo numa pasta, roda um comando, e ele prepara a correção
  daquele jogo e lembra o que aprendeu para os próximos ports.
- Tudo é registrado em log — serve também para **aprender como um port é feito**.

### Plugins injetados

| Plugin | Função |
|---|---|
| `NM_PortGuardian` | Corretor em tempo real: evita tela preta/crash por erro de plugin, imagem ou áudio; isola métodos quebrados; reinicia o loop; escreve a “saúde” do jogo no log. |
| `NM_PortStretch` | Estica a tela do jogo até preencher o aparelho, mantendo a resolução original (sprites e cenário no lugar). Ligado por padrão; desligue com `--sem-esticar`. |
| `NM_PortCompat` | Polyfills pontuais para o pmjs (DOM, fonte, bitmap). Não altera plugins originais. |
| `NM_PortOptimizer` | Pula atualizações fora da tela e informa se ainda há margem de desempenho. |
| `NM_PortSafeBoost` | Coleta de lixo (PIXI/V8) na troca de mapa. |
| `NM_PortMemoryUI` / `NM_PortSceneMemory` | Relatórios de memória (dispensados em jogos leves). |
| `NM_PortFix` (`--diag`) | Logger leve de FPS/frame skip. |

O perfil do jogo (LEVE / MÉDIO / PESADO) é detectado sozinho; dá para forçar com `PORTLANS_PERFIL`.

### Tamanho da tela (novo na 0.2-beta)

- **Padrão:** o PortLans mantém a resolução original do jogo e instala o `NM_PortStretch`, que estica a imagem até a tela do aparelho. Pode haver leve distorção, sem barras pretas.
- **`--sem-esticar`:** volta ao modo anterior, que força 800x600 no `System.json`. Use se a versão padrão der problema no seu aparelho.
- **`--no-res`:** mantém a resolução original, sem mudar o `System.json`.

> O esticamento foi testado só numa simulação. Ainda não foi confirmado no Knulli, inclusive o toque na tela esticada. Se algo ficar fora do lugar, relate com o modelo do aparelho e o log.

## Instalação (do zero, para iniciantes)

Você só precisa de um **celular Android** e do **Termux** (um terminal para Android). O instalador cuida do resto.

1. **Instale o Termux** pelo **F-Droid** (f-droid.org) ou pela página de *releases* do projeto Termux no GitHub.
   A versão da Play Store é experimental e pode estar desatualizada.
2. Abra o Termux e baixe o PortLans (copie e cole, uma linha de cada vez):
   ```sh
   pkg install -y git
   git clone https://github.com/SEU-USUARIO/PortLans-RPGMAKER-MV-MZ
   cd PortLans-RPGMAKER-MV-MZ
   ```
3. Rode o instalador:
   ```sh
   bash instalar.sh
   ```
   Ele pede a permissão de armazenamento (toque em **Permitir**), instala o que falta e cria a pasta
   `PortLans` e os comandos `portar`, `correcao` e `portlans`.
4. Confira se está tudo certo a qualquer momento: `portlans --verificar`
5. Para atualizar no futuro: `cd PortLans-RPGMAKER-MV-MZ && git pull && bash instalar.sh`

Sem git? No site do repositório, toque em **Code → Download ZIP**, descompacte e rode `bash instalar.sh` dentro da pasta.
Mais detalhes e solução de problemas: [`docs/INSTALACAO-NO-TERMUX.md`](docs/INSTALACAO-NO-TERMUX.md).

### O que o instalador instala (dependências)

| Item | Para quê | Obrigatório |
|---|---|---|
| **Termux** | Terminal onde o PortLans roda | sim |
| **python** | O PortLans usa Python para ler APKs, mexer em arquivos e plugins | sim |
| **Pillow** (`python-pillow`) | Converter e corrigir imagens (`.webp` → `.png`) | sim |
| **libwebp** (`dwebp`) | Alternativa para converter `.webp` se o Pillow não tiver WebP | recomendado |
| **pngquant** | Só para a opção `--pngquant` (reduz PNGs pesados) | não |
| **Acesso ao armazenamento** | Ler os jogos e gravar os ports em `/storage/emulated/0/PortLans` | sim |

### No aparelho (Anbernic / R36S)

- **Knulli** instalado, com o **PortMaster** (pasta `ports` do sistema).
- O runtime **pmjs** (`pmjs_v1.squashfs`, aarch64), que o PortMaster usa para rodar jogos RPG Maker.
  O PortLans **não** o distribui: coloque-o em `PortMaster/libs/` do aparelho.
- Um jogo RPG Maker MV/MZ **seu**, com assets legíveis (sem criptografia).

## Como usar

```sh
bash portlans.sh --instalar-comandos     # uma vez; cria os comandos: portar, correcao, portlans
```

Na primeira execução é criada a pasta `/storage/emulated/0/PortLans/` com:

| Pasta | Para quê |
|---|---|
| `1 - Coloque seu APK aqui` | Entrada: APK ou pasta do jogo |
| `2 - Jogos portados` | Saída: pasta do jogo + `.sh` (copie para a pasta `ports` do aparelho) |
| `3 - Plugins injetados` | Cópia dos plugins injetados; subpasta para plugins extras seus |
| `4 - Log do codigo (Termux)` | Log de cada port feito |
| `5 - Correcao de jogo` | Coloque aqui o `log.txt` dos jogos que deram problema |
| `6 - Correcoes prontas` | Correção pronta **por jogo** (arquivos + relatório + passo a passo) |
| `_sistema` | Memória do PortLans (lista aprendida, mídia da intro) |

**Portar:** coloque o APK na pasta 1 e digite `portar`.
**Corrigir:** copie o `log.txt` do jogo (pasta do jogo no aparelho) para a pasta 5, digite `correcao`, abra
`6 - Correcoes prontas/<jogo>/COMO_APLICAR.txt` e copie a pasta `www` indicada para o aparelho.

Uso avançado: `portlans --help`. Algo não funciona? `portlans --verificar` diz o que falta.

## Status: 0.1 beta

- Testado em uma pequena coleção de jogos do próprio autor; **pode falhar em outros**. Não há garantia.
- O desempenho depende do jogo e do aparelho (carregamento/IO lento não é corrigido por plugin).
- Se algo falhar, abra uma issue com o log do PortLans (pasta 4) e o `log.txt` do jogo — **remova dados pessoais antes**.

## Como funciona

Veja [`docs/COMO-FUNCIONA.md`](docs/COMO-FUNCIONA.md) para o passo a passo das 8 etapas.

## Licença

[MIT](LICENSE) — vale para o código do PortLans. Os jogos e o runtime pmjs pertencem aos seus respectivos autores.
