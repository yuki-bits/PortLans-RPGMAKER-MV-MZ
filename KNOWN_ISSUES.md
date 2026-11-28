# Bugs conhecidos

Lista de problemas já encontrados ou suspeitos. Ela é descrita pelo **tipo de jogo e de problema**, sem nomes de
jogos. Se você encontrou algo parecido, veja a seção de como relatar no final.

Legenda de status: **confirmado** (reproduzido), **em investigação** (suspeita ainda não comprovada), **contornado**
(tem solução de uso).

---

## 1. Controles de toque de celular travam a inicialização
- **Gameplay afetado:** jogos RPG Maker com plugins de toque (botões na tela) para celular.
- **Sintoma:** a tela de título não aparece; o jogo fica preso antes do menu e reinicia em loop.
- **Causa:** um plugin de controle de toque tenta criar botões que não existem no ambiente do pmjs.
- **Status:** confirmado.
- **Solução:** desative o plugin em `js/plugins.js` (`"status": false`). O aparelho usa botões físicos, então não precisa dele.

## 2. Chão com tiles em textura errada
- **Gameplay afetado:** mapas de exploração com pisos de madeira ou de detalhe fino.
- **Sintoma:** em alguns trechos, o piso aparece com desenho ou cor de outro tileset.
- **Status:** em investigação. Suspeita: como o pmjs envia texturas internas para a GPU.
- **Solução provisória:** nenhuma garantida. Relate com foto e o log.

## 3. Linhas finas piscando ao andar (tela esticada)
- **Gameplay afetado:** qualquer jogo em que o mapa tem linhas finas (piso de madeira, grades, costuras).
- **Sintoma:** quando o personagem anda, as linhas "fervem" ou piscam. Parado, a imagem fica estável.
- **Causa provável:** escala não inteira (cerca de 0,78x) com suavização ativa, no modo de tela esticada.
- **Status:** em investigação.
- **Solução provisória:** use `--sem-esticar` ou desative a suavização do `NM_PortStretch`.

## 4. Áudio `.m4a` sem conversão
- **Gameplay afetado:** jogos vindos do Android com trilha sonora em `.m4a`.
- **Sintoma:** música e efeitos não tocam.
- **Causa:** o pmjs usa `.ogg`; a conversão precisa do `ffmpeg`.
- **Status:** contornado.
- **Solução:** `pkg install ffmpeg` e rode `portar` de novo.

## 5. Texto do jogo em fallback (aviso no log)
- **Gameplay afetado:** jogos com plugins que alteram o desenho de texto.
- **Sintoma:** o log mostra `native-draw-text refused`. O texto é desenhado pelo método padrão, que pode ficar mais lento.
- **Status:** informativo. Não é um erro, a menos que o texto apareça errado.

## 6. Sobrecarga de desempenho com erro repetido
- **Gameplay afetado:** qualquer jogo com plugin que dá erro a cada quadro.
- **Sintoma:** `performance-degradation` no log com quadros perdidos de mais de 2 segundos.
- **Causa:** geralmente é consequência do erro, não do desempenho em si. Corrija o erro primeiro.
- **Status:** contornado ao corrigir o plugin.

## 7. Resolução inconsistente no log
- **Sintoma:** o log mostra duas resoluções diferentes para o mesmo jogo.
- **Status:** em investigação. Pode afetar a proporção da tela esticada.

## 8. Esticamento não confirmado no Knulli
- **Sintoma:** o toque na tela esticada pode ficar deslocado.
- **Status:** em investigação. Se acontecer, use `--sem-esticar` e relate o modelo do aparelho.

---

## Como relatar um bug novo

1. Abra uma issue no GitHub usando o modelo **Bug report** (aparece ao clicar em *New issue*).
2. Informe o **tipo de jogo** (engine MV ou MZ, gênero), o **aparelho**, a **versão do Knulli** e o **sintoma**.
3. Anexe o `log.txt` do jogo e a pasta 4 do PortLans. **Remova dados pessoais antes de enviar.**
4. Se der para, envie uma foto ou um vídeo curto do problema.
