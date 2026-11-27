# Changelog

## 0.2-beta
- Novo `NM_PortStretch`: estica a tela do jogo mantendo a resolução original; ligado por padrão.
- Nova opção `--sem-esticar` (volta ao 800x600 forçado).
- Padrão agora mantém a resolução original do jogo (equivale a `--no-res` sem a opção).
- Adicionado ROADMAP.md com os critérios para a versão 1.0.
- Não testado no aparelho ainda: esticamento e toque na tela esticada.


## 0.1-beta
- Documentação: explicação de projeto hobista, guia de contribuição e aviso de que não é o jeito do PortMaster.
- Primeira versão pública do PortLans RPGMAKER MV/MZ.
- Port automático de APK/pasta (somente RPG Maker MV/MZ), pasta única `PortLans` com 6 pastas, comandos `portar`/`correcao`/`portlans`.
- Saneamento de imagens com formato errado; detecção e desativação de plugins incompatíveis.
- Plugins injetados: Guardian, Compat, Optimizer, SafeBoost, MemoryUI, SceneMemory (+ `--diag`).
- Aprendizado por logs com correção pronta por jogo.
- `instalar.sh` (instala as dependências no Termux) e `portlans --verificar` (diz o que falta).
