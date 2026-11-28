# Roadmap — PortLans

Este arquivo mostra o que falta para o PortLans sair da versão **0.1 beta** e chegar à **1.0**.
Uma versão só vira 1.0 quando todos os critérios abaixo estiverem marcados.

## Critérios para a versão 1.0

- [ ] **Teste completo em 3 jogos**, sendo pelo menos 1 MV e 1 MZ, com o log anexado.
      Cada teste: `portar` → copiar para o Knulli → abrir → jogar até o fim.
- [ ] **Instalação limpa confirmada** em um Termux recém-instalado, seguindo só o `docs/INSTALACAO-NO-TERMUX.md`.
- [ ] **Relatos de 2 aparelhos ou versões do Knulli diferentes**, feitos por pessoas além do autor.
- [ ] **Limites conhecidos documentados** no README (I/O lento, preparo longo de imagens, Spine).
- [ ] **Pasta `tests/` rodando sem erro**, com fixtures fictícias (APK falso, `plugins.js` mínimo).
- [x] **`COMPATIBILIDADE.md` criado** com a tabela de relatos (engine, aparelho, versão do Knulli, resultado).
- [ ] **Titular da licença definido** (hoje está "PortLans contributors").
- [x] **Agradecimentos** ao pmjs, ao PortMaster e às ferramentas usadas.

## Já feito (0.1 beta)

- [x] Port automático de APK e pasta, somente RPG Maker MV/MZ.
- [x] Pasta única `PortLans` com comandos `portar`, `correcao` e `portlans`.
- [x] Detecção e desativação de plugins incompatíveis com o pmjs.
- [x] Aprendizado por logs e correção pronta por jogo.
- [x] Plugins injetados: Guardian, Compat, Optimizer, SafeBoost, MemoryUI, SceneMemory.
- [x] Instalador `instalar.sh` e verificação `portlans --verificar`.
- [x] Aviso de uso pessoal e documentação para iniciantes.
- [x] Publicado no GitHub com release `v0.1-beta`.

## Limites conhecidos (vão para o README antes da 1.0)

- **Lentidão por I/O:** paradas de carregamento não são corrigidas por plugin.
- **Preparo longo:** a conversão de imagens de alguns jogos pode levar muitos minutos.
- **Efeitos Spine:** podem sumir quando o Guardian isola um método com erro.
- **Assets criptografados:** o PortLans avisa e para; não descriptografa.
- **Teste limitado:** a validação atual vem de uma pequena coleção de jogos.

## Próximos passos depois da 1.0 (ideias, sem prazo)

- Área de compatibilidade alimentada por issues.
- Discussions no repositório, com categorias de dúvidas e de testes.
- Pasta `plugins/` da comunidade, com manifesto, licença e hash de cada arquivo, e revisão antes de entrar.
- Empacotador experimental para outra runtime (por exemplo LÖVE), fora da versão 1.0.

## Como acompanhar

Cada item marcado deve ter um link para a evidência: issue, log anexado ou commit de teste.
Ao concluir todos os critérios, atualize o `CHANGELOG.md` e crie a release `v1.0`.
