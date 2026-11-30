# Tutorial completo — PortLans 0.4-beta

Este tutorial é para quem nunca programou. Siga na ordem. Cada passo diz **o que fazer**, **o que você deve ver**
e **o que não fazer**.

> **Baixe sempre a versão mais recente:** [Release mais nova](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/releases/latest).
> As releases antigas (`v0.3-beta`, `0.3.1`, `0.3.2` e anteriores) ficam no histórico só como registro. Não baixe delas:
> não têm o modo MZ nativo, a blocklist nem a proteção contra downgrade da versão atual.
> Se você chegou aqui por um link antigo, ignore a versão antiga e use o link acima.

---

## Parte 1 — Preparar o celular

1. **Instale o Termux pelo F-Droid** (f-droid.org). A versão da Play Store é antiga e pode dar erro.
2. Abra o Termux e rode:
   ```sh
   pkg update -y && pkg upgrade -y
   pkg install -y git python ffmpeg
   ```
   - `git`: baixa e atualiza o PortLans.
   - `python`: o motor do PortLans é escrito em Python.
   - `ffmpeg`: converte áudio `.m4a` (do Android) para `.ogg` (do pmjs). Sem ele, o PortLans avisa e pula essa etapa.
3. Dê permissão de armazenamento ao Termux:
   ```sh
   termux-setup-storage
   ```
   Toque em **Permitir**. Sem isso, o PortLans não enxerga seus jogos nem grava os ports.

---

## Parte 2 — Baixar e instalar o PortLans

```sh
git clone https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ
cd PortLans-RPGMAKER-MV-MZ
bash instalar.sh
```

- Se preferir baixar um pacote em vez do `git clone`, use **somente** a [release mais recente](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/releases/latest). Na lista de releases, escolha sempre a primeira — as antigas não têm os ajustes atuais.
- O `instalar.sh` cria a pasta `PortLans` no armazenamento do celular e os comandos `portar`, `correcao` e `portlans`.
- **Você deve ver:** a mensagem de instalação concluída.
- **Não faça:** não apague a pasta `PortLans-RPGMAKER-MV-MZ` depois da instalação se quiser atualizar depois.

Confira se está tudo certo:

```sh
portlans --verificar
```

Cada item aparece como `ok`, `opcional` ou `FALTA`. Se aparecer `FALTA` em `python` ou `Pillow`, rode `bash instalar.sh` de novo.

---

## Parte 3 — Gerar seu primeiro port

1. Abra a pasta `/storage/emulated/0/PortLans/` no gerenciador de arquivos do celular.
2. Copie **seu** APK do jogo (ou a pasta do jogo) para `1 - Coloque seu APK aqui`.
3. No Termux, digite:
   ```sh
   portar
   ```
4. Acompanhe o log. As etapas são: origem, normalização, engine, imagens, configuração, extras, lançador e auditoria.
5. Quando terminar, a mensagem `PRONTO` indica a pasta do port.
6. Copie a pasta do port (`2 - Jogos portados`) e o arquivo `.sh` para a pasta `ports` do seu Knulli. Em geral é
   `/userdata/roms/ports` (confira na sua instalação).

### Entendendo o modo nativo dos jogos MZ

Quando o jogo é RPG Maker MZ, o PortLans já aplica sozinho o **modo nativo 640×480**. Pense nele como
“encaixar o desenho no tamanho exato da tela do portátil”, sem esticar.

Por que isso importa?

- A tela do aparelho tem 640×480 pontinhos. Se o jogo pede outra resolução e a imagem é esticada, um ponto
  do mapa cai “entre” dois pontos da tela. O resultado são linhas escuras que piscam quando o personagem anda.
- No modo nativo, o PortLans ajusta o próprio jogo para 640×480 e usa pontos inteiros. O piso fica firme.
- Para você ver mais mapa, os “quadradinhos” do cenário passam a ser menores. As imagens dos personagens são
  redimensionadas **uma a uma**, para não misturar um quadro de animação com outro.
- As imagens grandes de cena (CG) são centralizadas e enquadradas, em vez de ficarem presas no canto.

Se um jogo MZ específico ficar melhor no jeito antigo, rode:

```sh
portar --sem-mz-native
```

Para ajustes finos, use `--tile=30` (tamanho do quadradinho) e `--cg-shift=-40` (deslocar a CG para a esquerda).
Em jogos MV nada disso muda: eles continuam usando o modo de tela normal.

**Não faça:** não coloque APKs de outros tipos de jogo (que não sejam RPG Maker MV/MZ). O PortLans recusa e avisa.

---

## Parte 4 — Quando o jogo travar: a correção

Esta é a parte que ajuda a melhorar o port depois de testar no aparelho. Leia também
[Como funciona a correção automática](CORRECAO-AUTOMATICA.md).

1. No aparelho, depois que o jogo travou, copie o arquivo **`log.txt`** da pasta do jogo para o celular.
   Ele fica na pasta do jogo, geralmente junto com o `.sh`.
2. Coloque o `log.txt` em `5 - Correcao de jogo (coloque os logs aqui)`.
3. No Termux, digite:
   ```sh
   correcao
   ```
4. O PortLans lê o log, encontra o port correspondente e prepara as correções.
5. Abra `6 - Correcoes prontas (pegue aqui, por jogo)`, entre na pasta com o nome do jogo e leia o
   **`COMO_APLICAR.txt`**. Ele diz exatamente o que copiar para o aparelho.

**Importante:** a correção **não tira o jogo da pasta**. Ela trabalha sobre uma cópia do port.

**Se aparecer "Port deste log nao encontrado":** o port daquele jogo não está na pasta `2 - Jogos portados`.
O log fica guardado na pasta 5 e é lido de novo quando você gerar o port.

---

## Parte 5 — Atualizar o PortLans

Quando sair uma versão nova, baixe sempre a [release mais recente](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/releases/latest) — nunca uma da lista de antigas. Há dois jeitos.

### Jeito 1: online, com um comando

```sh
portlans --atualizar
```

O que acontece:

1. O PortLans baixa o `portlans.sh` mais recente do GitHub.
2. Confere se o arquivo é mesmo o PortLans (tamanho, versão e sintaxe). Se algo estiver estranho, **não troca nada**.
3. Mostra a versão nova e pergunta `Atualizar agora? [s/N]`. Digite `s` para continuar.
4. Guarda um **backup** da versão atual em `PortLans/_sistema/backup/`.
5. Troca a cópia que os comandos `portar`, `correcao` e `portlans` usam.

Seus ports (pasta 2), seus logs (pasta 5) e suas correções (pasta 6) **não são tocados**.

**Para voltar para a versão anterior:** copie o arquivo da pasta `_sistema/backup/` por cima de
`_sistema/portlans_atual.sh`.

> Precisa de internet e do `curl` (`pkg install curl`). Se aparecer "nao consegui baixar", confira a conexão.

### Jeito 2: pelo repositório (quem instalou com `git clone`)

```sh
cd PortLans-RPGMAKER-MV-MZ
git pull
bash instalar.sh
```

- `git pull` baixa as mudanças sem apagar o que você já tem.
- `bash instalar.sh` atualiza as dependências e a cópia que os comandos usam.

### Sem git? (primeira instalação ou conserto)

```sh
curl -fsSL https://raw.githubusercontent.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/main/portlans.sh -o portlans.sh
bash portlans.sh --instalar-comandos
```

Antes, instale o que o PortLans usa: `pkg install -y python python-pillow ffmpeg curl` e rode
`termux-setup-storage`.

---

## Parte 6 — Subir uma atualização para o GitHub pelo Termux

Use isso só se você for o responsável pelo repositório (ou tiver permissão de escrita nele).

### 6.1. Crie um token de acesso

O GitHub não aceita senha comum no terminal. Crie um **Personal Access Token**:

1. No site do GitHub: **Settings → Developer settings → Personal access tokens**.
2. Crie um token com permissão `repo` e guarde-o num lugar seguro.

### 6.2. Confira o que vai mudar (sem apagar nada)

```sh
cd PortLans-RPGMAKER-MV-MZ
git status
git diff --stat
```

- Em `git diff --stat`, procure números **negativos** (linhas removidas). Se não houver nenhum, nada foi apagado.
- Se aparecer uma linha `-` em `portlans.sh` que você não esperava, **pare** e não envie.

### 6.3. Copie os arquivos novos para o repositório

Copie do lugar onde estão os arquivos atualizados para dentro da pasta do repositório, mantendo a mesma estrutura:

```sh
cp /caminho/dos/arquivos/novos/portlans.sh .
cp /caminho/dos/arquivos/novos/README.md .
cp /caminho/dos/arquivos/novos/KNOWN_ISSUES.md .
cp /caminho/dos/arquivos/novos/COMPATIBILIDADE.md .
cp /caminho/dos/arquivos/novos/AGRADECIMENTOS.md .
mkdir -p docs .github/ISSUE_TEMPLATE
cp -r /caminho/dos/arquivos/novos/docs/. docs/
cp -r /caminho/dos/arquivos/novos/.github/. .github/
```

Troque `/caminho/dos/arquivos/novos` pelo caminho real onde você salvou os arquivos (por exemplo, a pasta
Downloads, que no Termux fica em `~/storage/downloads`).

### 6.4. Envie

```sh
git add -A
git commit -m "PortLans 0.4-beta: tutorial, bugs conhecidos, compatibilidade e correcao automatica"
git push
```

Quando o `git push` pedir usuário e senha: no usuário, digite seu nome de usuário do GitHub; na senha, cole o **token**.

**Não faça:** não use `git push --force`. Ele pode apagar o histórico do repositório.

---

## Problemas comuns

| O que aparece | O que fazer |
|---|---|
| Baixei uma release antiga e o comando não funciona | Apague esse pacote e baixe só a [release mais recente](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/releases/latest). |
| `comando nao encontrado: portar` | Rode `bash instalar.sh` de novo dentro da pasta do repositório. |
| `ffmpeg ausente` | Rode `pkg install ffmpeg`. |
| `Port deste log nao encontrado` | Gere o port desse jogo antes, depois rode `correcao` de novo. |
| O jogo não aparece na pasta `ports` do Knulli | Confira se copiou a pasta e o `.sh`, e se o nome não tem caracteres estranhos. |
| Tela esticada fora do lugar | Use `--sem-esticar` e relate no GitHub (modelo de bug). |
| `git push` pede senha e não aceita | Use o token, não a senha da conta. |
