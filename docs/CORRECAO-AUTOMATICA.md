# Como funciona a correção automática

A correção automática lê o `log.txt` de um jogo que travou e prepara uma versão corrigida **do port**.
Ela não mexe no seu jogo original. Entender isso evita erros.

## O que ela faz, passo a passo

1. Você coloca o `log.txt` na pasta `5 - Correcao de jogo`.
2. Você digita `correcao` no Termux.
3. O PortLans lê cada arquivo `.txt` ou `.log` da pasta 5 (arquivos que começam com `LEIA-ME` são ignorados).
4. Para cada log, procura o **port correspondente** na pasta `2 - Jogos portados`.
5. Se encontrar, aplica a correção sugerida pelo log e escreve os resultados na pasta `6 - Correcoes prontas`.
6. O log lido vai para a subpasta `_ja_lidos`, com a data no nome, para não ser lido duas vezes.
7. Se não encontrar o port, o log **fica** na pasta 5 e aparece a mensagem `Port deste log nao encontrado`.

## O que ela NÃO faz

- **Não tira o jogo da pasta.** O port original continua na pasta `2 - Jogos portados`.
- **Não altera seu APK nem sua cópia original** do jogo.
- **Não copia para o aparelho sozinha.** Você mesmo copia a pasta indicada em `COMO_APLICAR.txt`.
- **Não funciona se os dados do port forem removidos.** A correção precisa dos arquivos do port (a pasta `www`,
  os `js`, as imagens e os dados). Se você apagar a pasta do port na pasta 2, a correção não tem o que alterar e o
  log fica pendente.

## Por que isso importa: a "cópia para o portátil"

Quando você copia o port para o Knulli, você está levando **uma cópia** para o aparelho. O que vale é:

- A pasta `2 - Jogos portados` no celular é a **fonte** do port. Mantenha-a.
- A pasta do jogo no Knulli é uma **cópia**. Pode ser substituída pela versão corrigida sem prejuízo.

Se você mexer só na cópia do aparelho e depois apagar a fonte, não consegue mais gerar a correção offline.

## Como usar a parte offline (sem internet)

A correção offline é a mesma coisa: ela só depende dos arquivos locais. Para usar:

1. Mantenha a pasta `2 - Jogos portados` intacta.
2. Coloque o log na pasta 5.
3. Rode `correcao` com o celular em modo avião, se quiser. Não precisa de internet.
4. Abra a pasta do jogo em `6 - Correcoes prontas` e siga o `COMO_APLICAR.txt`.

## O que você encontra na pasta 6

Para cada jogo, uma pasta com:

- `COMO_APLICAR.txt`: passo a passo para copiar para o aparelho.
- `RELATORIO.txt`: o que foi encontrado no log e o que foi alterado.
- Os arquivos corrigidos (normalmente uma pasta `www` pronta para substituir a do aparelho).

## Dicas

- Sempre teste a correção copiando **uma pasta de cada vez**.
- Se o jogo piorar, volte para a versão anterior (a pasta original da pasta 2 ainda existe).
- Relate o resultado em COMPATIBILIDADE.md, para ajudar outras pessoas.
