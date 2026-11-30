# Segurança do PortLans

O PortLans é um projeto beta. Use somente cópias de jogos que você possui e baixe o projeto pelo repositório oficial.

## Modelo de confiança do atualizador

- O instalador consulta `portlans.sh` e `instalar.sh` no repositório oficial do GitHub. Por padrão usa a branch móvel `main`; `PORTLANS_REF` permite fixar uma tag existente ou um SHA de commit.
- Na primeira execução da versão protegida, o instalador cria `.portlans-trust.sha256` com os hashes SHA256 dos dois arquivos locais. Esse registro é local e não é enviado ao GitHub.
- Os arquivos baixados são verificados quanto a shebang, sintaxe Bash (`bash -n`) e marcadores esperados antes de qualquer substituição. Os hashes remotos são comparados com o registro e com os arquivos locais.
- Se os arquivos locais tiverem sido alterados ou os hashes remotos divergirem do registro, o instalador pede confirmação antes de substituir os scripts. Backups dos scripts anteriores são criados antes da aplicação.
- Se o instalador local já tiver a proteção `PORTLANS_TRUST_V1`, uma versão remota sem essa proteção é bloqueada. `PORTLANS_FORCE_UPDATE=1` pula a confirmação de alterações, mas não contorna esse bloqueio.
- **Limitação importante:** SHA256 compara integridade com um registro local; não é assinatura digital. Na primeira execução, a confiança é ancorada nos arquivos presentes no aparelho. Se esses arquivos já estiverem comprometidos, o registro também pode estar comprometido. HTTPS e o repositório oficial continuam fazendo parte do modelo de confiança.

## Fixar uma referência

Para evitar acompanhar automaticamente a branch móvel `main`, use uma tag publicada ou o SHA completo de um commit:

```sh
PORTLANS_REF=<tag-ou-SHA-do-commit> bash instalar.sh
```

Consulte [as tags e versões do projeto](https://github.com/yuki-bits/PortLans-RPGMAKER-MV-MZ/tags). Uma tag só pode ser usada depois de criada no GitHub.

## Boas práticas

- Mantenha uma cópia de segurança dos seus scripts e dados.
- Não compartilhe APKs, jogos comerciais, saves ou logs que contenham dados pessoais.
- Nunca coloque tokens, senhas ou chaves privadas em issues, logs ou arquivos do repositório.
- Teste mudanças em uma cópia do projeto antes de usar no ambiente principal.

## Reportar uma vulnerabilidade

Abra uma issue privada ou entre em contato com o mantenedor pelo perfil do GitHub. Informe o impacto, os passos para reproduzir e, se possível, uma correção. Não publique dados pessoais nem arquivos de jogos protegidos.

O PortLans é fornecido "como está", em desenvolvimento, sem garantia de compatibilidade ou segurança para qualquer uso específico.
