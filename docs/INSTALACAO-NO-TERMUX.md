# Instalação no Termux — guia completo

Este guia assume que você nunca usou o Termux. Cada comando é copiar e colar.

## 1. Instalar o Termux

- Baixe pelo **F-Droid** (f-droid.org → procure "Termux") ou pelos *releases* do projeto Termux no GitHub.
- A versão da Play Store é experimental e pode estar desatualizada; prefira as outras.
- Abra o Termux. Aparece uma tela preta com um cursor: é o terminal.

> Dica: para colar texto no Termux, toque e segure na tela e escolha **Paste**.

## 2. Baixar o PortLans

```sh
pkg install -y git
git clone https://github.com/SEU-USUARIO/PortLans-RPGMAKER-MV-MZ
cd PortLans-RPGMAKER-MV-MZ
```

Alternativa sem git: no site do repositório, **Code → Download ZIP**. Depois, no Termux:
```sh
termux-setup-storage
cp /storage/emulated/0/Download/PortLans-RPGMAKER-MV-MZ-main.zip ~/
pkg install -y unzip
unzip PortLans-RPGMAKER-MV-MZ-main.zip
cd PortLans-RPGMAKER-MV-MZ-main
```

## 3. Rodar o instalador

```sh
bash instalar.sh
```
O que acontece, em ordem:
1. Pede **acesso ao armazenamento** (toque em *Permitir*).
2. Atualiza a lista de pacotes do Termux.
3. Instala **python**, **Pillow** e **libwebp** (e o **pngquant**, opcional).
4. Confere se o Pillow lê/escreve WebP.
5. Cria a pasta `PortLans` no celular e os comandos `portar`, `correcao` e `portlans`.

No fim ele roda uma conferência. Tudo `[OK]` = pronto. Você pode apagar a pasta baixada: o PortLans guarda
uma cópia de si mesmo em `PortLans/_sistema`.

## 4. Primeiro uso

1. Coloque o APK (ou a pasta do jogo) em `PortLans/1 - Coloque seu APK aqui`
   (pelo gerenciador de arquivos do celular: `Armazenamento interno/PortLans/...`).
2. No Termux: `portar`
3. Em ports demorados (jogos grandes podem levar muitos minutos), antes de começar rode `termux-wake-lock`
   e mantenha a tela ligada, para o Android não pausar o Termux.
4. O resultado fica em `PortLans/2 - Jogos portados`: uma pasta do jogo e um arquivo `.sh`.

## 5. Levar o port para o aparelho

- Copie a **pasta do jogo** e o **arquivo `.sh`** para a pasta de ports do Knulli
  (normalmente `/userdata/roms/ports/` — pelo cartão SD no computador/celular, por cabo ou pela rede).
- Coloque o runtime **pmjs** (`pmjs_v1.squashfs`) em `PortMaster/libs/` do aparelho, se ainda não estiver lá.
- No Knulli, atualize a lista de jogos e abra o jogo pelo menu **Ports**.
- Lembrete: é um port de **uso pessoal**, da sua cópia, para o seu aparelho.

## 6. Se o jogo travar

Veja a seção "Como usar" do README: o `log.txt` do jogo vai para `PortLans/5 - Correcao de jogo`, você digita
`correcao` e pega a correção pronta em `PortLans/6 - Correcoes prontas`.

## Se der erro

| Sintoma | O que fazer |
|---|---|
| `portlans: command not found` / `portar: command not found` | Rode `bash instalar.sh` de novo (ou `bash portlans.sh --instalar-comandos`) e feche/abra o Termux |
| Sem acesso à pasta / `Permission denied` em `/storage/...` | Rode `termux-setup-storage` e toque em **Permitir**. Se negou antes: Configurações do Android → Apps → Termux → Permissões → Armazenamento |
| `pkg install` falha com erro de repositório/mirror | Rode `termux-change-repo` (escolha um espelho), depois `pkg update` e `bash instalar.sh` |
| `pkg install` falha por pacotes desatualizados | Rode `pkg upgrade -y` e depois `bash instalar.sh` |
| `Pillow sem suporte a WebP` na verificação | `pkg install libwebp python-pillow` e confira com `portlans --verificar` |
| `No space left on device` | Libere espaço no celular (um port grande usa várias centenas de MB temporários) |
| O Termux "para" no meio do port | Rode `termux-wake-lock`, desative a otimização de bateria do Termux e mantenha a tela ligada |
| APK recusado ("não parece RPG Maker MV/MZ") | O PortLans só suporta RPG Maker MV e MZ |
| Quer ver o que falta | `portlans --verificar` |

Ainda com problema? Abra uma *issue* no repositório com a saída de `portlans --verificar` (sem dados pessoais).
